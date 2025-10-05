// SPDX-License-Identifier: MIT
pragma solidity ^0.8.21;

import {MerkleTreeHelper} from "test/resources/MerkleTreeHelper/MerkleTreeHelper.sol";
import {AaveBaseAdapter} from "src/custom/contracts/adapters/AaveBaseAdapter.sol";
import {UniswapV3SwapAdapter} from "src/custom/contracts/adapters/UniswapV3SwapAdapter.sol";
import {ERC20} from "@solmate/tokens/ERC20.sol";
import "forge-std/console.sol";
import "forge-std/Script.sol";

contract CreateAutoRebalancingVaultMerkleRoot is Script, MerkleTreeHelper {
    
    // Asset addresses on Base
    address public constant USDC = 0x833589fCD6eDb6E08f4c7C32D4f71b54bdA02913;
    address public constant cbBTC = 0x2AE3F1EC7F1F5012aFE33124D65A491155c54755;
    address public constant wstETH = 0xc1CBa3fCea344f92D9239c08C0568f6F2F0ee452;
    address public constant WETH = 0x4200000000000000000000000000000000000006;
    
    // Contract addresses (will be set after deployment)
    address public boringVault;
    address public managerAddress;
    address public accountantAddress;
    address public rawDataDecoderAndSanitizer;
    address public aaveAdapter;
    address public uniswapAdapter;
    
    function setUp() external {
        // Load deployment details
        string memory deploymentFile = "./deployments/AutoRebalancingVaultDeployment.json";
        string memory deploymentJson = vm.readFile(deploymentFile);
        
        boringVault = vm.parseAddress(string(vm.parseJson(deploymentJson, ".core.BoringVault")));
        managerAddress = vm.parseAddress(string(vm.parseJson(deploymentJson, ".core.ManagerWithMerkleVerification")));
        accountantAddress = vm.parseAddress(string(vm.parseJson(deploymentJson, ".core.AccountantWithRateProviders")));
        rawDataDecoderAndSanitizer = vm.parseAddress(string(vm.parseJson(deploymentJson, ".core.RawDataDecoderAndSanitizer")));
        aaveAdapter = vm.parseAddress(string(vm.parseJson(deploymentJson, ".adapters.AaveBaseAdapter")));  
        uniswapAdapter = vm.parseAddress(string(vm.parseJson(deploymentJson, ".adapters.UniswapV3SwapAdapter")));
    }
    
    function generateAutoRebalancingVaultStrategistMerkleRoot() public {
        setSourceChainName(base);
        setAddress(false, base, "boringVault", boringVault);
        setAddress(false, base, "managerAddress", managerAddress);
        setAddress(false, base, "accountantAddress", accountantAddress);
        setAddress(false, base, "rawDataDecoderAndSanitizer", rawDataDecoderAndSanitizer);
        
        leafIndex = 0;
        ManageLeaf[] memory leafs = new ManageLeaf[](256);
        
        // ========================== AAVE ADAPTER ACTIONS ==========================
        _addAaveAdapterLeafs(leafs);
        
        // ========================== UNISWAP ADAPTER ACTIONS ==========================
        _addUniswapAdapterLeafs(leafs);
        
        // Generate merkle tree
        bytes32[][] memory manageTree = _generateMerkleTree(leafs);
        
        string memory filePath = "./leafs/AutoRebalancingVaultStrategistLeafs.json";
        _generateLeafs(filePath, leafs, manageTree[manageTree.length - 1][0], manageTree);
        
        console.log("Merkle tree created successfully!");
        console.log("Merkle root:", vm.toString(manageTree[manageTree.length - 1][0]));
    }
    
    function _addAaveAdapterLeafs(ManageLeaf[] memory leafs) internal {
        // Supply actions through AaveBaseAdapter
        leafs[leafIndex++] = ManageLeaf({
            target: aaveAdapter,
            canSendValue: false,
            signature: "supply(address,uint256,address)",
            argumentAddresses: new address[](0),
            description: "Supply assets to Aave",
            decoderAndSanitizer: rawDataDecoderAndSanitizer
        });
        
        // Withdraw actions through AaveBaseAdapter
        leafs[leafIndex++] = ManageLeaf({
            target: aaveAdapter,
            canSendValue: false,
            signature: "withdraw(address,uint256,address)",
            argumentAddresses: new address[](0),
            description: "Withdraw assets from Aave",
            decoderAndSanitizer: rawDataDecoderAndSanitizer
        });
    }
    
    function _addUniswapAdapterLeafs(ManageLeaf[] memory leafs) internal {
        // Single-hop swaps through UniswapV3SwapAdapter
        leafs[leafIndex++] = ManageLeaf({
            target: uniswapAdapter,
            canSendValue: false,
            signature: "exactInputSingleGuarded((address,address,uint24,address,uint256,uint256,uint256,uint160),uint256,uint256)",
            argumentAddresses: new address[](0),
            description: "Single-hop swaps via Uniswap V3",
            decoderAndSanitizer: rawDataDecoderAndSanitizer
        });
        
        // Multi-hop swaps through UniswapV3SwapAdapter
        leafs[leafIndex++] = ManageLeaf({
            target: uniswapAdapter,
            canSendValue: false,
            signature: "exactInputGuarded(bytes,uint256,uint256)",
            argumentAddresses: new address[](0),
            description: "Multi-hop swaps via Uniswap V3",
            decoderAndSanitizer: rawDataDecoderAndSanitizer
        });
    }
}
