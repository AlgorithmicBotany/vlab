#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
source ./macos-apps.sh
source ../config_cache.sh
qt_bins=$("$qmakebin" -query QT_HOST_BINS)

version_tool=../.binaries/version.app/Contents/MacOS/version
version=$("$version_tool")
build=$("$version_tool" -b)
name="vlab-$version-$build-with-qt-native"
work=$(mktemp -d "$PWD/.vlab-deploy.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
package="$work/$name"
cp -Rp "vlab-$version" "$package"
app="$package/browser.app"
contents="$app/Contents"
helpers=()
for name_of_app in "${system_apps[@]}"; do
  helpers+=("$contents/System/$name_of_app.app")
done
for name_of_app in "${plugin_apps[@]}"; do
  helpers+=("$contents/Plug-ins/$name_of_app.app")
done

# Check spelling even on case-insensitive volumes.
check_executable() {
  local bundle=$1 name binary
  name=${bundle##*/}
  name=${name%.app}
  if [[ $(plutil -extract CFBundleExecutable raw -o - "$bundle/Contents/Info.plist") == "$name" ]]; then
    for binary in "$bundle/Contents/MacOS/"*; do
      if [[ ${binary##*/} == "$name" && -f "$binary" && -x "$binary" ]]; then
        return 0
      fi
    done
  fi
  echo "Invalid bundle executable in $bundle (expected $name)" >&2
  return 1
}

check_executable "$app"
check_executable "$package/raserver.app"
args=()
for helper in "${helpers[@]}"; do
  check_executable "$helper"
  exe=${helper##*/}
  exe=${exe%.app}
  if [[ ! -x "$contents/MacOS/dbin/$exe" ]]; then
    echo "Missing launcher for $exe" >&2
    exit 1
  fi
  args+=("-executable=$helper/Contents/MacOS/$exe")
done

# macdeployqt also reports some deployment errors only in its log.
if ! "$qt_bins/macdeployqt" "$app" -no-codesign "${args[@]}" > deploy.log 2>&1 ||
   grep -q '^ERROR:' deploy.log; then
  cat deploy.log >&2
  exit 1
fi

# Install names and rpaths are final. Sign nested code before its enclosing bundle.
for code in "$contents"/Frameworks/*.framework "$contents"/PlugIns/*/*.dylib "${helpers[@]}" "$package/raserver.app" "$app"; do
  codesign --force --sign - "$code"
done
for bundle in "${helpers[@]}" "$package/raserver.app" "$app"; do
  codesign --verify --deep --strict "$bundle"
done

cp -Rp ../oofs Gifts "$package/"
cp -p README.mac "$package/README"
if [[ -z ${dont_package:-} ]]; then
  hdiutil create -fs HFS+ -srcfolder "$package" -volname "$name" "$work/$name.dmg"
  mv -f "$work/$name.dmg" "$name.dmg"
fi
rm -rf "$name"
mv "$package" "$name"
echo "Verified $name"
