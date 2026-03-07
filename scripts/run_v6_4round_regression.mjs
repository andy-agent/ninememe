#!/usr/bin/env node
import fs from "node:fs/promises";
import { createHash } from "node:crypto";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const projectRoot = path.resolve(__dirname, "..");

const baseUrl = process.env.REGRESSION_BASE_URL ?? "https://v6.residential-agent.com";
const apiBaseUrl = process.env.REGRESSION_API_BASE_URL ?? baseUrl;
const apiPrefix = process.env.REGRESSION_API_PREFIX ?? "/api";
const vpnRoot = process.env.VPN_ROOT ?? "/Users/cnyirui/git/projects/vpn";
const requireChainAnchor = (process.env.REQUIRE_CHAIN_ANCHOR ?? "false").toLowerCase() === "true";
const chainVerifyRpcUrl = process.env.CHAIN_VERIFY_RPC_URL ?? "";
const chainExpectedTo = (process.env.CHAIN_EXPECT_TO ?? "").toLowerCase();
const chainExpectedSelector = (process.env.CHAIN_EXPECT_SELECTOR ?? "").toLowerCase();
const chainExpectedFirstTopic = (process.env.CHAIN_EXPECT_FIRST_TOPIC ?? "").toLowerCase();
const anchorPollAttempts = Number(process.env.ANCHOR_POLL_ATTEMPTS ?? "8");
const anchorPollIntervalMs = Number(process.env.ANCHOR_POLL_INTERVAL_MS ?? "1500");
const reportTagRaw = process.env.REGRESSION_REPORT_TAG ?? "";
const reportTag = reportTagRaw ? `-${reportTagRaw.replace(/[^a-zA-Z0-9_-]/g, "")}` : "";
const regressionMode = baseUrl === apiBaseUrl ? "same-origin" : "split-origin";

const now = new Date();
const stamp = now.toISOString().replace(/[-:]/g, "").replace(/\..+/, "");
const reportDir = path.join(projectRoot, "doc", "reports");
const reportJsonPath = path.join(reportDir, `v6-4round-regression-${stamp}${reportTag}.json`);
const reportMdPath = path.join(reportDir, `v6-4round-regression-${stamp}${reportTag}.md`);

const websiteChecks = [
  { path: "/", expectedStatus: 200, mustInclude: "NeutralNet" },
  { path: "/dashboard", expectedStatus: 200, mustInclude: "NeutralNet V9" },
  { path: "/dashboard/projects", expectedStatus: 200, mustInclude: "NeutralNet V9" },
  { path: "/login", expectedStatus: 200, mustInclude: "NeutralNet" },
  { path: "/register", expectedStatus: 200, mustInclude: "NeutralNet" }
];

const rounds = [
  {
    id: 1,
    name: "free-user-baseline",
    clientId: `reg-user-free-${stamp}`,
    region: "us-east",
    discoverPayload: {
      maxCandidates: 3,
      needsResidential: false,
      needsSha: false
    },
    expectedNeeds: { residential: false, sha: false }
  },
  {
    id: 2,
    name: "residential-user",
    clientId: `reg-user-resi-${stamp}`,
    region: "us-west",
    discoverPayload: {
      maxCandidates: 3,
      needsResidential: true,
      needsSha: false
    },
    expectedNeeds: { residential: true, sha: false }
  },
  {
    id: 3,
    name: "sha-user-fallback-region",
    clientId: `reg-user-sha-${stamp}`,
    region: "ap-south",
    discoverPayload: {
      maxCandidates: 3,
      needsResidential: true,
      needsSha: true
    },
    expectedNeeds: { residential: true, sha: true }
  },
  {
    id: 4,
    name: "compat-alias-user",
    clientId: `reg-user-alias-${stamp}`,
    region: "eu-central",
    discoverPayload: {
      maxCandidates: 3,
      needs_residential: true,
      needsSHA: true
    },
    expectedNeeds: { residential: true, sha: true }
  }
];

function normalizeBaseUrl(url) {
  return url.replace(/\/+$/, "");
}

const normalizedBaseUrl = normalizeBaseUrl(baseUrl);
const normalizedApiBaseUrl = normalizeBaseUrl(apiBaseUrl);

function ensure(condition, message) {
  if (!condition) {
    throw new Error(message);
  }
}

function sanitizeUri(uri) {
  return uri.trim().replace(/&amp;/g, "&");
}

