# Engine AI ChatGPT Installer

An approval-gated installer and operator system for repeatable ChatGPT Desktop,
web, ChatGPT Work, and Codex onboarding.

This repository is deliberately more than a software setup script. It combines
read-only machine assessment, safe fresh/existing-install routing, a customer
approval ledger, a live operator console, recovery guidance, capability
evidence, and staged team-rollout controls.

## Current product slice

The initial slice supports:

- read-only Windows and macOS preflight reports with no machine, user, account,
  file, or credential identifiers;
- a Windows fresh-install path using OpenAI's documented Microsoft Store ID;
- an existing-install path that preserves the current app and user state;
- a macOS handoff to OpenAI's official download page after explicit approval;
- web-only onboarding when a desktop install is unnecessary or blocked;
- a local operator console and CLI for customer-owned approval gates;
- readiness checks for Chrome, Browser, Computer Use, Codex, and connectors;
- recovery, handover, and a staged multi-seat rollout playbook.

It does **not** sign in, choose a workspace, approve OAuth, connect services,
grant operating-system permissions, enable Full access, purchase a plan, change
customer data, or run an unattended rollout.

## Quick start

### 1. Validate the repository

```bash
npm test
```

The project uses only Node.js built-ins at runtime. There are no package
dependencies to install.

### 2. Create an operator session

```bash
node operator/cli.mjs new \
  --route fresh \
  --platform windows \
  --device-management customer-owned \
  --team-size 1 \
  --output work/session.json

node operator/cli.mjs status --session work/session.json
```

Record a customer-owned decision:

```bash
node operator/cli.mjs decide \
  --session work/session.json \
  --gate software-install \
  --decision approved \
  --owner-role device-owner
```

The decision log accepts roles and bounded notes only. It rejects common secret
patterns and never asks for customer names, email addresses, passwords, MFA
codes, API keys, recovery codes, or account identifiers.

### 3. Open the live playbook

```bash
npm run playbook
```

Then open <http://127.0.0.1:4173>. Progress stays in that browser's local
storage and can be exported as a customer-safe JSON handover record.

### 4. Run machine preflight

Windows PowerShell:

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/engineai-nz/chatgpt-installer/main/installer/assess.ps1)))
```

macOS:

```bash
curl -fsSL https://raw.githubusercontent.com/engineai-nz/chatgpt-installer/main/installer/assess.sh | bash
```

Both scripts write only a redacted assessment report under
`~/.engineai-chatgpt-installer/assess/` unless an operator supplies another
output directory.

### 5. Fresh-install route

Assessment is always first. Installation requires a separate, visible approval
flag.

Windows:

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/engineai-nz/chatgpt-installer/main/installer/install.ps1))) -ApprovedInstall
```

macOS:

```bash
curl -fsSL https://raw.githubusercontent.com/engineai-nz/chatgpt-installer/main/installer/install.sh | bash -s -- --approved-install
```

On Windows, the approved path runs the official documented Store package
command. On macOS, it opens the official download page and leaves the app
installation to the customer. If ChatGPT is already detected, both paths stop
without reinstalling or changing current state.

For a managed device, do not run the install route until the customer's IT
administrator has approved it. Higher-assurance environments should download,
review, and run a pinned release rather than piping the current branch.

## Product boundaries

| Area | Initial support | Boundary |
|---|---|---|
| Windows assessment | Implemented | Read-only apart from the redacted report |
| Windows desktop install | Implemented, approval-gated | Live install not exercised by repository CI |
| Existing ChatGPT install | Implemented | Preserves app and user state |
| macOS assessment | Implemented | Automated tests use probe overrides; real-device pilot remains open |
| macOS desktop install | Operator-guided | Official download handoff, not a silent installer |
| Web / Work / Projects | Operator-guided | Verify the live account and workspace |
| Codex | Operator-guided | Only when local or technical work is in scope |
| Browser / Chrome / Computer Use | Operator-guided | Plan, region, rollout, device, and policy dependent |
| Connectors | Approval ledger only | Customer performs OAuth and reviews scopes |
| Team rollout | Staged playbook | No remote or unattended deployment |

See [capability evidence](docs/capability-evidence.md) for source dates and
what is verified versus conditional.

## Repository map

```text
config/       Product capability evidence and the onboarding workflow
docs/         Architecture, operator, security, recovery, and rollout guidance
installer/    Zero-dependency Windows and macOS assessment/install entry points
operator/     Local approval-ledger CLI and browser console
schemas/      Stable JSON contracts for reports and session records
tests/        Node, shell, and PowerShell verification
tasks/        Current delivery state and durable lessons
```

## Safety contract

- The customer owns every account, permission, purchase, connector, and
  consequential action.
- The operator never enters or stores credentials, MFA codes, recovery codes,
  API keys, or payment details.
- Structured connectors are preferred over visual browser or desktop control.
- `Ask for approval` is the default. Full access is not part of baseline
  onboarding.
- One connector and one harmless read test at a time.
- Production writes, migrations, deletes, sends, purchases, and broad
  permissions require a separate customer decision outside the installer.
- A script exit code is not proof of readiness; app launch, identity, smallest
  required permission, harmless test, recovery, and handover must all be
  checked.

## Documentation

- [Operator runbook](docs/operator-runbook.md)
- [Architecture and trust boundaries](docs/architecture.md)
- [Security and privacy](docs/security-and-privacy.md)
- [Staged team rollout](docs/team-rollout.md)
- [Customer prerequisites](docs/prerequisites.md)
- [Capability evidence](docs/capability-evidence.md)

## Status and licence

This is an operator-supervised pilot foundation. Fresh Windows, fresh macOS,
brownfield, managed-device, rollback, and multi-seat pilot evidence must be
recorded before calling it self-serve or unattended.

No licence has been selected yet. Public source availability does not itself
grant reuse rights.
