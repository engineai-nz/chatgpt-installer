const storageKey = "engineai-chatgpt-onboarding-v1";

const [workflow, capabilities] = await Promise.all([
  fetch("/config/workflow.json", { cache: "no-store" }).then(requireOk).then((response) => response.json()),
  fetch("/config/capabilities.json", { cache: "no-store" }).then(requireOk).then((response) => response.json())
]);

function requireOk(response) {
  if (!response.ok) throw new Error(`Could not load ${response.url}`);
  return response;
}

const controls = {
  route: document.querySelector("#route-select"),
  platform: document.querySelector("#platform-select"),
  deviceManagement: document.querySelector("#device-select"),
  teamSize: document.querySelector("#team-size"),
  phaseList: document.querySelector("#phase-list"),
  navList: document.querySelector("#phase-nav-list"),
  progressLabel: document.querySelector("#progress-label"),
  blockerLabel: document.querySelector("#blocker-label"),
  progressBar: document.querySelector("#progress-bar"),
  capabilityList: document.querySelector("#capability-list"),
  evidenceDate: document.querySelector("#evidence-date")
};

let state = loadState();
normaliseState();
syncControls();
render();

for (const [key, control] of Object.entries({
  route: controls.route,
  platform: controls.platform,
  deviceManagement: controls.deviceManagement,
  teamSize: controls.teamSize
})) {
  control.addEventListener("change", () => {
    if (key === "teamSize") {
      state.teamSize = Math.max(1, Math.min(10000, Number.parseInt(control.value || "1", 10)));
    } else {
      state[key] = control.value;
    }
    if (state.platform === "web") state.route = "web-only";
    if (state.route === "fresh" && state.platform === "web") state.platform = "windows";
    normaliseState();
    syncControls();
    saveAndRender();
  });
}

document.querySelector("#reset-button").addEventListener("click", () => {
  if (!window.confirm("Reset all local checklist and approval progress?")) return;
  localStorage.removeItem(storageKey);
  state = defaultState();
  normaliseState();
  syncControls();
  saveAndRender();
});

document.querySelector("#export-button").addEventListener("click", () => {
  const status = calculateStatus();
  const record = {
    schemaVersion: "1.0",
    exportedAt: new Date().toISOString(),
    route: state.route,
    platform: state.platform,
    deviceManagement: state.deviceManagement,
    teamSize: state.teamSize,
    gateSummary: status.summary,
    openItems: status.openItems
  };
  downloadJson(`chatgpt-onboarding-handover-${new Date().toISOString().slice(0, 10)}.json`, record);
});

function defaultState() {
  return {
    route: "fresh",
    platform: "windows",
    deviceManagement: "customer-owned",
    teamSize: 1,
    tasks: {},
    gates: {}
  };
}

function loadState() {
  try {
    const saved = JSON.parse(localStorage.getItem(storageKey));
    return saved && typeof saved === "object" ? { ...defaultState(), ...saved } : defaultState();
  } catch {
    return defaultState();
  }
}

function normaliseState() {
  if (!workflow.routes.includes(state.route)) state.route = "fresh";
  if (!workflow.platforms.includes(state.platform)) state.platform = "windows";
  if (!workflow.deviceManagement.includes(state.deviceManagement)) state.deviceManagement = "unknown";
  state.teamSize = Math.max(1, Math.min(10000, Number.parseInt(state.teamSize || 1, 10)));
  state.tasks ??= {};
  state.gates ??= {};

  for (const phase of workflow.phases) {
    phase.tasks.forEach((_, index) => {
      state.tasks[`${phase.id}.${index}`] ??= false;
    });
    for (const gate of phase.gates) {
      const saved = state.gates[gate.id];
      if (!saved || typeof saved !== "object") {
        state.gates[gate.id] = { state: "pending", ownerRole: "" };
      }
      const record = state.gates[gate.id];
      const validStates = ["pending", "approved", "declined", "deferred", "not-applicable"];
      if (!validStates.includes(record.state)) record.state = "pending";
      if (record.ownerRole && !gate.ownerRoles.includes(record.ownerRole)) record.ownerRole = "";
      if (!gateApplies(phase, gate)) {
        state.gates[gate.id] = { state: "not-applicable", ownerRole: "" };
      } else if (record.state === "not-applicable" || (["approved", "declined", "deferred"].includes(record.state) && !record.ownerRole)) {
        state.gates[gate.id] = { state: "pending", ownerRole: "" };
      }
    }
  }
}

