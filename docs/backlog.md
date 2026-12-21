# Backlog

Unscheduled bugs and ideas, one short entry each: what's wrong or possible, and where it came from. Work that's ready to build gets a plan in `docs/plans/` instead.

## Bugs

- **Orphaned `files` rows after an interrupted init.** The original matter (7053, April 2026) is a title only. Import-recovery Task 6 (durable initialization runs) may cover it; check before working on it separately.
- **`InitializePlan.duplicates` is never filled.** `classify_for_init` returns no duplicates, yet `add` prints a "Duplicates (both kept)" count and `execute_initialize` handles the bucket. Classify them or remove the bucket. (Found December 2026.)

## Ideas

- **Photo tagging from original directory names.** Libraries organized by folder (species, places, trips) lose that curation when reorganized by date. Phase 1 is built: initialize records each moved file's pre-move path in `entries.original_path`. Phase 2 derives tags from it. Open: flat or hierarchical tags, directory names only or manual tags too, querying by tag, export to EXIF/XMP keywords, bulk tagging. (Matter 6cc8.)
- **Typed errors with persisted codes.** Separate defects, operation failures and workflow outcomes; store error codes in the database rather than prose, and render messages once, in the CLI.
- **Drop the test-only wrappers.** `scan_source`, `plan_import`, `import_to_library` and `complete_import` are called only by tests; the CLI runs the pipeline stages directly.
