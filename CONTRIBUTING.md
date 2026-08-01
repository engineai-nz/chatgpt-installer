# Contributing

Keep changes small, reviewable, and safe for a public installer repository.

1. Read `AGENTS.md` and the security boundary before editing.
2. Keep customer and prospect information out of all artifacts.
3. Preserve blocking customer-owned approval gates.
4. Add dated official evidence for product claims.
5. Keep target-machine scripts compatible with Windows PowerShell 5.1 and
   macOS system Bash.
6. Run `npm test` and `npm run check`.
7. State which paths were actually run on a real device and which used probes,
   mocks, dry-run, parsing, or documentation evidence only.

Do not add dependencies without explaining the supply-chain, customer-machine,
and offline implications in the pull request.
