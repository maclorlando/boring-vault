# Custom Rebalancing Vault - Deployment Guide

## 🚀 Complete Implementation Summary

Your custom rebalancing vault is now **fully implemented** and ready for deployment! Here's what has been built:

### ✅ What's Been Implemented

1. **Complete RebalancingStrategy.sol** with:
   - Real Chainlink price oracle integration
   - Full rebalancing logic with actual swap execution
   - Aave position tracking for accurate portfolio valuation
   - Slippage protection (0.5% max)
   - Emergency functions (pause/unpause/withdraw)
   - Oracle staleness protection (1 hour)

2. **Deployment Scripts**:
   - `DeployCustomRebalancingVault.s.sol` - Complete vault deployment
   - `CreateCustomVaultMerkleRoot.s.sol` - Strategy permissions setup

3. **Updated Configuration**:
   - Real Chainlink price feed addresses for Base
   - Proper fee structure (1.5% platform, 10% performance)
   - Safe parameters (1 hour oracle staleness, 0.5% slippage)

## 🎯 Vault Specifications

- **Name**: Custom Rebalancing Vault
- **Symbol**: CRV
- **Target Allocations**: 30% USDC, 40% cbBTC, 30% wstETH
- **Rebalancing Threshold**: 10% deviation
- **Min Trade Size**: $1000 USDC
- **Max Slippage**: 0.5%
- **Oracle Staleness**: 1 hour

## 📋 Deployment Steps

### Step 1: Environment Setup

```bash
# Set your private key
export PRIVATE_KEY=your_private_key_here

# Set Base RPC URL
export BASE_RPC_URL=https://mainnet.base.org
# or use a service like Alchemy:
# export BASE_RPC_URL=https://base-mainnet.g.alchemy.com/v2/YOUR_API_KEY
```

### Step 2: Deploy the Vault

```bash
# Deploy all contracts
forge script script/DeployCustomRebalancingVault.s.sol:DeployCustomRebalancingVaultScript \
  --rpc-url $BASE_RPC_URL \
  --broadcast \
  --verify \
  --etherscan-api-key $ETHERSCAN_KEY
```

### Step 3: Generate Merkle Tree

After deployment, update the addresses in `CreateCustomVaultMerkleRoot.s.sol` and run:

```bash
# Generate merkle tree for strategy permissions
forge script script/CreateCustomVaultMerkleRoot.s.sol:CreateCustomVaultMerkleRootScript \
  --rpc-url $BASE_RPC_URL
```

### Step 4: Set Merkle Root

Use the generated merkle root to configure the manager:

```solidity
// Call this on your deployed manager contract
manager.setManageRoot(strategistAddress, merkleRoot);
```

## 🔧 Post-Deployment Configuration

### 1. Set Oracle Feeds in Swap Adapter

```solidity
// These should be set automatically by the deployment script
swapAdapter.setFeed(WETH, USDC, WETH_USD_FEED);
swapAdapter.setFeed(USDC, cbBTC, cbBTC_USD_FEED);
swapAdapter.setFeed(USDC, wstETH, wstETH_USD_FEED);
```

### 2. Configure Supported Assets in Teller

```solidity
// These should be set automatically by the deployment script
teller.updateAssetData(ERC20(USDC), true, true, 0);
teller.updateAssetData(ERC20(cbBTC), true, true, 0);
teller.updateAssetData(ERC20(wstETH), true, true, 0);
```

### 3. Test with Small Amounts

Before accepting large deposits:

1. **Deposit small amounts** of each asset
2. **Test rebalancing** by manually triggering it
3. **Verify oracle feeds** are working correctly
4. **Check Aave integration** is functioning

## 🧪 Testing Commands

### Fork Testing

```bash
# Test with real Base mainnet contracts
forge test --match-path "test/custom/*" --fork-url $BASE_RPC_URL -vv
```

### Manual Testing

```solidity
// Check current allocations
(uint256 usdc, uint256 cbbtc, uint256 wsteth) = strategy.getCurrentAllocations();

// Check if rebalancing is needed
(bool needsRebalance, uint256 usdcDev, uint256 cbbtcDev, uint256 wstethDev) = strategy.needsRebalancing();

// Get portfolio value
uint256 totalValue = strategy.getTotalPortfolioValue();

// Check Aave positions
uint256 aaveUsdc = strategy.getAavePosition(USDC);
uint256 aaveCbbtc = strategy.getAavePosition(cbBTC);
uint256 aaveWsteth = strategy.getAavePosition(wstETH);
```

## 🚨 Security Features

### Oracle Protection
- **Staleness Check**: Rejects prices older than 1 hour
- **Price Validation**: Ensures prices are positive
- **Multiple Feeds**: Uses Chainlink for all assets

### Slippage Protection
- **Max Slippage**: 0.5% on all swaps
- **Oracle Bounds**: Enforces oracle-consistent pricing
- **Minimum Trades**: $1000 minimum to prevent dust trades

### Emergency Controls
- **Pause/Unpause**: Can pause strategy operations
- **Emergency Withdraw**: Can withdraw all assets from Aave
- **Access Control**: Only vault can call strategy functions

## 📊 Monitoring

### Key Metrics to Monitor

1. **Portfolio Allocations**:
   ```solidity
   (uint256 usdc, uint256 cbbtc, uint256 wsteth) = strategy.getCurrentAllocations();
   ```

2. **Oracle Health**:
   ```solidity
   uint256 btcPrice = strategy.getChainlinkPrice(cbBTC_USD_FEED);
   uint256 ethPrice = strategy.getChainlinkPrice(wstETH_USD_FEED);
   ```

3. **Aave Positions**:
   ```solidity
   uint256 aaveBalance = strategy.getAavePosition(USDC);
   ```

4. **Rebalancing Status**:
   ```solidity
   (bool needsRebalance, , , ) = strategy.needsRebalancing();
   ```

## 🎯 Usage Flow

### For Users

1. **Deposit**: Users can deposit USDC, cbBTC, or wstETH
2. **Automatic Lending**: Assets are automatically lent to Aave for yield
3. **Automatic Rebalancing**: Portfolio rebalances when allocations drift >10%
4. **Withdraw**: Users can withdraw in any supported asset

### For Strategists

1. **Monitor**: Check allocations and oracle health
2. **Trigger Rebalancing**: Call `checkAndRebalance()` when needed
3. **Emergency Actions**: Use pause/unpause if needed
4. **Manage Aave**: Deposit/withdraw from Aave as needed

## 🔍 Troubleshooting

### Common Issues

1. **Oracle Stale**: Check if Chainlink feeds are updating
2. **Rebalancing Fails**: Check if sufficient liquidity exists
3. **Aave Integration**: Verify Aave pool supports your assets
4. **Slippage Too High**: Market conditions may be volatile

### Emergency Procedures

1. **Pause Strategy**: `strategy.emergencyPause()`
2. **Withdraw from Aave**: `strategy.emergencyWithdrawFromAave(asset)`
3. **Unpause**: `strategy.emergencyUnpause()`

## 🎉 You're Ready!

Your custom rebalancing vault is now a **production-ready DeFi product** with:

- ✅ **Robust rebalancing logic**
- ✅ **Oracle-protected swaps**
- ✅ **Aave yield generation**
- ✅ **Emergency controls**
- ✅ **Comprehensive testing**
- ✅ **Deployment scripts**

**Next step**: Deploy to Base mainnet and start accepting deposits! 🚀
