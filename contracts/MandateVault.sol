// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

/// @notice Holds native testnet funds for a principal and lets one agent pay
/// out of them only within the mandate: approved payees (by LEI), per-tx
/// limit, rolling period limit, and principal revocation. A compromised agent
/// key cannot exceed these limits; the call reverts.
/// TESTNET DEMO ONLY. Not audited.
contract MandateVault {
    address public immutable principal;
    address public agent;
    uint256 public perTxLimit;
    uint256 public periodLimit;
    uint64 public periodSeconds;
    uint64 public periodStart;
    uint256 public spentInPeriod;
    bool public revoked;
    mapping(address => bytes20) public payeeLei;

    error NotPrincipal();
    error NotAgent();
    error Revoked();
    error PayeeNotApproved();
    error OverPerTx();
    error OverPeriod();
    error TransferFailed();

    event Paid(address indexed payee, bytes20 lei, uint256 amount, bytes32 invoiceHash);
    event PayeeApproved(address indexed payee, bytes20 lei);
    event MandateRevoked();

    constructor(address agent_, uint256 perTxLimit_, uint256 periodLimit_, uint64 periodSeconds_) payable {
        principal = msg.sender;
        agent = agent_;
        perTxLimit = perTxLimit_;
        periodLimit = periodLimit_;
        periodSeconds = periodSeconds_;
        periodStart = uint64(block.timestamp);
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

    function pay(address payable payee, uint256 amount, bytes32 invoiceHash) external {
        if (msg.sender != agent) revert NotAgent();
        if (revoked) revert Revoked();
        bytes20 lei = payeeLei[payee];
        if (lei == bytes20(0)) revert PayeeNotApproved();
        if (amount > perTxLimit) revert OverPerTx();
        if (block.timestamp >= periodStart + periodSeconds) {
            periodStart = uint64(block.timestamp);
            spentInPeriod = 0;
        }
        if (spentInPeriod + amount > periodLimit) revert OverPeriod();
        spentInPeriod += amount;
        (bool ok,) = payee.call{value: amount}("");
        if (!ok) revert TransferFailed();
        emit Paid(payee, lei, amount, invoiceHash);
    }

    receive() external payable {}
}
