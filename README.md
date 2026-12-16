# vlab
## The virtual laboratory

## Developer Getting Started Guide

### OSX

You will need to have Xcode Command Line Tools and Qt6 installed.
If you do not have Xcode, get it via Terminal with the command:
```
xcode-select -install 
```
This should install the command line tools only and not the IDE.
Then install Qt: https://doc.qt.io/qt-6/gettingstarted.html
Alternatively, install Qt via Homebrew (https://formulae.brew.sh/formula/qt6) or Macports (https://ports.macports.org/port/qt6/).

On macOS with Qt 6.11, use 6.11.2 or a later patch release in that series.
Qt 6.11.2 fixes a Cocoa image conversion that can crash editor startup and LPFG OBJ export. [Upstream Qt fix](https://github.com/qt/qtbase/commit/08e464f85597)

Put the same kit first on `PATH` for both building and packaging so that
`qmake6` and `macdeployqt` use the same Qt libraries. For a standard Qt installation, run

```sh
export PATH="$HOME/Qt/6.11.2/macos/bin:$PATH"
```

To compile vlab, go to the source directory and run: 
```
./configure.sh -A {arm64 | x86 | x86_64} -M {macOS version}
./compile_all.sh
```

To package the macOS build, run this command from the source directory.

```sh
make -C Distribution deployqt
```

You can also run `./vlab-macdeployqt.sh` from `Distribution`. Both commands
use the Qt kit selected by configure, verify the ad-hoc signatures on Browser
and the helper apps, and create `Distribution/vlab-<version>-<build>-with-qt-native.dmg`.

### Ubuntu

The Linux build targets Ubuntu 24.04 LTS with the distribution’s Qt 6.4.2 packages.
Enable the Universe repository if it is disabled, then run these commands from the source directory.

```
sudo apt update
sudo ./install_ubuntu_reqs.sh
./configure.sh
./compile_all.sh
```

### Fedora

A legacy version of Fedora is listed in `install_fedora_reqs.sh`.
Newer versions were not tested.

Configure script auto-detection seems spotty on Fedora, so you may need to be
explicit about being 64-bit, using the -A flag.

```
sudo ./install_fedora_reqs.sh
./configure.sh -A 64
./compile_all.sh
```

### Windows, using Windows Subsystem for Linux (WSL)

On Windows 10 (build 19041 and higher) or Windows 11, you will need to install WSL 2 and a Linux distribution.
You can install both at the same time using the Windows Command Prompt (in administator mode):
```
wsl --install -d Ubuntu-24.04
```
Then follow the Ubuntu build instructions above.

## Version Numbering

The build number and date are stored in two files:

 1. `libs/misc/version.cpp`: there are functions `version_major`,
   `version_minor`, `version_minor_minor`, `build_number`, and
   `build_date_string` which return the current values.
 2. `Lstudio/Lstudio.rc`: the `VS_VERSION_INFO` block has the version/build
   number four times: under keys `FILEVERSION` and `PRODUCTVERSION`, then
   again a few lines later as the argument to `VALUE "FileVersion"` and
   `VALUE "ProductVersion"`.

## Contact

The home page for vlab is:
http://www.algorithmicbotany.org/virtual_laboratory/

Email: vlab.algorithmicbotany@gmail.com

# L-studio

L-studio can be compiled on Windows 10/11 using Microsoft Visual Studio.
The current source code was tested with Microsoft Visual Studio Community 2022 (64-bit) Version 17.14.12.
To build, open `Distribution.sln` in the `Distribution` folder, select `Release` and `Win32` as the configuration (`x64` is not currently supported), and then Build Solution.
Ensure that `flex` and `bison` are installed and can be run from the command line (https://github.com/lexxmark/winflexbison).
To create the distributable zip files, install `7z` from https://www.7-zip.org/ and ensure the `7z.exe` is accessible from the command line.

