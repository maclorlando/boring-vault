import { ethers } from 'ethers';

export interface ExactInputSingleParams {
  tokenIn: string;
  tokenOut: string;
  fee: number;
  recipient: string;
  deadline: number;
  amountIn: bigint;
  amountOutMinimum: bigint;
  sqrtPriceLimitX96: bigint;
}

export interface ExactInputParams {
  path: string;
  recipient: string;
  deadline: number;
  amountIn: bigint;
  amountOutMinimum: bigint;
}

export class UniswapV3SwapAdapter {
  public readonly target: string;
  private contract: ethers.Contract;

  constructor(address: string, provider: ethers.Provider | ethers.Signer) {
    this.target = address;
    this.contract = new ethers.Contract(
      address,
      [
        'function exactInputSingleGuarded((address,address,uint24,address,uint256,uint256,uint256,uint160),uint256,uint256) external returns (uint256)',
        'function exactInputGuarded((bytes,address,uint256,uint256,uint256),address,address,uint256,uint256) external returns (uint256)',
        'function setFeed(address tokenIn, address tokenOut, address feed) external',
        'function vault() view returns (address)',
        'function router() view returns (address)',
        'function maxDeviationBps() view returns (uint256)'
      ],
      provider
    );
  }

  async exactInputSingleGuarded(
    params: ExactInputSingleParams,
    boundPrice: bigint,
    boundUpdatedAtMaxAge: bigint
  ): Promise<ethers.ContractTransactionResponse> {
    return await this.contract.exactInputSingleGuarded(params, boundPrice, boundUpdatedAtMaxAge);
  }

  async exactInputGuarded(
    params: ExactInputParams,
    tokenIn: string,
    tokenOut: string,
    boundPrice: bigint,
    boundUpdatedAtMaxAge: bigint
  ): Promise<ethers.ContractTransactionResponse> {
    return await this.contract.exactInputGuarded(params, tokenIn, tokenOut, boundPrice, boundUpdatedAtMaxAge);
  }

  async setFeed(tokenIn: string, tokenOut: string, feed: string): Promise<ethers.ContractTransactionResponse> {
    return await this.contract.setFeed(tokenIn, tokenOut, feed);
  }

  async vault(): Promise<string> {
    return await this.contract.vault();
  }

  async router(): Promise<string> {
    return await this.contract.router();
  }

  async maxDeviationBps(): Promise<bigint> {
    return await this.contract.maxDeviationBps();
  }
}
