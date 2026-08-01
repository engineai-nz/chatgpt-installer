# Architecture and trust boundaries

## Product shape

The system has four deliberately separate parts:

1. **Evidence catalogue** — dated official product claims and explicit
   conditional boundaries.
2. **Machine entry points** — dependency-free, redacted assessment plus a
   separately approved install route.
3. **Operator workflow** — one data-driven phase and gate model exposed through
   both the CLI and browser console.
4. **Handover record** — a customer-safe export containing roles, decision
   states, route, platform, seat count, and open items only.

```mermaid
flowchart LR
  E["Official product evidence"] --> C["Capability catalogue"]
  W["Workflow definition"] --> O["Local operator console and CLI"]
  A["Read-only machine assessment"] --> R["Redacted assessment report"]
  R --> O
  C --> O
  O --> G{"Customer-owned gate"}
  G -->|declined or missing| S["Stop or defer"]
  G -->|approved| I["Official install or guided product step"]
  I --> V["Harmless verification"]
  V --> H["Recovery and redacted handover"]
```

## Trust boundaries

### Boundary 1: repository to customer machine

Assessment is read-only except for its report directory. The report has an
allowlist schema and excludes:

- machine, user, domain, organisation, and account names;
- file paths and filenames;
- IP, MAC, serial, tenant, and device identifiers;
- environment-variable values;
- browser history, cookies, ChatGPT data, prompts, and configuration contents;
- credentials, MFA, recovery codes, API keys, tokens, and payment data.

For higher-assurance or managed environments, the customer should download and
review a pinned release. Piping the current branch is a convenience path, not a
managed-enterprise control.

### Boundary 2: assessment to install

Assessment never authorises installation. Fresh-install entry points require a
separate flag:

- Windows: `-ApprovedInstall`
- macOS: `--approved-install`

Existing installations are a stop-and-preserve route. The installer does not
repair, overwrite, uninstall, reconnect, or reset them.

### Boundary 3: operator to customer identity

The customer enters passwords, MFA, recovery codes, administrator credentials,
OAuth selections, and payment details privately. The operator verifies the
displayed account and workspace but does not record their identifiers in the
tool.

### Boundary 4: product access to customer data

Every connector, local folder, browser profile, site, desktop app, system
permission, and write capability is a separate customer decision. The baseline
is one named source, one harmless read, and no production write.

### Boundary 5: pilot to team rollout

A completed single-seat onboarding does not authorise bulk deployment. Each
wave has independent IT, workspace-policy, support-capacity, workflow, and exit
criteria. See [team rollout](team-rollout.md).

## Data contracts

- [`assessment.schema.json`](../schemas/assessment.schema.json) — machine report.
- [`session.schema.json`](../schemas/session.schema.json) — local operator
  decision ledger.
- [`handover.schema.json`](../schemas/handover.schema.json) — redacted export.

The browser console stores its session only in local storage. The CLI writes to
an operator-selected repository path by default with owner-only file mode on
systems that support it. Neither surface transmits telemetry.

## Why the workflow is data-driven

One workflow definition prevents the CLI, HTML playbook, and documentation from
silently inventing different approval sequences. A capability catalogue keeps
product facts separate from the onboarding policy. This makes product changes a
dated evidence update, while customer safety remains a stable workflow rule.

## Version-one decisions

- Windows is the first automated desktop-install target because OpenAI
  documents a stable Microsoft Store ID and `winget` command.
- macOS is a customer-completed official-download handoff until clean-device
  installation and recovery are proven on real hardware.
- No connector is automatically installed or authenticated.
- No full-access, background-control, locked-use, or persistent broad browser
  permission is enabled by the baseline.
- No remote/unattended or fleet-management mechanism is included.
- Runtime code has no third-party package dependency.
