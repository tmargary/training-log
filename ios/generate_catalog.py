"""Build the native catalog from the canonical web exercise IDs and translations."""
from pathlib import Path
import json

ROOT = Path(__file__).resolve().parents[1]
exercises = json.loads((ROOT / "src/client/exercises.json").read_text())
translations = json.loads((ROOT / "locale.en.json").read_text())["exerciseNames"]
catalog = [
    {"id": key, "en": translations[key]["en"], "hy": translations[key]["hy"],
     "unit": value.get("unit", "reps")}
    for key, value in sorted(exercises.items())
]
assert all(item["unit"] in {"reps", "side", "s", "m"} for item in catalog)
(ROOT / "ios/App/Resources/ExerciseCatalog.json").write_text(
    json.dumps(catalog, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
)
