#!/usr/bin/env node
import fs from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const projectRoot = path.resolve(__dirname, "..");

const baseUrl = (process.env.CLOSURE_BASE_URL ?? "https://v6.residential-agent.com").replace(/\/+$/, "");
const apiBaseUrl = (process.env.CLOSURE_API_BASE_URL ?? baseUrl).replace(/\/+$/, "");
const apiPrefix = process.env.CLOSURE_API_PREFIX ?? "/api";
const requireChainAnchor = (process.env.REQUIRE_CHAIN_ANCHOR ?? "true").toLowerCase() === "true";
const chainVerifyRpcUrl = process.env.CHAIN_VERIFY_RPC_URL ?? "";
const chainExpectedTo = (process.env.CHAIN_EXPECT_TO ?? "").toLowerCase();
const chainExpectedSelector = (process.env.CHAIN_EXPECT_SELECTOR ?? "").toLowerCase();
const chainExpectedFirstTopic = (process.env.CHAIN_EXPECT_FIRST_TOPIC ?? "").toLowerCase();
const anchorPollAttempts = Number(process.env.ANCHOR_POLL_ATTEMPTS ?? "20");
const anchorPollIntervalMs = Number(process.env.ANCHOR_POLL_INTERVAL_MS ?? "1500");
const reportTagRaw = process.env.CLOSURE_REPORT_TAG ?? "online-commercial-closure";
const reportTag = reportTagRaw.replace(/[^a-zA-Z0-9_-]/g, "");

const now = new Date();
const stamp = now.toISOString().replace(/[-:]/g, "").replace(/\..+/, "");
const reportDir = path.join(projectRoot, "doc", "reports");
const reportJsonPath = path.join(reportDir, `v6-commercial-closure-${stamp}-${reportTag}.json`);
const reportMdPath = path.join(reportDir, `v6-commercial-closure-${stamp}-${reportTag}.md`);

const roles = [
  "Architect",
  "Developer",
  "Operator",
  "Finance",
  "Support",
  "Security",
  "Compliance",
  "Ecosystem",
  "Reviewer"
];

const frontendRoutes = [
  "/",
  "/dashboard",
  "/dashboard/projects",
  "/dashboard/endpoints",
  "/dashboard/sessions",
  "/dashboard/policy-studio",
  "/dashboard/evidence-vault",
  "/dashboard/incidents",
  "/dashboard/risk-pool",
  "/dashboard/settlements",
  "/dashboard/billing",
  "/dashboard/agents",
  "/dashboard/hosts",
  "/dashboard/rbac",
  "/dashboard/audit-logs",
  "/login",
  "/register"
];

const requirementDocs = {
  canonical: path.join(projectRoot, "docs", "requirements.md"),
  mapping: path.join(projectRoot, "doc", "需求文档", "README.md"),
  strategy: path.join(projectRoot, "研究草案", "kimi-v19.md")
};

const personas = [
  {
    role: "Developer",
    name: "free-user",
    clientId: `biz-free-${stamp}`,
    region: "us-east",
    discoverPayload: {
      maxCandidates: 3,
      needsResidential: false,
      needsSha: false
    }
  },
  {
    role: "Developer",
    name: "residential-user",
    clientId: `biz-resi-${stamp}`,
    region: "us-west",
    discoverPayload: {
      maxCandidates: 3,
      needsResidential: true,
      needsSha: false
    }
  },
  {
    role: "Developer",
    name: "sha-user",
    clientId: `biz-sha-${stamp}`,
    region: "ap-south",
    discoverPayload: {
      maxCandidates: 3,
      needsResidential: true,
      needsSha: true
    }
  }
];

function ensure(condition, message) {
  if (!condition) {
    throw new Error(message);
  }
}

