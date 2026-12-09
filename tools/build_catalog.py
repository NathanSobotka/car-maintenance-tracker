#!/usr/bin/env python3
"""Turns data/catalog.txt into assets/vehicle_catalog.json for the app to seed from."""
import json
import sys
from pathlib import Path

root = Path(__file__).resolve().parent.parent
src = root / "data" / "catalog.txt"
out = root / "assets" / "vehicle_catalog.json"

makes = {}
for n, line in enumerate(src.read_text().splitlines(), 1):
    line = line.strip()
    if not line or line.startswith("#"):
        continue
    parts = line.split("|")
    if len(parts) != 5:
        sys.exit(f"line {n}: expected 5 fields, got {len(parts)}: {line}")
    make, model, start, end, trims = parts
    if not start.isdigit() or (end and not end.isdigit()):
        sys.exit(f"line {n}: bad year: {line}")
    if int(start) < 2000 or (end and int(end) < 2000):
        sys.exit(f"line {n}: years before 2000 are not kept: {line}")
    trim_list = [t.strip() for t in trims.split(";") if t.strip()]
    if len(set(trim_list)) != len(trim_list):
        sys.exit(f"line {n}: duplicate trim: {line}")
    models = makes.setdefault(make, {})
    if model in models:
        sys.exit(f"line {n}: duplicate model {make} {model}")
    models[model] = {
        "name": model,
        "yearStart": int(start),
        "yearEnd": int(end) if end else None,
        "trims": trim_list,
    }

catalog = {
    "makes": [
        {"name": make, "models": list(models.values())}
        for make, models in sorted(makes.items())
    ]
}
out.write_text(json.dumps(catalog, indent=1) + "\n")
n_models = sum(len(m["models"]) for m in catalog["makes"])
n_trims = sum(len(mo["trims"]) for m in catalog["makes"] for mo in m["models"])
print(f"{len(catalog['makes'])} makes, {n_models} models, {n_trims} trims -> {out}")
