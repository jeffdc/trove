# Trove

Trove consolidates photos and videos from local folders, USB drives and NAS volumes into deduplicated libraries. It identifies files by MD5, files them by EXIF capture date, and records everything in a SQLite database, so an interrupted run picks up where it stopped.

## How it works

A library is a folder, anywhere you can mount it, registered in trove's database. `trove add` puts files into it:

- **From a source outside the library** (copy mode), trove copies each new file in and checks the copy's MD5 against the source. A file already in the library, with the same size and MD5, is skipped, and so is a second copy of the same file within one source. The source is never changed.
- **From a folder inside the library** (organize in place), trove moves the files into the library's layout and records each file's original path.
- **With no source**, it resumes an interrupted run.

Files land at `<date folders>/<camera model>/<file name>`, by default `2024/06/iPhone_15_Pro/IMG_1234.HEIC`. The date folders are a `strftime` pattern you choose when creating the library (`--structure "%Y/%m/%d"`), and `--no-camera-model` drops the camera folder. A name that's already taken gets `-1`, `-2` and so on.

The capture date comes from EXIF (DateTimeOriginal, then CreateDate, then ModifyDate, for years 2000 to next year), then from the file's modification time. A file with neither is quarantined: left in the source in copy mode, moved to the library's `quarantine/` folder when organizing in place.

Copies keep the source's modification time, and on macOS trove sets each file's Finder Date Created to its capture date. Filesystem calls run in a separate worker process with a timeout, so a NAS that stops responding stops the run cleanly instead of hanging it; rerun `trove add <library>` to continue.

Trove's state lives in `~/.trove/state.db` (change it with `--db`), and every import is appended to `~/.trove/trove_audit.log` as one JSON line per file.

## Requirements

- macOS. Finder dates use `/usr/bin/SetFile` from the Xcode Command Line Tools (`xcode-select --install`).
- [exiftool](https://exiftool.org) on `PATH` (`brew install exiftool`).
- [uv](https://docs.astral.sh/uv/), which provides Python 3.14 and every package.

## Install

From a clone:

```
make install-tool
```

This installs `trove` into `~/.local/bin` from the committed `main` branch, in its own environment, not from the working tree. Rerun it after committing changes you want to use.

## Usage

```
trove create Photos /Volumes/photos/photos     # register a library (prompts for anything left out)
trove add Photos ~/Pictures/export             # copy new files in, after showing a plan
trove add Photos /Volumes/photos/photos/inbox  # organize a folder already inside the library
trove add Photos                               # resume an interrupted run
trove status Photos                            # entry count; --missing lists missing files
trove verify Photos --thorough                 # check every entry on disk, re-hashing each file
```

| Command | What it does |
|---|---|
| `create` | Register a library, with its folder layout |
| `list` | List libraries |
| `add` | Copy in, organize in place, or resume (`-y` skips the confirmation) |
| `status` | Show a library's location and entry count; `--missing` lists missing files, `--clear-missing` forgets them |
| `verify` | Report missing files, files on disk the database doesn't know, and size mismatches; `--thorough` also checks hashes |
| `duplicates` | List duplicate files in a library; `--report` writes an HTML report |
| `dedupe` | Clean up exact duplicate entries in the database (dry run by default); `--delete-list` writes the extra copies' paths for you to delete |
| `hash` | Fill in MD5s for entries indexed without one |
| `fix-created-dates` | Set Finder Date Created from stored capture dates (dry run by default, `--apply` to change files) |
| `relocate` | Point a library at its new location after you've moved its folder |
| `delete` | Remove a library from the database; its files on disk are left alone |
| `completions` | Print or `--install` shell completions |

`trove <command> --help` gives the details.

## Development

```
uv sync            # create .venv from uv.lock
make done-checks   # ruff, mypy and pytest; must pass before committing
```

Try the CLI against a throwaway database: `uv run trove --db /tmp/dev.db create test /tmp/test-lib`.

`AGENTS.md` maps the code, and `docs/intake-algorithm.md` walks through `add` step by step. Known bugs and ideas are in `docs/backlog.md`, and work that's ready to build is in `docs/plans/`.
