// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

/// Test helper: refuses incoming native transfers.
contract RejectingPayee {
    receive() external payable { revert("no"); }
}
