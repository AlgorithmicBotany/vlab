# vlab (The Virtual Laboratory)

vlab is an environment for building and exploring plant models with L-systems.
Use Browser to find a model in your collection, then open its Object Manager
to run the model, edit its files, and save your changes.

## User Getting Started Guide

Published packages and their system requirements are on the [GitHub Releases page](https://github.com/AlgorithmicBotany/vlab/releases).
The steps below are for a **vlab 6** package. If you have a 5.x package, follow
the README included with that release. To build vlab 6 from source, see the
[Developer Getting Started Guide](#developer-getting-started-guide).

### Install on macOS

1. Open the vlab disk image (`.dmg`) and drag `browser.app` into Applications.
2. Copy the included `oofs` folder to a location where you can save changes,
   such as your Documents folder. This is your collection of example models.
3. Open `browser.app` from Applications. If macOS says it cannot verify the
   developer and you trust the download, use **System Settings → Privacy & Security → Open Anyway**.
   [Apple’s instructions for opening a downloaded app](https://support.apple.com/en-us/102445)

If you plan to run lpfg models, install the Xcode Command Line Tools by running
`xcode-select --install` in Terminal. The first example below uses cpfg.

### Install on Ubuntu 24.04 LTS

1. Install the runtime libraries and model compiler tools. Enable the Ubuntu
   Universe repository first if it is disabled.

   ```sh
   sudo apt update
   sudo apt install build-essential qt6-qpa-plugins libqt6openglwidgets6t64 \
     libqt6printsupport6t64 libglu1-mesa-dev libglut-dev libreadline8t64
   ```

2. Extract the vlab `.tar.gz` for your architecture into your home directory.
   The extracted folder contains `bin`, `docs`, and the example collection, `oofs`.
3. Open a terminal **in the extracted folder** and start Browser. The launcher
   runs the first-time setup automatically.

   ```sh
   ./bin/govlab.sh
   ```

### Open and run your first model

1. In Browser’s startup dialog, select **Local** and choose your writable
   `oofs` folder. Browser displays the collection as a tree.
2. Double-click branch names to expand the tree. Follow
   **10-manuals → 10-GettingStarted → 01-Lychnis**. Select **01-Lychnis** and
   choose **Object → Get** to open its Object Manager.
3. Right-click the model icon in the Object Manager and choose **model → generate**.
   A cpfg window opens with the flowering plant.
4. To try saving an edit, right-click the icon again and choose **description**.
   Edit the text and save it in the editor. This updates the working copy on
   your *lab table*. Choose **Utilities → Save changes** from the icon’s menu
   to write the edit back to your `oofs` collection.

For a guided tutorial, read [Getting Started (PDF)](docs/GettingStarted.pdf).
For the two modeling languages, see the [cpfg manual](docs/CPFGManual.pdf)
and [lpfg manual](docs/LPFGManual.pdf).

### Windows

L-studio is the native Windows modeling environment. Downloads are on the
[Algorithmic Botany software page](https://algorithmicbotany.org/virtual_laboratory/).

## Developer Getting Started Guide

### macOS

You will need to have Xcode Command Line Tools and Qt6 installed.
If you do not have Xcode, get it via Terminal with the command:
```
xcode-select --install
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

