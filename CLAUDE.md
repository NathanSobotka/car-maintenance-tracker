# Car Maintenance Tracker

Personal Android app (Flutter, Dart) for one person's Samsung phone. It tracks vehicles, service records, receipts and reminders. Data lives on the phone in SQLite (Drift). No backend.

## Read first

- README.md: stack, setup and install steps
- DESIGN.md: the visual spec, mileage tracking plan, widgets, animation and performance rules
- PLAN.md: build phases and which model suits which job
- docs/mockups/: the mockups are the source of truth for how screens and widgets look

## Layout

- lib/data/: Drift tables, database, catalog seeder
- data/catalog.txt: source of the vehicle catalog. Edit this, then run `python3 tools/build_catalog.py` to rebuild assets/vehicle_catalog.json. Never edit the JSON by hand.
- assets/: catalog JSON and the car drawings
- docs/mockups/: HTML and PNG mockups

## Commands

```
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # generates *.g.dart (not committed)
flutter analyze
flutter test
flutter run --profile                                      # judge speed here, not in debug
python3 tools/build_catalog.py
```

Cloud sessions may not have Flutter. If so, say the Dart code was not compiled or tested. Do not claim it works.

## Rules

- Do not edit or delete INSTALL.md unless the user asks.
- Match the mockups exactly: 1 mockup pixel is 1 Flutter logical pixel. If DESIGN.md text and a mockup disagree, the mockup wins. Use the tokens in DESIGN.md through one AppTheme. No hardcoded hex values in widgets.
- Motion durations and curves come from `lib/ui/motion.dart`. No inline values.
- Any table or column change needs a Drift schemaVersion bump and a migration. Never rely on reinstalling.
- Do not guess facts about a vehicle. Oil type, tire size and similar fields are user entered unless a real source fills them, and they show where the value came from.
- Mileage from GPS is an estimate. Label it as estimated in the UI, and correct it from typed odometer readings.
- Never commit secrets, signing keys (`*.jks`, `key.properties`) or API keys.
- Keep it fast: lazy lists, const widgets, RepaintBoundary around heavy paint, no blur or large shadows on scrolling content, resize images before saving, heavy work off the main isolate.
- Android only. Do not add iOS code.
- When a phase in PLAN.md is done, update its status, README.md and DESIGN.md if they changed.

## Git

- Work on main unless told otherwise. Commit at the end of each phase or meaningful step.
- Commit messages: short imperative summary line, then a short body if needed.
