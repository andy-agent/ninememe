import { expect } from "chai";
import { ethers } from "hardhat";
import { deployBridgeSystem } from "../helpers/deploy";
import { defaultPayloadHash, encodeMessage } from "../helpers/message";

describe("Attack-first TDD: Bridge Security", function () {
  it("rejects malformed cross-chain message length", async function () {
    const { bridge, relayers } = await deployBridgeSystem();
    await expect(bridge.connect(relayers[0]).processMessage("0x1234", "0x")).to.be.reverted;
  });

  it("rejects signer bitmap below 3/5 threshold", async function () {
    const { bridge, relayers } = await deployBridgeSystem();
    const [, recipient] = await ethers.getSigners();
    const payload = "0x";

    const payloadHash = defaultPayloadHash(payload);
    const message = encodeMessage({
      nonce: 1n,
      sourceChain: 1,
      destChain: 139_981_1149,
      sender: relayers[0].address,
      recipient: recipient.address,
      amount: ethers.parseEther("1"),
      payloadHash,
      timestamp: BigInt(Math.floor(Date.now() / 1000)),
      signature: "0x01",
      bitmap: "0x000003"
    });

    await expect(bridge.connect(relayers[0]).processMessage(message, payload)).to.be.reverted;
  });

  it("blocks nonce replay after first successful execution", async function () {
    const { bridge, relayers } = await deployBridgeSystem();
    const [, recipient] = await ethers.getSigners();
    const payload = "0x";

    const payloadHash = defaultPayloadHash(payload);
    const message = encodeMessage({
      nonce: 42n,
      sourceChain: 1,
      destChain: 139_981_1149,
      sender: relayers[0].address,
      recipient: recipient.address,
      amount: ethers.parseEther("0.5"),
      payloadHash,
      timestamp: BigInt(Math.floor(Date.now() / 1000)),
      signature: "0x02",
      bitmap: "0x000007"
    });

    await expect(bridge.connect(relayers[0]).processMessage(message, payload)).to.not.be.reverted;
    await expect(bridge.connect(relayers[1]).processMessage(message, payload)).to.be.reverted;
  });

  it("prevents non-admin callers from performing diamond cut", async function () {
    const { outsider, diamondCut } = await deployBridgeSystem();
    await expect(diamondCut.connect(outsider).diamondCut([], ethers.ZeroAddress, "0x")).to.be.reverted;
  });

  it("prevents unauthorized pause operation", async function () {
    const { emergency, outsider } = await deployBridgeSystem();
    await expect(emergency.connect(outsider).pauseBridge()).to.be.reverted;
  });

  it("resists callback reentrancy on recipient fallback", async function () {
    const { bridge, relayers } = await deployBridgeSystem();
    const attackerFactory = await ethers.getContractFactory("ReentrancyAttacker");
    const attacker = await attackerFactory.deploy(await bridge.getAddress());
    await attacker.waitForDeployment();

    const payload = "0x";
    const payloadHash = defaultPayloadHash(payload);
    const message = encodeMessage({
      nonce: 77n,
      sourceChain: 1,
      destChain: 139_981_1149,
      sender: relayers[0].address,
      recipient: await attacker.getAddress(),
      amount: ethers.parseEther("0.1"),
      payloadHash,
      timestamp: BigInt(Math.floor(Date.now() / 1000)),
      signature: "0x03",
      bitmap: "0x000007"
    });

    await (await attacker.arm(message, payload)).wait();
    await expect(bridge.connect(relayers[0]).processMessage(message, payload)).to.not.be.reverted;
    expect(await attacker.reentryAttempts()).to.equal(1n);
    expect(await bridge.isNonceProcessed(77n)).to.equal(true);
  });

  it("caps callback gas and reverts griefing receiver without burning nonce", async function () {
    const { bridge, relayers } = await deployBridgeSystem();
    const receiverFactory = await ethers.getContractFactory("GasGriefingReceiver");
    const receiver = await receiverFactory.deploy();
    await receiver.waitForDeployment();

    const payload = "0x";
    const payloadHash = defaultPayloadHash(payload);
    const message = encodeMessage({
      nonce: 88n,
      sourceChain: 1,
      destChain: 139_981_1149,
      sender: relayers[0].address,
      recipient: await receiver.getAddress(),
      amount: ethers.parseEther("0.1"),
      payloadHash,
      timestamp: BigInt(Math.floor(Date.now() / 1000)),
      signature: "0x04",
      bitmap: "0x000007"
    });

    await expect(bridge.connect(relayers[0]).processMessage(message, payload)).to.be.reverted;
    expect(await bridge.isNonceProcessed(88n)).to.equal(false);
  });
});
