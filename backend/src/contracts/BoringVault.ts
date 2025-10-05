import { ethers } from 'ethers';

export class BoringVault {
  public readonly target: string;
  private contract: ethers.Contract;

  constructor(address: string, provider: ethers.Provider | ethers.Signer) {
    this.target = address;
    this.contract = new ethers.Contract(
      address,
      [
        'function totalSupply() view returns (uint256)',
        'function balanceOf(address) view returns (uint256)',
        'function name() view returns (string)',
        'function symbol() view returns (string)',
        'function decimals() view returns (uint8)'
      ],
      provider
    );
  }

  async totalSupply(): Promise<bigint> {
    return await this.contract.totalSupply();
  }

  async balanceOf(account: string): Promise<bigint> {
    return await this.contract.balanceOf(account);
  }

  async name(): Promise<string> {
    return await this.contract.name();
  }

  async symbol(): Promise<string> {
    return await this.contract.symbol();
  }

  async decimals(): Promise<number> {
    return await this.contract.decimals();
  }
}
