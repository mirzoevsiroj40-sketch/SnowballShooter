#!/usr/bin/env python3
"""Merge Kenney's separate GLB animation scenes into the medium character GLB."""
import copy
import json
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ASSET_DIR = ROOT / "assets" / "characters"
MODEL = ASSET_DIR / "character-medium.glb"
CLIPS = ("idle", "walk", "run", "jump", "shoot", "death")
OUTPUT = ASSET_DIR / "kenney-character-animated.glb"


def read_glb(path: Path):
    raw = path.read_bytes()
    if len(raw) < 20:
        raise ValueError(f"{path}: file too small")
    magic, version, total_length = struct.unpack_from("<III", raw, 0)
    if magic != 0x46546C67 or version != 2 or total_length != len(raw):
        raise ValueError(f"{path}: invalid GLB header")
    json_length, json_type = struct.unpack_from("<II", raw, 12)
    if json_type != 0x4E4F534A:
        raise ValueError(f"{path}: first chunk is not JSON")
    doc = json.loads(raw[20:20 + json_length].decode("utf-8").rstrip(" \\t\\r\\n\\0"))
    offset = 20 + json_length
    bin_data = b""
    if offset < len(raw):
        bin_length, bin_type = struct.unpack_from("<II", raw, offset)
        if bin_type != 0x004E4942:
            raise ValueError(f"{path}: second chunk is not BIN")
        bin_data = raw[offset + 8:offset + 8 + bin_length]
    return doc, bin_data


def write_glb(path: Path, doc, bin_data: bytes):
    doc["buffers"] = [{"byteLength": len(bin_data)}]
    json_bytes = json.dumps(doc, separators=(",", ":"), ensure_ascii=False).encode("utf-8")
    json_bytes += b" " * ((-len(json_bytes)) % 4)
    bin_data += b"\\0" * ((-len(bin_data)) % 4)
    total = 12 + 8 + len(json_bytes) + 8 + len(bin_data)
    with path.open("wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, total))
        f.write(struct.pack("<II", len(json_bytes), 0x4E4F534A))
        f.write(json_bytes)
        f.write(struct.pack("<II", len(bin_data), 0x004E4942))
        f.write(bin_data)


def main():
    base_doc, base_bin = read_glb(MODEL)
    if base_doc.get("animations"):
        raise ValueError("Base character GLB unexpectedly already contains animations")
    base_nodes = base_doc.get("nodes", [])
    base_skins = base_doc.get("skins", [])
    merged_names = []

    for clip in CLIPS:
        clip_path = ASSET_DIR / f"{clip}.glb"
        clip_doc, clip_bin = read_glb(clip_path)
        nodes = clip_doc.get("nodes", [])
        if len(nodes) != len(base_nodes):
            raise ValueError(f"{clip}: node count mismatch ({len(nodes)} vs {len(base_nodes)})")
        # All Kenney clips share the same bone-node indices; the scene root label differs.
        for i, (base_node, clip_node) in enumerate(zip(base_nodes, nodes)):
            if i == 45:
                continue
            if base_node.get("name") != clip_node.get("name"):
                raise ValueError(f"{clip}: node mismatch at {i}: {base_node.get('name')} != {clip_node.get('name')}")
        if len(clip_doc.get("skins", [])) != len(base_skins):
            raise ValueError(f"{clip}: skin count mismatch")

        candidates = [a for a in clip_doc.get("animations", []) if a.get("name", "").lower() != "0.targeting pose"]
        if len(candidates) != 1:
            raise ValueError(f"{clip}: expected one action clip, found {[a.get('name') for a in candidates]}")
        animation = copy.deepcopy(candidates[0])
        animation["name"] = {"idle": "Idle", "walk": "Walk", "run": "Run", "jump": "Jump", "shoot": "Shoot", "death": "Death"}[clip]

        base_bin += b"\\0" * ((-len(base_bin)) % 4)
        byte_offset = len(base_bin)
        base_view_index = len(base_doc.setdefault("bufferViews", []))
        base_accessor_index = len(base_doc.setdefault("accessors", []))

        for view in copy.deepcopy(clip_doc.get("bufferViews", [])):
            view["byteOffset"] = view.get("byteOffset", 0) + byte_offset
            view["buffer"] = 0
            base_doc["bufferViews"].append(view)
        for accessor in copy.deepcopy(clip_doc.get("accessors", [])):
            if "bufferView" in accessor:
                accessor["bufferView"] += base_view_index
            if "sparse" in accessor:
                sparse = accessor["sparse"]
                if "bufferView" in sparse["indices"]:
                    sparse["indices"]["bufferView"] += base_view_index
                if "bufferView" in sparse["values"]:
                    sparse["values"]["bufferView"] += base_view_index
            base_doc["accessors"].append(accessor)
        for sampler in animation.get("samplers", []):
            sampler["input"] += base_accessor_index
            sampler["output"] += base_accessor_index
        base_doc.setdefault("animations", []).append(animation)
        base_bin += clip_bin
        merged_names.append(animation["name"])

    write_glb(OUTPUT, base_doc, base_bin)
    check_doc, _ = read_glb(OUTPUT)
    names = [a.get("name") for a in check_doc.get("animations", [])]
    if names != ["Idle", "Walk", "Run", "Jump", "Shoot", "Death"]:
        raise ValueError(f"Unexpected merged animation list: {names}")
    for animation in check_doc["animations"]:
        if len(animation.get("channels", [])) < 100:
            raise ValueError(f"{animation['name']}: expected bone animation channels")
        for channel in animation["channels"]:
            node = channel["target"].get("node")
            if node is None or node >= len(check_doc["nodes"]):
                raise ValueError(f"{animation['name']}: invalid target node {node}")
    print(f"MERGED_GLTF_OK: {', '.join(merged_names)}; {OUTPUT.stat().st_size} bytes")


if __name__ == "__main__":
    main()
