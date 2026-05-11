# MacCleaner

MacCleaner is a direct-download macOS cleaner utility inspired by full-suite maintenance apps.  
It is implemented with SwiftUI and a layered architecture that prioritizes safety, testability, and incremental feature growth.

## Current Implementation Status

Implemented today:

- Modular SwiftUI app shell with feature routes (`Dashboard`, `Scan`, `Deep Clean`, `Apps`, `Updates`, `Settings`)
- Scan engine with:
  - `Quick / Full / Deep` scan modes
  - path exclusions
  - per-target access diagnostics (`Scanned`, `Permission Denied`, `Not Found`)
- Deep clean engine with:
  - `Dry Run`, `Move to Trash`, and `Permanent Delete`
  - safety policy denylist for protected system paths
  - audit logging
- Smart Care workflows on dashboard:
  - `Run Smart Care` (scan + recommendation)
  - `Smart Care Execute (Dry Run)` (scan + automatic dry-run simulation)
  - `Execute Safe Cleanup` (confirmed move-to-trash execution)
- App inventory and uninstall preview scaffolding
- Update status scaffolding for future Sparkle integration
- Unit + UI tests and CI validation pipeline with coverage gate

## Architecture

The project follows a practical MVVM-C + Clean Architecture style:

- **Presentation**: SwiftUI views + view models
- **Domain**: models and use cases (scan, deep clean, uninstall, updates)
- **Data/Services**: repositories/adapters over `FileManager`, bundle metadata, and update coordination

### Key Design Decisions

- Protocol-based DI is used so services can be tested with controlled inputs.
- Destructive workflows are safety-first:
  - default recommendation is `Dry Run`
  - safe execution path is `Move to Trash`
  - protected paths are blocked by policy
- Permission limitations are surfaced to users in UI instead of failing silently.

## Project Structure

Main folders:

- `MacCleaner/App` - UI modules and app-level orchestration
- `MacCleaner/Domain` - core models and scan/cleanup semantics
- `MacCleaner/Services` - scanning, cleanup, app management, updates
- `MacCleaner/Safety` - safety policy + audit logging
- `MacCleaner/Permissions` - Full Disk Access guidance UI
- `MacCleanerTests` - unit/integration-style tests
- `MacCleanerUITests` - UI smoke/regression tests
- `Scripts` - local validation tooling
- `.github/workflows` - CI pipeline
- `docs` - release checklist and operational notes

## Permissions and Distribution Notes

This app is targeted for **direct-download distribution** (outside Mac App Store).  
For broader filesystem scanning:

- App sandbox is disabled in project settings.
- Full Disk Access still must be granted manually in macOS settings for protected locations.
- The app includes helper actions to open the appropriate system settings page.

## Smart Care Workflow

### Run Smart Care

1. Executes a scan with default scan configuration.
2. Updates dashboard counters and permission status.
3. Produces recommendation text based on candidate volume and blocked targets.

### Smart Care Execute (Dry Run)

1. Executes scan.
2. Runs deep-clean in `Dry Run` mode.
3. Reports:
   - total candidates and estimated bytes
   - cleanup-eligible count
   - safety-policy blocked count and bytes

### Execute Safe Cleanup

1. Requires user confirmation.
2. Runs deep-clean in `Move to Trash` mode.
3. Reports moved vs blocked/failed counts and bytes.

## Testing and Validation

Run locally:

```bash
chmod +x Scripts/validate.sh
MIN_COVERAGE_PERCENT=80 Scripts/validate.sh
```

Validation script performs:

- build-for-testing
- full test run (unit + UI)
- coverage extraction
- coverage gate enforcement for core cleaner modules

CI workflow (`.github/workflows/ci.yml`) runs the same script on macOS.

## Todo / Roadmap

### High Priority

- Add rollback helper for last safe cleanup run (quick access to recovered items)
- Persist Smart Care execution history to SwiftData
- Add richer app-leftover detection signatures (bundle- and vendor-based patterns)
- Integrate Sparkle self-update for direct-download release channel

### Medium Priority

- Add startup/login-item optimization module
- Add large-file and duplicate-file advanced analyzers
- Improve scanner performance with parallel enumeration and cancellation support
- Add permission readiness banner across all relevant modules

### Quality / DevOps

- Add deterministic fixtures for larger filesystem integration tests
- Add per-module coverage visibility in CI artifact reports
- Add release automation checklist script (build/sign/notarize sanity checks)

## Safety Disclaimer

MacCleaner includes destructive capabilities.  
Always review candidates before cleanup, use `Dry Run` first, and prefer `Move to Trash` over permanent deletion.
