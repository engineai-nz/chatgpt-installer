# Capability evidence

Last checked: **2 August 2026**.

Product interfaces and entitlements change. Recheck official documentation and
the customer's live account before every engagement. A dated documentation
claim does not prove that a particular customer is entitled to or has enabled a
feature.

## Verified official product facts

| Surface | Verified claim | Availability boundary | Official source |
|---|---|---|---|
| Windows desktop | OpenAI documents the desktop app and `winget install --id 9PLM9XGG6VKS -s msstore`. | Live OS, Store, policy, and package behavior still need machine verification. | [Windows app](https://learn.chatgpt.com/docs/windows/windows-app) |
| macOS desktop | OpenAI links its official ChatGPT download page for macOS and Windows. | This repository provides a guided handoff, not a silent macOS install. | [App setup](https://learn.chatgpt.com/docs/app) |
| Web | ChatGPT is available as a web surface. | Account and workspace must be verified live. | [Quickstart](https://learn.chatgpt.com/docs/quickstart) |
| ChatGPT Work | OpenAI documents ChatGPT Work as a larger work surface. | Check plan, region, rollout, device, and workspace policy. | [ChatGPT Work](https://learn.chatgpt.com/docs/get-started-with-work) |
| Projects | Projects organize related chats and context. | Live behavior and workspace policy can vary. | [Projects and chats](https://learn.chatgpt.com/docs/projects) |
| Permission modes | OpenAI says most work should start with Ask for approval. | Other modes require deliberate enablement and review. | [Permissions](https://learn.chatgpt.com/docs/permission-modes) |
| Computer Use | Documented for supported regions on macOS and Windows with ChatGPT Work and Codex. | Product, region, device, plugin, policy, system permission, and app approval all matter. | [Computer Use](https://learn.chatgpt.com/docs/computer-use) |
| Browser | Browser is a desktop-app surface, not a Codex CLI or IDE-extension surface. | Verify live availability. | [Browser](https://learn.chatgpt.com/docs/browser) |
| Chrome extension | Can operate in an existing signed-in Chrome profile and requests broad permissions. | Customer reviews profile and permissions; use only when needed. | [Chrome extension](https://learn.chatgpt.com/docs/chrome-extension) |
| Apps and connectors | Workspace administrators can govern connector-backed capabilities. | Every connector, scope, account, and revocation path is live-workspace dependent. | [Plugin controls](https://learn.chatgpt.com/docs/enterprise/apps-and-connectors) |

The machine-readable copy is [`config/capabilities.json`](../config/capabilities.json).

## Repository verification status

### Implemented and testable in this slice

- workflow and capability catalogue validation;
- session creation for fresh, existing, and web-only routes;
- customer-role enforcement on approval decisions;
- rejection of common secret, MFA, token, and email patterns in CLI notes;
- redacted handover export;
- macOS assessment routing through deterministic probe tests;
- macOS install approval and existing-install preservation tests;
- Windows script parsing and dry-run/existing-install smoke tests when Windows
  PowerShell is available;
- localhost-only operator console with no third-party assets or telemetry.

### Not yet proven by this repository

- a live fresh Windows installation on a clean supported device;
- a live fresh macOS install and recovery on real Apple hardware;
- a representative existing-install audit with real plugins and permissions;
- a managed-device distribution package approved by a customer IT team;
- live Browser, Chrome, Computer Use, connector, or workspace entitlement for a
  particular customer;
- a full multi-seat pilot, support load, or revocation drill;
- an unattended or self-serve deployment path.

Do not market the items above as verified until evidence is recorded.

## Architectural and operator research inputs

- [`engineai-nz/claude-installer`](https://github.com/engineai-nz/claude-installer)
  at commit `63cfa90a82e0c37d941d33b6a3af47a8032e658f`, inspected read-only on
  2 August 2026. Useful patterns: assess before install, separate readiness
  verdict, zero-dependency target scripts, redacted reports, preserve existing
  state, explicit phases, and verification after the installer exits.
- A completed small-business desktop-onboarding operator kit was used as
  internal research input. Only generic delivery lessons were carried forward:
  staged connectors, account/workspace identity checks, browser-profile checks,
  explicit Computer Use permissions, harmless read tests, recovery, handover,
  and the rule that a final installer line is not proof of operational
  readiness. No customer name, transcript identifier, account, screenshot,
  credential, system detail, or production data was copied into this public
  repository.

## Evidence update rule

When a product claim changes:

1. fetch the current official source;
2. update the dated catalogue claim and boundary;
3. update or add a routing/approval test when behavior changes;
4. record whether the result is documentation-only, machine-verified, or
   customer-entitled;
5. never convert one customer's live UI into a universal entitlement claim.
