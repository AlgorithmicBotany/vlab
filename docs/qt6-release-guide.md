# Release vlab 6 for macOS and Ubuntu

Use one **tagged commit** for the Apple Silicon DMG and both Ubuntu 24.04 tarballs. Start on the Mac. Build the Ubuntu packages on GitHub-hosted Ubuntu 24.04 ARM64 and AMD64 runners from that same tag. These runs use native runner architectures, so the AMD64 build is not QEMU-emulated.

## 1. Update the version and merge the PR

The checkout is already on `release/6.0-version`, based on the Qt 6 merge (`9852108`). The previous candidate reports **6.0, build 3619**. The examples below use **3620** as the next build. Substitute the number you actually choose.

1. From the repository root, run `git status --short --branch`. Edit [libs/misc/version.cpp](../libs/misc/version.cpp). For the first 6.0 release, keep major/minor at 6/0, set `build_number()` to the chosen build and set `build_date_string()` to the release date. Package filenames use major.minor and the build number. `Lstudio/Lstudio.rc` belongs to the separate native Windows product.
2. Review and push just the version change. The private verification reports can stay in your checkout.

   ```sh
   git diff -- libs/misc/version.cpp
   git add libs/misc/version.cpp
   git commit -m "Set vlab 6.0 release build and date"
   git push -u origin release/6.0-version
   ```

3. On GitHub, open the PR with **base `main`** and **compare `release/6.0-version`**. Merge it, then copy the **full merged commit SHA on `main`** from the PR.

1ded075e5a19d7d441ff4d2683c14f4b40ce7206

## 2. Tag the release and prepare a clean source archive

Use one Bash session on the Mac for the remaining host commands. Run `bash` first if your terminal uses zsh. Start in the repository root. If a command fails, stop and fix it before continuing.

```bash
repo=$(git rev-parse --show-toplevel)
version=6.0
build=3620
tag="v$version-$build"
release_dir="$HOME/vlab-releases/$tag"
assets="$release_dir/assets"
read -r -p 'Paste the merged version PR commit SHA: ' release_commit

git fetch origin --tags
git merge-base --is-ancestor "$release_commit" origin/main
git show --no-patch --oneline "$release_commit"
git show "$release_commit:libs/misc/version.cpp" | sed -n '/int version_major()/,/std::string version_string()/p'
```

Check the displayed version, build and date. Create the annotated tag once. If resuming with an existing tag, verify `git rev-parse "$tag^{commit}"` matches the merged SHA before using it.

```bash
git tag -a "$tag" "$release_commit" -m "vlab $version build $build"
git push origin "refs/tags/$tag"
mkdir -p "$assets"
git rev-parse "$tag^{commit}" > "$release_dir/commit.txt"
git archive --format=tar.gz --output="$release_dir/source.tar.gz" "$tag"
```

Keep `assets` for files you intend to publish. The source archive, build directories and private test records live outside it. Both Ubuntu builds will receive this same archive.

## 3. Build and test the Apple Silicon DMG

The candidate used the installed Qt **6.12.1** kit with a **14.4** deployment target. Use a fresh source directory and that same kit for compiling and packaging.

```bash
mac_src=$(mktemp -d "$release_dir/mac-src.XXXXXXXX")
tar -xzf "$release_dir/source.tar.gz" -C "$mac_src"
set -o pipefail
(
  set -eo pipefail
  cd "$mac_src"
  export PATH="$HOME/Qt/6.12.1/macos/bin:$PATH"
  xcode-select -p
  test "$(qmake6 -query QT_VERSION)" = 6.12.1
  ./configure.sh -A arm64 -M 14.4
  ./compile_all.sh -j 4
  make -C Distribution deployqt
) 2>&1 | tee "$release_dir/mac-build.log"
```

Continue once the build succeeds and the packaging script prints `Verified vlab-…`. It checks the app signatures. Copy the DMG, then test what a user receives.

```bash
dmg="vlab-$version-$build-with-qt-native.dmg"
cp "$mac_src/Distribution/$dmg" "$assets/"
hdiutil verify "$assets/$dmg"
mac_test=$(mktemp -d "$release_dir/mac-test.XXXXXXXX")
mkdir "$mac_test/mount" "$mac_test/Installed VLAB"
hdiutil attach -readonly -nobrowse -mountpoint "$mac_test/mount" "$assets/$dmg"
ditto "$mac_test/mount/browser.app" "$mac_test/Installed VLAB/browser.app"
ditto "$mac_test/mount/oofs" "$mac_test/Installed VLAB/oofs"
hdiutil detach "$mac_test/mount"
app="$mac_test/Installed VLAB/browser.app"
codesign --verify --deep --strict "$app"
lipo -archs "$app/Contents/MacOS/browser"
"$app/Contents/MacOS/dbin/version" -v -b -d
open "$app"
```

Confirm `arm64` and the new version, build and date. In Browser choose the copied `oofs`. Expand **10-manuals → 10-GettingStarted**, select **01-Lychnis**, then **Object → Get**. Right-click the Object Manager icon and choose **model → generate**. Open **materials → edit** and **description**. Save a text edit in the editor, choose **Utilities → Save changes** in Object Manager, then close and reopen the object and check the edit persisted. Use this disposable collection for all tests. Record the result and macOS version. The current script produces an **ad-hoc-signed** package.

## 4. Add the Ubuntu release workflow