function sleep(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

function isTxHash(value) {
  return /^0x[0-9a-fA-F]{64}$/.test(String(value ?? ""));
}

function composeUrl(base, pathname) {
  if (/^https?:\/\//i.test(pathname)) return pathname;
  if (pathname.startsWith("/")) return `${base}${pathname}`;
  return `${base}/${pathname}`;
}

async function request(pathname, options = {}, base = baseUrl) {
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
    text,
    json,
    headers: Object.fromEntries(response.headers.entries())
  };
}

async function requestJson(pathname, options = {}, base = baseUrl) {
  const res = await request(pathname, options, base);
  ensure(res.status >= 200 && res.status < 300, `HTTP ${res.status} on ${pathname}: ${res.text.slice(0, 200)}`);
  ensure(res.json !== null, `Non-JSON response on ${pathname}`);
  return res.json;
}

async function requestApi(pathname, options = {}) {
  return request(pathname, options, apiBaseUrl);
}

async function requestJsonApi(pathname, options = {}) {
  return requestJson(pathname, options, apiBaseUrl);
}

async function readFileOrEmpty(filePath) {
  try {
    return await fs.readFile(filePath, "utf8");
  } catch {
    return "";
  }
}

async function loadRequirementContext() {
  const [canonical, mapping, strategy] = await Promise.all([
    readFileOrEmpty(requirementDocs.canonical),
    readFileOrEmpty(requirementDocs.mapping),
    readFileOrEmpty(requirementDocs.strategy)
  ]);

  const canonicalBullets = canonical
    .split("\n")
    .map((line) => line.trim())
    .filter((line) => line.startsWith("- "))
    .slice(0, 16);

  const frLines = mapping
    .split("\n")
    .map((line) => line.trim())
    .filter((line) => line.includes("FR-"))
    .slice(0, 12);

  const strategyLines = strategy
    .split("\n")
    .map((line) => line.trim())
    .filter(
      (line) =>
        line.includes("完整商业链路") ||
        line.includes("风险池") ||
        line.includes("A2A") ||
        line.includes("结算")
    )
    .slice(0, 12);

  return {
    files: requirementDocs,
    canonicalBullets,
    frLines,
    strategyLines,
    hasFr002: frLines.some((line) => line.includes("FR-002")),
    hasFr007: frLines.some((line) => line.includes("FR-007"))
  };
}

async function runFrontendCoverage() {
  const checks = [];
  for (const route of frontendRoutes) {
    const res = await request(route, { method: "GET" }, baseUrl);
    const ok = res.status === 200 && res.text.includes("NeutralNet");
    checks.push({
      route,
      status: res.status,
      hasNeutralNetMarker: res.text.includes("NeutralNet"),
      passed: ok
    });
  }
  ensure(checks.every((item) => item.passed), "Frontend coverage failed");
  return checks;
}

async function waitForAnchorConfirmed(sessionId) {
  let latest = null;
  for (let i = 0; i < anchorPollAttempts; i += 1) {
    const anchors = await requestJsonApi(`${apiPrefix}/v1/blockchain/anchors?sessionId=${encodeURIComponent(sessionId)}&limit=20`);
    const target = (anchors.anchors ?? []).find((item) => item.sessionId === sessionId) ?? null;
    latest = target;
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
  throw new Error(`${sessionId}: anchor not confirmed, latest=${JSON.stringify(latest)}`);
}

async function verifyReceiptOnRpc(txHash, expectedDigestHex = null) {
  if (!chainVerifyRpcUrl) return null;
  async function rpc(method, params) {
    const resp = await fetch(chainVerifyRpcUrl, {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({
        id: 1,
        jsonrpc: "2.0",
        method,
        params
      })
    });
    const payload = await resp.json();
    ensure(!payload.error, `RPC error(${method}): ${JSON.stringify(payload.error)}`);
    return payload.result;
  }

  const [receipt, tx] = await Promise.all([
    rpc("eth_getTransactionReceipt", [txHash]),
    rpc("eth_getTransactionByHash", [txHash])
  ]);
  ensure(receipt, `RPC receipt missing for ${txHash}`);
  ensure(receipt.status === "0x1", `RPC receipt failed for ${txHash}: ${receipt.status}`);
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
    ensure(typeof toCodeHex === "string" && toCodeHex !== "0x", `RPC tx.to has empty code: ${txTo}`);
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

async function runPersona(persona) {
  const discover = await requestJsonApi(`${apiPrefix}/v1/sessions/discover`, {
    method: "POST",
    headers: { "content-type": "application/json" },
    body: JSON.stringify({
      clientId: persona.clientId,
      region: persona.region,
      ...persona.discoverPayload
    })
  });
  ensure(Array.isArray(discover.candidates) && discover.candidates.length > 0, `${persona.name}: no candidates`);
  const selectedHost = discover.candidates[0];

  const handshake = await requestJsonApi(`${apiPrefix}/v1/sessions/handshake`, {
    method: "POST",
    headers: { "content-type": "application/json" },
    body: JSON.stringify({
      clientId: persona.clientId,
      hostId: selectedHost.id,
      budgetNc: 120,
      unitPriceNc: 10,
      challengeNonce: `${persona.name}-${Date.now()}`
    })
  });
  ensure(handshake.handshake?.quota >= 1, `${persona.name}: handshake quota invalid`);

  const sessionId = handshake.session.id;
  const invoke = await requestJsonApi(`${apiPrefix}/v1/sessions/${sessionId}/invoke`, {
    method: "POST",
    headers: { "content-type": "application/json" },
    body: JSON.stringify({
      units: 2,
      payload: {
        scenario: "commercial-role-based-closure",
        persona: persona.name,
        clientId: persona.clientId
      }
    })
  });
  ensure(invoke.result?.usedNc > 0, `${persona.name}: invoke usedNc invalid`);

  const close = await requestJsonApi(`${apiPrefix}/v1/sessions/${sessionId}/close`, {
    method: "POST",
    headers: { "content-type": "application/json" },
    body: "{}"
  });
  ensure(close.receiptId, `${persona.name}: missing receiptId`);

  let chainAnchor = close.chainAnchor ?? null;
  if (requireChainAnchor) {
    chainAnchor = await waitForAnchorConfirmed(sessionId);
    ensure(chainAnchor?.status === "confirmed", `${persona.name}: anchor not confirmed`);
    ensure(isTxHash(chainAnchor?.txHash), `${persona.name}: anchor txHash invalid`);
  }

  let rpcReceipt = null;

  const settle = await requestJsonApi(`${apiPrefix}/v1/settlements/netting`, {
    method: "POST",
    headers: { "content-type": "application/json" },
    body: "{}"
  });
  ensure(typeof settle.settledSessions === "number", `${persona.name}: settle response invalid`);

  const ledger = await requestJsonApi(`${apiPrefix}/v1/ledger/${encodeURIComponent(persona.clientId)}`);
  const auditReceipt = await requestJsonApi(`${apiPrefix}/v1/audit/receipts/${encodeURIComponent(sessionId)}`);
  ensure(typeof auditReceipt?.digest === "string", `${persona.name}: audit receipt digest missing`);
  if (chainAnchor?.txHash) {
    rpcReceipt = await verifyReceiptOnRpc(chainAnchor.txHash, auditReceipt.digest);
  }
  const records = await requestJsonApi(`${apiPrefix}/v1/blockchain/records?sessionId=${encodeURIComponent(sessionId)}&limit=20`);
  const receipts = await requestJsonApi(`${apiPrefix}/v1/blockchain/receipts?sessionId=${encodeURIComponent(sessionId)}&limit=20`);
  const anchors = await requestJsonApi(`${apiPrefix}/v1/blockchain/anchors?sessionId=${encodeURIComponent(sessionId)}&limit=20`);
  const sla = await requestJsonApi(`${apiPrefix}/v1/hosts/${encodeURIComponent(selectedHost.id)}/sla`);

  ensure(Array.isArray(ledger.entries) && ledger.entries.length > 0, `${persona.name}: ledger empty`);
  ensure(auditReceipt?.sessionId === sessionId, `${persona.name}: audit receipt mismatch`);
  ensure((records.entries ?? []).some((item) => item.sessionId === sessionId), `${persona.name}: records missing session`);
  ensure((receipts.receipts ?? []).some((item) => item.sessionId === sessionId), `${persona.name}: receipts missing session`);
  ensure((anchors.anchors ?? []).some((item) => item.sessionId === sessionId), `${persona.name}: anchors missing session`);
  ensure(typeof sla.successRatePct === "number", `${persona.name}: sla invalid`);

  if (requireChainAnchor) {
    const r = (receipts.receipts ?? []).find((item) => item.sessionId === sessionId);
    const a = (anchors.anchors ?? []).find((item) => item.sessionId === sessionId);
    ensure(r?.chainAnchor?.status === "confirmed", `${persona.name}: receipt chainAnchor not confirmed`);
    ensure(a?.status === "confirmed", `${persona.name}: anchors status not confirmed`);
    ensure(r?.chainAnchor?.txHash === a?.txHash, `${persona.name}: anchor tx mismatch across receipts/anchors`);
  }

  return {
    persona: persona.name,
    clientId: persona.clientId,
    sessionId,
    selectedHostId: selectedHost.id,
    chainAnchorStatus: chainAnchor?.status ?? null,
    chainAnchorTxHash: chainAnchor?.txHash ?? null,
    chainAnchorBlockNumber: chainAnchor?.blockNumber ?? null,
    chainAnchorChainId: chainAnchor?.chainId ?? null,
    rpcReceipt,
    settlement: {
      settledSessions: settle.settledSessions,
      totalsNc: settle.totalsNc,
      split: settle.split
    },
    sla: {
      hostId: sla.hostId,
      successRatePct: sla.successRatePct,
      p95LatencyMs: sla.p95LatencyMs,
      penaltyNc: sla.penaltyNc,
      status: sla.status
    }
  };
}

async function runRoleWorkflow() {
  const results = {
    roleChecks: [],
    frontendCoverage: [],
    backendCoverage: [],
    requirementContext: null,
    personas: [],
    policy: {
      original: null,
      patched: null,
      restored: null
    },
    support: {
      appealId: null,
      approvedPayoutNc: null
    },
    finance: {
      beforeAppeal: null,
      summary: null
    },
    ops: {
      dashboard: null,
      alertsCount: null,
      topHosts: []
    },
    ecosystem: {
      handshake: null
    },
    security: {
      validation400: null
    }
  };

  results.requirementContext = await loadRequirementContext();
  ensure(results.requirementContext.hasFr002, "Architect: FR-002 not found in requirement mapping");
  ensure(results.requirementContext.hasFr007, "Architect: FR-007 not found in requirement mapping");

  results.frontendCoverage = await runFrontendCoverage();
  results.backendCoverage = [
    `${apiPrefix}/healthz`,
    `${apiPrefix}/v1/project/intro`,
    `${apiPrefix}/v1/blockchain/status`,
    `${apiPrefix}/v1/sessions/discover`,
    `${apiPrefix}/v1/sessions/handshake`,
    `${apiPrefix}/v1/sessions/:id/invoke`,
    `${apiPrefix}/v1/sessions/:id/close`,
    `${apiPrefix}/v1/settlements/netting`,
    `${apiPrefix}/v1/blockchain/records`,
    `${apiPrefix}/v1/blockchain/receipts`,
    `${apiPrefix}/v1/blockchain/anchors`,
    `${apiPrefix}/v1/audit/receipts/:sessionId`,
    `${apiPrefix}/v1/ops/dashboard`,
    `${apiPrefix}/v1/ops/alerts`,
    `${apiPrefix}/v1/ops/hosts`,
    `${apiPrefix}/v1/admin/policies`,
    `${apiPrefix}/v1/appeals`,
    `${apiPrefix}/v1/hosts/:id/sla`,
    `${apiPrefix}/v1/a2a/handshake`,
    `${apiPrefix}/v1/demo/page`,
    `${apiPrefix}/v1/portal/admin`
  ];

  // Architect: readiness/coverage gate
  const [healthz, intro, chainStatus, portalAdmin, demoPage] = await Promise.all([
    requestApi(`${apiPrefix}/healthz`),
    requestJsonApi(`${apiPrefix}/v1/project/intro`),
    requestJsonApi(`${apiPrefix}/v1/blockchain/status`),
    requestApi(`${apiPrefix}/v1/portal/admin`),
    requestApi(`${apiPrefix}/v1/demo/page`)
  ]);
  ensure(healthz.status === 200, "Architect: healthz failed");
  ensure(intro.project?.name === "NeutralNet", "Architect: project intro invalid");
  ensure(chainStatus.deployment?.chainEnabled === true, "Architect: chain not enabled");
  ensure(chainStatus.deployment?.chainId === 11155111, "Architect: chainId mismatch");
  const aliasDiscover = await requestJsonApi(`${apiPrefix}/v1/sessions/discover`, {
    method: "POST",
    headers: { "content-type": "application/json" },
    body: JSON.stringify({
      clientId: `arch-alias-${stamp}`,
      region: "us-east",
      maxCandidates: 3,
      needs_residential: true,
      needsSHA: true
    })
  });
  ensure(aliasDiscover.requestedNeeds?.residential === true, "Architect: alias discover residential not honored");
  ensure(aliasDiscover.requestedNeeds?.sha === true, "Architect: alias discover sha not honored");
  ensure(portalAdmin.status === 200 && portalAdmin.text.includes("NeutralNet"), "Architect: admin portal invalid");
  ensure(demoPage.status === 200 && demoPage.text.includes("NeutralNet"), "Architect: demo page invalid");
  results.roleChecks.push({
    role: "Architect",
    status: "passed",
    evidence: {
      healthz: healthz.status,
      project: intro.project?.name ?? null,
      chainEnabled: chainStatus.deployment?.chainEnabled ?? null,
      chainId: chainStatus.deployment?.chainId ?? null,
      frontendRoutesCovered: results.frontendCoverage.length,
      fr002DiscoverAlias: true,
      fr007EvidenceApis: intro.evidenceApis?.length ?? 0
    }
  });

  // Security: input validation gate
  const policy400 = await requestApi(`${apiPrefix}/v1/admin/policies`, {
    method: "PATCH",
    headers: { "content-type": "application/json" },
    body: JSON.stringify({
      hostSharePct: 80,
      platformSharePct: 30,
      riskSharePct: 10
    })
  });
  ensure(policy400.status === 400, "Security: invalid policy did not return 400");
  results.security.validation400 = {
    status: policy400.status,
    body: policy400.json ?? policy400.text.slice(0, 200)
  };
  results.roleChecks.push({
    role: "Security",
    status: "passed",
    evidence: { invalidPolicyStatus: policy400.status }
  });

  // Governance/Admin: patch + restore policy
  const originalPolicy = await requestJsonApi(`${apiPrefix}/v1/admin/policies`);
  results.policy.original = originalPolicy.policy;
  const patchPayload = {
    hostSharePct: originalPolicy.policy.hostSharePct - 1,
    platformSharePct: originalPolicy.policy.platformSharePct + 1,
    riskSharePct: originalPolicy.policy.riskSharePct
  };
  const patchedPolicy = await requestJsonApi(`${apiPrefix}/v1/admin/policies`, {
    method: "PATCH",
    headers: { "content-type": "application/json" },
    body: JSON.stringify(patchPayload)
  });
  ensure(
    patchedPolicy.policy.hostSharePct === patchPayload.hostSharePct &&
      patchedPolicy.policy.platformSharePct === patchPayload.platformSharePct,
    "Governance: policy patch not applied"
  );
  results.policy.patched = patchedPolicy.policy;
  const restoredPolicy = await requestJsonApi(`${apiPrefix}/v1/admin/policies`, {
    method: "PATCH",
    headers: { "content-type": "application/json" },
    body: JSON.stringify({
      hostSharePct: originalPolicy.policy.hostSharePct,
      platformSharePct: originalPolicy.policy.platformSharePct,
      riskSharePct: originalPolicy.policy.riskSharePct,
      circuitWarnThreshold: originalPolicy.policy.circuitWarnThreshold,
      circuitDegradeThreshold: originalPolicy.policy.circuitDegradeThreshold,
      circuitBlockThreshold: originalPolicy.policy.circuitBlockThreshold
    })
  });
  results.policy.restored = restoredPolicy.policy;
  ensure(
    restoredPolicy.policy.hostSharePct === originalPolicy.policy.hostSharePct &&
      restoredPolicy.policy.platformSharePct === originalPolicy.policy.platformSharePct &&
      restoredPolicy.policy.riskSharePct === originalPolicy.policy.riskSharePct,
    "Governance: policy restore failed"
  );
  results.roleChecks.push({
    role: "Operator",
    status: "passed",
    evidence: {
      policyPatched: true,
      policyRestored: true
    }
  });

  // Developer role: execute commercial user flows
  for (const persona of personas) {
    const detail = await runPersona(persona);
    results.personas.push(detail);
  }
  results.roleChecks.push({
    role: "Developer",
    status: "passed",
    evidence: {
      personaCount: results.personas.length,
      confirmedAnchors: results.personas.filter((p) => p.chainAnchorStatus === "confirmed").length
    }
  });

  const beforeAppealSummary = await requestJsonApi(`${apiPrefix}/v1/blockchain/records?limit=200`);
  results.finance.beforeAppeal = beforeAppealSummary.summary;

  // Support role: create+approve appeal on first persona session
  const first = results.personas[0];
  const appealCreated = await requestJsonApi(`${apiPrefix}/v1/appeals`, {
    method: "POST",
    headers: { "content-type": "application/json" },
    body: JSON.stringify({
      sessionId: first.sessionId,
      reason: "commercial-e2e quality dispute simulation"
    })
  });
  ensure(appealCreated.appeal?.id, "Support: appeal create failed");
  const payoutNc = 2;
  const appealPatched = await requestJsonApi(`${apiPrefix}/v1/appeals/${encodeURIComponent(appealCreated.appeal.id)}`, {
    method: "PATCH",
    headers: { "content-type": "application/json" },
    body: JSON.stringify({
      status: "APPROVED",
      resultNote: "approved in commercial closure simulation",
      payoutNc
    })
  });
  ensure(appealPatched.appeal?.status === "APPROVED", "Support: appeal patch failed");
  results.support.appealId = appealCreated.appeal.id;
  results.support.approvedPayoutNc = payoutNc;
  results.roleChecks.push({
    role: "Support",
    status: "passed",
    evidence: {
      appealId: results.support.appealId,
      payoutNc
    }
  });

  // Finance role: ledger reconciliation
  const recordsSummary = await requestJsonApi(`${apiPrefix}/v1/blockchain/records?limit=200`);
  ensure(recordsSummary.summary.usageNc >= recordsSummary.summary.settledNc, "Finance: usageNc < settledNc");
  const beforeRiskPoolNc = Number(results.finance.beforeAppeal?.riskPoolNc ?? NaN);
  const afterRiskPoolNc = Number(recordsSummary.summary?.riskPoolNc ?? NaN);
  ensure(Number.isFinite(beforeRiskPoolNc), "Finance: before risk pool summary missing");
  ensure(Number.isFinite(afterRiskPoolNc), "Finance: after risk pool summary missing");
  ensure(
    afterRiskPoolNc === beforeRiskPoolNc - payoutNc,
    `Finance: risk pool delta mismatch, before=${beforeRiskPoolNc}, after=${afterRiskPoolNc}, payout=${payoutNc}`
  );
  results.finance.summary = recordsSummary.summary;
  results.roleChecks.push({
    role: "Finance",
    status: "passed",
    evidence: {
      usageNc: recordsSummary.summary.usageNc,
      settledNc: recordsSummary.summary.settledNc,
      riskPoolNc: recordsSummary.summary.riskPoolNc,
      beforeRiskPoolNc
    }
  });

  // Operator role: operations dashboard
  const [opsDashboard, opsAlerts, opsHosts] = await Promise.all([
    requestJsonApi(`${apiPrefix}/v1/ops/dashboard`),
    requestJsonApi(`${apiPrefix}/v1/ops/alerts`),
    requestJsonApi(`${apiPrefix}/v1/ops/hosts`)
  ]);
  ensure(typeof opsDashboard.hosts?.total === "number", "Operator: dashboard hosts invalid");
  ensure(Array.isArray(opsHosts.hosts) && opsHosts.hosts.length > 0, "Operator: ops hosts empty");
  results.ops.dashboard = opsDashboard;
  results.ops.alertsCount = (opsAlerts.alerts ?? []).length;
  results.ops.topHosts = (opsHosts.hosts ?? []).slice(0, 3);

  // Ecosystem role: A2A handshake
  const a2a = await requestJsonApi(`${apiPrefix}/v1/a2a/handshake`, { method: "POST", headers: { "content-type": "application/json" }, body: "{}" });
  ensure(a2a.protocol === "A2A", "Ecosystem: A2A handshake protocol invalid");
  results.ecosystem.handshake = a2a;
  results.roleChecks.push({
    role: "Ecosystem",
    status: "passed",
    evidence: { protocol: a2a.protocol, phase: a2a.phase }
  });

  // Compliance role: end evidence consistency + tx verification
  for (const flow of results.personas) {
    const [receipt, anchors, receipts] = await Promise.all([
      requestJsonApi(`${apiPrefix}/v1/audit/receipts/${encodeURIComponent(flow.sessionId)}`),
      requestJsonApi(`${apiPrefix}/v1/blockchain/anchors?sessionId=${encodeURIComponent(flow.sessionId)}&limit=10`),
      requestJsonApi(`${apiPrefix}/v1/blockchain/receipts?sessionId=${encodeURIComponent(flow.sessionId)}&limit=10`)
    ]);
    const anchor = (anchors.anchors ?? [])[0];
    const receiptRow = (receipts.receipts ?? [])[0];
    ensure(receipt?.sessionId === flow.sessionId, `Compliance: audit receipt session mismatch ${flow.sessionId}`);
    if (requireChainAnchor) {
      ensure(anchor?.status === "confirmed", `Compliance: anchor not confirmed ${flow.sessionId}`);
      ensure(receiptRow?.chainAnchor?.txHash === flow.chainAnchorTxHash, `Compliance: tx mismatch ${flow.sessionId}`);
      ensure(anchor?.txHash === flow.chainAnchorTxHash, `Compliance: anchor tx mismatch ${flow.sessionId}`);
    }
  }
  results.roleChecks.push({
    role: "Compliance",
    status: "passed",
    evidence: {
      sessionsVerified: results.personas.length,
      requireChainAnchor
    }
  });

  // Reviewer role: final gate
  const passedBeforeReviewer = results.roleChecks.filter((item) => item.status === "passed").length;
  ensure(passedBeforeReviewer === roles.length - 1, `Reviewer: roles passed ${passedBeforeReviewer}/${roles.length - 1}`);
  results.roleChecks.push({
    role: "Reviewer",
    status: "passed",
    evidence: {
      allRolesCovered: true
    }
  });

  return results;
}

function buildMarkdown(report) {
  const results = report.results ?? {};
  const requirementContext = results.requirementContext ?? {};
  const frontendCoverage = Array.isArray(results.frontendCoverage) ? results.frontendCoverage : [];
  const backendCoverage = Array.isArray(results.backendCoverage) ? results.backendCoverage : [];
  const roleChecks = Array.isArray(results.roleChecks) ? results.roleChecks : [];
  const personasResult = Array.isArray(results.personas) ? results.personas : [];

  const lines = [
    "# v6 真实商业闭环测试报告（角色驱动）",
    "",
    `- 生成时间: ${report.generatedAt}`,
    `- 前端站点: ${report.baseUrl}`,
    `- API 站点: ${report.apiBaseUrl}`,
    `- 真链强校验: ${report.requireChainAnchor ? "ON" : "OFF"}`,
    `- RPC 回执校验: ${report.chainVerifyRpcUrl ? "ON" : "OFF"}`,
    "",
    "## 需求映射上下文",
    `- canonical: ${requirementContext.files?.canonical ?? "-"}`,
    `- mapping: ${requirementContext.files?.mapping ?? "-"}`,
    `- strategy: ${requirementContext.files?.strategy ?? "-"}`,
    `- FR-002 present: ${requirementContext.hasFr002 ? "YES" : "NO"}`,
    `- FR-007 present: ${requirementContext.hasFr007 ? "YES" : "NO"}`,
    "",
    "## 前端覆盖",
    "| Route | Status | Marker | Result |",
    "|---|---|---|---|",
    ...frontendCoverage.map(
      (item) =>
        `| ${item.route} | ${item.status} | ${item.hasNeutralNetMarker ? "YES" : "NO"} | ${item.passed ? "PASS" : "FAIL"} |`
    ),
    "",
    "## 后端能力覆盖",
    ...backendCoverage.map((item) => `- ${item}`),
    "",
    "## 角色覆盖",
    "| Role | Status | Evidence |",
    "|---|---|---|",
    ...roleChecks.map(
      (item) => `| ${item.role} | ${String(item.status).toUpperCase()} | ${JSON.stringify(item.evidence).replace(/\|/g, "/")} |`
    ),
    "",
    "## 商业用户流程结果",
    "| Persona | Client | Session | Host | Anchor | Tx |",
    "|---|---|---|---|---|---|",
    ...personasResult.map(
      (p) =>
        `| ${p.persona} | ${p.clientId} | ${p.sessionId} | ${p.selectedHostId} | ${p.chainAnchorStatus ?? "-"} | ${p.chainAnchorTxHash ?? "-"} |`
    ),
    "",
    "## 财务对账",
    `- beforeRiskPoolNc: ${results.finance?.beforeAppeal?.riskPoolNc ?? "-"}`,
    `- usageNc: ${results.finance?.summary?.usageNc ?? "-"}`,
    `- settledNc: ${results.finance?.summary?.settledNc ?? "-"}`,
    `- riskPoolNc: ${results.finance?.summary?.riskPoolNc ?? "-"}`,
    "",
    "## 支持/申诉",
    `- appealId: ${results.support?.appealId ?? "-"}`,
    `- approvedPayoutNc: ${results.support?.approvedPayoutNc ?? "-"}`,
    "",
    "## 运维快照",
    `- alertsCount: ${results.ops?.alertsCount ?? "-"}`,
    `- topHosts: ${JSON.stringify(results.ops?.topHosts ?? []).replace(/\|/g, "/")}`,
    "",
    "## 失败信息",
    `- error: ${report.error ?? "-"}`,
    ""
  ];
  return lines.join("\n");
}

async function main() {
  await fs.mkdir(reportDir, { recursive: true });
  const report = {
    generatedAt: new Date().toISOString(),
    baseUrl,
    apiBaseUrl,
    apiPrefix,
    requireChainAnchor,
    chainVerifyRpcUrl: chainVerifyRpcUrl ? "[configured]" : "",
    roleModel: roles,
    results: null
  };

  try {
    report.results = await runRoleWorkflow();
  } catch (error) {
    report.results = report.results ?? {
      roleChecks: [],
      frontendCoverage: [],
      backendCoverage: [],
      requirementContext: null,
      personas: [],
      policy: { original: null, patched: null, restored: null },
      support: { appealId: null, approvedPayoutNc: null },
      finance: { beforeAppeal: null, summary: null },
      ops: { dashboard: null, alertsCount: null, topHosts: [] },
      ecosystem: { handshake: null },
      security: { validation400: null }
    };
    report.error = error instanceof Error ? error.message : String(error);
    throw error;
  } finally {
    const markdown = buildMarkdown(report);
    await Promise.all([
      fs.writeFile(reportJsonPath, JSON.stringify(report, null, 2), "utf8"),
      fs.writeFile(reportMdPath, markdown, "utf8")
    ]);
  }

  console.log(`Report JSON: ${reportJsonPath}`);
  console.log(`Report MD:   ${reportMdPath}`);
  console.log(`Roles: ${roles.join(", ")}`);
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
