# Durable import recovery and safety

Interrupted imports become durable, resumable runs, and every destructive action needs explicit authorization.

**Why.** An external import timed out before its first copy. The rerun planned zero files and reported everything accounted for. Resume matched prior work by raw path prefix, and the empty-plan and abort paths deleted transient rows globally by status.

**The picture.** Each add or init run is an `import_runs` row, and transient `files` rows belong to one run. Planning, execution, completion and cleanup work by run ID. Copies are strictly additive (exclusive create, failed copies preserved). A timeout marks the file and run failed and exits non-zero. A rerun offers Resume or Abort.

**Done when** the spec's required behavioural coverage passes in isolated tests, along with the full suite and static checks.

**Design:** `docs/superpowers/specs/2026-08-09-durable-import-recovery-safety-design.md`. **Tasks and interfaces:** `docs/superpowers/plans/2026-08-09-durable-import-recovery-safety.md`. Each task below is the task of that number there: follow its steps and interfaces.

**Constraint for every task:** never run the installed `trove` or touch the live database, library or sources. Tests use `tmp_path` and temporary SQLite only.

## Phases

Each phase needs the one before it: the schema and copy primitives depend on nothing, the pipeline and executor consume them, orchestration consumes all of that, and the contract check comes last. Tasks within a phase are unordered. Tick a task in the commit that finishes it.

### 1. Run state and safe copy

Migration 4 adds `import_runs` and `files.import_run_id`, with the run APIs: atomic resume, mark-failed and run-scoped complete. Copy primitives create destinations exclusively and never unlink after a mismatch, timeout or OSError. Fixed-name generated reports pick a collision-free path, and regression tests pin the existing destructive-action gates. Done when these contracts are tested and nothing outside them changes behaviour.

- [ ] Task 1: Durable run schema and atomic state API (migration 4)
- [ ] Task 3: Strictly non-destructive copy primitives
- [ ] Task 7: Collision-free generated outputs and destructive-gate regression tests

### 2. Run-scoped pipeline

Discovery stores canonical absolute paths and attaches records to a run. Completion and cleanup take a run ID and delete only that run's verified terminal rows. The import executor plans only the run's `hashed` files, persists timeout and copy failures on file and run, and returns a typed `ImportResult`. Done when no code path deletes transient rows by global status.

- [ ] Task 2: Run-aware discovery and run-scoped completion
- [ ] Task 4: Import executor failure semantics and typed `ImportResult`

### 3. Run orchestration

`add` canonicalizes the source once, finds the active copy run and offers Resume or Abort; `--yes` resumes. Abort mutates nothing. A failure exits non-zero after progress output closes. Initialization uses the same run model with `mode=initialize`, and failures stay attached for source/destination reconciliation on resume. Done when the spec's timeout-then-rerun scenario imports every remaining file.

- [ ] Task 5: Copy-mode run orchestration and Resume/Abort UI
- [ ] Task 6: Durable initialization runs

### 4. Contract verification

Run the focused recovery and safety modules, static checks and the full isolated suite, and check the evidence against each guarantee in the spec. Fix only real regressions in files Tasks 1 to 7 changed. Done when every behaviour the spec lists is covered and passes.

- [ ] Task 8: Full contract verification
