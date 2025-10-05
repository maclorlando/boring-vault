import { ethers } from 'ethers';

export class ManagerWithMerkleVerification {
  public readonly target: string;
  private contract: ethers.Contract;

  constructor(address: string, signer: ethers.Signer) {
    this.target = address;
    this.contract = new ethers.Contract(
      address,
      [
        'function manageVaultWithMerkleVerification(bytes32[][] proofs, address[] decoders, address[] targets, bytes[] targetData, uint256[] values) external',
        'function setManageRoot(address strategist, bytes32 _manageRoot) external',
        'function manageRoot(address strategist) view returns (bytes32)'
      ],
      signer
    );
  }

  async manageVaultWithMerkleVerification(
    proofs: string[][],
    decoders: string[],
    targets: string[],
    targetData: string[],
    values: bigint[]
  ): Promise<ethers.ContractTransactionResponse> {
    return await this.contract.manageVaultWithMerkleVerification(
      proofs,
      decoders,
      targets,
      targetData,
      values
    );
  }

  async setManageRoot(strategist: string, merkleRoot: string): Promise<ethers.ContractTransactionResponse> {
    return await this.contract.setManageRoot(strategist, merkleRoot);
  }

  async manageRoot(strategist: string): Promise<string> {
    return await this.contract.manageRoot(strategist);
  }
}
