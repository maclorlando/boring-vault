// SPDX-License-Identifier: MIT
pragma solidity ^0.8.21;

import {BaseDecoderAndSanitizer} from "src/base/DecodersAndSanitizers/BaseDecoderAndSanitizer.sol";
import {AaveV3DecoderAndSanitizer} from "src/base/DecodersAndSanitizers/Protocols/AaveV3DecoderAndSanitizer.sol";
import {UniswapV3DecoderAndSanitizer} from "src/base/DecodersAndSanitizers/Protocols/UniswapV3DecoderAndSanitizer.sol";

/// @title AutoRebalancingVaultDecoderAndSanitizer
/// @notice Custom decoder for auto-rebalancing vault supporting Aave V3 and Uniswap V3
/// @dev Uses existing AaveBaseAdapter and UniswapV3SwapAdapter for actual operations
/// @dev This decoder extracts address arguments from adapter function calls for merkle proof generation
contract AutoRebalancingVaultDecoderAndSanitizer is
    BaseDecoderAndSanitizer,
    AaveV3DecoderAndSanitizer,
    UniswapV3DecoderAndSanitizer
{
    constructor(address _boringVault, address _uniswapV3NonFungiblePositionManager)
        BaseDecoderAndSanitizer(_boringVault)
        UniswapV3DecoderAndSanitizer(_uniswapV3NonFungiblePositionManager)
    {}
}
