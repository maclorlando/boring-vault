// SPDX-License-Identifier: MIT
pragma solidity ^0.8.21;

contract DecoderAndSanitizer_Aave {
    address public immutable adapter;
    address public immutable vault;
    mapping(address => bool) public isAllowedAsset;

    bytes4 constant SELECTOR_SUPPLY   = bytes4(keccak256("supply(address,uint256,address)"));
    bytes4 constant SELECTOR_WITHDRAW = bytes4(keccak256("withdraw(address,uint256,address)"));

    error BadTarget();
    error BadAsset();
    error BadOnBehalf();
    error BadTo();

    constructor(address _adapter, address _vault, address[] memory assets) {
        adapter = _adapter;
        vault = _vault;
        for (uint256 i; i < assets.length; i++) isAllowedAsset[assets[i]] = true;
    }

    function decodeAndSanitize(address target, bytes calldata callData) external view returns (address, bytes memory) {
        if (target != adapter) revert BadTarget();

        bytes4 sel;
        assembly { sel := calldataload(callData.offset) }

        if (sel == SELECTOR_SUPPLY) {
            (address asset, uint256 amount, address onBehalfOf) = abi.decode(callData[4:], (address,uint256,address));
            if (!isAllowedAsset[asset]) revert BadAsset();
            if (onBehalfOf != vault) revert BadOnBehalf();
            return (target, abi.encodeWithSelector(SELECTOR_SUPPLY, asset, amount, onBehalfOf));
        }

        if (sel == SELECTOR_WITHDRAW) {
            (address asset, uint256 amount, address to) = abi.decode(callData[4:], (address,uint256,address));
            if (!isAllowedAsset[asset]) revert BadAsset();
            if (to == address(0)) revert BadTo();
            return (target, abi.encodeWithSelector(SELECTOR_WITHDRAW, asset, amount, to));
        }

        revert("selector");
    }
}
