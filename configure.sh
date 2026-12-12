#! /bin/bash

# remove the qmake stash file because when changes to the environmnet are made (new OSX, etc.)
# qmake projects need to pick up the change.
rm -f .qmake.stash

makebin=make
findbin=find
for tool in "$makebin" "$findbin"; do
  if ! command -v "$tool" >/dev/null; then
    echo "Required build tool '$tool' was not found in PATH." >&2
    exit 2
  fi
done

if ! [ -x ./configure.sh ]; then
  echo "Error, this script must be launched from the base directory of the VLab repository"
  exit -1
fi

platform=$(uname)

QMAKEOPTS=()

function create_cache() {
  if [[ -n "$CXX" ]]; then
    QMAKEOPTS+=("QMAKE_CXX=$CXX")
  fi
  if [[ -n "$CC" ]]; then
    QMAKEOPTS+=("QMAKE_CC=$CC")
  fi
  {
    printf 'qmakebin=%q\n' "$qmakebin"
    declare -p QMAKEOPTS
    cat <<'EOF'
function qmake_os() {
  "$qmakebin" "${QMAKEOPTS[@]}" "$@"
}

function configureBase() {
  qmake_os || exit 1
}
EOF
    cat <<EOF
function installScript() {
  cd Distribution
  $INSTALLSCRIPT $INSTALLOPTION
}
EOF
  } > config_cache.sh
  chmod +x config_cache.sh
}

function help() {
  echo "Usage: $0 [OPTION]"
  echo "    -A x Architecture setting: x should be one of 'arm64', 'x86', 'x86_64' or 'both' (x86 and x86_64). If not specified, will default to your compiler.'"
  echo "    -c   Clean all compilations"
  echo "    -M x Version of Max OS X to compile the system for (default: 13)"
  echo "    -h   Show this help"
}

function cleanCompile() {
  echo "Cleaning vlab"
  if [ -e Makefile ]; then
    $makebin clean
    rm -rf .binaries/*
  fi
  echo "Removing makefiles"
  IFS=$'\n' qmakefiles=($($findbin . -name \*.pro))
  for qm in ${qmakefiles[@]}; do
    m=$(dirname $qm)/Makefile
    if [ -e $pm ]; then
      rm -f $m
    fi
  done
  echo "Cleaning done"
}


macVersion="13"

wantClean=""

args=$(getopt A:cM:h $*)
if [ $? != 0 ]; then
  echo "Error, didn't recognised arguments"
  help
  exit -3
fi
set -- $args
while true; do
  case "$1" in
    -A)
      case "$platform" in
        "Linux")
          case "$2" in
            x86)
              QTARCHS="-m32"
              ;;
            x86_64)
              QTARCHS="-m64"
              ;;
            both)
              echo "Error, multiple architecture is not available on Linux"
              exit -2;
              ;;
            *)
              echo "Error, unknown arch '$2'"
              exit -1
              ;;
          esac
          ;;
          "Darwin")
          case "$2" in
            arm64)
              QTARCHS="arm64"
              INSTALLOPTION="--64"
              echo "CONFIG += arm64" > config_lpfg.pri
              ;;

            x86)
              QTARCHS="x86"
              INSTALLOPTION="--32"
              echo "CONFIG += x86" > config_lpfg.pri
              ;;
            x86_64)
              QTARCHS="x86_64"
              INSTALLOPTION="--64"
              echo "CONFIG += x86_64" > config_lpfg.pri
              ;;
            both)
              QTARCHS="'x86 x86_64'"
              INSTALLOPTION="--both"
              echo "CONFIG += x86 x86_64" > config_lpfg.pri
              ;;
            *)
              echo "Error, unknown arch '$2'"
              exit -1
              ;;
          esac
          ;;
          *)
          echo "Error, architecture specification is not supported for your platform '$platform'"
          exit -2;
      esac
          shift
          ;;
        -h)
          help
          exit 0
          ;;
        -M)
          macVersion="$2"
          shift
          ;;
        -c)
          wantClean="yes"
          ;;
        --)
          break
          ;;
      esac
  shift
done
installdir=$(pwd)/.binaries

case "$platform" in
  Darwin)
    echo "macOS deployment_target is '$macVersion'"
    deployment_target=$macVersion

    QMAKEOPTS+=(-spec macx-clang QMAKE_MAC_SDK=macosx QMAKE_MACOSX_DEPLOYMENT_TARGET=$deployment_target CONFIG+="$QTARCHS" CONFIG+="c++11")
    INSTALLSCRIPT="./vlab-macdeployqt.sh"
    ;;
  Linux)
    INSTALLSCRIPT=""
    INSTALLOPTION=""
    if [ ! -z "$QTARCHS" ]; then
      QMAKEOPTS+=(QMAKE_CXXFLAGS=$QTARCHS -stdlib=libc++ QMAKE_CFLAGS=$QTARCHS QMAKE_LFLAGS=$QTARCHS -stdlib=libc++  CONFIG+="c++11")
    fi
    ;;
  *)
    echo "Error, cannot compile for OS '$OS'"
    exit -2
    ;;
esac

if ! [ -z "$wantClean" ]; then
  cleanCompile
  exit 0
fi

find_qmake6() {
  local candidate
  for candidate in qmake6 qmake; do
    qmakebin=$(type -P "$candidate") || continue
    [[ $qmakebin == /* ]] || qmakebin="$PWD/$qmakebin"
    qt_version=$("$qmakebin" -query QT_VERSION 2>/dev/null) || continue
    if [[ $qt_version == 6.* ]]; then
      return 0
    fi
  done
  return 1
}

if ! find_qmake6; then
  echo "Qt 6 qmake was not found. Install qmake6 or add your Qt 6 kit to PATH." >&2
  exit 2
fi
echo "Using Qt $qt_version ($qmakebin)"
case "$platform/$qt_version" in
  Darwin/6.11.0|Darwin/6.11.1)
    echo "Warning: Qt $qt_version on macOS can crash editor startup and LPFG OBJ export. Use Qt 6.11.2 or a later 6.11 patch release." >&2
    ;;
esac

create_cache

source ./config_cache.sh

configureBase

