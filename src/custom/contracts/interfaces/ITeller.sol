// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface ITeller {
    /// @notice Deposit `asset` and mint shares to `receiver` with minimum shares guard.
    function deposit(address asset, uint256 amount, uint256 minimumMint, address receiver) external;

    function depositWithPermit(
        address asset,
        uint256 amount,
        uint256 minimumMint,
        address receiver,
        uint256 deadline,
        uint8 v, bytes32 r, bytes32 s
    ) external;

    function isSupported(address asset) external view returns (bool);
}
