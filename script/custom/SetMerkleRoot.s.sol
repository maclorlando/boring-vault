// SPDX-License-Identifier: MIT
pragma solidity ^0.8.21;

import {ManagerWithMerkleVerification} from "src/base/Roles/ManagerWithMerkleVerification.sol";
import "forge-std/Script.sol";
import "forge-std/StdJson.sol";

contract SetMerkleRootScript is Script {
    
    function run() external {
        uint256 privateKey = vm.envUint("PRIVATE_KEY");
        address strategistAddress = vm.addr(privateKey);
        
        // Load deployment details
        string memory deploymentFile = "./deployments/AutoRebalancingVaultDeployment.json";
        string memory deploymentJson = vm.readFile(deploymentFile);
        
        address managerAddress = vm.parseAddress(
            string(vm.parseJson(deploymentJson, ".core.ManagerWithMerkleVerification"))
        );
        
        // Load merkle root
        string memory leafsFile = "./leafs/AutoRebalancingVaultStrategistLeafs.json";
        string memory leafsJson = vm.readFile(leafsFile);
        bytes32 merkleRoot = vm.parseBytes32(
            string(vm.parseJson(leafsJson, ".merkleRoot"))
        );
        
        console.log("Manager Address:", managerAddress);
        console.log("Merkle Root:", vm.toString(merkleRoot));
        console.log("Strategist Address:", strategistAddress);
        
        vm.startBroadcast(privateKey);
        
        ManagerWithMerkleVerification manager = ManagerWithMerkleVerification(managerAddress);
        manager.setManageRoot(strategistAddress, merkleRoot);
        
        vm.stopBroadcast();
        
        console.log("Merkle root set successfully!");
    }
}
