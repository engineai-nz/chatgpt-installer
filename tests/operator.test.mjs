import assert from "node:assert/strict";
import { mkdtemp, readFile, rm } from "node:fs/promises";
import os from "node:os";
import path from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

import {
  buildGateRecords,
  createSession,
  decide,
  handoverRecord,
  secretOrIdentityReason,
  sessionSummary,
  validateCapabilities,
  validateSession,
  validateWorkflow
} from "../operator/cli.mjs";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const workflow = JSON.parse(await readFile(path.join(root, "config", "workflow.json"), "utf8"));
const capabilities = JSON.parse(await readFile(path.join(root, "config", "capabilities.json"), "utf8"));

test("workflow and capability catalogues validate", () => {
  assert.deepEqual(validateWorkflow(workflow), { phaseCount: 9, gateCount: 10 });
  assert.deepEqual(validateCapabilities(capabilities), { capabilityCount: 11 });
});

test("fresh customer-owned session requires software approval but not managed-device approval", () => {
  const gates = buildGateRecords(workflow, {
    route: "fresh",
    platform: "windows",
    deviceManagement: "customer-owned",
    teamSize: 1
  });
  assert.equal(gates["software-install"].state, "pending");
  assert.equal(gates["managed-device-it"].state, "not-applicable");
});

test("managed sessions activate the IT gate", () => {
  const gates = buildGateRecords(workflow, {
    route: "existing",
    platform: "windows",
    deviceManagement: "managed",
    teamSize: 5
  });
  assert.equal(gates["managed-device-it"].state, "pending");
  assert.equal(gates["software-install"].state, "not-applicable");
});

test("session creation, customer-owned decision, status, and redacted handover work", async () => {
  const temporary = await mkdtemp(path.join(os.tmpdir(), "engineai-chatgpt-session-"));
  process.env.ENGINEAI_ALLOW_EXTERNAL_SESSION_PATH = "1";
  try {
    const sessionPath = path.join(temporary, "session.json");
    const { session } = await createSession({
      route: "fresh",
      platform: "windows",
      "device-management": "customer-owned",
      "team-size": "3",
      output: sessionPath
    }, workflow);
    validateSession(workflow, session);
    assert.equal(session.teamSize, 3);

    const updated = await decide({
      session: sessionPath,
      gate: "software-install",
      decision: "approved",
      "owner-role": "device-owner",
      note: "Official Store route approved"
    }, workflow);
    assert.equal(updated.gates["software-install"].state, "approved");

    const status = sessionSummary(workflow, updated);
    assert.ok(status.blocking.some((label) => label.includes("bounded onboarding scope")));

    const handover = handoverRecord(workflow, updated);
    const handoverText = JSON.stringify(handover);
    assert.doesNotMatch(handoverText, /Official Store route approved/);
    assert.equal(handover.teamSize, 3);
    assert.ok(handover.openItems.length > 0);
  } finally {
    delete process.env.ENGINEAI_ALLOW_EXTERNAL_SESSION_PATH;
    await rm(temporary, { recursive: true, force: true });
  }
});

test("an operator role cannot approve a customer gate", async () => {
  const temporary = await mkdtemp(path.join(os.tmpdir(), "engineai-chatgpt-role-"));
  process.env.ENGINEAI_ALLOW_EXTERNAL_SESSION_PATH = "1";
  try {
    const sessionPath = path.join(temporary, "session.json");
    await createSession({
      route: "fresh",
      platform: "windows",
      "device-management": "customer-owned",
      "team-size": "1",
      output: sessionPath
    }, workflow);
    await assert.rejects(
      decide({
        session: sessionPath,
        gate: "software-install",
        decision: "approved",
        "owner-role": "engineai-operator"
      }, workflow),
      /must be decided by/
    );
  } finally {
    delete process.env.ENGINEAI_ALLOW_EXTERNAL_SESSION_PATH;
    await rm(temporary, { recursive: true, force: true });
  }
});

test("manually edited approval records cannot bypass customer ownership", async () => {
  const temporary = await mkdtemp(path.join(os.tmpdir(), "engineai-chatgpt-tamper-"));
  process.env.ENGINEAI_ALLOW_EXTERNAL_SESSION_PATH = "1";
  try {
    const sessionPath = path.join(temporary, "session.json");
    const { session } = await createSession({
      route: "fresh",
      platform: "windows",
      "device-management": "customer-owned",
      "team-size": "1",
      output: sessionPath
    }, workflow);
    session.gates["software-install"] = {
      state: "approved",
      ownerRole: null,
      decidedAt: new Date().toISOString(),
      note: ""
    };
    assert.throws(() => validateSession(workflow, session), /allowed customer owner role/);

    session.gates["software-install"].ownerRole = "engineai-operator";
    assert.throws(() => validateSession(workflow, session), /invalid owner role/);
  } finally {
    delete process.env.ENGINEAI_ALLOW_EXTERNAL_SESSION_PATH;
    await rm(temporary, { recursive: true, force: true });
  }
});

test("notes reject secrets, MFA-like codes, and account identifiers", () => {
  assert.match(secretOrIdentityReason("password=hunter2"), /secret-like/i);
  assert.match(secretOrIdentityReason("Code 123456"), /six-digit/i);
  assert.match(secretOrIdentityReason("owner@example.com"), /email/i);
  assert.match(secretOrIdentityReason("sk-exampletoken123456"), /token-like/i);
  assert.equal(secretOrIdentityReason("Official source approved by device owner"), null);
});

test("fresh route rejects a web-only platform", async () => {
  await assert.rejects(
    createSession({
      route: "fresh",
      platform: "web",
      "device-management": "customer-owned",
      "team-size": "1",
      output: path.join(root, "work", "invalid.json")
    }, workflow),
    /cannot use the web platform/
  );
});

test("operator console has no remote assets or identity text inputs", async () => {
  const html = await readFile(path.join(root, "operator", "index.html"), "utf8");
  const app = await readFile(path.join(root, "operator", "app.mjs"), "utf8");
  assert.doesNotMatch(html, /https?:\/\//);
  assert.doesNotMatch(html, /type="text"/);
  assert.match(app, /localStorage/);
  assert.match(app, /owner role before recording a decision/);
  assert.match(app, /\["approved", "declined", "deferred"\]\.includes\(decision\.value\)/);
});