function syncControls() {
  controls.route.value = state.route;
  controls.platform.value = state.platform;
  controls.deviceManagement.value = state.deviceManagement;
  controls.teamSize.value = String(state.teamSize);
}

function saveAndRender() {
  localStorage.setItem(storageKey, JSON.stringify(state));
  render();
}

function phaseApplies(phase) {
  return !phase.appliesToRoutes || phase.appliesToRoutes.includes(state.route);
}

function matchesCondition(condition = {}) {
  return Object.entries(condition).every(([key, values]) => values.includes(state[key]));
}

function gateApplies(phase, gate) {
  if (!phaseApplies(phase)) return false;
  if (gate.requiredWhen) return matchesCondition(gate.requiredWhen);
  return true;
}

function gateRequired(gate) {
  return gate.required === true || Boolean(gate.requiredWhen && matchesCondition(gate.requiredWhen));
}

function phaseComplete(phase) {
  if (!phaseApplies(phase)) return false;
  const tasksComplete = phase.tasks.every((_, index) => state.tasks[`${phase.id}.${index}`]);
  const gatesComplete = phase.gates.every((gate) => {
    if (!gateApplies(phase, gate) || !gateRequired(gate)) return true;
    return state.gates[gate.id].state === "approved";
  });
  return tasksComplete && gatesComplete;
}

function render() {
  normaliseState();
  renderWorkflow();
  renderCapabilities();
  updateProgress();
}

function renderWorkflow() {
  controls.phaseList.replaceChildren();
  controls.navList.replaceChildren();

  workflow.phases.forEach((phase, phaseIndex) => {
    const complete = phaseComplete(phase);
    const applicable = phaseApplies(phase);
    const navItem = document.createElement("li");
    if (complete) navItem.classList.add("complete");
    const navLink = document.createElement("a");
    navLink.href = `#phase-${phase.id}`;
    navLink.textContent = `${phaseIndex + 1}. ${phase.title}`;
    navItem.append(navLink);
    controls.navList.append(navItem);

    const card = element("article", "phase-card");
    card.id = `phase-${phase.id}`;
    if (!applicable) card.classList.add("is-hidden");

    const header = element("div", "phase-head");
    const number = element("span", "phase-number", String(phaseIndex + 1));
    const headingCopy = document.createElement("div");
    headingCopy.append(element("h2", "", phase.title), element("p", "", phase.purpose));
    const phaseState = element("span", `phase-state${complete ? " complete" : ""}`, complete ? "Complete" : "In progress");
    header.append(number, headingCopy, phaseState);
    card.append(header);

    const tasks = element("ul", "task-list");
    phase.tasks.forEach((task, taskIndex) => {
      const taskId = `${phase.id}.${taskIndex}`;
      const row = element("li", "task-row");
      const checkbox = document.createElement("input");
      checkbox.type = "checkbox";
      checkbox.checked = Boolean(state.tasks[taskId]);
      checkbox.id = `task-${taskId}`;
      checkbox.addEventListener("change", () => {
        state.tasks[taskId] = checkbox.checked;
        saveAndRender();
      });
      const label = document.createElement("label");
      label.htmlFor = checkbox.id;
      label.textContent = task;
      row.append(checkbox, label);
      tasks.append(row);
    });
    card.append(tasks);

    if (phase.gates.length > 0) {
      const gateSection = element("section", "gate-section");
      gateSection.append(element("h3", "", "Customer-owned approval gates"));
      const gateList = element("div", "gate-list");
      for (const gate of phase.gates) gateList.append(renderGate(phase, gate));
      gateSection.append(gateList);
      card.append(gateSection);
    }

    controls.phaseList.append(card);
  });
}

