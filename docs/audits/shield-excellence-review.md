# VSP shield excellence — isolated staging review

The artwork review pack is separate from this code commit. It contains six 512×512 RGBA PNGs, a SHA-256 manifest, and a charcoal sizing review. The existing canonical assets remain in this branch until the reviewed pack is imported. Do not claim this branch has the new artwork before the import.

## Import
From this branch's checkout:
```sh
python3 scripts/import_reviewed_shields.py /path/to/VSP-shields-v1-assets.zip
flutter test test/unit/shield_asset_contract_test.dart test/unit/shield_rendering_states_test.dart
```

The importer verifies exact SHA-256 hashes, dimensions, RGBA type, and the existence of all six geometry definitions, then updates only the canonical assets and their corresponding bounds. No production or database writes.

## Review gates
- Compare all six against the charcoal review sheet at 24, 40, 64 and 128 dp; verify on a real device.
- Confirm the same art in public standings, team profile, progression, history, and reveal. No decorative external halos or rank-colored card borders.
- Current/previous monthly results must be labeled and never silently substituted; a transport error must not look like an empty standings result.
- No changes to XP thresholds, ranking points, payment rules, or season eligibility in this UI branch.
- A build and green contract tests are necessary but not sufficient. Real screenshots and visual approval remain required.
