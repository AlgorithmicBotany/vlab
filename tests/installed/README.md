# Installed vlab workflow tests

Use a trusted **installed** Qt 6 package, its sample OOFS collection and a matching Qt development kit with `qmake6`, a C++ compiler and `make`. The runner requires Python 3.9 or newer. Run from the repository root in a graphical session or under Xvfb. The driver builds in the results directory and loads as a Qt generic plugin for the test applications only.

Use an idle test account and keep it exclusive during the run. The runner gives each repetition a new profile and daemon. vlabd locates its registration and clipboard through the OS account even when HOME is redirected. The runner refuses to share an existing registration or clipboard. On macOS use a build that permits the local test plugin, such as the ad-hoc signed DMG.

## Run on macOS

Copy `browser.app` and `oofs` from the disk image to a writable folder. Set the kit, installation path and source commit to match your package.

```bash
export PATH="$HOME/Qt/6.12.1/macos/bin:$PATH"
suite="$HOME/Installed VLAB"
python3 tests/installed/run.py --package "$suite/browser.app" \
  --oofs "$suite/oofs" --results "$HOME/vlab-results" --commit d4d4c59
```

## Run on Ubuntu 24.04

Use a writable extracted suite and run postinstall at its final location. In addition to the build and runtime dependencies, the headless example uses `xvfb`, `xauth`, Mesa software rendering and the Qt xcb platform plugin.

```bash
suite="$HOME/vlab-6.0"
(cd "$suite" && ./bin/postinstall.sh)
xvfb-run -a python3 tests/installed/run.py --package "$suite" \
  --oofs "$suite/oofs" --results "$HOME/vlab-results" --commit d4d4c59
```

## Review the run

Each command runs twice by default. Use `--runs 1` for a focused check and `--timeout 180` for slower emulated systems. The supplied commit is recorded as provenance. Check the printed package version against the build you intended to test.

1. Browser selects the disposable Multiview root and triggers **Get**. A test menu entry launches the installed vlabTextEdit. Saving there must change only the lab table. The driver confirms **Save changes** in Object Manager, checks the stored bytes and reopens the object in a fresh lab table with the same profile.
2. A syntax error in a second copy of Multiview must produce exit code 1 and a compiler diagnostic that identifies the source and location.
3. The runner restores the valid source and invokes LPFG directly. It compares the OBJ and MTL with the SHA-256 references from the Qt 6 migration checks. Review `multiview/frame.png` for all three labelled views, their positions and colours.

A zero exit means all automated checks passed. An expected diagnostic from the invalid model is part of a successful run. Each private results directory contains `run-*/results.json`, the last completed steps, per-command stdout, stderr and exit codes, plus the model copies. The Browser logs combine output inherited by Object Manager and the editor. Each GUI process reports its executable, Qt version, display and scale. Driver compilation logs live in `driver/`. Save the results before removing a run directory.

To test the failure path, copy [exports.json](exports.json) outside the checkout and replace the `shape.obj` digest with 64 zeros. Append `--runs 1 --expected /path/to/your/copy.json` to the command above. Expect exit 1 with the filename and both digests. Review differences before updating any reference.
