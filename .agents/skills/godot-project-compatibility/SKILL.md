---
name: godot-project-compatibility
description: >
  Mandatory project-specific compatibility rules for every Godot task in Snowball Shooter.
  Use before any upstream Godot skill because this repository is pinned to Godot 4.7.2.
---

# Godot project compatibility — Snowball Shooter

<badge>Project runtime: Godot 4.7.2</badge>

This repository supports **Godot 4.7.2 stable**, not Godot 4.8. The feature declaration in
`project.godot` is `4.7`; the exact patch version is pinned by the GitHub Actions workflows
and the README. The CI-installed editor and export templates must remain on the same patch
version.

## Mandatory API compatibility gate

Before writing or recommending Godot code, changing a scene/resource, or editing a workflow:

1. Read `project.godot` and the relevant CI workflow. Confirm the feature line and exact
   editor/export-template version; do not infer the patch version from `config/features`.
2. Check every class, method, property, enum, project setting, command-line flag, and export
   option against the **Godot 4.7 documentation** and, when behavior is patch-sensitive,
   the `4.7.2-stable` engine source/release notes.
3. Do not treat `stable`, `latest`, or `4.8` documentation as proof that an API exists in
   4.7.2. If an upstream skill says “Targets Godot 4.8” or “Last verified on 4.8”, treat that
   as upstream provenance only. Its example is unverified for this project until checked.
4. Do not use APIs or behavior introduced in 4.8. If 4.7.2 compatibility cannot be established,
   do not use the API; choose a verified 4.7.2 alternative or report the uncertainty.
5. After a change, run the relevant existing Godot 4.7.2 CI checks. For script or scene work,
   include import/parse checks and the focused smoke test. For export changes, use matching
   4.7.2 export templates. Report headless checks separately from visual and Android device
   testing.

## Sources of truth

- Project feature line: `project.godot` → `config/features` (4.7).
- Exact engine version: `.github/workflows/character-stage-check.yml`.
- Exact Web export-template version: `.github/workflows/web-preview.yml`.
- Versioned documentation: [Godot 4.7 documentation](https://docs.godotengine.org/en/4.7/).
- Patch-specific source: [Godot 4.7.2 stable source](https://github.com/godotengine/godot/tree/4.7.2-stable).

## Router contract

For this repository, `project.godot` selects Godot. Select a matching `godot-*` specialist
from `.agents/skills/router/references/routing-table.md`, then apply this compatibility
gate. Do not route this project to Unity, Unreal, Roblox, Bevy, or web-engine implementation
skills merely because those skills are installed in the same collection.

## Verification boundary

A successful Godot 4.7.2 CI run proves only the checks executed by that workflow. It does not
prove visual animation quality, physical Android touch behavior, or APIs not exercised by
the tests. Never claim those checks passed without separate evidence.
