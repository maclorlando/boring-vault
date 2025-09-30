# Custom Vault Implementation Tests

This directory contains Foundry-based tests for the custom Boring Vault implementation.

## Test Files

### Unit Tests
- **`AaveBaseAdapter.t.sol`** - Tests for the Aave Base adapter contract
  - Constructor validation
  - Access control (onlyVault modifier)
  - Asset validation
  - Error handling

- **`UniswapV3SwapAdapter.t.sol`** - Tests for the Uniswap V3 swap adapter
  - Constructor validation
  - Oracle feed management
  - Guarded swap functions
  - Error handling

- **`DecoderAndSanitizer.t.sol`** - Tests for decoder/sanitizer contracts
  - Aave decoder sanitization
  - Uniswap decoder sanitization
  - Parameter validation
  - Security checks

### Integration Tests
- **`StrategyIntegration.t.sol`** - Strategy integration testing
  - Mock contract interactions
  - Strategy deployment and configuration
  - Adapter integration
  - Error handling

- **`RebalancingLogic.t.sol`** - Core rebalancing functionality
  - Rebalancing trigger conditions
  - Portfolio value calculations
  - Asset allocation tracking
  - Threshold-based rebalancing

- **`AaveIntegration.t.sol`** - Aave protocol integration
  - Deposit/withdraw flows
  - Multi-asset operations
  - Error handling and recovery
  - Supply/withdraw mechanics

- **`UniswapIntegration.t.sol`** - Uniswap swap integration
  - Swap execution and routing
  - Slippage protection
  - Fee tier management
  - Deadline validation

- **`EndToEndFlow.t.sol`** - Complete user flows
  - User deposit/withdrawal journeys
  - Multi-user scenarios
  - Portfolio rebalancing flows
  - Stress testing

- **`PortfolioManagement.t.sol`** - Portfolio calculations
  - Value calculations
  - Allocation tracking
  - Deviation analysis
  - Optimization scenarios

### Configuration Tests
- **`ConfigValidation.t.sol`** - Validates configuration parameters
  - Network addresses
  - Allocation targets
  - Risk parameters
  - Fee structures

## Running Tests

```bash
# Run all custom tests
forge test --match-path "test/custom/*"

# Run specific test file
forge test --match-path "test/custom/AaveBaseAdapter.t.sol"

# Run with verbose output
forge test --match-path "test/custom/*" -vvv
```

## Test Structure

The tests follow Foundry conventions:
- All test files end with `.t.sol`
- Test contracts inherit from `forge-std/Test.sol`
- `setUp()` function initializes test state
- Test functions start with `test`

## Optimization Notes

The test suite has been optimized and expanded:
- **Removed:** `CompilationTest.t.sol` (redundant with BasicTest)
- **Removed:** `ForkTest.t.sol` (redundant with SimpleForkTest)
- **Added:** 5 new comprehensive test files for strategy functionality
- **Total:** 11 test files covering all aspects of the custom vault implementation

## Integration with Boring Vault

The custom implementation integrates with Boring Vault through:
1. **Adapters** - Protocol-specific interaction contracts
2. **Decoders/Sanitizers** - Security and validation layers
3. **Manager** - Orchestrates calls through the system
4. **Vault** - Core Boring Vault contract

## Configuration

Configuration is handled through:
- **`src/custom/config/`** - JSON configuration files
- **Test constants** - Hardcoded values for testing
- **Environment variables** - For network-specific settings

## Security Considerations

The tests validate:
- Access control mechanisms
- Parameter sanitization
- Asset whitelisting
- Oracle protection
- Slippage limits
- Deadline validation
