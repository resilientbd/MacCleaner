# MacCleaner Release Checklist

## Build and Test
- [ ] `Scripts/validate.sh` passes locally.
- [ ] Debug and Release build complete without warnings requiring action.
- [ ] Unit and UI test suites are green.
- [ ] Coverage is at least 80% for core cleaner/services logic.

## Cleaner Safety Validation
- [ ] Dry Run mode validated before any destructive mode.
- [ ] Move-to-Trash flow verified on sample cache/log files.
- [ ] Protected path denylist prevents restricted/system deletions.
- [ ] Audit log records scan and clean execution details.

## App Management Validation
- [ ] Installed app inventory loads expected apps.
- [ ] Uninstall preview detects app leftovers.
- [ ] Uninstall executes only selected app + previewed leftovers.

## Distribution Readiness (Direct Download)
- [ ] App signing and notarization completed for release artifact.
- [ ] Full Disk Access onboarding copy validated.
- [ ] Sparkle/self-updater channel configuration reviewed before enabling.
