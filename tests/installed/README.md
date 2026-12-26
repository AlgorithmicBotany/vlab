# Installed vlab workflow tests

Use a trusted **installed** Qt 6 package, its sample OOFS collection and a matching Qt development kit with `qmake6`, Qt OpenGL Widgets, a C++ compiler and `make`. The runner requires Python 3.9 or newer. Run from the repository root in a graphical session or under Xvfb. The driver builds in the results directory and loads as a Qt generic plugin for the test applications only.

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

The default command runs all three models twice. Append `--case lychnis`, `--case textured-surfaces` or `--case multiview` to select one. Use `--runs 1` for a single pass and `--timeout 180` for slower emulated systems. Check the version in `results.json` against the build you intended to test. The commit field records the value supplied on the command line.

### LPFG Multiview

1. Browser selects the disposable Multiview root and triggers **Get**. A test menu entry launches the installed vlabTextEdit. Saving there must change only the lab table. The driver confirms **Save changes** in Object Manager, checks the stored bytes and reopens the object in a fresh lab table with the same profile.
2. A syntax error in a second copy of Multiview must produce exit code 1 and a compiler diagnostic that identifies the source and location.
3. The runner restores the valid source and invokes LPFG directly. It compares the OBJ and MTL with the SHA-256 references from the Qt 6 migration checks. Review `multiview/frame.png` for all three labelled views, their positions and colours.

### CPFG Lychnis and TexturedSurfaces

The runner checks the SHA-256 of each freshly derived L-system string against [the CPFG cases](cpfg.json). On a separate copy, it selects **Object → Get** in Browser and **model → generate** in Object Manager. It verifies the lab-table assets and captures a stable, nonuniform CPFG framebuffer. Review the images inside each run directory for visual correctness.

| Image | What to look for |
|---|---|
| `lychnis/generate/frame.png` | Branching plant, leaf surfaces and pink flowers |
| `textured-surfaces/generate/frame.png` | Red maple leaves with visible texture and shading |

Compare `derive.stderr` and `generate/browser.stderr` within each CPFG case. The latter includes output inherited by Object Manager and CPFG. The report counts lines containing the word “warning” in both output streams. The `batch_only` and `generate_only` fields show differences in occurrence counts. Check the raw logs for other diagnostics.

### Interpret failures

A zero exit means all automated checks passed. The runner records failures by case and continues with the other checks. Each private `run-*/results.json` includes timings and outcomes by model. The run directory also holds per-command stdout, stderr and exit codes, plus the model copies. Each GUI process reports its executable, Qt version, display and scale. Driver compilation logs live in `driver/`.

To check failure isolation, copy the entire `tests/installed` directory to a temporary directory. Change the Lychnis `sha256` in that copy of `cpfg.json` to 64 zeros. Run the copied `run.py` with the usual arguments and `--runs 1`. Expect a `lychnis/derive` mismatch, completed TexturedSurfaces checks and exit code 1.

To test the failure path, copy [exports.json](exports.json) outside the checkout and replace the `shape.obj` digest with 64 zeros. Append `--runs 1 --expected /path/to/your/copy.json` to the command above. Expect exit 1 with the filename and both digests. Review differences before updating any reference.

## Ubuntu AMD64 trial on GitHub Actions

Only pushes to `ci/ubuntu-amd64-trial` trigger [this workflow](../../.github/workflows/ubuntu-amd64-trial.yml). Keep this branch separate from main. To repeat the same commit, open its run under **Actions → Ubuntu AMD64 trial** and choose **Re-run all jobs**.

The standard Ubuntu 24.04 x64 runner builds and extracts the tarball, runs postinstall and uses Xvfb for six complete passes (`--runs 6`). Each pass should open four lab tables, two for Multiview and one for each CPFG model. Check the job summary for 24/24, all cases passing and zero `FD_SETSIZE` diagnostics. Look in the step logs for failures and file limits. A clean sample cannot rule out an intermittent issue.

This public trial uses read-only repository access and retains only normal Actions logs and summaries. No packages, screenshots or caches are uploaded. The job has a 60-minute timeout.

To stop the trial, cancel any active run, then delete only the trial branch with `git push origin --delete ci/ubuntu-amd64-trial`. Existing run history remains until it expires or is deleted separately in Actions. No changes to main or repository settings are needed.
