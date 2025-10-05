import { ethers } from 'ethers';

export class AaveBaseAdapter {
  public readonly target: string;
  private contract: ethers.Contract;

  constructor(address: string, provider: ethers.Provider | ethers.Signer) {
    this.target = address;
    this.contract = new ethers.Contract(
      address,
      [
        'function supply(address asset, uint256 amount, address onBehalfOf) external',
        'function withdraw(address asset, uint256 amount, address to) external returns (uint256)',
        'function isSupportedAsset(address asset) view returns (bool)',
        'function vault() view returns (address)',
        'function provider() view returns (address)'
      ],
      provider
    );
  }

  async supply(asset: string, amount: bigint, onBehalfOf: string): Promise<ethers.ContractTransactionResponse> {
    return await this.contract.supply(asset, amount, onBehalfOf);
  }

  async withdraw(asset: string, amount: bigint, to: string): Promise<ethers.ContractTransactionResponse> {
    return await this.contract.withdraw(asset, amount, to);
  }

  async isSupportedAsset(asset: string): Promise<boolean> {
    return await this.contract.isSupportedAsset(asset);
  }

  async vault(): Promise<string> {
    return await this.contract.vault();
  }

  async provider(): Promise<string> {
    return await this.contract.provider();
  }
}
