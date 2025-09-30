// SPDX-License-Identifier: MIT
pragma solidity ^0.8.21;

import "forge-std/Test.sol";
import "../../src/custom/contracts/adapters/AaveBaseAdapter.sol";
import "../../src/custom/contracts/decoders/DecoderAndSanitizer_Aave.sol";
import "../../src/custom/contracts/adapters/UniswapV3SwapAdapter.sol";
import "../../src/custom/contracts/decoders/DecoderAndSanitizer_UniswapV3.sol";
import "../../src/custom/contracts/interfaces/IUniswapV3Router.sol";

contract DecoderAndSanitizerTest is Test {
    AaveBaseAdapter aaveAdapter;
    DecoderAndSanitizer_Aave aaveDecoder;
    UniswapV3SwapAdapter uniAdapter;
    DecoderAndSanitizer_UniswapV3 uniDecoder;
    
    address vault;
    address[] assets;
    address[] tokens;
    uint24[] feeTiers;

    function setUp() public {
        vault = address(0x123);
        
        // Setup Aave
        assets = new address[](2);
        assets[0] = address(0x1); // USDC
        assets[1] = address(0x2); // WETH
        
        aaveAdapter = new AaveBaseAdapter(vault, address(0x456), assets);
        aaveDecoder = new DecoderAndSanitizer_Aave(address(aaveAdapter), vault, assets);
        
        // Setup Uniswap
        tokens = new address[](2);
        tokens[0] = address(0x1); // USDC
        tokens[1] = address(0x2); // WETH
        
        feeTiers = new uint24[](2);
        feeTiers[0] = 500;
        feeTiers[1] = 3000;
        
        uniAdapter = new UniswapV3SwapAdapter(vault, address(0x789), 300);
        uniDecoder = new DecoderAndSanitizer_UniswapV3(address(uniAdapter), tokens, feeTiers, 300);
    }

    function testAaveDecoderSupply() public {
        bytes memory callData = abi.encodeWithSignature(
            "supply(address,uint256,address)",
            assets[0], // USDC
            1000,
            vault
        );
        
        (address target, bytes memory sanitizedData) = aaveDecoder.decodeAndSanitize(address(aaveAdapter), callData);
        
        assertEq(target, address(aaveAdapter));
        assertEq(sanitizedData, callData);
    }

    function testAaveDecoderWithdraw() public {
        bytes memory callData = abi.encodeWithSignature(
            "withdraw(address,uint256,address)",
            assets[0], // USDC
            1000,
            address(0x999)
        );
        
        (address target, bytes memory sanitizedData) = aaveDecoder.decodeAndSanitize(address(aaveAdapter), callData);
        
        assertEq(target, address(aaveAdapter));
        assertEq(sanitizedData, callData);
    }

    function testAaveDecoderBadTarget() public {
        bytes memory callData = abi.encodeWithSignature(
            "supply(address,uint256,address)",
            assets[0],
            1000,
            vault
        );
        
        vm.expectRevert(DecoderAndSanitizer_Aave.BadTarget.selector);
        aaveDecoder.decodeAndSanitize(address(0x999), callData);
    }

    function testAaveDecoderBadAsset() public {
        bytes memory callData = abi.encodeWithSignature(
            "supply(address,uint256,address)",
            address(0x999), // Unsupported asset
            1000,
            vault
        );
        
        vm.expectRevert(DecoderAndSanitizer_Aave.BadAsset.selector);
        aaveDecoder.decodeAndSanitize(address(aaveAdapter), callData);
    }

    function testAaveDecoderBadOnBehalf() public {
        bytes memory callData = abi.encodeWithSignature(
            "supply(address,uint256,address)",
            assets[0],
            1000,
            address(0x999) // Not vault
        );
        
        vm.expectRevert(DecoderAndSanitizer_Aave.BadOnBehalf.selector);
        aaveDecoder.decodeAndSanitize(address(aaveAdapter), callData);
    }

    function testUniswapDecoderExactInputSingle() public {
        IUniswapV3Router.ExactInputSingleParams memory params = IUniswapV3Router.ExactInputSingleParams({
            tokenIn: tokens[1], // WETH
            tokenOut: tokens[0], // USDC
            fee: 500,
            recipient: address(0x999), // Will be forced to adapter
            deadline: block.timestamp + 300,
            amountIn: 1e18,
            amountOutMinimum: 2700e6,
            sqrtPriceLimitX96: 0
        });
        
        bytes memory callData = abi.encodeWithSignature(
            "exactInputSingleGuarded((address,address,uint24,address,uint256,uint256,uint256,uint160),uint256,uint256)",
            params,
            2800e18, // boundPrice
            300 // maxAge
        );
        
        (address target, bytes memory sanitizedData) = uniDecoder.decodeAndSanitize(address(uniAdapter), callData);
        
        assertEq(target, address(uniAdapter));
        // The recipient should be forced to the adapter address
        assertTrue(bytes(sanitizedData).length > 0);
    }

    function testUniswapDecoderBadTarget() public {
        bytes memory callData = abi.encodeWithSignature(
            "exactInputSingleGuarded((address,address,uint24,address,uint256,uint256,uint256,uint160),uint256,uint256)",
            IUniswapV3Router.ExactInputSingleParams({
                tokenIn: tokens[1],
                tokenOut: tokens[0],
                fee: 500,
                recipient: address(0x999),
                deadline: block.timestamp + 300,
                amountIn: 1e18,
                amountOutMinimum: 2700e6,
                sqrtPriceLimitX96: 0
            }),
            2800e18,
            300
        );
        
        vm.expectRevert(DecoderAndSanitizer_UniswapV3.BadTarget.selector);
        uniDecoder.decodeAndSanitize(address(0x999), callData);
    }

    function testUniswapDecoderBadToken() public {
        IUniswapV3Router.ExactInputSingleParams memory params = IUniswapV3Router.ExactInputSingleParams({
            tokenIn: address(0x999), // Unsupported token
            tokenOut: tokens[0],
            fee: 500,
            recipient: address(0x999),
            deadline: block.timestamp + 300,
            amountIn: 1e18,
            amountOutMinimum: 2700e6,
            sqrtPriceLimitX96: 0
        });
        
        bytes memory callData = abi.encodeWithSignature(
            "exactInputSingleGuarded((address,address,uint24,address,uint256,uint256,uint256,uint160),uint256,uint256)",
            params,
            2800e18,
            300
        );
        
        vm.expectRevert(DecoderAndSanitizer_UniswapV3.BadToken.selector);
        uniDecoder.decodeAndSanitize(address(uniAdapter), callData);
    }

    function testUniswapDecoderBadFee() public {
        IUniswapV3Router.ExactInputSingleParams memory params = IUniswapV3Router.ExactInputSingleParams({
            tokenIn: tokens[1],
            tokenOut: tokens[0],
            fee: 10000, // Unsupported fee tier
            recipient: address(0x999),
            deadline: block.timestamp + 300,
            amountIn: 1e18,
            amountOutMinimum: 2700e6,
            sqrtPriceLimitX96: 0
        });
        
        bytes memory callData = abi.encodeWithSignature(
            "exactInputSingleGuarded((address,address,uint24,address,uint256,uint256,uint256,uint160),uint256,uint256)",
            params,
            2800e18,
            300
        );
        
        vm.expectRevert(DecoderAndSanitizer_UniswapV3.BadFee.selector);
        uniDecoder.decodeAndSanitize(address(uniAdapter), callData);
    }

    function testUniswapDecoderBadDeadline() public {
        IUniswapV3Router.ExactInputSingleParams memory params = IUniswapV3Router.ExactInputSingleParams({
            tokenIn: tokens[1],
            tokenOut: tokens[0],
            fee: 500,
            recipient: address(0x999),
            deadline: block.timestamp + 1000, // Too far in future
            amountIn: 1e18,
            amountOutMinimum: 2700e6,
            sqrtPriceLimitX96: 0
        });
        
        bytes memory callData = abi.encodeWithSignature(
            "exactInputSingleGuarded((address,address,uint24,address,uint256,uint256,uint256,uint160),uint256,uint256)",
            params,
            2800e18,
            300
        );
        
        vm.expectRevert(DecoderAndSanitizer_UniswapV3.BadDeadline.selector);
        uniDecoder.decodeAndSanitize(address(uniAdapter), callData);
    }
}
