# Trove

A CLI that consolidates photos and videos from local folders, USB drives and NAS volumes into deduplicated libraries: MD5 for identity, EXIF capture dates for the folder layout.

## Environment and checks

- uv manages the environment: `.python-version` pins Python 3.14, `uv.lock` pins every package (ruff, mypy and pytest included), and `uv sync` (`make install`) builds `.venv` from them, downloading that Python if needed. The Makefile runs everything through `uv run`, so nothing needs activating; run other commands as `uv run <cmd>`. Change dependencies with `uv add` or `uv add --dev`, never pip, and commit `uv.lock`. The optional `.envrc` syncs and activates `.venv` for direnv users.
- trove also needs `exiftool` on `PATH` (`brew install exiftool`; on Debian or Ubuntu, `apt-get install libimage-exiftool-perl`).
- Before work is finished, `make done-checks` (ruff, mypy, pytest; about 2 seconds of tests) must pass. `make format` formats, and `make help` lists the other targets.
- One test: `uv run pytest tests/test_db.py::TestFiles -v`.
- For definitions, references and callers, use your language-server tool (pyright) rather than grep. In Claude Code the first references query after the server starts can return only the defining file: run it again.
- The `trove` on `PATH` is a uv tool install of committed `main` (`make install-tool`), not this working tree. Use `uv run trove` for development.
- Try the CLI only against a throwaway database and folders: `uv run trove --db /tmp/dev.db create test /tmp/test-lib`. Without `--db` it uses the live `~/.trove/state.db`. `add` appends to `trove_audit.log` beside the database.

## Code map

All code is in `src/trove/`; the entry point is `trove.cli:cli`.

- `cli.py`: every Click command (create, list, relocate, delete, add, verify, duplicates, status, fix-created-dates, hash, dedupe, completions). `add` picks a mode: a source inside the library goes to `_add_init_mode` (organize in place), an external source to `_add_copy_mode` (copy in), and no source to `_resume_init_from_db`. Both modes call the pipeline stages themselves.
- `pipeline.py`: the stages, which take and return lists of `files` row IDs: `discover_and_persist` → `hash_files` → `extract_metadata` → `compute_paths`, then `classify_for_import` (dedup within the batch, then against the library by size and hash) or `classify_for_init`. Also `_copy_and_verify`, `move_file` and `_resolve_path` (suffixes `-1`, `-2`, …).
- `scan.py`: `discover_files` (extension and exclude filters; skips symlinks and empty files) and `compute_target_path` (date structure / camera model / file name).
- `metadata.py`: exiftool in batches. Capture date is DateTimeOriginal, then CreateDate, then ModifyDate, for years 2000 to next year. `pipeline.extract_metadata` falls back to the file's mtime (1990 on) and otherwise quarantines the file as `no_date`.
- `normalize.py`: `normalize_filename`, used for file names and camera-model folders (keeps case).
- `hashing.py`: `hash_file` (MD5) and `hash_files_parallel` (for `trove hash`).
- `timeout.py`: runs filesystem calls in one persistent worker process, so a hung NAS can't wedge the CLI: `run_with_timeout(fn, ...)` and picklable helpers such as `copy_file_and_hash`, `move_and_cleanup` and `scan_directory`. New filesystem calls on library or source paths go through it.
- `importer.py`: `execute_import` copies, verifies, creates the entry and stamps the creation date, resolving path conflicts against the database and then the disk.
- `initialize.py`: `plan_initialize` and `execute_initialize`: moves files in place, records `original_path`, recovers orphans, stops cleanly on SIGTERM and checks the mount between files.
- `complete.py`: `plan_complete` and `execute_complete` check that every `files` row is accounted for, then delete those rows. They never touch disk.
- `verify.py`: `verify_library` reports missing files, orphans, size mismatches and (with `--thorough`) hash mismatches.
- `fs_dates.py`: sets Finder Date Created with `/usr/bin/SetFile` (macOS only). `audit.py`: the append-only JSON-lines `AuditLogger`, which the CLI writes beside the database.
- `cli_helpers.py`: `resolve_library` and the path prompt. `progress.py`: the Rich progress bar. `report.py`: HTML reports for `add`'s `[r]` choice and `duplicates --report`.
- `config.py`: frozen `LibraryConfig` (organization, file types, excludes, quarantine), stored as JSON per library. `plan.py`: frozen plan and result types (`ImportPlan`, `InitializePlan`, `CompletePlan`, `FileAction`).
- `db.py`: `StateDB`, used as a context manager (default `~/.trove/state.db`), with frozen row types `LibraryRecord`, `EntryRecord` and `FileRecord`. Its tables:
  - `libraries`: name, location, config JSON.
  - `entries`: what a library holds, unique on `(library_id, relative_path)`. `md5_hash` is NULL for files indexed in place.
  - `files`: transient pipeline rows keyed by `source_path`, going `discovered → hashed → imported | duplicate | quarantined` (plus `missing`, from initialize). Rows whose size and mtime are unchanged are skipped on a rescan.
  - `entries_creation_date_stamped`: entries whose creation date has been set. `schema_version`: the migration level.
  - To change the schema, edit `_CREATE_TABLES`, add to `_MIGRATIONS` and bump `_SCHEMA_VERSION`; for `files`, update `_FILE_COLUMNS` too.

Tests are `tests/test_<module>.py` for most modules; `test_duplicates.py` covers the `duplicates` command. `conftest.py` provides `db` (a temporary `StateDB`) and `library`; CLI tests use Click's `CliRunner` with a `db_path` fixture.

Traps:

- `scan_source`, `plan_import`, `import_to_library` and `complete_import` are wrappers only the tests call.
- `classify_for_init` never fills `InitializePlan.duplicates`.
- From the repo root, a plain `grep -r` also searches `.venv` and `.worktrees/go-ocaml-rewrite`; `rg` skips them because they're gitignored.

## Docs

- `docs/backlog.md`: unscheduled bugs and ideas, one short entry each. When you find something out of scope, add an entry rather than fixing it in passing.
- `docs/plans/`: larger work that's ready to build, with its tasks; now only `import-recovery.md`. Tick a task in the commit that finishes it. Don't add or reshape plans unless asked.
- `docs/intake-algorithm.md`: the `add` flow step by step, its transaction boundaries and the `files` status machine.
- The Go worker + OCaml rewrite lives on branch `go-ocaml-rewrite`, and its open questions are in the backlog. `docs/go-port-plan.md`, `generic-go-worker.md`, `ocaml-layer-on-worker.md`, `cross-project-architecture.md`, `python-migration-prep-plan.md` and `rewrite-original-design.md` are its earlier design.
- `trove-spec.md` is the original v2.0 spec and is out of date: `trove scan`, `trove run` and the `trove.yaml` config don't exist. Trust the code.
