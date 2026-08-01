#!/usr/bin/env node

import { randomUUID } from "node:crypto";
import { readFile, writeFile, mkdir } from "node:fs/promises";
import { createServer } from "node:http";
import path from "node:path";
import { fileURLToPath } from "node:url";

const currentFile = fileURLToPath(import.meta.url);
const repositoryRoot = path.resolve(path.dirname(currentFile), "..");
const workflowPath = path.join(repositoryRoot, "config", "workflow.json");
const capabilitiesPath = path.join(repositoryRoot, "config", "capabilities.json");

const decisionStates = new Set(["approved", "declined", "deferred"]);
const sessionStates = new Set(["pending", "approved", "declined", "deferred", "not-applicable"]);

function parseOptions(values) {
  const options = {};
  for (let index = 0; index < values.length; index += 1) {
    const token = values[index];
    if (!token.startsWith("--")) {
      throw new Error(`Unexpected argument: ${token}`);
    }
    const key = token.slice(2);
    const next = values[index + 1];
    if (!next || next.startsWith("--")) {
      options[key] = true;
      continue;
    }
    options[key] = next;
    index += 1;
  }
  return options;
}

async function readJson(filePath) {
  return JSON.parse(await readFile(filePath, "utf8"));
}

function assert(condition, message) {
  if (!condition) throw new Error(message);
}

function validateWorkflow(workflow) {
  assert(workflow.schemaVersion === "1.0", "Workflow schemaVersion must be 1.0.");
  assert(Array.isArray(workflow.routes) && workflow.routes.length > 0, "Workflow routes are required.");
  assert(Array.isArray(workflow.platforms) && workflow.platforms.length > 0, "Workflow platforms are required.");
  assert(Array.isArray(workflow.customerApprovalRoles), "Customer approval roles are required.");
  assert(Array.isArray(workflow.phases) && workflow.phases.length > 0, "Workflow phases are required.");

  const phaseIds = new Set();
  const gateIds = new Set();
  for (const phase of workflow.phases) {
    assert(typeof phase.id === "string" && phase.id.length > 0, "Every phase requires an id.");
    assert(!phaseIds.has(phase.id), `Duplicate phase id: ${phase.id}`);
    phaseIds.add(phase.id);
    assert(Array.isArray(phase.tasks) && phase.tasks.length > 0, `Phase ${phase.id} requires tasks.`);
    assert(Array.isArray(phase.gates), `Phase ${phase.id} requires a gates array.`);

    for (const gate of phase.gates) {
      assert(typeof gate.id === "string" && gate.id.length > 0, `A gate in ${phase.id} is missing an id.`);
      assert(!gateIds.has(gate.id), `Duplicate gate id: ${gate.id}`);
      gateIds.add(gate.id);
      assert(Array.isArray(gate.ownerRoles) && gate.ownerRoles.length > 0, `Gate ${gate.id} needs owner roles.`);
      for (const role of gate.ownerRoles) {
        assert(workflow.customerApprovalRoles.includes(role), `Gate ${gate.id} has a non-customer role: ${role}`);
      }
      assert(!(gate.required && gate.optional), `Gate ${gate.id} cannot be both required and optional.`);
    }
  }
  return { phaseCount: phaseIds.size, gateCount: gateIds.size };
}

