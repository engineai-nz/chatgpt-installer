# Operator runbook

Use this for one small-business seat or one controlled pilot seat. For a team,
repeat the same evidence and approval floor inside the staged rollout model.

## Evidence labels

| Label | Meaning |
|---|---|
| Repository verified | Implemented and covered by repository checks. |
| Official docs verified | Confirmed in a dated OpenAI source. |
| Live verification required | Must be checked in the customer's current app or workspace. |
| Customer approval | Stop until the named customer role decides. |
| Pilot evidence required | Designed, but not yet proven on the named real-device path. |

## 1. Scope and ownership

Before screen sharing or running any command:

1. Name one useful first outcome and one source of truth.
2. Choose `fresh`, `existing`, or `web-only` provisionally.
3. Identify owners by role: sponsor, device owner, account owner, IT
   administrator when applicable, data owner, and workflow owner.
4. Confirm the operator will not receive or record passwords, MFA codes,
   recovery codes, tokens, account identifiers, or payment details.
5. State the stop conditions: managed device without IT approval, wrong account,
   unexpected scope, production data, missing owner, or unclear entitlement.
6. Start a redacted session in the local console or CLI.

## 2. Machine preflight

Run the platform assessment before any install. Review every block and warning
with the customer.

The report intentionally answers only:

- platform and architecture;
- Engine AI's memory and disk onboarding floors;
- management signal;
- whether ChatGPT Desktop and Chrome appear installed;
- whether the documented Windows installer route is available;
- fresh, existing, web-only, or managed-review recommendation.

A management signal is a stop, not an invitation to work around policy. A
missing local app can become web-only if that is the smallest suitable surface.

## 3. Choose the route

### Fresh Windows desktop

1. Show the device owner or IT administrator the official Store source and
   package ID.
2. Record the `software-install` gate.
3. Run the install entry point with `-ApprovedInstall`.
4. If `winget` returns an error, stop at the first error. Do not rerun blindly.
5. Open ChatGPT manually from the Start menu.
6. Do not mark installation complete until the app opens normally.

### Fresh macOS desktop

1. Show the customer OpenAI's official download page.
2. Record the `software-install` gate.
3. Run the macOS handoff with `--approved-install` or open the official page
   directly.
4. The customer completes the download and application install.
5. Open ChatGPT manually from Applications.

This is an operator-guided route, not a silent macOS installer. Real-device
fresh-install and recovery evidence remains required.

### Existing desktop install

Do not reinstall first. Verify:

- the app opens normally;
- pending update or restart state;
- the displayed account and workspace;
- existing projects, local folders, plugins, connectors, browser extensions,
  persistent approvals, and Full access visibility;
- any previous remote-support, background, or scheduled behavior;
- how every existing access path can be revoked.

Record warnings and ask before changing anything. An unfamiliar state belongs
to the account owner or IT administrator, not the operator.

### Web only

Use web-only when local files, developer tools, Computer Use, and desktop apps
are not required, or when device installation is blocked. Verify `chatgpt.com`,
the account/workspace, and one harmless chat. Do not imply that web projects
automatically have access to local folders.

## 4. Identity and workspace

1. The customer signs in and completes MFA privately.
2. Read back the displayed account and workspace for customer confirmation; do
   not put the identifier into the session record.
3. Verify the same selected identity on desktop, web, and mobile only when those
   surfaces are in scope.
4. Use a unique harmless chat to check continuity.
5. If history differs, compare identity and workspace before diagnosing sync or
   data loss.
6. Any plan change, credit purchase, billing action, or workspace switch is a
   separate customer decision.

## 5. Permissions and Codex

Start with **Ask for approval**. Do not enable Full access as a default.

Use Codex only when the approved outcome requires local folders, code, project
tools, or technical workflows. Attach the narrowest folder containing the
approved work. Explain that local work can read and modify files subject to the
selected permissions.

Verify developer tools only when the workflow requires them. Windows-native and
WSL environments have separate paths, homes, auth, and runtime behavior. Record
which environment owns the work and verify it directly.

## 6. Browser and Computer Use

Prefer a structured connector when it can safely meet the need.

### Built-in Browser

Treat Browser as a separate profile from the customer's ordinary browser. Use a
public, signed-out, read-only test first. Approve only the current site or
action.

### Chrome extension

Use Chrome only when the task genuinely needs the customer's existing signed-in
profile. Confirm the exact profile. The customer reviews the extension's broad
permissions and decides. Avoid all-sites or persistent access during baseline
onboarding.

### Computer Use

Check the live product, plan, supported region, device, workspace policy, and
plugin state.

- macOS Screen Recording and Accessibility are separate system decisions.
- Windows Computer Use controls the active desktop; keep the target visible and
  expect foreground input to move.
- System permission does not equal app approval.
- Run one public or disposable read-only test with a one-time approval.
- Stop immediately if the wrong app, account, profile, site, or record opens.

Locked use, background control, browser developer access, and persistent app
access are outside the baseline.

## 7. Safe connectors

One connector at a time:

1. Name the workflow that requires it.
2. Confirm the provider account and data owner verbally.
3. Record the `connector-access` gate for the first connector proof.
4. The customer starts OAuth, signs in, completes MFA, and reviews every scope.
5. Explain visible read, create, edit, send, delete, or manage capability.
6. Run one customer-selected harmless read.
7. Record how the customer can revoke it.
8. Keep writes deferred until a named sandbox/copy and separate approval exist.

The initial ledger records one connector proof per session. If another connector
is needed, create a separate redacted session record or use the customer's
approved access register. Do not reuse one approval across multiple connectors.

Email begins summary- and draft-first. Calendar begins with a read-only time
window. File access begins with one named folder and one non-sensitive file.
Accounting, payroll, CRM, production workbooks, migrations, and broad drives
remain outside baseline onboarding.

## 8. First valuable workflow

Choose one reviewable workflow, such as:

- summarise and draft a reply without sending;
- find and compare named source files without moving them;
- copy invoice or costing data into a disposable duplicate without posting to a
  production system.

Use the prompt frame: **outcome, source, constraints, review point**. The
workflow owner reviews names, dates, money, commitments, recipients, formulas,
tax, totals, and source versions. Accept the result or record one gap and one
next action.

## 9. Recovery and handover

Show the customer how to:

- stop the current action;
- switch back to Ask for approval;
- detach a local folder;
- revoke each connector and browser/site permission;
- remove Chrome or Computer Use access;
- revoke macOS Screen Recording and Accessibility when no longer needed;
- uninstall the app only through customer-approved OS controls;
- keep local project files and customer data untouched during recovery.

End remote support. Confirm the operator retained no access or secrets. Export
the redacted handover, assign each open item to a role, and set the support and
follow-up route.

## Completion test

Onboarding is complete only when:

- the selected surface opens under the customer-confirmed identity;
- required gates are approved by the correct customer roles;
- every enabled access path has a harmless proof and a revocation path;
- one first workflow is accepted or explicitly parked;
- no purchase, credential, broad permission, production write, migration,
  delete, or send was assumed;
- recovery and follow-up are clear.

A successful installer exit is only one intermediate signal.