The trial workflow established that the source builds and installed-model tests pass on GitHub-hosted Ubuntu AMD64. The release workflow is `.github/workflows/ubuntu-release.yml`. It uses `workflow_dispatch`, builds the selected tag on `ubuntu-24.04` and `ubuntu-24.04-arm`, and uploads each architecture's tarball, checksum and build log as a seven-day Actions artifact. The workflow only needs read access to repository contents. Merge it into `main` before starting it, because GitHub's manual Run button requires the workflow to exist on the default branch.

Each runner installs the dependencies used by the successful AMD64 trial: `build-essential qt6-base-dev libqt6opengl6-dev libglu1-mesa-dev libglut-dev libreadline-dev bison flex xxd xvfb xauth xfonts-base qt6-qpa-plugins libxcb-cursor0 libgl1-mesa-dri`. It verifies the runner architecture, builds with `./configure.sh` and `./compile_all.sh -j 4`, and checks the generated package name against the version and build from the selected tag.

## 5. Build and test both Ubuntu packages on GitHub

After the workflow is present on the default branch, open **Actions → Ubuntu release → Run workflow**. Select the release tag created in Step 2. The workflow must check out that tag, not the current tip of `main`. Confirm both ARM64 and AMD64 jobs finish successfully. The workflow commit may be newer than the release tag, because it controls how Actions runs while the built source still comes from the selected tag.

For each architecture, the workflow extracts the package into a clean directory, runs `bin/postinstall.sh`, verifies the version/build and executable machine type, then runs Lychnis, TexturedSurfaces and Multiview model checks under Xvfb and compares their output against the known hashes. Review the build and test logs in both jobs. These automated checks cover package construction and model tools. They do not replace the interactive Browser/Object Manager edit-save-reopen test on a native Ubuntu desktop.

Download both Actions artifacts to `$release_dir`. Keep the build logs and test results there. If a job fails, fix or investigate the workflow on the release branch, then rerun it against the same tag only if the source does not need to change. If source changes are needed, create a new release commit and tag, then rerun the macOS and both Ubuntu release checks for that tag.

## 6. Collect the assets and publish

Run on the Mac after both Actions jobs pass. Place both downloaded Ubuntu tarballs in `$assets` and verify each against its checksum file. Then generate a manifest covering exactly the three release packages.

```bash
(
  set -e
  cd "$assets"
  for platform in aarch64-unknown-linux-gnu x86_64-pc-linux-gnu; do
    pkg="vlab-$version-$build-$platform.tar.gz"
    shasum -a 256 -c "$release_dir/$pkg.sha256"
  done
  shasum -a 256 "$dmg" "vlab-$version-$build-aarch64-unknown-linux-gnu.tar.gz" \
    "vlab-$version-$build-x86_64-pc-linux-gnu.tar.gz" > SHA256SUMS
  shasum -a 256 -c SHA256SUMS
)
```

1. In GitHub **Releases**, draft a release and select the **existing tag**. Attach the DMG, the two tarballs and `SHA256SUMS` from `assets`. [GitHub release instructions](https://docs.github.com/en/repositories/releasing-projects-on-github/managing-releases-in-a-repository)
2. Label the downloads **macOS Apple Silicon**, **Ubuntu 24.04 ARM64** and **Ubuntu 24.04 Intel/AMD 64-bit**. Record the version/build, the macOS deployment target and the platforms actually tested. If Linux takes longer, keep the draft with the macOS asset and resume at step 5.
3. Publish. Download all four assets into a new directory and run `shasum -a 256 -c SHA256SUMS` there. All three packages should return `OK`.

## 7. Clean up after the downloads pass

1. **Archive the release record.** Keep the release tag, `main`, `maintenance/qt5` and `qt5-before-qt6`. Retain the assets, `commit.txt`, logs and test results under `$release_dir`. For a private archive of the Qt 6 comparison, keep `Distribution/vlab-6.0-qt6-d4d4c59/`, `docs/qt6-verification/` and both `docs/qt6-migration-*.md` files.
2. **Clear old packaging output.** On the Mac, the following moves only the named staging files and superseded packages out of the checkout. Inspect the retired folder before discarding it. The new release’s `mac-src.*` and `mac-test.*` directories can also go after testing.

   ```bash
   cd "$repo"
   retired=$(mktemp -d "$release_dir/retired.XXXXXXXX")
   for name in vlab-6.0-3619-0920392 vlab-6.0-3619-with-qt-native \
       vlab-6.0-3619-with-qt-native.dmg vlab-6.0 deploy.log; do
     if [ -e "Distribution/$name" ]; then mv "Distribution/$name" "$retired/"; fi
   done
   ```

3. **Retire review worktrees.** Run `git worktree list`. For each completed review, inspect `git -C <path> status --short` and keep any personal files or ignored builds you still want. Use `git worktree remove <path>` for `../vlab-qt6-review`, `../vlab-qt6-controls-review` and `/private/tmp/vlab-final.M5zODZix/src` when finished. Preview stale registrations with `git worktree prune --dry-run --verbose`, then run `git worktree prune -v`.
4. **Retain or remove the Actions workflow.** Keep `.github/workflows/ubuntu-release.yml` if you want to reuse it for future Ubuntu releases. Its uploaded artifacts expire according to the configured retention period, so keep your downloaded packages and logs under `$release_dir`. If the workflow is unsuitable, remove that workflow file in a reviewed commit. Leave working OOFS collections and users’ lab tables in place.
