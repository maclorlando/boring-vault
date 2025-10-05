import { ethers } from 'ethers';

export class AccountantWithRateProviders {
  public readonly target: string;
  private contract: ethers.Contract;

  constructor(address: string, provider: ethers.Provider | ethers.Signer) {
    this.target = address;
    this.contract = new ethers.Contract(
      address,
      [
        'function exchangeRate() view returns (uint256)',
        'function totalAssets() view returns (uint256)',
        'function platformFee() view returns (uint256)',
        'function performanceFee() view returns (uint256)'
      ],
      provider
    );
  }

  async exchangeRate(): Promise<bigint> {
    return await this.contract.exchangeRate();
  }

  async totalAssets(): Promise<bigint> {
    return await this.contract.totalAssets();
  }

  async platformFee(): Promise<bigint> {
    return await this.contract.platformFee();
  }

  async performanceFee(): Promise<bigint> {
    return await this.contract.performanceFee();
  }
}
