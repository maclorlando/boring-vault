import { ethers } from 'ethers';

export interface TotalAssetsResult {
  assets: bigint;
  liabilities: bigint;
}

export interface ExchangeRateResult {
  rate: bigint;
  timestamp: bigint;
}

export class ArcticArchitectureLens {
  public readonly target: string;
  private contract: ethers.Contract;

  constructor(address: string, provider: ethers.Provider | ethers.Signer) {
    this.target = address;
    this.contract = new ethers.Contract(
      address,
      [
        'function totalAssets(address vault, address accountant) view returns (uint256 assets, uint256 liabilities)',
        'function exchangeRate(address accountant) view returns (uint256 rate, uint256 timestamp)',
        'function getVaultMetrics(address vault, address accountant) view returns (tuple(uint256 totalAssets, uint256 totalSupply, uint256 exchangeRate, uint256 apy))'
      ],
      provider
    );
  }

  async totalAssets(vault: string, accountant: string): Promise<TotalAssetsResult> {
    const result = await this.contract.totalAssets(vault, accountant);
    return {
      assets: result.assets,
      liabilities: result.liabilities
    };
  }

  async exchangeRate(accountant: string): Promise<ExchangeRateResult> {
    const result = await this.contract.exchangeRate(accountant);
    return {
      rate: result.rate,
      timestamp: result.timestamp
    };
  }

  async getVaultMetrics(vault: string, accountant: string): Promise<any> {
    return await this.contract.getVaultMetrics(vault, accountant);
  }
}
