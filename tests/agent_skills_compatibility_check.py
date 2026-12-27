#!/usr/bin/env python3
"""Static guard for Snowball Shooter's Godot skill routing/version contract."""

from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]


def require(condition: bool, message: str) -> None:
    if not condition:
        print(f"FAIL: {message}", file=sys.stderr)
        raise SystemExit(1)


project = (ROOT / "project.godot").read_text(encoding="utf-8")
router = (ROOT / ".agents/skills/router/SKILL.md").read_text(encoding="utf-8")
routing_table = (ROOT / ".agents/skills/router/references/routing-table.md").read_text(encoding="utf-8")
compat_path = ROOT / ".agents/skills/godot-project-compatibility/SKILL.md"
compat = compat_path.read_text(encoding="utf-8")
character_workflow = (ROOT / ".github/workflows/character-stage-check.yml").read_text(encoding="utf-8")
web_workflow = (ROOT / ".github/workflows/web-preview.yml").read_text(encoding="utf-8")
readme = (ROOT / "README.md").read_text(encoding="utf-8")

require('config/features=PackedStringArray("4.7"' in project,
        "project.godot must keep the Godot 4.7 feature line")
require("4.7.2-stable" in character_workflow,
        "character workflow must pin Godot 4.7.2")
require("4.7.2-stable" in web_workflow,
        "web workflow must pin Godot 4.7.2 export templates")
require("Godot 4.7.2" in readme,
        "README must state the exact supported Godot version")
require(".agents/skills/godot-project-compatibility/SKILL.md" in router,
        "Router must require the project compatibility skill")
require("godot-*" in router and "Unity, Unreal, Roblox" in router,
        "Router must route this Godot project to Godot specialists only")
require("target Godot 4.7.2" in routing_table,
        "routing table must identify Godot 4.7.2 as this project's target")
require("Godot 4.7.2" in compat and "Do not use APIs or behavior introduced in 4.8" in compat,
        "compatibility skill must enforce the 4.7.2 API gate")
require("Godot 4.7 documentation" in compat and "4.7.2-stable" in compat,
        "compatibility skill must cite versioned documentation and source")
for skill in ("godot-animation", "godot-gdscript", "godot-gdscript-headless-testing",
              "godot-3d-essentials", "godot-physics"):
    require((ROOT / f".agents/skills/{skill}/SKILL.md").is_file(),
            f"Router specialist is missing: {skill}")

print("GODOT_SKILL_COMPATIBILITY_OK=1")
