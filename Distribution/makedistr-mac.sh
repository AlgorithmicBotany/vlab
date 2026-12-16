#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
source ./macos-apps.sh

binaries=../.binaries
version=$("$binaries/version.app/Contents/MacOS/version")
root="$PWD/vlab-$version"
# Assemble a fresh tree. A failed copy must not leave a partial build for deployqt.
work=$(mktemp -d "$PWD/.vlab-stage.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
app="$work/browser.app"
cp -Rp "$binaries/browser.app" "$app"
contents="$app/Contents"
resources="$contents/Resources"
plugins="$contents/Plug-ins"
mkdir -p "$contents/System" "$plugins" "$resources"/{config,English.lproj,oofs,bin,dbin}
touch "$resources/TopLevelMarker"
ln -s ../Resources/bin "$contents/MacOS/bin"
ln -s ../Resources/dbin "$contents/MacOS/dbin"
cp -p ../config/default_configs/OSX/object "$resources/config/"
plutil -replace CFBundleShortVersionString -string "$version" "$contents/Info.plist"

for name in "${system_apps[@]}"; do
  cp -Rp "$binaries/$name.app" "$contents/System/"
done
for name in "${plugin_apps[@]}"; do
  cp -Rp "$binaries/$name.app" "$plugins/"
done

# Keep the paths used to compile environment programs while sealing the data as resources.
cp -p ../.libraries/libcomm.a ../libs/comm/{message.c,comm_lib.h} ../awkped/awkped "$resources/"
for file in libcomm.a message.c comm_lib.h awkped; do
  ln -s "../Resources/$file" "$plugins/$file"
done

lpfg="$plugins/lpfg.app/Contents"
for script in cmpl.sh preproc.sh; do
  mv "$lpfg/MacOS/$script" "$lpfg/Resources/$script"
  install -m 755 "$lpfg/Resources/$script" "$resources/bin/$script"
done
VLABROOT="$app" "$binaries/updatebin"
for script in cmpl.sh preproc.sh; do
  ln -s "../Resources/$script" "$lpfg/MacOS/$script"
  ln -s "../bin/$script" "$resources/dbin/$script"
done

cp -Rp "$binaries/raserver.app" "$work/"
raresources="$work/raserver.app/Contents/Resources"
mkdir -p "$raresources"
cp -p ../config/default_configs/rapasswords "$raresources/"

chmod 755 "$work"
rm -rf "$root"
mv "$work" "$root"
echo "Staged VLAB in $root"
