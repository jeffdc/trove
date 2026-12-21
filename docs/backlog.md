# Backlog

Unscheduled bugs and ideas, one short entry each: what's wrong or possible, and where it came from. Work that's ready to build gets a plan in `docs/plans/` instead.

## Bugs

- **Orphaned `files` rows after an interrupted init.** The original matter (7053, April 2026) is a title only. Import-recovery Task 6 (durable initialization runs) may cover it; check before working on it separately.
- **The audit log is written to the current directory.** `cli.py` opens `AuditLogger(Path("trove_audit.log"))`, so the log lands wherever `trove` runs (the one in the repo root is 117MB). It belongs beside the state database or the library. (Found December 2026.)
- **`InitializePlan.duplicates` is never filled.** `classify_for_init` returns no duplicates, yet `add` prints a "Duplicates (both kept)" count and `execute_initialize` handles the bucket. Classify them or remove the bucket. (Found December 2026.)

## Ideas

- **Photo tagging from original directory names.** Libraries organized by folder (species, places, trips) lose that curation when reorganized by date. Phase 1 is built: initialize records each moved file's pre-move path in `entries.original_path`. Phase 2 derives tags from it. Open: flat or hierarchical tags, directory names only or manual tags too, querying by tag, export to EXIF/XMP keywords, bulk tagging. (Matter 6cc8.)
- **Drop the test-only wrappers.** `scan_source`, `plan_import`, `import_to_library` and `complete_import` are called only by tests; the CLI runs the pipeline stages directly.

## Rewrite: Go worker + OCaml app (shaping, not ready to build)

Replace the Python CLI with the grove Go worker and an OCaml app on a library-centric schema. The code and most of its docs are on branch `go-ocaml-rewrite` (worktree `.worktrees/go-ocaml-rewrite`). The original task plan and the run-centric state design are in `docs/rewrite-original-design.md`.

Decided:

- Rewrite against the new library-centric model, not the old files-table OCaml port. (Branch `docs/ocaml-reshape-plan.md`.)
- Target schema v1: md5 is the identity key, blake2b-256 is kept as secondary evidence, one `file_objects` table, and placements carry `library_id`. (Branch `docs/target-schema.md`.)
- On a worker timeout, kill the Go worker and start a fresh one, rather than abandoning the goroutine and keeping the worker. Built as the watchdog in 9b30961.

Open questions:

- Is the rewrite active, paused, or waiting on import-recovery? `operationalization-plan.md` says stop Python work, but import-recovery adds Python work on main.
- Disk reconciliation before or after cutover? `disk-reconciliation-requirements.md` says drifted libraries can't migrate without it; `operationalization-plan.md` defers it until after cutover.
- How does trove consume grove in dev and CI: a sibling checkout or a release artifact? Also open: grove's naming and the CI build of the worker.
- What checks rewrite changes? The branch's Makefile is OCaml-only, and `test-ocaml` needs a sibling grove checkout and opam switch 5.3.0.

Bugs:

- **The legacy migration reads Python schema v2 only.** Main is at v3 (`entries_creation_date_stamped`), and import-recovery adds v4 (`import_runs`, `files.import_run_id`, status `failed`). Done when it reads v2 to v4, carries the stamped marker into per-file state, and maps or reports v4 run state. (Branch `docs/migration-matrix.md`.)
- **`operationalization-plan.md` names `ocaml/lib/db.ml` and `domain.ml` as the runtime,** but `ocaml/lib` was split into `db`, `domain`, `library`, `migration` and `utils`.

The rewrite must reproduce (matter 905e):

- Copies keep the source's atime and mtime (`os.utime` in `copy_file_and_hash`).
- After an import, stamp Finder Date Created from `capture_date` (`fs_dates.py`, through `/usr/bin/SetFile`; works over SMB, does nothing on NFSv3). Go can call `syscall.Setattrlist` and drop the Xcode Command Line Tools dependency; make it a worker RPC so other platforms can skip it.
- A `fix-created-dates` backfill: dry run by default, `--apply --yes`, `--workers N` (default 8), `--force` to restamp.
- Fold the stamped marker into the new per-file state (a `finder_creation_date_stamped_at` column, say) rather than carrying the side table forward.

Idea: typed app errors and persisted error codes. Separate defects, operation failures and workflow outcomes; persist codes, not prose; render once at the CLI. Covers Python and OCaml. (Branch `docs/error-handling-unification.md`, `docs/ocaml-error-handling.md`.)
