// SPDX-License-Identifier: MIT
pragma solidity ^0.8.21;

import {IUniswapV3Router} from "../interfaces/IUniswapV3Router.sol";

contract DecoderAndSanitizer_UniswapV3 {
    address public immutable adapter;
    mapping(address => bool) public isAllowedToken;
    mapping(uint24 => bool) public isAllowedFeeTier;
    uint256 public maxDeadlineDelay;

    bytes4 constant SELECTOR_SINGLE = bytes4(keccak256(
        "exactInputSingleGuarded((address,address,uint24,address,uint256,uint256,uint256,uint160),uint256,uint256)"
    ));
    bytes4 constant SELECTOR_PATH   = bytes4(keccak256(
        "exactInputGuarded((bytes,address,uint256,uint256),address,address,uint256,uint256)"
    ));

    error BadTarget();
    error BadToken();
    error BadFee();
    error BadDeadline();

    constructor(address _adapter, address[] memory tokens, uint24[] memory feeTiers, uint256 _maxDelay) {
        adapter = _adapter;
        for (uint256 i; i < tokens.length; i++) isAllowedToken[tokens[i]] = true;
        for (uint256 i; i < feeTiers.length; i++) isAllowedFeeTier[feeTiers[i]] = true;
        maxDeadlineDelay = _maxDelay;
    }

    function decodeAndSanitize(address target, bytes calldata callData) external view returns (address, bytes memory) {
        if (target != adapter) revert BadTarget();
        bytes4 sel;
        assembly { sel := calldataload(callData.offset) }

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

        revert("selector");
    }
}
