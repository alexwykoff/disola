// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

/// @notice Holds native testnet funds for a principal and lets one agent pay
/// out of them only within the mandate: approved payees (by LEI), per-tx
/// limit, sliding-window period limit, and principal revocation. A
/// compromised agent key cannot exceed these limits; the call reverts. The
/// principal can withdraw the balance at any time, before or after revoking.
///
/// Period limit: for every time t, the sum of payments made in (t - periodSeconds, t]
/// is at most periodLimit. This is the same rule as the Supabase
/// `submit_intent` check (`created_at > now() - period_seconds`).
/// Accepted payments still inside the window are kept in a FIFO queue; expired
/// ones are popped from the head on each `pay`. At most MAX_PAYMENTS_IN_WINDOW
/// payments may be inside one window, which bounds the gas of that pruning.
/// TESTNET DEMO ONLY. Not audited.
contract MandateVault {
    /// Caps the queue so one `pay` never has to prune more than this many entries.
    uint256 public constant MAX_PAYMENTS_IN_WINDOW = 128;

    address public immutable principal;
    address public agent;
    uint256 public perTxLimit;
    uint256 public periodLimit;
    uint64 public periodSeconds;
    bool public revoked;
    mapping(address => bytes20) public payeeLei;

    struct Spend {
        uint64 at;
        uint256 amount;
    }

    /// Queue of accepted payments not yet pruned: indices [spendHead, spendTail).
    mapping(uint256 => Spend) public spends;
    uint256 public spendHead;
    uint256 public spendTail;
    /// Sum of the amounts in the queue. Equals the window sum as of the last `pay`.
    uint256 private queuedSum;

    error NotPrincipal();
    error NotAgent();
    error Revoked();
    error PayeeNotApproved();
    error ZeroAmount();
    error OverPerTx();
    error OverPeriod();
    error TooManyPayments();
    error TransferFailed();
    error InvalidMandate();

    event Paid(address indexed payee, bytes20 lei, uint256 amount, bytes32 invoiceHash);
    event PayeeApproved(address indexed payee, bytes20 lei);
    event MandateRevoked();
    event Withdrawn(address indexed to, uint256 amount);

    constructor(address agent_, uint256 perTxLimit_, uint256 periodLimit_, uint64 periodSeconds_) payable {
        // A zero-length window would expire every payment at once and disable the period limit.
        if (periodSeconds_ == 0) revert InvalidMandate();
        principal = msg.sender;
        agent = agent_;
        perTxLimit = perTxLimit_;
        periodLimit = periodLimit_;
        periodSeconds = periodSeconds_;
    }

    function approvePayee(address payee, bytes20 lei) external {
        if (msg.sender != principal) revert NotPrincipal();
        payeeLei[payee] = lei;
        emit PayeeApproved(payee, lei);
    }

    function revoke() external {
        if (msg.sender != principal) revert NotPrincipal();
        revoked = true;
        emit MandateRevoked();
    }

    /// @notice The principal moves funds out, at any time. Revocation stops the
    /// agent; this is how the principal gets the remaining balance back.
    function withdraw(address payable to, uint256 amount) external {
        if (msg.sender != principal) revert NotPrincipal();
        (bool ok,) = to.call{value: amount}("");
        if (!ok) revert TransferFailed();
        emit Withdrawn(to, amount);
    }

    /// @notice Sum of payments in the window (block.timestamp - periodSeconds, block.timestamp].
    function spentInWindow() external view returns (uint256 sum) {
        for (uint256 i = spendHead; i < spendTail; i++) {
            Spend storage s = spends[i];
            if (uint256(s.at) + periodSeconds > block.timestamp) sum += s.amount;
        }
    }

    function pay(address payable payee, uint256 amount, bytes32 invoiceHash) external {
        if (msg.sender != agent) revert NotAgent();
        if (revoked) revert Revoked();
        bytes20 lei = payeeLei[payee];
        if (lei == bytes20(0)) revert PayeeNotApproved();
        if (amount == 0) revert ZeroAmount();
        if (amount > perTxLimit) revert OverPerTx();

        // Drop payments that have left the window. Timestamps in the queue are
        // non-decreasing, so the expired ones are a prefix.
        uint256 head = spendHead;
        uint256 tail = spendTail;
        uint256 sum = queuedSum;
        while (head < tail && uint256(spends[head].at) + periodSeconds <= block.timestamp) {
            sum -= spends[head].amount;
            delete spends[head];
            head++;
        }

        if (sum + amount > periodLimit) revert OverPeriod();
        if (tail - head >= MAX_PAYMENTS_IN_WINDOW) revert TooManyPayments();

        spends[tail] = Spend(uint64(block.timestamp), amount);
        spendHead = head;
        spendTail = tail + 1;
        queuedSum = sum + amount;

        (bool ok,) = payee.call{value: amount}("");
        if (!ok) revert TransferFailed();
        emit Paid(payee, lei, amount, invoiceHash);
    }

    receive() external payable {}
}
