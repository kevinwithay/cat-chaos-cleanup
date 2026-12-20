#!/usr/bin/env python3
"""Activate final Gemini PNGs listed in assets/asset_manifest.json.

Usage:
  python3 tools/apply_assets.py            # check every entry, flip `active` to assets/gemini/<rel> when present & valid
  python3 tools/apply_assets.py --status   # report only, change nothing

Any PNG in assets/gemini/<same relative path> with the exact manifest `size` becomes active.
Entries without a final file keep using their placeholder/vector fallback. No game code changes are needed.
"""
from __future__ import annotations
import os, sys, json, datetime
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MAN_PATH = os.path.join(ROOT, "assets", "asset_manifest.json")
SGT = datetime.timezone(datetime.timedelta(hours=8))

def main():
    status_only = "--status" in sys.argv
    with open(MAN_PATH) as f:
        man = json.load(f)
    entries = man["entries"]
    counts = {}
    flipped = []
    missing = []
    for aid, e in entries.items():
        kind = e["kind"]
        counts[kind] = counts.get(kind, 0) + 1
        gem_rel = e["gemini"].replace("res://", "")
        gem_path = os.path.join(ROOT, gem_rel)
        ok = False
        if os.path.exists(gem_path):
            try:
                im = Image.open(gem_path)
                ok = list(im.size) == list(e["size"])
                if not ok:
                    print(f"  ! {aid}: size mismatch {im.size} != {e['size']} (left on placeholder)")
            except Exception as ex:
                print(f"  ! {aid}: cannot read {gem_path}: {ex}")
        if ok:
            if aid in ("reveal_kairi", "reveal_yoongi", "reveal_flash"):
                e["status"] = "gemini_derived"
            else:
                e["status"] = "gemini"
            if e.get("active") != e["gemini"]:
                flipped.append(aid)
                if not status_only:
                    e["active"] = e["gemini"]
        else:
            missing.append(aid)
            if e.get("active", "").startswith("res://assets/gemini/"):
                # final file vanished -> fall back safely
                if not status_only:
                    e["active"] = e["placeholder"]
                    e["status"] = "placeholder"
    if not status_only:
        man["generated_at"] = datetime.datetime.now(SGT).isoformat(timespec="seconds")
        man["counts"] = counts
        gem_active = sum(1 for e in entries.values() if str(e.get("active", "")).startswith("res://assets/gemini/"))
        man["gemini_status"] = f"{gem_active} of {len(entries)} assets served from assets/gemini; the rest are hi-bit pixel placeholders awaiting prompts.md."
        with open(MAN_PATH, "w") as f:
            json.dump(man, f, indent=1, ensure_ascii=False)
        write_markdown(man)
    gem_active = sum(1 for e in entries.values() if str(e.get("active", "")).startswith("res://assets/gemini/"))
    print(f"Gemini-active assets: {gem_active} / {len(entries)}")
    if flipped:
        print("Flipped to Gemini:", ", ".join(flipped))
    print("Still placeholder/fallback:", len(missing), "entries (prompts are ready in assets/prompts.md)")

def write_markdown(man):
    entries = man["entries"]
    counts = {}
    for e in entries.values():
        counts[e["kind"]] = counts.get(e["kind"], 0) + 1
    gem_active = sum(1 for e in entries.values() if str(e.get("active", "")).startswith("res://assets/gemini/"))
    lines = ["# Asset Manifest — v0.2.0-m0 (The Adventures of a Street Cat)", "",
             f"Generated {man['generated_at']} by `tools/build_campaign.py` / `tools/build_story.py` / `tools/apply_assets.py`. Machine-readable copy: `assets/asset_manifest.json` (the game reads `active` from it).", "",
             f"**Gemini status:** {gem_active} of {len(entries)} assets are served from `assets/gemini/` (hi-bit pixel art generated with Gemini in Chrome, processed to the manifest size). The remaining {len(entries) - gem_active} entries are intentional hi-bit pixel vector fallbacks (15 earlier Merge makeover stage previews + `ui_mode_shelf`).", "",
             "## How to swap in more Gemini art", "",
             "1. Generate each remaining image with its prompt id from `assets/prompts.md` (contact sheet approval first for any new cat poses/designs).",
             "2. Crop/resize/clean to the `size` below and save as PNG at the `assets/gemini/...` path (same relative path as the placeholder).",
             "3. Run `python3 tools/apply_assets.py` — it validates sizes and flips `active` + `status` in the manifest. Re-export; no code or level-data changes needed.", "",
             "Totals: " + ", ".join(f"**{v}** {k}" for k, v in sorted(counts.items())) + f" ({len(entries)} assets).", "",
             "## Entries", "",
             "| id | kind | key | size | status | active path | gemini target | prompt | notes |",
             "|---|---|---|---|---|---|---|---|---|"]
    for e in entries.values():
        notes = e["notes"].replace("|", "/")
        lines.append(f"| `{e['id']}` | {e['kind']} | {'yes' if e['key_art'] else 'no'} | {e['size'][0]}×{e['size'][1]} | {e['status']} | `{e['active'].replace('res://','')}` | `{e['gemini'].replace('res://','')}` | {e.get('prompt_id') or ''} | {notes} |")
    with open(os.path.join(ROOT, "docs", "design", "ASSET_MANIFEST.md"), "w") as f:
        f.write("\n".join(lines) + "\n")

if __name__ == "__main__":
    main()