function validateCapabilities(catalog) {
  assert(catalog.schemaVersion === "1.0", "Capability schemaVersion must be 1.0.");
  assert(/^\d{4}-\d{2}-\d{2}$/.test(catalog.verifiedAt), "Capability verifiedAt must be YYYY-MM-DD.");
  assert(catalog.recheckBeforeEveryEngagement === true, "Capabilities must require a live recheck.");
  assert(Array.isArray(catalog.capabilities) && catalog.capabilities.length > 0, "Capabilities are required.");

  const ids = new Set();
  for (const capability of catalog.capabilities) {
    assert(!ids.has(capability.id), `Duplicate capability id: ${capability.id}`);
    ids.add(capability.id);
    assert(capability.evidenceStatus === "verified-docs", `${capability.id} requires an evidence status.`);
    assert(["documented", "conditional"].includes(capability.availability), `${capability.id} has invalid availability.`);
    assert(/^https:\/\/(learn\.chatgpt\.com|chatgpt\.com)\//.test(capability.source), `${capability.id} must use an official OpenAI product source.`);
    if (capability.availability === "conditional") {
      assert(/live|plan|region|policy|availability/i.test(capability.claim), `${capability.id} must explain its conditional boundary.`);
    }
  }
  return { capabilityCount: ids.size };
}

function conditionMatches(condition = {}, context) {
  return Object.entries(condition).every(([key, values]) => Array.isArray(values) && values.includes(context[key]));
}

function phaseApplies(phase, context) {
  return !phase.appliesToRoutes || phase.appliesToRoutes.includes(context.route);
}

function gateIsRequired(gate, context) {
  if (gate.required === true) return true;
  if (gate.requiredWhen) return conditionMatches(gate.requiredWhen, context);
  return false;
}

function buildGateRecords(workflow, context) {
  const gates = {};
  for (const phase of workflow.phases) {
    for (const gate of phase.gates) {
      const applicable = phaseApplies(phase, context) && (!gate.requiredWhen || conditionMatches(gate.requiredWhen, context) || gate.optional);
      gates[gate.id] = {
        state: applicable ? "pending" : "not-applicable",
        ownerRole: null,
        decidedAt: null,
        note: ""
      };
    }
  }
  return gates;
}

function secretOrIdentityReason(value) {
  if (!value) return null;
  if (value.length > 240) return "Notes are limited to 240 characters.";
  const checks = [
    [/-----BEGIN [A-Z ]*PRIVATE KEY-----/i, "Private keys are forbidden."],
    [/\b(sk-|gh[pousr]_|xox[baprs]-)[A-Za-z0-9_-]{8,}/i, "A token-like value was detected."],
    [/\b(password|passcode|secret|token|api[_ -]?key|recovery[_ -]?code)\s*[:=]\s*\S+/i, "A secret-like assignment was detected."],
    [/\b\d{6}\b/, "A six-digit code was detected; never record MFA or recovery codes."],
    [/[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}/i, "Email addresses and account identifiers are not allowed."],
    [/\b(customer|client|prospect)\s+name\s*[:=]/i, "Customer names are not allowed in the session record."]
  ];
  return checks.find(([pattern]) => pattern.test(value))?.[1] ?? null;
}

function findGate(workflow, gateId) {
  for (const phase of workflow.phases) {
    const gate = phase.gates.find((candidate) => candidate.id === gateId);
    if (gate) return { phase, gate };
  }
  return null;
}

function sessionSummary(workflow, session) {
  const summary = { approved: 0, declined: 0, deferred: 0, pending: 0, "not-applicable": 0 };
  const blocking = [];
  const optional = [];

  for (const [gateId, record] of Object.entries(session.gates)) {
    assert(sessionStates.has(record.state), `Gate ${gateId} has invalid state ${record.state}.`);
    summary[record.state] += 1;
    const definition = findGate(workflow, gateId);
    assert(definition, `Session contains unknown gate ${gateId}.`);
    if (record.state === "pending") {
      if (gateIsRequired(definition.gate, session)) blocking.push(definition.gate.label);
      else optional.push(definition.gate.label);
    }
    if (record.state === "declined" && gateIsRequired(definition.gate, session)) {
      blocking.push(`${definition.gate.label} (declined)`);
    }
  }

  return { summary, blocking, optional, readyForHandover: blocking.length === 0 };
}

function validateSession(workflow, session) {
  assert(session.schemaVersion === "1.0", "Session schemaVersion must be 1.0.");
  assert(/^session-[a-f0-9-]{36}$/.test(session.sessionId), "Session id is invalid.");
  assert(workflow.routes.includes(session.route), `Invalid route: ${session.route}`);
  assert(workflow.platforms.includes(session.platform), `Invalid platform: ${session.platform}`);
  assert(workflow.deviceManagement.includes(session.deviceManagement), `Invalid device-management value: ${session.deviceManagement}`);
  assert(Number.isInteger(session.teamSize) && session.teamSize >= 1 && session.teamSize <= 10000, "teamSize must be between 1 and 10000.");
  assert(session.gates && typeof session.gates === "object", "Session gates are required.");
  const expectedGateIds = new Set(workflow.phases.flatMap((phase) => phase.gates.map((gate) => gate.id)));
  assert(Object.keys(session.gates).length === expectedGateIds.size, "Session must contain every workflow gate exactly once.");
  for (const gateId of expectedGateIds) {
    const record = session.gates[gateId];
    const definition = findGate(workflow, gateId);
    assert(record && typeof record === "object", `Session is missing gate ${gateId}.`);
    assert(sessionStates.has(record.state), `Gate ${gateId} has invalid state ${record.state}.`);

    const applicable = phaseApplies(definition.phase, session) && (!definition.gate.requiredWhen || conditionMatches(definition.gate.requiredWhen, session));
    if (!applicable) {
      assert(record.state === "not-applicable", `Gate ${gateId} must be not-applicable for this route.`);
      assert(record.ownerRole === null && record.decidedAt === null && record.note === "", `Gate ${gateId} cannot retain a decision when it is not applicable.`);
      continue;
    }

    assert(record.state !== "not-applicable", `Gate ${gateId} applies to this route.`);
    if (record.ownerRole !== null) {
      assert(definition.gate.ownerRoles.includes(record.ownerRole), `Gate ${gateId} has invalid owner role ${record.ownerRole}.`);
    }
    const noteRejection = secretOrIdentityReason(record.note);
    assert(!noteRejection, `Gate ${gateId}: ${noteRejection}`);

    if (["approved", "declined", "deferred"].includes(record.state)) {
      assert(definition.gate.ownerRoles.includes(record.ownerRole), `Gate ${gateId} requires an allowed customer owner role.`);
      assert(typeof record.decidedAt === "string" && !Number.isNaN(Date.parse(record.decidedAt)), `Gate ${gateId} requires a valid decision timestamp.`);
    } else {
      assert(record.decidedAt === null, `Pending gate ${gateId} cannot have a decision timestamp.`);
      assert(record.note === "", `Pending gate ${gateId} cannot have a decision note.`);
    }
  }
  sessionSummary(workflow, session);
  return session;
}

async function createSession(options, workflow) {
  const route = options.route;
  const platform = options.platform;
  const deviceManagement = options["device-management"];
  const teamSize = Number.parseInt(options["team-size"] ?? "1", 10);
  const output = options.output;

  assert(workflow.routes.includes(route), `--route must be one of: ${workflow.routes.join(", ")}`);
  assert(workflow.platforms.includes(platform), `--platform must be one of: ${workflow.platforms.join(", ")}`);
  assert(workflow.deviceManagement.includes(deviceManagement), `--device-management must be one of: ${workflow.deviceManagement.join(", ")}`);
  assert(Number.isInteger(teamSize) && teamSize >= 1 && teamSize <= 10000, "--team-size must be between 1 and 10000.");
  assert(typeof output === "string" && output.length > 0, "--output is required.");
  assert(!(route === "fresh" && platform === "web"), "A fresh desktop route cannot use the web platform.");

  const now = new Date().toISOString();
  const context = { route, platform, deviceManagement, teamSize };
  const session = {
    schemaVersion: "1.0",
    sessionId: `session-${randomUUID()}`,
    createdAt: now,
    updatedAt: now,
    ...context,
    gates: buildGateRecords(workflow, context)
  };
  validateSession(workflow, session);

  const destination = path.resolve(output);
  assert(destination.startsWith(repositoryRoot + path.sep) || process.env.ENGINEAI_ALLOW_EXTERNAL_SESSION_PATH === "1", "Session output must stay inside the repository unless ENGINEAI_ALLOW_EXTERNAL_SESSION_PATH=1 is set.");
  await mkdir(path.dirname(destination), { recursive: true });
  await writeFile(destination, `${JSON.stringify(session, null, 2)}\n`, { mode: 0o600 });
  return { destination, session };
}

async function decide(options, workflow) {
  assert(typeof options.session === "string", "--session is required.");
  assert(typeof options.gate === "string", "--gate is required.");
  assert(decisionStates.has(options.decision), "--decision must be approved, declined, or deferred.");
  assert(typeof options["owner-role"] === "string", "--owner-role is required.");

  const sessionPath = path.resolve(options.session);
  const session = validateSession(workflow, await readJson(sessionPath));
  const definition = findGate(workflow, options.gate);
  assert(definition, `Unknown gate: ${options.gate}`);
  assert(session.gates[options.gate], `Session does not contain gate: ${options.gate}`);
  assert(session.gates[options.gate].state !== "not-applicable", `Gate ${options.gate} does not apply to this route.`);
  assert(definition.gate.ownerRoles.includes(options["owner-role"]), `Gate ${options.gate} must be decided by: ${definition.gate.ownerRoles.join(", ")}`);

  const note = options.note === true || !options.note ? "" : String(options.note).trim();
  const rejection = secretOrIdentityReason(note);
  assert(!rejection, rejection);

  const now = new Date().toISOString();
  session.gates[options.gate] = {
    state: options.decision,
    ownerRole: options["owner-role"],
    decidedAt: now,
    note
  };
  session.updatedAt = now;
  validateSession(workflow, session);
  await writeFile(sessionPath, `${JSON.stringify(session, null, 2)}\n`, { mode: 0o600 });
  return session;
}

function handoverRecord(workflow, session) {
  const status = sessionSummary(workflow, session);
  const openItems = [];
  for (const [gateId, record] of Object.entries(session.gates)) {
    if (["pending", "declined", "deferred"].includes(record.state)) {
      const definition = findGate(workflow, gateId);
      openItems.push(`${definition.gate.label}: ${record.state}`);
    }
  }
  return {
    schemaVersion: "1.0",
    exportedAt: new Date().toISOString(),
    route: session.route,
    platform: session.platform,
    deviceManagement: session.deviceManagement,
    teamSize: session.teamSize,
    gateSummary: status.summary,
    openItems
  };
}

async function exportHandover(options, workflow) {
  assert(typeof options.session === "string", "--session is required.");
  assert(typeof options.output === "string", "--output is required.");
  const session = validateSession(workflow, await readJson(path.resolve(options.session)));
  const destination = path.resolve(options.output);
  assert(destination.startsWith(repositoryRoot + path.sep) || process.env.ENGINEAI_ALLOW_EXTERNAL_SESSION_PATH === "1", "Handover output must stay inside the repository unless ENGINEAI_ALLOW_EXTERNAL_SESSION_PATH=1 is set.");
  await mkdir(path.dirname(destination), { recursive: true });
  const record = handoverRecord(workflow, session);
  await writeFile(destination, `${JSON.stringify(record, null, 2)}\n`, { mode: 0o600 });
  return { destination, record };
}

async function serve(options = {}) {
  const port = Number.parseInt(options.port ?? "4173", 10);
  assert(Number.isInteger(port) && port >= 1024 && port <= 65535, "--port must be between 1024 and 65535.");

  const routes = new Map([
    ["/", [path.join(repositoryRoot, "operator", "index.html"), "text/html; charset=utf-8"]],
    ["/app.mjs", [path.join(repositoryRoot, "operator", "app.mjs"), "text/javascript; charset=utf-8"]],
    ["/styles.css", [path.join(repositoryRoot, "operator", "styles.css"), "text/css; charset=utf-8"]],
    ["/config/workflow.json", [workflowPath, "application/json; charset=utf-8"]],
    ["/config/capabilities.json", [capabilitiesPath, "application/json; charset=utf-8"]]
  ]);

  const server = createServer(async (request, response) => {
    try {
      const url = new URL(request.url ?? "/", "http://127.0.0.1");
      const route = routes.get(url.pathname);
      if (!route) {
        response.writeHead(404, { "content-type": "text/plain; charset=utf-8", "x-content-type-options": "nosniff" });
        response.end("Not found\n");
        return;
      }
      const [filePath, contentType] = route;
      const content = await readFile(filePath);
      response.writeHead(200, {
        "content-type": contentType,
        "cache-control": "no-store",
        "content-security-policy": "default-src 'self'; script-src 'self'; style-src 'self'; img-src 'self' data:; connect-src 'self'; object-src 'none'; base-uri 'none'; frame-ancestors 'none'",
        "referrer-policy": "no-referrer",
        "x-content-type-options": "nosniff"
      });
      response.end(content);
    } catch (error) {
      response.writeHead(500, { "content-type": "text/plain; charset=utf-8" });
      response.end(`Server error: ${error.message}\n`);
    }
  });

  await new Promise((resolve, reject) => {
    server.once("error", reject);
    server.listen(port, "127.0.0.1", resolve);
  });
  console.log(`Operator playbook: http://127.0.0.1:${port}`);
  console.log("Localhost only. Press Ctrl+C to stop.");
  return server;
}

function printUsage() {
  console.log(`Engine AI ChatGPT installer operator

Commands:
  validate
  new --route <fresh|existing|web-only> --platform <windows|macos|web>
      --device-management <customer-owned|managed|unknown> --team-size <n>
      --output <path>
  status --session <path>
  decide --session <path> --gate <id> --decision <approved|declined|deferred>
      --owner-role <customer role> [--note <bounded note>]
  export --session <path> --output <path>
  serve [--port 4173]
`);
}

async function main(argv = process.argv.slice(2)) {
  const [command, ...optionValues] = argv;
  if (!command || command === "help" || command === "--help") {
    printUsage();
    return;
  }

  const options = parseOptions(optionValues);
  const workflow = await readJson(workflowPath);
  const capabilities = await readJson(capabilitiesPath);
  validateWorkflow(workflow);
  validateCapabilities(capabilities);

  if (command === "validate") {
    const workflowResult = validateWorkflow(workflow);
    const capabilityResult = validateCapabilities(capabilities);
    for (const schema of ["assessment.schema.json", "session.schema.json", "handover.schema.json"]) {
      const parsed = await readJson(path.join(repositoryRoot, "schemas", schema));
      assert(parsed.$schema && parsed.$id, `${schema} is missing schema metadata.`);
    }
    console.log(`Validated ${workflowResult.phaseCount} phases, ${workflowResult.gateCount} gates, ${capabilityResult.capabilityCount} capabilities, and 3 schemas.`);
    return;
  }

  if (command === "new") {
    const result = await createSession(options, workflow);
    console.log(`Created redacted onboarding session: ${result.destination}`);
    console.log(`Route: ${result.session.route}; platform: ${result.session.platform}; team size: ${result.session.teamSize}`);
    return;
  }

  if (command === "status") {
    assert(typeof options.session === "string", "--session is required.");
    const session = validateSession(workflow, await readJson(path.resolve(options.session)));
    const status = sessionSummary(workflow, session);
    console.log(`Route: ${session.route}; platform: ${session.platform}; device: ${session.deviceManagement}; seats: ${session.teamSize}`);
    console.log(`Gates: ${JSON.stringify(status.summary)}`);
    console.log(status.readyForHandover ? "Required gates complete." : `Next blockers:\n- ${status.blocking.join("\n- ")}`);
    if (status.optional.length > 0) console.log(`Optional decisions still open: ${status.optional.length}`);
    return;
  }

  if (command === "decide") {
    const session = await decide(options, workflow);
    const status = sessionSummary(workflow, session);
    console.log(`Recorded ${options.decision} for ${options.gate} by ${options["owner-role"]}.`);
    console.log(`Required blockers remaining: ${status.blocking.length}`);
    return;
  }

  if (command === "export") {
    const result = await exportHandover(options, workflow);
    console.log(`Exported redacted handover: ${result.destination}`);
    return;
  }

  if (command === "serve") {
    await serve(options);
    return;
  }

  throw new Error(`Unknown command: ${command}`);
}

if (process.argv[1] && path.resolve(process.argv[1]) === currentFile) {
  main().catch((error) => {
    console.error(`Error: ${error.message}`);
    process.exitCode = 1;
  });
}

export {
  buildGateRecords,
  createSession,
  decide,
  handoverRecord,
  main,
  secretOrIdentityReason,
  sessionSummary,
  validateCapabilities,
  validateSession,
  validateWorkflow
};
