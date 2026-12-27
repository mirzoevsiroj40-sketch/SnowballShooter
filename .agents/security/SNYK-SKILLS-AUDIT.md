# Snyk skill-scan review

## Report provenance

The PR #51 description records that a Snyk skill audit marked
`.agents/skills/ponytail-audit/SKILL.md` as **High** and several Ponytail/Addy skills as
**Medium**. The repository does not contain the Snyk JSON/SARIF export, scan ID, rule ID,
affected-line details, scanner version, or the exact command used. Therefore the original
High finding cannot be reproduced or attributed to a specific rule from the repository
alone. It must not be represented as a confirmed dependency CVE or as a cleared alert.

## Manual review of the named High finding

- `ponytail-audit/SKILL.md` is Markdown instruction text, not an executable package or
  runtime dependency. Its declared workflow is a one-shot, read-only repository audit and
  explicitly says it changes no code.
- `ponytail-task-to-pr/SKILL.md` is marked `disable-model-invocation: true`; its documented
  workflow requires the user's go before pushing a branch, opening a PR, or publishing
  reviews.
- The PR #51 file list contains no Ponytail lifecycle hook or hook configuration files.
  The PR description also records that upstream lifecycle hooks were not installed or
  enabled.
- The skill text does describe shell and GitHub CLI commands. Those commands are instructions
  for an explicitly invoked workflow, not automatically executed hooks. Their use still
  requires normal repository permissions and explicit task approval.

## Disposition

The available evidence supports keeping the read-only audit skill and the explicitly
invoked PR workflow. No skill was deleted and no Snyk severity was downgraded. The original
High alert remains **unverified / unresolved** until the Snyk report (or alert URL, rule ID,
and affected line) is supplied or rerun with the same scanner and configuration.

To close this item conclusively, attach the original Snyk report and compare its rule,
evidence, and remediation guidance against the exact pinned Ponytail snapshot recorded in
`skills-lock.json`.
