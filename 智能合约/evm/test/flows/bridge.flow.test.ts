import { expect } from "chai";
import { ethers } from "hardhat";
import { deployBridgeSystem } from "../helpers/deploy";
import { defaultPayloadHash, encodeMessage } from "../helpers/message";

describe("Normal-flow TDD: Bridge Lifecycle", function () {
  it("processes a valid message and emits settlement side effect", async function () {
    const { bridge, relayers } = await deployBridgeSystem();
    const receiverFactory = await ethers.getContractFactory("PayloadReceiver");
    const receiver = await receiverFactory.deploy();
    await receiver.waitForDeployment();

    const payload = "0x1234";
    const payloadHash = defaultPayloadHash(payload);
    const message = encodeMessage({
      nonce: 901n,
      sourceChain: 1,
      destChain: 139_981_1149,
      sender: relayers[0].address,
      recipient: await receiver.getAddress(),
      amount: ethers.parseEther("0.01"),
      payloadHash,
      timestamp: BigInt(Math.floor(Date.now() / 1000)),
      signature: "0x11",
      bitmap: "0x000007"
    });

    await expect(bridge.connect(relayers[0]).processMessage(message, payload)).to.not.be.reverted;
    expect(await receiver.calls()).to.equal(1n);
    expect(await receiver.lastPayload()).to.equal(payload);
    expect(await bridge.isNonceProcessed(901n)).to.equal(true);
  });

  it("supports guardian pause and admin resume", async function () {
    const { bridge, emergency, admin, relayers } = await deployBridgeSystem();
    const [_, recipient] = await ethers.getSigners();

    const payload = "0x";
    const payloadHash = defaultPayloadHash(payload);
    const message = encodeMessage({
      nonce: 902n,
      sourceChain: 1,
      destChain: 139_981_1149,
      sender: relayers[0].address,
      recipient: recipient.address,
      amount: ethers.parseEther("0.01"),
      payloadHash,
      timestamp: BigInt(Math.floor(Date.now() / 1000)),
      signature: "0x12",
      bitmap: "0x000007"
    });

    await (await emergency.connect(admin).pauseBridge()).wait();
    await expect(bridge.connect(relayers[0]).processMessage(message, payload)).to.be.reverted;

    await (await emergency.connect(admin).resumeBridge()).wait();
    await expect(bridge.connect(relayers[0]).processMessage(message, payload)).to.not.be.reverted;
  });

  it("computes dynamic challenge bond with max clamp", async function () {
    const { governance, admin } = await deployBridgeSystem();

    expect(await governance.quoteChallengeBond(ethers.parseEther("1"))).to.equal(ethers.parseEther("10"));
    expect(await governance.quoteChallengeBond(ethers.parseEther("200"))).to.equal(ethers.parseEther("20"));

    await (
      await governance
        .connect(admin)
        .setChallengeParams(14_400, 600, ethers.parseEther("10"), ethers.parseEther("50"), ethers.parseEther("12"))
    ).wait();

    expect(await governance.quoteChallengeBond(ethers.parseEther("500"))).to.equal(ethers.parseEther("12"));
  });

  it("keeps nonce storage after diamond facet upgrade", async function () {
    const { bridge, diamond, diamondCut, admin, relayers } = await deployBridgeSystem();
    const [_, recipient] = await ethers.getSigners();

    const payload = "0x";
    const payloadHash = defaultPayloadHash(payload);
    const message = encodeMessage({
      nonce: 903n,
      sourceChain: 1,
      destChain: 139_981_1149,
      sender: relayers[0].address,
      recipient: recipient.address,
      amount: ethers.parseEther("0.01"),
      payloadHash,
      timestamp: BigInt(Math.floor(Date.now() / 1000)),
      signature: "0x13",
      bitmap: "0x000007"
    });

    await (await bridge.connect(relayers[0]).processMessage(message, payload)).wait();
    expect(await bridge.isNonceProcessed(903n)).to.equal(true);

    const v2Factory = await ethers.getContractFactory("BridgeCoreFacetV2");
    const v2 = await v2Factory.deploy();
    await v2.waitForDeployment();

    const selector = v2.interface.getFunction("bridgeVersion").selector;
    await (
      await diamondCut
        .connect(admin)
        .diamondCut([{ facetAddress: await v2.getAddress(), action: 0, functionSelectors: [selector] }], ethers.ZeroAddress, "0x")
    ).wait();

    const v2AtDiamond = await ethers.getContractAt("BridgeCoreFacetV2", await diamond.getAddress());
    expect(await v2AtDiamond.bridgeVersion()).to.equal(2n);
    expect(await bridge.isNonceProcessed(903n)).to.equal(true);
  });
});
