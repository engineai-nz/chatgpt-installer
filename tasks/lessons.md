# Durable lessons

## 2026-08-02 — Separate capability evidence from entitlement
**What happened:** OpenAI documents several useful onboarding surfaces, but
availability can still vary by plan, region, rollout, device, and workspace
policy.
**Better approach:** Store a dated official claim and an explicit availability
boundary separately, then verify the customer's live product at engagement
time.

## 2026-08-02 — Installer success is not onboarding success
**What happened:** Prior operator evidence showed that a script can reach its
final phase while app launch, environment refresh, identity, permissions, and
connectors still need work.
**Better approach:** Treat install exit as one signal inside a larger completion
test covering launch, identity, smallest permission, harmless proof, recovery,
and handover.

## 2026-08-02 — Preserve brownfield state by default
**What happened:** Existing apps, accounts, browser profiles, plugins,
connectors, and permissions can encode customer decisions the installer does
not own.
**Better approach:** Detect and stop on an existing install; audit it before any
repair, reinstall, reset, or revocation.
