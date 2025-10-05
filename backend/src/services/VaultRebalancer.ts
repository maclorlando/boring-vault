import { ethers } from 'ethers';
import { ManagerWithMerkleVerification } from '../contracts/ManagerWithMerkleVerification';
import { AaveBaseAdapter } from '../contracts/AaveBaseAdapter';
import { UniswapV3SwapAdapter } from '../contracts/UniswapV3SwapAdapter';
import { VaultMonitor, VaultMetrics } from './VaultMonitor';

export interface RebalanceAction {
  target: string;
  calldata: string;
  value: bigint;
  decoder: string;
}

export class VaultRebalancer {
  private provider: ethers.Provider;
  private wallet: ethers.Wallet;
  private manager: ManagerWithMerkleVerification;
  private aaveAdapter: AaveBaseAdapter;
  private uniswapAdapter: UniswapV3SwapAdapter;
  private vaultMonitor: VaultMonitor;
  
  // Target allocations (30% USDC, 40% cbBTC, 30% wstETH)
  private readonly TARGET_ALLOCATIONS = {
    usdc: 0.30,
    cbbtc: 0.40,
    wsteth: 0.30
  };
  
  // Asset addresses
  private readonly USDC = '0x833589fCD6eDb6E08f4c7C32D4f71b54bdA02913';
  private readonly cbBTC = '0x2Ae3F1Ec7F1F5012AFE33124D65A491155c54755';
  private readonly wstETH = '0xc1CBa3fCea344f92D9239c08C0568f6F2F0ee452';
  private readonly WETH = '0x4200000000000000000000000000000000000006';
  
  // Aave pool address on Base
  private readonly AAVE_POOL = '0xA238Dd80C259a72e81d7e4664a9801593F98d1c5';
  
  constructor() {
    this.provider = new ethers.JsonRpcProvider(process.env.BASE_RPC_URL);
    this.wallet = new ethers.Wallet(process.env.PRIVATE_KEY!, this.provider);
    
    const deployment = require('../../deployments/AutoRebalancingVaultDeployment.json');
    this.manager = new ManagerWithMerkleVerification(
      deployment.core.ManagerWithMerkleVerification,
      this.wallet
    );
    
    this.aaveAdapter = new AaveBaseAdapter(
      deployment.adapters.AaveBaseAdapter,
      this.wallet
    );
    
    this.uniswapAdapter = new UniswapV3SwapAdapter(
      deployment.adapters.UniswapV3SwapAdapter,
      this.wallet
    );
    
    this.vaultMonitor = new VaultMonitor();
  }
  
  async checkAndRebalance(): Promise<void> {
    try {
      const metrics = await this.vaultMonitor.getVaultMetrics();
      const needsRebalancing = this.checkRebalancingNeeded(metrics);
      
      if (needsRebalancing) {
        console.log('Rebalancing needed, executing...');
        const actions = await this.calculateRebalancingActions(metrics);
        await this.executeRebalancing(actions);
        console.log('Rebalancing completed successfully');
      } else {
        console.log('No rebalancing needed');
      }
    } catch (error) {
      console.error('Error in rebalancing:', error);
      throw error;
    }
  }
  
  private checkRebalancingNeeded(metrics: VaultMetrics): boolean {
    const totalValue = Number(metrics.totalAssets) / 1e6; // Convert to USDC units
    
    // Check if allocations are within 10% of target
    const usdcAllocation = Number(metrics.assetAllocations.usdc) / 1e6 / totalValue;
    const cbbtcAllocation = Number(metrics.assetAllocations.cbbtc) / 1e8 / totalValue; // cbBTC has 8 decimals
    const wstethAllocation = Number(metrics.assetAllocations.wsteth) / 1e18 / totalValue;
    
    const usdcDeviation = Math.abs(usdcAllocation - this.TARGET_ALLOCATIONS.usdc);
    const cbbtcDeviation = Math.abs(cbbtcAllocation - this.TARGET_ALLOCATIONS.cbbtc);
    const wstethDeviation = Math.abs(wstethAllocation - this.TARGET_ALLOCATIONS.wsteth);
    
    const maxDeviation = 0.10; // 10%
    
    return usdcDeviation > maxDeviation || 
           cbbtcDeviation > maxDeviation || 
           wstethDeviation > maxDeviation;
  }
  
  private async calculateRebalancingActions(metrics: VaultMetrics): Promise<RebalanceAction[]> {
    const actions: RebalanceAction[] = [];
    
    // Calculate required swaps to rebalance
    // This is simplified - in practice you'd need price feeds and more complex logic
    
    // Example: If we have too much USDC, swap some to cbBTC
    const totalValue = Number(metrics.totalAssets) / 1e6;
    const usdcValue = Number(metrics.assetAllocations.usdc) / 1e6;
    const usdcAllocation = usdcValue / totalValue;
    
    if (usdcAllocation > this.TARGET_ALLOCATIONS.usdc + 0.05) {
      const excessUSDC = (usdcAllocation - this.TARGET_ALLOCATIONS.usdc) * totalValue;
      const swapAmount = Math.floor(excessUSDC * 0.5 * 1e6); // Convert to wei
      
      // Add Uniswap adapter swap action
      const swapParams = {
        tokenIn: this.USDC,
        tokenOut: this.cbBTC,
        fee: 3000,
        recipient: await this.manager.vault(),
        deadline: Math.floor(Date.now() / 1000) + 1800,
        amountIn: BigInt(swapAmount),
        amountOutMinimum: 0n,
        sqrtPriceLimitX96: 0n
      };
      
      actions.push({
        target: this.uniswapAdapter.target,
        calldata: this.uniswapAdapter.contract.interface.encodeFunctionData(
          'exactInputSingleGuarded',
          [swapParams, 1e18, 3600] // boundPrice, boundUpdatedAtMaxAge
        ),
        value: 0n,
        decoder: process.env.DECODER_ADDRESS!
      });
    }
    
    // Add Aave adapter supply actions for all assets
    const aaveSupplyAmount = Math.floor(totalValue * 0.1 * 1e6); // Supply 10% to Aave
    
    actions.push({
      target: this.aaveAdapter.target,
      calldata: this.aaveAdapter.contract.interface.encodeFunctionData(
        'supply',
        [this.USDC, BigInt(aaveSupplyAmount), await this.manager.vault()]
      ),
      value: 0n,
      decoder: process.env.DECODER_ADDRESS!
    });
    
    return actions;
  }
  
  private async executeRebalancing(actions: RebalanceAction[]): Promise<void> {
    if (actions.length === 0) return;
    
    // Generate merkle proofs (simplified - would need actual proof generation)
    const proofs = await this.generateMerkleProofs(actions);
    
    const targets = actions.map(a => a.target);
    const targetData = actions.map(a => a.calldata);
    const values = actions.map(a => a.value);
    const decoders = actions.map(a => a.decoder);
    
    const tx = await this.manager.manageVaultWithMerkleVerification(
      proofs,
      decoders,
      targets,
      targetData,
      values
    );
    
    await tx.wait();
    console.log('Rebalancing transaction confirmed:', tx.hash);
  }
  
  
  private async generateMerkleProofs(actions: RebalanceAction[]): Promise<string[][]> {
    // Simplified - would need actual merkle proof generation
    return actions.map(() => []);
  }
  
  start() {
    console.log('Vault rebalancer started');
  }
}
