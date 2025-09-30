// SPDX-License-Identifier: MIT
pragma solidity ^0.8.21;

import "forge-std/Script.sol";
import "forge-std/console.sol";
import {BoringVault} from "../src/base/BoringVault.sol";
import {ManagerWithMerkleVerification} from "../src/base/Roles/ManagerWithMerkleVerification.sol";
import {TellerWithMultiAssetSupport} from "../src/base/Roles/TellerWithMultiAssetSupport.sol";
import {UniswapV3SwapAdapter} from "../src/custom/contracts/adapters/UniswapV3SwapAdapter.sol";
import {Authority} from "@solmate/auth/Auth.sol";
import {ERC20} from "@solmate/tokens/ERC20.sol";

/// @title ConfigureDeployedVault
/// @notice Configure the deployed vault system
contract ConfigureDeployedVault is Script {
    // Your deployed contract addresses
    address constant VAULT = 0x5289E9e4D9a7cA1753a27774900CB8820f661523;
    address constant MANAGER = 0x5f19e5D7ba95AaA15FE93eC1621e477b3b769431;
    address constant TELLER = 0xcE8467447a14D0479dA007d0e420aFe5b0d17D1a;
    address constant SWAP_ADAPTER = 0x9252090babA9f6F91164B747587aC4324aD25894;
    
    // Base mainnet addresses
    address constant USDC = 0x833589fCD6eDb6E08f4c7C32D4f71b54bdA02913;
    address constant cbBTC = 0xcbB7C0000aB88B473b1f5aFd9ef808440eed33Bf;
    address constant wstETH = 0xc1CBa3fCea344f92D9239c08C0568f6F2F0ee452;
    
    // Chainlink price feeds
    address constant USDC_USD_FEED = 0xfcF82bFa2485253263969167583Ea4de09e9993b;
    address constant cbBTC_USD_FEED = 0x64c911996D3c6aC71f9b455B1E8E7266BcbD848F;
    address constant WETH_USD_FEED = 0x71041dddad3595F9CEd3DcCFBe3D1F4b0a16Bb70;
    address constant wstETH_USD_FEED = 0x56038D3998C42db18ba3B821bD1EbaB9B678e657;
    
    function run() external {
        console.log("Configuring deployed vault system...");
        
        // Configure vault authority
        _configureVaultAuthority();
        
        // Configure manager
        _configureManager();
        
        // Configure teller
        _configureTeller();
        
        // Configure swap adapter
        _configureSwapAdapter();
        
        console.log("=== CONFIGURATION COMPLETE ===");
    }
    
    function _configureVaultAuthority() internal {
        console.log("Setting vault authority...");
        BoringVault vault = BoringVault(payable(VAULT));
        
        // Set vault authority (we're already broadcasting as the owner)
        vault.setAuthority(Authority(MANAGER));
        
        console.log("Vault authority set to manager");
    }
    
    function _configureManager() internal {
        console.log("Configuring manager...");
        ManagerWithMerkleVerification manager = ManagerWithMerkleVerification(MANAGER);
        
        // Set a simple merkle root for testing
        bytes32 testRoot = keccak256(abi.encodePacked("test"));
        manager.setManageRoot(manager.owner(), testRoot);
        
        console.log("Manager configured with test merkle root");
    }
    
    function _configureTeller() internal {
        console.log("Configuring teller...");
        TellerWithMultiAssetSupport teller = TellerWithMultiAssetSupport(TELLER);
        
        // Configure supported assets
        teller.updateAssetData(ERC20(USDC), true, true, 0);
        teller.updateAssetData(ERC20(cbBTC), true, true, 0);
        teller.updateAssetData(ERC20(wstETH), true, true, 0);
        
        console.log("Teller configured with supported assets");
    }
    
    function _configureSwapAdapter() internal {
        console.log("Configuring swap adapter...");
        UniswapV3SwapAdapter swapAdapter = UniswapV3SwapAdapter(SWAP_ADAPTER);
        
        // Set up price feeds for all token pairs
        swapAdapter.setFeed(USDC, cbBTC, USDC_USD_FEED);
        swapAdapter.setFeed(cbBTC, USDC, cbBTC_USD_FEED);
        swapAdapter.setFeed(USDC, wstETH, USDC_USD_FEED);
        swapAdapter.setFeed(wstETH, USDC, wstETH_USD_FEED);
        swapAdapter.setFeed(cbBTC, wstETH, cbBTC_USD_FEED);
        swapAdapter.setFeed(wstETH, cbBTC, wstETH_USD_FEED);
        
        console.log("Swap adapter configured with price feeds");
    }
}
