# Repository operating rules

## Safety

- Treat this as an operator-led customer onboarding product, not an unattended
  deployment tool.
- Never add credentials, tokens, MFA data, account identifiers, customer names,
  prospect names, transcript identifiers, or machine identifiers to code,
  fixtures, examples, reports, or documentation.
- Customer-owned approval gates must remain blocking. Do not add bypasses or
  make approval implicit.
- Assessment may write only its redacted report. All other assessment behavior
  is read-only.
- Existing installations and configuration are preserved by default.
- Product capabilities that can vary must retain an explicit conditional label
  and a dated official source.

## Implementation

- Keep target-machine scripts dependency-free: Windows PowerShell 5.1 and the
  macOS system Bash are the compatibility floors.
- Keep the operator runtime dependency-free and compatible with Node.js 20+.
- Add or update tests for every routing, approval, schema, or installer change.
- Run `npm test` and `npm run check` before committing.
- Use `tasks/todo.md` for live product gaps and `tasks/lessons.md` only for
  durable patterns that prevent repeat mistakes.