function renderGate(phase, gate) {
  const applicable = gateApplies(phase, gate);
  const required = applicable && gateRequired(gate);
  const record = state.gates[gate.id];
  const row = element("div", `gate-row${applicable ? "" : " not-applicable"}`);
  const copy = element("div", "gate-copy");
  copy.append(
    element("strong", "", gate.label),
    element("span", "", applicable ? `${required ? "Required" : "Optional"} · owner must be one of the listed customer roles` : "Not applicable to this route")
  );

  const owner = document.createElement("select");
  owner.setAttribute("aria-label", `${gate.label} owner role`);
  owner.disabled = !applicable;
  owner.append(new Option("Select owner role", ""));
  for (const role of gate.ownerRoles) owner.append(new Option(role.replaceAll("-", " "), role));
  owner.value = record.ownerRole;
  owner.addEventListener("change", () => {
    record.ownerRole = owner.value;
    if (!owner.value && record.state === "approved") record.state = "pending";
    saveAndRender();
  });

  const decision = document.createElement("select");
  decision.setAttribute("aria-label", `${gate.label} decision`);
  decision.disabled = !applicable;
  const options = applicable
    ? [["Pending", "pending"], ["Approved", "approved"], ["Declined", "declined"], ["Deferred", "deferred"]]
    : [["Not applicable", "not-applicable"]];
  for (const [label, value] of options) decision.append(new Option(label, value));
  decision.value = applicable ? record.state : "not-applicable";
  decision.addEventListener("change", () => {
    if (["approved", "declined", "deferred"].includes(decision.value) && !record.ownerRole) {
      window.alert("Select the customer owner role before recording a decision.");
      decision.value = record.state;
      return;
    }
    record.state = decision.value;
    saveAndRender();
  });

  row.append(copy, owner, decision);
  return row;
}

function renderCapabilities() {
  controls.evidenceDate.textContent = `Official docs checked ${capabilities.verifiedAt}`;
  controls.capabilityList.replaceChildren();
  for (const capability of capabilities.capabilities) {
    const card = element("article", "capability-card");
    card.append(
      element("h3", "", capability.label),
      element("span", `tag ${capability.availability}`, capability.availability),
      element("p", "", capability.claim)
    );
    const link = document.createElement("a");
    link.href = capability.source;
    link.target = "_blank";
    link.rel = "noreferrer";
    link.textContent = "Open official source ↗";
    card.append(link);
    controls.capabilityList.append(card);
  }
}

function calculateStatus() {
  const summary = { approved: 0, declined: 0, deferred: 0, pending: 0, "not-applicable": 0 };
  const openItems = [];
  let requiredTotal = 0;
  let requiredApproved = 0;
  let taskTotal = 0;
  let tasksComplete = 0;

  for (const phase of workflow.phases) {
    if (!phaseApplies(phase)) continue;
    phase.tasks.forEach((_, index) => {
      taskTotal += 1;
      if (state.tasks[`${phase.id}.${index}`]) tasksComplete += 1;
    });
    for (const gate of phase.gates) {
      const record = state.gates[gate.id];
      summary[record.state] += 1;
      if (!gateApplies(phase, gate)) continue;
      if (gateRequired(gate)) {
        requiredTotal += 1;
        if (record.state === "approved") requiredApproved += 1;
        else openItems.push(`${gate.label}: ${record.state}`);
      } else if (["pending", "declined", "deferred"].includes(record.state)) {
        openItems.push(`${gate.label}: ${record.state}`);
      }
    }
  }

  const total = taskTotal + requiredTotal;
  const complete = tasksComplete + requiredApproved;
  return { summary, openItems, percent: total === 0 ? 0 : Math.round((complete / total) * 100), requiredOpen: requiredTotal - requiredApproved };
}

function updateProgress() {
  const status = calculateStatus();
  controls.progressLabel.textContent = `${status.percent}% complete`;
  controls.blockerLabel.textContent = status.requiredOpen === 0 ? "Required gates are complete" : `${status.requiredOpen} required gate${status.requiredOpen === 1 ? "" : "s"} still open`;
  controls.progressBar.style.width = `${status.percent}%`;
}

function element(tag, className = "", text = "") {
  const node = document.createElement(tag);
  if (className) node.className = className;
  if (text) node.textContent = text;
  return node;
}

function downloadJson(filename, value) {
  const blob = new Blob([`${JSON.stringify(value, null, 2)}\n`], { type: "application/json" });
  const url = URL.createObjectURL(blob);
  const link = document.createElement("a");
  link.href = url;
  link.download = filename;
  link.click();
  URL.revokeObjectURL(url);
}
