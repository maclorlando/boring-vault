# Fork Testing Guide for Custom Vault

## Overview

Fork testing allows us to test our custom vault against real Base mainnet contracts and tokens. This provides much more realistic testing than using mocks.

## Setup

### 1. Environment Configuration

Create a `.env` file in the project root with your Base RPC URL:

```bash
BASE_RPC_URL=https://mainnet.base.org
# or use a service like Alchemy/Infura:
# BASE_RPC_URL=https://base-mainnet.g.alchemy.com/v2/YOUR_API_KEY
```

### 2. Fork Test Files

We have several fork test files:

- **`ForkTest.t.sol`** - Basic fork testing with real tokens
- **`ProtocolIntegrationForkTest.t.sol`** - Protocol integration testing (Aave and Uniswap)
- **`FullVaultForkTest.t.sol`** - Complete vault deployment and configuration
- **`BasicTest.t.sol`** - Updated to use fork testing
- **`StrategyIntegration.t.sol`** - Updated to use fork testing

## Running Fork Tests

### Option 1: Run All Fork Tests
```bash
# Make sure .env file exists with BASE_RPC_URL
forge test --match-path "test/custom/*" -vv
```

### Option 2: Run Specific Fork Tests
```bash
# Basic fork test
forge test --match-path "test/custom/ForkTest.t.sol" -vv

# Protocol integration
forge test --match-path "test/custom/ProtocolIntegrationForkTest.t.sol" -vv

# Full vault deployment
forge test --match-path "test/custom/FullVaultForkTest.t.sol" -vv

# Strategy integration
forge test --match-path "test/custom/StrategyIntegration.t.sol" -vv
```

### Option 3: Use the Test Script
```bash
# Run the fork test script
./test/custom/run_fork_tests.sh
```

## What Fork Testing Enables

### ✅ Real Token Integration
- Test with actual USDC, cbBTC, wstETH, and WETH contracts
- Read real token balances and decimals
- Test token transfer functionality

### ✅ Protocol Integration
- Test Aave pool interactions with real contracts
- Test Uniswap V3 router with real liquidity
- Test Chainlink price feeds

### ✅ Realistic Scenarios
- Test with actual token amounts and prices
- Test rebalancing logic with real market conditions
- Test vault deployment with real protocol addresses

## Test Coverage

### ForkTest.t.sol
- ✅ Real token balance reading
- ✅ Strategy constants verification
- ✅ Rebalancing check logic
- ✅ Token decimals validation
- ✅ Adapter configuration
- ✅ Decoder configuration

### AaveUniswapForkTest.t.sol
- ✅ Aave pool integration
- ✅ Uniswap router integration
- ✅ Token transfers with real contracts
- ✅ Chainlink feed setup
- ✅ Protocol address validation

### FullVaultForkTest.t.sol
- ✅ Complete vault deployment
- ✅ All contract configurations
- ✅ Role and permission setup
- ✅ Asset configuration
- ✅ Real token integration

### StrategyIntegration.t.sol
- ✅ End-to-end integration testing
- ✅ Mock contract integration
- ✅ Real token balance queries
- ✅ Strategy execution testing

## Benefits of Fork Testing

1. **Realistic Testing**: Tests against actual mainnet contracts
2. **Integration Validation**: Ensures compatibility with real protocols
3. **Token Validation**: Tests with real token contracts and balances
4. **Protocol Validation**: Tests with real Aave and Uniswap contracts
5. **Price Validation**: Tests with real Chainlink price feeds

## Limitations

1. **Network Dependency**: Requires internet connection and RPC access
2. **Slower Execution**: Fork tests are slower than unit tests
3. **State Dependency**: Tests depend on current mainnet state
4. **Cost**: May require paid RPC services for extensive testing

## Best Practices

1. **Use Environment Variables**: Store RPC URLs in `.env` file
2. **Test Isolation**: Each test should be independent
3. **Mock When Appropriate**: Use mocks for complex interactions
4. **Combine Approaches**: Use both fork and unit tests
5. **Error Handling**: Test both success and failure scenarios

## Troubleshooting

### Common Issues

1. **RPC URL Not Set**
   ```
   Error: BASE_RPC_URL not set in .env file
   ```
   Solution: Add `BASE_RPC_URL=your_url` to `.env` file

2. **Network Connection Issues**
   ```
   Error: Failed to create fork
   ```
   Solution: Check internet connection and RPC URL validity

3. **Token Balance Issues**
   ```
   Error: call to non-contract address
   ```
   Solution: Ensure you're using correct token addresses

4. **Protocol Integration Issues**
   ```
   Error: Protocol not found
   ```
   Solution: Verify protocol addresses are correct for Base mainnet

## Next Steps

1. **Add More Integration Tests**: Test actual rebalancing scenarios
2. **Add Performance Tests**: Test with large token amounts
3. **Add Edge Case Tests**: Test boundary conditions
4. **Add Gas Optimization Tests**: Measure gas usage
5. **Add Security Tests**: Test for common vulnerabilities
