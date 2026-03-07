import * as anchor from "@coral-xyz/anchor";
import { Program } from "@coral-xyz/anchor";

describe("settlement-layer", () => {
  anchor.setProvider(anchor.AnchorProvider.env());

  const provider = anchor.getProvider() as anchor.AnchorProvider;
  const program = anchor.workspace.SettlementLayer as Program;

  it("initializes bridge PDA accounts", async () => {
    const [bridgeConfig] = anchor.web3.PublicKey.findProgramAddressSync([Buffer.from("bridge-config")], program.programId);
    const [messageQueue] = anchor.web3.PublicKey.findProgramAddressSync([Buffer.from("message-queue")], program.programId);
    const [stakes] = anchor.web3.PublicKey.findProgramAddressSync([Buffer.from("stakes")], program.programId);

    await program.methods
      .initializeBridge({
        evmContract: Array.from(Buffer.alloc(20, 1)),
        localChainId: 1399811149,
        validatorSetHash: Array.from(Buffer.alloc(32, 2)),
        challengeWindow: new anchor.BN(14_400),
        forcedInclusionDelay: new anchor.BN(600),
        minFinalitySlots: new anchor.BN(32),
        guardians: [
          provider.wallet.publicKey,
          provider.wallet.publicKey,
          provider.wallet.publicKey,
          provider.wallet.publicKey,
          provider.wallet.publicKey,
        ],
        threshold: 3,
      })
      .accounts({
        payer: provider.wallet.publicKey,
        bridgeConfig,
        messageQueue,
        stakes,
        systemProgram: anchor.web3.SystemProgram.programId,
      })
      .rpc();
  });
});