function inferRegion(tag) {
  const upper = tag.toUpperCase();
  if (upper.includes("US")) return "US";
  if (upper.includes("JP")) return "JP";
  if (upper.includes("SG")) return "SG";
  if (upper.includes("UK")) return "UK";
  if (upper.includes("EU")) return "EU";
  return "US";
}

function parseVlessUri(uri) {
  const normalized = sanitizeUri(uri);
  const parsed = new URL(normalized);
  const tag = decodeURIComponent(parsed.hash.replace(/^#/, "")) || "UNTAGGED";
  return {
    uri: normalized,
    tag,
    protocol: parsed.protocol.replace(":", ""),
    host: parsed.hostname,
    port: Number(parsed.port || "443"),
    uuid: decodeURIComponent(parsed.username),
    region: inferRegion(tag)
  };
}

function extractVlessUris(raw) {
  const matches = raw.match(/vless:\/\/[^\s"'<>`)]+/g) ?? [];
  return matches.map(sanitizeUri);
}

async function readFileIfExists(filePath) {
  try {
    return await fs.readFile(filePath, "utf8");
  } catch {
    return "";
  }
}

async function loadNodeProfiles() {
  const uriFile = path.join(vpnRoot, "ins_shadowrocket_node_uri.txt");
  const confFile = path.join(vpnRoot, "ins_shadowrocket.conf");
  const deployRecord = path.join(vpnRoot, "Direct_REALITY_XrayR_Deployment_Record_2026-02-22.md");
  const statusPath = path.join(vpnRoot, "marzban", "status-live.json");
  const successPath = path.join(vpnRoot, "marzban", "success_rate.json");

  const [uriRaw, confRaw, deployRaw, statusRaw, successRaw] = await Promise.all([
    readFileIfExists(uriFile),
    readFileIfExists(confFile),
    readFileIfExists(deployRecord),
    readFileIfExists(statusPath),
    readFileIfExists(successPath)
  ]);

  const uriCandidates = [
    ...extractVlessUris(uriRaw),
    ...extractVlessUris(confRaw),
    ...extractVlessUris(deployRaw)
  ];
  const uniqueUris = Array.from(new Set(uriCandidates));
  const nodes = uniqueUris.map(parseVlessUri);

  const status = statusRaw ? JSON.parse(statusRaw) : {};
  const success = successRaw ? JSON.parse(successRaw) : {};
  const metricsByRegion = new Map();
  for (const item of success.regions ?? []) {
    metricsByRegion.set(String(item.region).toUpperCase(), item);
  }
  const statusByRegion = new Map();
  for (const item of status.regions ?? []) {
    statusByRegion.set(String(item.region).toUpperCase(), item);
  }

  const hostSimulations = nodes.map((node, index) => {
    const metric = metricsByRegion.get(node.region) ?? metricsByRegion.get("US");
    const regionStatus = statusByRegion.get(node.region) ?? statusByRegion.get("US");
    return {
      hostSimId: `sim-host-${index + 1}`,
      tag: node.tag,
      node: {
        host: node.host,
        port: node.port,
        protocol: node.protocol
      },
      region: node.region,
      p95LatencyMs: metric?.p95_latency_ms ?? status.latency_p95_ms ?? 120,
      successRate: metric?.success_rate ?? 0.99,
      status: regionStatus?.status ?? "正常",
      source: "vpn-node"
    };
  });

  return {
    nodes,
    hostSimulations,
    sourceFiles: {
      uriFile,
      confFile,
      deployRecord,
      statusPath,
      successPath
    }
  };
}

function composeUrl(base, pathname) {
  if (/^https?:\/\//i.test(pathname)) {
    return pathname;
  }
  if (pathname.startsWith("/")) {
    return `${base}${pathname}`;
  }
  return `${base}/${pathname}`;
}

function sleep(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

function isTxHash(value) {
  return /^0x[0-9a-fA-F]{64}$/.test(String(value ?? ""));
}

async function request(pathname, options = {}, base = normalizedBaseUrl) {
  const url = composeUrl(base, pathname);
  const response = await fetch(url, options);
  const text = await response.text();
  let json = null;
  try {
    json = JSON.parse(text);
  } catch {
    json = null;
  }
  return {
    url,
    status: response.status,
    headers: Object.fromEntries(response.headers.entries()),
    text,
    json
  };
}

async function requestJson(pathname, options = {}, base = normalizedBaseUrl) {
  const result = await request(pathname, options, base);
  ensure(
    result.status >= 200 && result.status < 300,
    `HTTP ${result.status} on ${pathname}: ${result.text.slice(0, 200)}`
  );
  ensure(result.json !== null, `Non-JSON response on ${pathname}`);
  return result.json;
}

async function requestApi(pathname, options = {}) {
  return request(pathname, options, normalizedApiBaseUrl);
}

async function requestJsonApi(pathname, options = {}) {
  return requestJson(pathname, options, normalizedApiBaseUrl);
}

async function waitForConfirmedAnchor(sessionId) {
  let latest = null;
  for (let i = 0; i < anchorPollAttempts; i += 1) {
    const anchors = await requestJsonApi(
      `${apiPrefix}/v1/blockchain/anchors?sessionId=${encodeURIComponent(sessionId)}&limit=20`,
      { method: "GET" }
    );
    const target = (anchors.anchors ?? []).find((item) => item.sessionId === sessionId);
    latest = target ?? null;
    if (target?.status === "confirmed" && isTxHash(target.txHash)) {
      return target;
    }
    if (target?.status === "failed") {
      throw new Error(`${sessionId}: anchor failed: ${target.error ?? "unknown error"}`);
    }
    if (i < anchorPollAttempts - 1) {
      await sleep(anchorPollIntervalMs);
    }
  }
  throw new Error(`${sessionId}: anchor not confirmed after polling, latest=${JSON.stringify(latest)}`);
}

async function verifyReceiptOnRpc(txHash, expectedDigestHex = null) {
  if (!chainVerifyRpcUrl) {
    return null;
  }
  async function rpc(method, params) {
    const response = await fetch(chainVerifyRpcUrl, {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({
        id: 1,
        jsonrpc: "2.0",
        method,
        params
      })
    });
    const payload = await response.json();
    ensure(!payload.error, `RPC error(${method}): ${JSON.stringify(payload.error)}`);
    return payload.result;
  }

  const [receipt, tx] = await Promise.all([
    rpc("eth_getTransactionReceipt", [txHash]),
    rpc("eth_getTransactionByHash", [txHash])
  ]);
  ensure(receipt, `RPC receipt missing for ${txHash}`);
  ensure(receipt.status === "0x1", `RPC receipt failed for ${txHash}: ${receipt.status}`);
  ensure(!!receipt.blockNumber, `RPC receipt blockNumber missing for ${txHash}`);
  ensure(tx, `RPC transaction missing for ${txHash}`);

  const txTo = String(tx.to ?? "").toLowerCase();
  const txInput = String(tx.input ?? "").toLowerCase();
  if (chainExpectedTo) {
    ensure(txTo === chainExpectedTo, `RPC tx.to mismatch for ${txHash}: got ${txTo}, expect ${chainExpectedTo}`);
  }
  if (chainExpectedSelector) {
    ensure(
      txInput.startsWith(chainExpectedSelector),
      `RPC selector mismatch for ${txHash}: got ${txInput.slice(0, 10)}, expect ${chainExpectedSelector}`
    );
  }

  let toCodeHex = null;
  if (txTo) {
    toCodeHex = await rpc("eth_getCode", [txTo, "latest"]);
    ensure(
      typeof toCodeHex === "string" && toCodeHex !== "0x",
      `RPC tx.to has empty code (not a contract): ${txTo}`
    );
  }

  const logs = Array.isArray(receipt.logs) ? receipt.logs : [];
  ensure(logs.length > 0, `RPC receipt has no logs for ${txHash}`);
  const firstTopic = String(logs[0]?.topics?.[0] ?? "").toLowerCase();
  if (chainExpectedFirstTopic) {
    ensure(
      firstTopic === chainExpectedFirstTopic,
      `RPC first topic mismatch for ${txHash}: got ${firstTopic}, expect ${chainExpectedFirstTopic}`
    );
  }
  if (expectedDigestHex) {
    const normalizedDigest = String(expectedDigestHex).toLowerCase().replace(/^0x/, "");
    ensure(
      normalizedDigest.length === 64 && /^[0-9a-f]{64}$/.test(normalizedDigest),
      `invalid expected digest for ${txHash}`
    );
    ensure(
      txInput.includes(normalizedDigest),
      `RPC tx input does not include receipt digest for ${txHash}`
    );
  }
  return {
    statusHex: receipt.status,
    blockNumberHex: receipt.blockNumber,
    transactionIndexHex: receipt.transactionIndex,
    to: tx.to ?? null,
    inputSelector: txInput.slice(0, 10),
    inputBytes: txInput.startsWith("0x") ? Math.max((txInput.length - 2) / 2, 0) : null,
    logsCount: logs.length,
    firstTopic: logs[0]?.topics?.[0] ?? null,
    digestLinked: expectedDigestHex ? txInput.includes(String(expectedDigestHex).toLowerCase().replace(/^0x/, "")) : null,
    toCodeHex
  };
}

function buildUserProfile(round, index) {
  const tier = ["free", "residential", "sha", "enterprise"][index % 4];
  const riskLevel = ["low", "medium", "high", "medium"][index % 4];
  return {
    id: round.clientId,
    walletId: `wallet-${round.clientId}`,
    tier,
    riskLevel,
    regionPreference: round.region,
    budgetPlanNc: tier === "enterprise" ? 240 : 120
  };
}

function buildBlockSimulation(round, hostSimulation) {
  const blockHeight = 2000000 + round.id * 17;
  const digest = createHash("sha256")
    .update(`${round.clientId}|${round.name}|${hostSimulation.node.host}|${blockHeight}`)
    .digest("hex");
  return {
    chain: "neutralnet-offchain-anchor",
    blockHeight,
    txHash: `0x${digest.slice(0, 64)}`,
    anchorTag: `sim-anchor-${round.id}`
  };
}

async function runWebsiteChecks() {
  const results = [];
  for (const check of websiteChecks) {
    const response = await request(check.path, { method: "GET" });
    const matched = response.status === check.expectedStatus && response.text.includes(check.mustInclude);
    results.push({
      path: check.path,
      expectedStatus: check.expectedStatus,
      actualStatus: response.status,
      mustInclude: check.mustInclude,
      matched
    });
  }

  const health = await requestApi(`${apiPrefix}/healthz`, { method: "GET" });
  const healthOk =
    health.status === 200 &&
    health.json?.status === "ok" &&
    String(health.json?.service ?? "").includes("neutralnet-core");

  results.push({
    path: `${apiPrefix}/healthz`,
    expectedStatus: 200,
    actualStatus: health.status,
    mustInclude: "neutralnet-core status ok",
    matched: healthOk
  });

  const intro = await requestApi(`${apiPrefix}/v1/project/intro`, { method: "GET" });
  const introOk = intro.status === 200 && intro.json?.project?.name === "NeutralNet";
  results.push({
    path: `${apiPrefix}/v1/project/intro`,
    expectedStatus: 200,
    actualStatus: intro.status,
    mustInclude: "project.name=NeutralNet",
    matched: introOk
  });

  const chainStatus = await requestApi(`${apiPrefix}/v1/blockchain/status`, { method: "GET" });
  const chainStatusOk =
    chainStatus.status === 200 &&
    String(chainStatus.json?.model ?? "").includes("offchain-ledger-with-onchain-anchor");
  results.push({
    path: `${apiPrefix}/v1/blockchain/status`,
    expectedStatus: 200,
    actualStatus: chainStatus.status,
    mustInclude: "offchain-ledger-with-onchain-anchor",
    matched: chainStatusOk
  });

  const demoPage = await requestApi(`${apiPrefix}/v1/demo/page`, { method: "GET" });
  const demoPageOk = demoPage.status === 200 && demoPage.text.includes("NeutralNet");
  results.push({
    path: `${apiPrefix}/v1/demo/page`,
    expectedStatus: 200,
    actualStatus: demoPage.status,
    mustInclude: "NeutralNet",
    matched: demoPageOk
  });

  ensure(results.every((item) => item.matched), "Website logic checks failed");
  return results;
}

async function runUserRound(round, hostSimulation, userProfile, blockSimulation) {
  const discoverPayload = {
    clientId: round.clientId,
    region: round.region,
    ...round.discoverPayload,
    hostSimulation,
    simulatedUser: userProfile
  };

  const discover = await requestJsonApi(`${apiPrefix}/v1/sessions/discover`, {
    method: "POST",
    headers: { "content-type": "application/json" },
    body: JSON.stringify(discoverPayload)
  });
  ensure(Array.isArray(discover.candidates) && discover.candidates.length > 0, `${round.name}: no candidates`);
  ensure(
    discover.requestedNeeds?.residential === round.expectedNeeds.residential,
    `${round.name}: residential flag mismatch`
  );
  ensure(discover.requestedNeeds?.sha === round.expectedNeeds.sha, `${round.name}: sha flag mismatch`);

  const selectedHost = discover.candidates[0];
  const invokeUnits = 2;
  const unitPriceNc = 10;
  const budgetNc = userProfile.budgetPlanNc;
  const handshake = await requestJsonApi(`${apiPrefix}/v1/sessions/handshake`, {
    method: "POST",
    headers: { "content-type": "application/json" },
    body: JSON.stringify({
      clientId: round.clientId,
      hostId: selectedHost.id,
      budgetNc,
      unitPriceNc,
      challengeNonce: `${round.name}-${Date.now()}`
    })
  });
  ensure(handshake.handshake?.quota >= invokeUnits, `${round.name}: invalid quota`);

  const sessionId = handshake.session.id;
  const invoke = await requestJsonApi(`${apiPrefix}/v1/sessions/${sessionId}/invoke`, {
    method: "POST",
    headers: { "content-type": "application/json" },
    body: JSON.stringify({
      units: invokeUnits,
      payload: {
        scenario: "v6-four-round-regression",
        round: round.name,
        user: round.clientId,
        userProfile,
        blockSimulation,
        hostSimulation
      }
    })
  });
  ensure(invoke.result?.usedNc > 0, `${round.name}: invoke usedNc invalid`);

  const close = await requestJsonApi(`${apiPrefix}/v1/sessions/${sessionId}/close`, {
    method: "POST",
    headers: { "content-type": "application/json" },
    body: JSON.stringify({})
  });
  ensure(typeof close.receiptId === "string" && close.receiptId.length > 0, `${round.name}: missing receiptId`);

  let chainAnchor = null;
  let rpcReceipt = null;
  if (requireChainAnchor) {
    chainAnchor = await waitForConfirmedAnchor(sessionId);
    ensure(chainAnchor.chainId !== null, `${round.name}: anchor chainId missing`);
    ensure(isTxHash(chainAnchor.txHash), `${round.name}: anchor txHash invalid`);
  }

  const settlement = await requestJsonApi(`${apiPrefix}/v1/settlements/netting`, {
    method: "POST",
    headers: { "content-type": "application/json" },
    body: JSON.stringify({})
  });
  ensure(typeof settlement.settledSessions === "number", `${round.name}: settlement invalid`);

  const ledger = await requestJsonApi(`${apiPrefix}/v1/ledger/${round.clientId}`, { method: "GET" });
  ensure(Array.isArray(ledger.entries) && ledger.entries.length > 0, `${round.name}: ledger empty`);
  ensure(
    ledger.entries.some((entry) => entry.clientId === round.clientId),
    `${round.name}: ledger does not include target client`
  );

  const receipt = await requestJsonApi(`${apiPrefix}/v1/audit/receipts/${sessionId}`, { method: "GET" });
  ensure(receipt.sessionId === sessionId, `${round.name}: receipt session mismatch`);
  ensure(typeof receipt.digest === "string", `${round.name}: receipt digest missing`);

  const records = await requestJsonApi(
    `${apiPrefix}/v1/blockchain/records?clientId=${encodeURIComponent(round.clientId)}&limit=20`,
    { method: "GET" }
  );
  ensure(Array.isArray(records.entries) && records.entries.length > 0, `${round.name}: records empty`);
  ensure(
    records.entries.some((entry) => entry.sessionId === sessionId),
    `${round.name}: records do not include target session`
  );

  const receipts = await requestJsonApi(
    `${apiPrefix}/v1/blockchain/receipts?sessionId=${encodeURIComponent(sessionId)}&limit=20`,
    { method: "GET" }
  );
  ensure(Array.isArray(receipts.receipts) && receipts.receipts.length > 0, `${round.name}: receipts query empty`);
  if (requireChainAnchor) {
    const targetReceipt = receipts.receipts.find((item) => item.sessionId === sessionId);
    ensure(!!targetReceipt, `${round.name}: receipts do not include target session`);
    ensure(targetReceipt.chainAnchor?.status === "confirmed", `${round.name}: receipts chainAnchor not confirmed`);
    ensure(isTxHash(targetReceipt.chainAnchor?.txHash), `${round.name}: receipts chainAnchor txHash invalid`);
    rpcReceipt = await verifyReceiptOnRpc(chainAnchor.txHash, receipt.digest);
  }

  return {
    round: round.name,
    clientId: round.clientId,
    selectedHostId: selectedHost.id,
    simulatedUser: userProfile,
    simulatedBlock: blockSimulation,
    requestedNeeds: discover.requestedNeeds,
    handshakeQuota: handshake.handshake.quota,
    invokeUsedNc: invoke.result.usedNc,
    closeReceiptId: close.receiptId,
    chainAnchorStatus: chainAnchor?.status ?? null,
    chainAnchorTxHash: chainAnchor?.txHash ?? null,
    chainAnchorBlockNumber: chainAnchor?.blockNumber ?? null,
    chainAnchorChainId: chainAnchor?.chainId ?? null,
    rpcReceipt,
    settledSessions: settlement.settledSessions,
    ledgerEntries: ledger.entries.length,
    recordEntries: records.entries.length,
    receiptEntries: receipts.receipts.length
  };
}

async function main() {
  await fs.mkdir(reportDir, { recursive: true });
  const nodeContext = await loadNodeProfiles();
  ensure(nodeContext.hostSimulations.length > 0, "No vpn node data found for host simulation");

  const websiteResults = await runWebsiteChecks();

  const roundResults = [];
  for (let i = 0; i < rounds.length; i += 1) {
    const round = rounds[i];
    const hostSimulation = nodeContext.hostSimulations[i % nodeContext.hostSimulations.length];
    const userProfile = buildUserProfile(round, i);
    const blockSimulation = buildBlockSimulation(round, hostSimulation);
    const startedAt = new Date().toISOString();
    try {
      const detail = await runUserRound(round, hostSimulation, userProfile, blockSimulation);
      roundResults.push({
        id: round.id,
        name: round.name,
        status: "passed",
        startedAt,
        endedAt: new Date().toISOString(),
        detail
      });
      console.log(`[round ${round.id}] ${round.name}: PASS`);
    } catch (error) {
      roundResults.push({
        id: round.id,
        name: round.name,
        status: "failed",
        startedAt,
        endedAt: new Date().toISOString(),
        error: error instanceof Error ? error.message : String(error)
      });
      console.log(`[round ${round.id}] ${round.name}: FAIL`);
    }
  }

  const passedRounds = roundResults.filter((r) => r.status === "passed").length;
  const failedRounds = roundResults.length - passedRounds;
  const summary = {
    totalRounds: roundResults.length,
    passedRounds,
    failedRounds,
    websiteChecksPassed: websiteResults.every((r) => r.matched)
  };

  const report = {
    generatedAt: new Date().toISOString(),
    baseUrl,
    apiBaseUrl,
    regressionMode,
    requireChainAnchor,
    chainVerifyRpcUrl: chainVerifyRpcUrl ? "[configured]" : "[disabled]",
    apiPrefix,
    vpnRoot,
    nodeSourceFiles: nodeContext.sourceFiles,
    simulatedHosts: nodeContext.hostSimulations,
    websiteChecks: websiteResults,
    rounds: roundResults,
    summary
  };

  const mdLines = [
    "# v6 四轮回归报告",
    "",
    `- 生成时间: ${report.generatedAt}`,
    `- 前端站点: ${baseUrl}`,
    `- API 站点: ${apiBaseUrl}`,
    `- 回归模式: ${regressionMode}`,
    `- 真链强校验: ${requireChainAnchor ? "ON" : "OFF"}`,
    `- RPC 回执校验: ${chainVerifyRpcUrl ? "ON" : "OFF"}`,
    `- 节点来源: ${vpnRoot}`,
    "",
    "## 汇总",
    `- 网站逻辑检查: ${summary.websiteChecksPassed ? "PASS" : "FAIL"}`,
    `- 用户回归轮次: ${summary.passedRounds}/${summary.totalRounds} 通过`,
    "",
    "## 轮次结果",
    "",
    "| Round | Name | Status | Host | Client |",
    "|---|---|---|---|---|",
    ...roundResults.map((item) => {
      const host = item.detail?.selectedHostId ?? "-";
      const client = item.detail?.clientId ?? "-";
      return `| ${item.id} | ${item.name} | ${item.status.toUpperCase()} | ${host} | ${client} |`;
    }),
    "",
    "## 节点模拟来源",
    ...nodeContext.hostSimulations.map(
      (host) =>
        `- ${host.hostSimId}: ${host.tag} (${host.node.host}:${host.node.port}, ${host.region}, p95=${host.p95LatencyMs}ms)`
    )
  ];

  await Promise.all([
    fs.writeFile(reportJsonPath, JSON.stringify(report, null, 2), "utf8"),
    fs.writeFile(reportMdPath, mdLines.join("\n"), "utf8")
  ]);

  console.log(`Report JSON: ${reportJsonPath}`);
  console.log(`Report MD:   ${reportMdPath}`);
  console.log(`Summary: ${passedRounds}/${roundResults.length} rounds passed`);

  if (failedRounds > 0 || !summary.websiteChecksPassed) {
    process.exitCode = 1;
  }
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
