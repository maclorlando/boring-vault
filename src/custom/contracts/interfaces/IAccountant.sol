// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IAccountant {
    /// @notice Assets per share scaled to 1e18
    function exchangeRate() external view returns (uint256);

    /// @notice Price of one share in `quote` (reverts/guards if paused or stale per implementation)
    function getRateInQuoteSafe(address quote) external view returns (uint256);
}
