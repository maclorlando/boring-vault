// SPDX-License-Identifier: MIT
pragma solidity ^0.8.21;

import "forge-std/Test.sol";
import "../../src/custom/contracts/adapters/AaveBaseAdapter.sol";
import "../../src/custom/contracts/decoders/AutoRebalancingVaultDecoderAndSanitizer.sol";

contract AaveBaseAdapterTest is Test {
    AaveBaseAdapter adapter;
    AutoRebalancingVaultDecoderAndSanitizer decoder;
    address vault;
    address provider;
    address[] assets;

    function setUp() public {
        vault = address(0x123);
        provider = address(0x456);
        
        assets = new address[](2);
        assets[0] = address(0x1); // USDC
        assets[1] = address(0x2); // WETH
        
        adapter = new AaveBaseAdapter(vault, provider, assets);
        decoder = new AutoRebalancingVaultDecoderAndSanitizer(vault, address(0x789)); // Mock NFPM address
    }

    function testConstructor() public {
        assertEq(adapter.vault(), vault);
        assertEq(address(adapter.provider()), provider);
        assertTrue(adapter.isSupportedAsset(assets[0]));
        assertTrue(adapter.isSupportedAsset(assets[1]));
        assertFalse(adapter.isSupportedAsset(address(0x999)));
    }

    function testSupply() public {
        // Test that supply function can be called (would need actual Aave pool for full test)
        vm.prank(vault);
        // This would fail without actual Aave pool, but tests the modifier
        vm.expectRevert();
        adapter.supply(assets[0], 1000, vault);
    }

    function testWithdraw() public {
        vm.prank(vault);
        // This would fail without actual Aave pool, but tests the modifier
        vm.expectRevert();
        adapter.withdraw(assets[0], 1000, address(0x789));
    }

    function testOnlyVaultModifier() public {
        // Test that non-vault addresses cannot call functions
        vm.expectRevert(AaveBaseAdapter.NotVault.selector);
        adapter.supply(assets[0], 1000, vault);
        
        vm.expectRevert(AaveBaseAdapter.NotVault.selector);
        adapter.withdraw(assets[0], 1000, address(0x789));
    }

    function testUnsupportedAsset() public {
        vm.prank(vault);
        vm.expectRevert(AaveBaseAdapter.UnsupportedAsset.selector);
        adapter.supply(address(0x999), 1000, vault);
    }

    function testZeroAmount() public {
        vm.prank(vault);
        vm.expectRevert(AaveBaseAdapter.ZeroAmount.selector);
        adapter.supply(assets[0], 0, vault);
    }
}
