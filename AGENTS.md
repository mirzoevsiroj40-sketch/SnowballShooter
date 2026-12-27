# Snowball Shooter project rules

- Preserve the existing Godot project and its current architecture. `project.godot` declares the 4.7 feature line; the repository CI installs Godot 4.7.2.
- For game-development work, read `.agents/skills/router/SKILL.md` first, then read the specialist skill it selects. Check the project's declared Godot version before using an API.
- For Godot performance work, use `.agents/skills/performance-optimization/SKILL.md`. The Addy Osmani skill with the same upstream name is installed as `addy-performance-optimization` to avoid the name collision.
- Keep player movement, camera/input handling, character visuals/animation, HUD, and projectile behavior in their current owning scripts unless a task requires a focused change.
- Check real imported model and animation names before changing mappings. The runtime character is `assets/characters/mixamo_character_work.glb`; preserve the existing exact clip aliases and the external `Breathing Idle` source.
- Use existing Godot smoke tests and workflows when validating changes. Report headless checks separately from visual playtests and device checks.
- Inspect the working tree before editing. Do not alter existing game assets or runtime code for an installation or audit task.
- Do not merge a pull request or publish a build without a separate user request.
