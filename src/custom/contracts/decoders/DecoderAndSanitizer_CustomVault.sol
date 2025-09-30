// SPDX-License-Identifier: MIT
pragma solidity ^0.8.21;

import {IUniswapV3Router} from "../interfaces/IUniswapV3Router.sol";

/// @title DecoderAndSanitizer_CustomVault
/// @notice Comprehensive decoder for custom vault operations including Aave and Uniswap V3
contract DecoderAndSanitizer_CustomVault {
    address public immutable aaveAdapter;
    address public immutable swapAdapter;
    address public immutable vault;
    
    // Allowed assets for the custom vault
    mapping(address => bool) public isAllowedAsset;
    mapping(address => bool) public isAllowedToken;
    mapping(uint24 => bool) public isAllowedFeeTier;
    
    uint256 public maxDeadlineDelay;
    
    // Aave function selectors
    bytes4 constant SELECTOR_SUPPLY   = bytes4(keccak256("supply(address,uint256,address)"));
    bytes4 constant SELECTOR_WITHDRAW = bytes4(keccak256("withdraw(address,uint256,address)"));
    
    // Uniswap V3 function selectors
    bytes4 constant SELECTOR_SINGLE = bytes4(keccak256(
        "exactInputSingleGuarded((address,address,uint24,address,uint256,uint256,uint256,uint160),uint256,uint256)"
    ));
    bytes4 constant SELECTOR_PATH   = bytes4(keccak256(
        "exactInputGuarded((bytes,address,uint256,uint256),address,address,uint256,uint256)"
    ));
    
    // Strategy function selectors
    bytes4 constant SELECTOR_REBALANCE = bytes4(keccak256("checkAndRebalance()"));
    bytes4 constant SELECTOR_DEPOSIT_AAVE = bytes4(keccak256("depositToAave(address,uint256)"));
    bytes4 constant SELECTOR_WITHDRAW_AAVE = bytes4(keccak256("withdrawFromAave(address,uint256)"));
    
    // Errors
    error BadTarget();
    error BadAsset();
    error BadToken();
    error BadFee();
    error BadDeadline();
    error BadOnBehalf();
    error BadTo();
    error BadAmount();
    
    constructor(
        address _aaveAdapter,
        address _swapAdapter,
        address _vault,
        address[] memory _assets,
        address[] memory _tokens,
        uint24[] memory _feeTiers,
        uint256 _maxDeadlineDelay
    ) {
        aaveAdapter = _aaveAdapter;
        swapAdapter = _swapAdapter;
        vault = _vault;
        maxDeadlineDelay = _maxDeadlineDelay;
        
        // Set allowed assets for Aave operations
        for (uint256 i; i < _assets.length; i++) {
            isAllowedAsset[_assets[i]] = true;
        }
        
        // Set allowed tokens for Uniswap operations
        for (uint256 i; i < _tokens.length; i++) {
            isAllowedToken[_tokens[i]] = true;
        }
        
        // Set allowed fee tiers
        for (uint256 i; i < _feeTiers.length; i++) {
            isAllowedFeeTier[_feeTiers[i]] = true;
        }
    }
    
    function decodeAndSanitize(address target, bytes calldata callData) external view returns (address, bytes memory) {
        bytes4 sel;
        assembly { sel := calldataload(callData.offset) }
        
        // Handle Aave adapter calls
        if (target == aaveAdapter) {
            return _handleAaveCall(target, sel, callData);
        }
        
        // Handle Uniswap V3 adapter calls
        if (target == swapAdapter) {
            return _handleUniswapCall(target, sel, callData);
        }
        
        // Handle strategy calls (if target is a strategy contract)
        if (sel == SELECTOR_REBALANCE || sel == SELECTOR_DEPOSIT_AAVE || sel == SELECTOR_WITHDRAW_AAVE) {
            return _handleStrategyCall(target, sel, callData);
        }
        
        revert("unsupported-target");
    }
    
    function _handleAaveCall(address target, bytes4 sel, bytes calldata callData) internal view returns (address, bytes memory) {
        if (sel == SELECTOR_SUPPLY) {
            (address asset, uint256 amount, address onBehalfOf) = abi.decode(callData[4:], (address,uint256,address));
            if (!isAllowedAsset[asset]) revert BadAsset();
            if (onBehalfOf != vault) revert BadOnBehalf();
            if (amount == 0) revert BadAmount();
            return (target, abi.encodeWithSelector(SELECTOR_SUPPLY, asset, amount, onBehalfOf));
        }
        
        if (sel == SELECTOR_WITHDRAW) {
            (address asset, uint256 amount, address to) = abi.decode(callData[4:], (address,uint256,address));
            if (!isAllowedAsset[asset]) revert BadAsset();
            if (to == address(0)) revert BadTo();
            if (amount == 0) revert BadAmount();
            return (target, abi.encodeWithSelector(SELECTOR_WITHDRAW, asset, amount, to));
        }
        
        revert("unsupported-aave-selector");
    }
    
    function _handleUniswapCall(address target, bytes4 sel, bytes calldata callData) internal view returns (address, bytes memory) {
        if (sel == SELECTOR_SINGLE) {
            (IUniswapV3Router.ExactInputSingleParams memory p, uint256 boundPrice, uint256 maxAge) =
                abi.decode(callData[4:], (IUniswapV3Router.ExactInputSingleParams,uint256,uint256));
            if (!isAllowedToken[p.tokenIn] || !isAllowedToken[p.tokenOut]) revert BadToken();
            if (!isAllowedFeeTier[p.fee]) revert BadFee();
            if (p.deadline > block.timestamp + maxDeadlineDelay) revert BadDeadline();
            p.recipient = target; // force adapter
            return (target, abi.encodeWithSelector(SELECTOR_SINGLE, p, boundPrice, maxAge));
        }
        
        if (sel == SELECTOR_PATH) {
            (IUniswapV3Router.ExactInputParams memory p, address tokenIn, address tokenOut, uint256 boundPrice, uint256 maxAge) =
                abi.decode(callData[4:], (IUniswapV3Router.ExactInputParams,address,address,uint256,uint256));
            if (!isAllowedToken[tokenIn] || !isAllowedToken[tokenOut]) revert BadToken();
            if (p.deadline > block.timestamp + maxDeadlineDelay) revert BadDeadline();
            p.recipient = target;
            return (target, abi.encodeWithSelector(SELECTOR_PATH, p, tokenIn, tokenOut, boundPrice, maxAge));
        }
        
        revert("unsupported-uniswap-selector");
    }
    
    function _handleStrategyCall(address target, bytes4 sel, bytes calldata callData) internal view returns (address, bytes memory) {
        if (sel == SELECTOR_REBALANCE) {
            return (target, abi.encodeWithSelector(SELECTOR_REBALANCE));
        }
        
        if (sel == SELECTOR_DEPOSIT_AAVE) {
            (address asset, uint256 amount) = abi.decode(callData[4:], (address,uint256));
            if (!isAllowedAsset[asset]) revert BadAsset();
            if (amount == 0) revert BadAmount();
            return (target, abi.encodeWithSelector(SELECTOR_DEPOSIT_AAVE, asset, amount));
        }
        
        if (sel == SELECTOR_WITHDRAW_AAVE) {
            (address asset, uint256 amount) = abi.decode(callData[4:], (address,uint256));
            if (!isAllowedAsset[asset]) revert BadAsset();
            if (amount == 0) revert BadAmount();
            return (target, abi.encodeWithSelector(SELECTOR_WITHDRAW_AAVE, asset, amount));
        }
        
        revert("unsupported-strategy-selector");
    }
}
