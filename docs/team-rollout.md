# Staged team rollout

This model is suitable for a future small-business or approximately 75-seat
deployment. It is a planning pattern, not authority to access a customer
workspace or deploy to staff.

## Rollout shape

| Stage | Seats | Purpose | Exit evidence |
|---|---:|---|---|
| 0. Control design | 0 | Sponsor, IT, workspace policy, support, data owners, success measures, and exclusions | Signed control and support plan |
| 1. Champion pilot | 5 | Prove install routes, identity, one or two workflows, recovery, and adoption coaching | All critical gates pass; no unresolved security incident |
| 2. First team wave | 15 | Test repeatability across roles and ordinary managed-device friction | At least 80% onboarding completion; support load within capacity |
| 3. Department wave | 25 | Prove workspace administration, connector policy, reporting, and manager coaching | Approved workflow evidence and revocation drill |
| 4. Remaining wave | 30 | Complete rollout without lowering the control floor | Handover accepted and open items owned |

Total: 75 seats. Change wave sizes when IT capacity, device mix, or workflow
risk says to; do not preserve the numbers at the expense of safe evidence.

## Stage 0 decisions

The customer owns:

- product and plan choice;
- workspace creation and administrator roles;
- licence purchase and seat allocation;
- device-management distribution method;
- data retention, residency, connector, plugin, memory, and sharing policy;
- approved use cases and prohibited data;
- support, incident, offboarding, and revocation processes;
- staff communications and training participation.

Engine AI can facilitate and document these decisions but must not infer them.

## Pilot cohort

Choose five people who represent different real conditions rather than five
technical enthusiasts:

- one sponsor or manager;
- two daily workflow users;
- one user with a managed or constrained device;
- one support or operations representative.

Use low-risk, high-frequency workflows. Keep email draft-only, files read/copy
first, and all production-system writes out of the initial pilot.

## Per-wave gate

Do not start the next wave until:

- install and existing-install routes have no unexplained failure;
- the correct identity/workspace is consistently verified;
- Ask for approval remains the baseline;
- connector and browser controls match workspace policy;
- every enabled access path has a tested revocation route;
- the customer support owner can handle the measured ticket volume;
- at least one workflow has an owner, acceptance test, and safe failure path;
- open incidents and high-risk gaps are closed or explicitly accepted by the
  customer sponsor and IT owner.

## Metrics

Record only aggregated, customer-approved metrics:

- invite accepted;
- desktop, existing, or web-only route complete;
- identity verified;
- baseline permission set;
- first workflow accepted;
- training complete;
- support contact count by category;
- revocation drill passed;
- active use at the agreed check-in.

Do not collect prompt content, personal productivity surveillance, browser
history, customer document content, or individual performance rankings through
this installer.

## Pause and rollback triggers

Pause the wave for:

- wrong-workspace or identity confusion;
- unexpected customer-data exposure;
- permissions broader than approved;
- unsupported plan, region, device, or policy behavior;
- managed-device block or packaging failure;
- repeated install/recovery failure;
- support volume above agreed capacity;
- staff unable to stop or revoke the enabled capability.

Rollback means stop expansion, revoke the affected access, preserve customer
files, document the gap, and return to the last proven stage. It does not mean
mass deletion of product data or local files.

## Handover

Close the rollout only when customer owners have:

- a seat and administrator ownership record;
- approved workspace and connector policy;
- staff onboarding and offboarding procedures;
- support and incident contacts;
- recovery and revocation instructions;
- open-item owners and dates;
- an agreed adoption review.
