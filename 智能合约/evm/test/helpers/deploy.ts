import { ethers } from "hardhat";

type FacetCut = {
  facetAddress: string;
  action: number;
  functionSelectors: string[];
};

export async function deployBridgeSystem() {
  const [admin, relayer1, relayer2, relayer3, relayer4, relayer5, outsider] = await ethers.getSigners();

  const cutFacetFactory = await ethers.getContractFactory("DiamondCutFacet");
  const cutFacet = await cutFacetFactory.deploy();
  await cutFacet.waitForDeployment();

  const diamondFactory = await ethers.getContractFactory("Diamond");
  const diamond = await diamondFactory.deploy(admin.address, await cutFacet.getAddress());
  await diamond.waitForDeployment();

  const bridgeFactory = await ethers.getContractFactory("BridgeCoreFacet");
  const governanceFactory = await ethers.getContractFactory("GovernanceFacet");
  const emergencyFactory = await ethers.getContractFactory("EmergencyFacet");

  const bridgeFacet = await bridgeFactory.deploy();
  const governanceFacet = await governanceFactory.deploy();
  const emergencyFacet = await emergencyFactory.deploy();

  await bridgeFacet.waitForDeployment();
  await governanceFacet.waitForDeployment();
  await emergencyFacet.waitForDeployment();

  const cuts: FacetCut[] = [
    {
      facetAddress: await bridgeFacet.getAddress(),
      action: 0,
      functionSelectors: selectors(bridgeFacet.interface)
    },
    {
      facetAddress: await governanceFacet.getAddress(),
      action: 0,
      functionSelectors: selectors(governanceFacet.interface)
    },
    {
      facetAddress: await emergencyFacet.getAddress(),
      action: 0,
      functionSelectors: selectors(emergencyFacet.interface)
    }
  ];

  const diamondCut = await ethers.getContractAt("IDiamondCut", await diamond.getAddress());
  await (await diamondCut.connect(admin).diamondCut(cuts, ethers.ZeroAddress, "0x")).wait();

  const governance = await ethers.getContractAt("GovernanceFacet", await diamond.getAddress());
  await (
    await governance.initializeGovernance(
      [relayer1.address, relayer2.address, relayer3.address, relayer4.address, relayer5.address],
      3,
      14_400,
      600,
      ethers.parseEther("10"),
      ethers.parseEther("50"),
      139_981_1149
    )
  ).wait();

  return {
    admin,
    relayers: [relayer1, relayer2, relayer3, relayer4, relayer5],
    outsider,
    diamond,
    bridge: await ethers.getContractAt("BridgeCoreFacet", await diamond.getAddress()),
    governance,
    emergency: await ethers.getContractAt("EmergencyFacet", await diamond.getAddress()),
    diamondCut
  };
}

function selectors(iface: any): string[] {
  const signatures = Object.values(iface.fragments)
    .filter((f: any) => f.type === "function")
    .map((f: any) => f.format());

  return signatures.map((signature) => iface.getFunction(signature).selector);
}
