"""Build Training Log's in-app catalog from the pinned RepDB exercises.json."""
import argparse
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
GROUPS = {
    "pectoralis_major": "chest",
    "anterior_deltoid": "shoulders", "lateral_deltoid": "shoulders",
    "posterior_deltoid": "shoulders", "infraspinatus_teres_minor": "shoulders",
    "supraspinatus": "shoulders",
    "latissimus_dorsi": "lats", "rhomboids": "upperBack", "trapezius": "upperBack",
    "biceps_brachii": "biceps", "brachialis": "biceps", "triceps_brachii": "triceps",
    "brachioradialis": "forearms", "forearm_extensors": "forearms",
    "forearm_flexors": "forearms", "forearms": "forearms",
    "rectus_abdominis": "core", "obliques": "core", "transverse_abdominis": "core",
    "erector_spinae": "lowerBack", "quadratus_lumborum": "lowerBack",
    "abductors": "glutes", "gluteus_maximus": "glutes", "gluteus_medius": "glutes",
    "quadriceps": "quads", "hamstrings": "hamstrings", "adductors": "adductors",
    "gastrocnemius": "calves", "soleus": "calves",
}


def load(path):
    return json.loads(path.read_text(encoding="utf-8"))


def name_key(name):
    return re.sub(r"[\s_()‐‑–—-]+", " ", name.strip().lower()).strip()


def muscles(row, role):
    mapping = GROUPS | {"trapezius": "upperTraps"} if "shrug" in row["id"] else GROUPS
    return list(dict.fromkeys(mapping[muscle] for muscle in row.get(role, []) if muscle in mapping))


def build(source):
    media = load(ROOT / "exercise-media-sources.json")["repDB"]
    names = load(ROOT / "locale.en.json")["exerciseNames"]
    exact = {name_key(labels["en"]): local for local, labels in names.items()}
    existing = {upstream: local for local, upstream in media["exercises"].items()}
    reserved = set(existing.values())
    source_rows = source["exercises"]
    if source["count"] != len(source_rows) or set(existing) - {row["id"] for row in source_rows}:
        raise ValueError("Catalog count or existing RepDB exercise IDs do not match the supplied snapshot.")

    entries = {}
    for row in source_rows:
        slug = row["id"]
        if not re.fullmatch(r"[a-z0-9]+(?:-[a-z0-9]+)*", slug):
            raise ValueError(f"Invalid RepDB slug {slug!r}.")
        local_id = existing.get(slug)
        exact_id = exact.get(name_key(row["name_en"]))
        if not local_id and exact_id and exact_id not in reserved:
            local_id = exact_id
            reserved.add(local_id)
        exercise_id = local_id or f"repdb-{slug}"
        flat = row["images"]["flat"]
        frames = [pose for pose in ("start", "peak", "main") if flat.get(pose)]
        if not frames or any(flat[pose] != f"images/flat/{slug}-{pose}.webp" for pose in frames):
            raise ValueError(f"Unexpected illustration paths for {slug}.")
        category = row["category"]
        instructions = " ".join(row.get("instructions_en", [])).lower()
        timed = category == "cardio" or slug.endswith("-hold") or (
            category == "stretching" and bool(re.search(r"\bhold\b.{0,24}\bseconds\b", instructions))
        )
        primary = muscles(row, "primary_muscles")
        entry = {
            "slug": slug, "en": row["name_en"], "category": category,
            "equipment": row.get("equipment") or "bodyweight",
            "primary": primary,
            "secondary": [group for group in muscles(row, "secondary_muscles") if group not in primary],
            "frames": frames,
        }
        if not local_id:
            bodyweight = bool(row.get("is_bodyweight"))
            assisted = slug.startswith("assisted-")
            entry["inc"] = 0 if bodyweight or assisted or timed else 2.5
            if bodyweight or timed or assisted or category in {"stretching", "plyometrics"}:
                entry["noE1"] = True
            if timed:
                entry["unit"] = "s"
            elif row.get("is_unilateral"):
                entry["unit"] = "side"
        if exercise_id in entries:
            raise ValueError(f"Duplicate exercise ID {exercise_id}.")
        entries[exercise_id] = entry
    return {"revision": media["revision"], "exercises": entries}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("snapshot", type=Path, help="exercises.json from the revision in exercise-media-sources.json")
    args = parser.parse_args()
    catalog = build(load(args.snapshot))
    output = ROOT / "src/client/repdb-catalog.json"
    lines = [json.dumps(key) + ": " + json.dumps(entry, ensure_ascii=False, separators=(",", ":"))
             for key, entry in catalog["exercises"].items()]
    output.write_text(
        '{\n  "revision": ' + json.dumps(catalog["revision"]) + ',\n  "exercises": {\n    '
        + ",\n    ".join(lines) + "\n  }\n}\n", encoding="utf-8"
    )
    print(f"Imported {len(lines)} entries ({sum(key.startswith('repdb-') for key in catalog['exercises'])} new).")


if __name__ == "__main__":
    main()
