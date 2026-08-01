# Security and privacy

## Operating principle

The installer helps the customer make and verify decisions. It does not become
the customer, hold their identity, or silently broaden access.

## Threats this foundation addresses

| Threat | Control |
|---|---|
| Accidental reinstall or state loss | Existing app detection stops and preserves state. |
| Install without authority | Separate approval flag and customer-owned gate. |
| Managed-device policy bypass | Domain/MDM signal produces `managed-review` and a block. |
| Secret collection | No credential fields; CLI rejects common token, code, email, and secret patterns. |
| Sensitive assessment report | Schema allowlist; no names, paths, accounts, files, environment values, or identifiers. |
| Broad local access | Ask for approval and exact-folder gate. |
| Browser session exposure | Built-in Browser first; Chrome only for an approved existing profile. |
| Connector overreach | One connector, named scopes, harmless read, documented revocation. |
| Production mutation | Writes, sends, deletes, purchases, migrations, and production changes are outside baseline. |
| Product drift | Dated official evidence plus live pre-engagement recheck. |
| Premature fleet rollout | Independent staged-wave criteria and stop rules. |

## Secret and identity policy

Never place any of these in the repository, assessment, session ledger,
handover, issue, pull request, screenshot, log, or support message:

- passwords, passcodes, MFA values, recovery codes, private keys, tokens, API
  keys, browser cookies, or session links;
- payment details or billing credentials;
- customer, prospect, staff, account, tenant, domain, workspace, machine, or
  device identifiers;
- customer file paths, filenames, prompt history, document content, browser
  history, or connector data.

The CLI's note filter is a backstop, not a data-loss-prevention system. Keep
notes role-based and generic.

## Assessment allowlist

The report may contain only:

- schema and tool version;
- UTC generation time;
- platform;
- verdict and recommended route;
- fixed finding IDs;
- bounded generic messages and remediation text.

Hardware values are coarse capacity facts only. Management detection is a
boolean and never includes provider, domain, UPN, organisation, or tenant.

## Install-source integrity

The Windows route uses the package ID and command documented by OpenAI. The
macOS route opens OpenAI's official download page. Do not add mirrors, rehosted
installers, embedded credentials, `ExecutionPolicy` changes, antivirus
exclusions, policy bypasses, or unpinned third-party bootstrap code.

Before a managed or high-assurance engagement:

1. use a tagged release or reviewed commit;
2. let the customer IT process inspect and distribute it;
3. verify hashes or package controls according to customer policy;
4. preserve logs only in the customer-approved location;
5. do not pipe the moving branch directly into a privileged shell.

## Browser and desktop control

Visual control can expose more than the current task. Keep unrelated windows
closed, use public/disposable test data, review every prompt, and stop on any
unexpected account or app. On Windows, Computer Use takes foreground input. On
macOS, Screen Recording and Accessibility are separate permissions. Revoke
them when the capability is removed.

## Recovery

Recovery is customer-approved and least destructive:

1. stop the agent action;
2. return to Ask for approval;
3. disconnect the specific connector or permission;
4. detach the local folder or browser profile;
5. revoke OS permissions;
6. uninstall only when the device owner requests it;
7. do not delete customer files, projects, prompts, or data as an installer
   rollback mechanism.

## Reporting a vulnerability

Do not open a public issue containing sensitive details. Contact Engine AI
through an approved private channel and include only the minimum reproduction
information. Remove customer data and secrets before sharing any report.
