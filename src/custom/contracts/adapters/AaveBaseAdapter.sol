// SPDX-License-Identifier: MIT
pragma solidity ^0.8.21;

import {IAaveV3Pool} from "../interfaces/IAaveV3Pool.sol";
import {IPoolAddressesProvider} from "../interfaces/IPoolAddressesProvider.sol";

/// @title AaveBaseAdapter
/// @notice Thin supply/withdraw wrapper for Aave v3 on Base.
/// @dev Called only by the BoringVault via Manager+DecoderAndSanitizer.
contract AaveBaseAdapter {
    IPoolAddressesProvider public immutable provider;
    address public immutable vault;

    error NotVault();
    error ZeroAmount();
    error UnsupportedAsset();

    mapping(address => bool) public isSupportedAsset;

    constructor(address _vault, address _provider, address[] memory _assets) {
        require(_vault != address(0) && _provider != address(0), "bad-init");
        vault = _vault;
        provider = IPoolAddressesProvider(_provider);
        for (uint256 i; i < _assets.length; i++) isSupportedAsset[_assets[i]] = true;
    }

    modifier onlyVault() {
        if (msg.sender != vault) revert NotVault();
        _;
    }

    function supply(address asset, uint256 amount, address onBehalfOf) external onlyVault {
        if (!isSupportedAsset[asset]) revert UnsupportedAsset();
        if (amount == 0) revert ZeroAmount();
        IAaveV3Pool(provider.getPool()).supply(asset, amount, onBehalfOf, 0);
    }

    function withdraw(address asset, uint256 amount, address to) external onlyVault returns (uint256) {
        if (!isSupportedAsset[asset]) revert UnsupportedAsset();
        if (amount == 0) revert ZeroAmount();
        return IAaveV3Pool(provider.getPool()).withdraw(asset, amount, to);
    }

    function aToken(address asset) external view returns (address aTokenAddr) {
        (, , , , , , , aTokenAddr, , , , ) = IAaveV3Pool(provider.getPool()).getReserveData(asset);
    }
}
