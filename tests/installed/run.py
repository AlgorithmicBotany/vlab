"""Exercise an installed vlab package with disposable LPFG and CPFG models."""

import argparse
from collections import Counter
import hashlib
import json
import os
from pathlib import Path
import platform
import pwd
import re
import resource
import shutil
import signal
import subprocess
import sys
import tempfile
import time

HERE = Path(__file__).resolve().parent
MAC = sys.platform == "darwin"
MULTIVIEW = "ext/10-manuals/ext/12-LPFG/ext/Multiview"
CPFG_CASES = json.loads((HERE / "cpfg.json").read_text())


def require(condition, message):
    if not condition:
        raise RuntimeError(message)


def stop_group(process):
    # Only processes launched with start_new_session=True belong to this group.
    try:
        os.killpg(process.pid, signal.SIGTERM)
    except ProcessLookupError:
        pass
    try:
        process.wait(timeout=5)
    except subprocess.TimeoutExpired:
        os.killpg(process.pid, signal.SIGKILL)
        process.wait(timeout=5)


def wait_for(condition, label, timeout, browser=None, phase=None):
    deadline = time.monotonic() + timeout
    while not condition():
        if browser and browser.poll() is not None:
            raise RuntimeError(f"Browser exited {browser.returncode} before {label}")
        if phase and (phase / "failure").exists():
            raise RuntimeError((phase / "failure").read_text())
        if phase:
            for app in ("object", "vlabTextEdit", "cpfg"):
                record = phase / (app + ".json")
                if record.exists():
                    try:
                        os.kill(json.loads(record.read_text())["pid"], 0)
                    except ProcessLookupError:
                        raise RuntimeError(f"{app} exited before {label}, see {phase}/browser.stderr")
        if time.monotonic() >= deadline:
            raise RuntimeError(f"Timed out waiting for {label}")
        time.sleep(0.1)


def command(folder, name, argv, cwd, env, timeout, expected=0):
    with (folder / (name + ".stdout")).open("wb") as out, \
            (folder / (name + ".stderr")).open("wb") as err:
        process = subprocess.Popen(argv, cwd=cwd, env=env, stdout=out, stderr=err,
                                   stdin=subprocess.DEVNULL, start_new_session=True)
        try:
            process.wait(timeout=timeout)
        finally:
            if process.poll() is None:
                stop_group(process)
            (folder / (name + ".exit")).write_text(f"{process.returncode}\n")
    require(process.returncode == expected,
            f"{name} returned {process.returncode}, expected {expected} (see {folder})")
    return process


def build_driver(folder, timeout):
    build = folder / "driver"
    build.mkdir()
    command(build, "qmake", ["qmake6", HERE / "driver.pro"], build, None, timeout)
    command(build, "make", ["make", "-j2"], build, None, timeout)
    return build / "plugins"


def environment(suite, folder):
    profile = folder / "profile"
    (profile / ".vlab/tmp").mkdir(parents=True)
    env = {k: v for k, v in os.environ.items()
           if not k.startswith(("QT_", "VLAB", "LPFG", "DYLD_", "LD_LIBRARY_"))}
    env.update(HOME=str(profile), CFFIXED_USER_HOME=str(profile),
               XDG_CONFIG_HOME=str(profile), VLABROOT=str(suite), TMPDIR=str(folder),
               PATH="/usr/bin:/bin:/usr/sbin:/sbin", LANG="en_US.UTF-8" if MAC else "C.UTF-8")
    if MAC:
        prefix = suite / "Contents/MacOS"
        env["PATH"] = f"{prefix}/dbin:{prefix}/bin:{env['PATH']}"
    else:
        require((suite / "bin/sourceme.sh").exists(), "Run ./bin/postinstall.sh in the package first")
        loaded = subprocess.check_output(
            ["bash", "-ec", 'set -a; . ./bin/sourceme.sh >/dev/null; env -0'],
            env=env, cwd=suite, timeout=10)
        env.update(entry.decode().split("=", 1) for entry in loaded.split(b"\0") if entry)
        require(Path(env["VLABROOT"]).resolve() == suite, "Rerun postinstall.sh after moving package")
        runtime = profile / "runtime"
        runtime.mkdir(mode=0o700)
        env.update(QT_QPA_PLATFORM="xcb", LIBGL_ALWAYS_SOFTWARE="1", XDG_RUNTIME_DIR=str(runtime))
    return env


def exercise_gui(folder, suite, tools, env, plugins, model, timeout, checkpoint, cpfg=None):
    # vlabd's rendezvous file uses getpwuid(), even with a disposable HOME.
    account_tmp = Path(pwd.getpwuid(os.getuid()).pw_dir) / ".vlab/tmp"
    account_tmp.mkdir(parents=True, exist_ok=True)
    registration = account_tmp / f"vlabd{os.getuid()}"
    clipboard = account_tmp / f"cutCopyPaste{os.getuid()}"
    require(not registration.exists() and not clipboard.exists(),
            "Existing daemon or clipboard. Run under an idle, dedicated test account.")
    daemon = command(folder, "daemon", [tools / "vlabd"], folder, env, timeout)
    try:
        wait_for(lambda: registration.exists() and registration.stat().st_size,
                 "test daemon registration", 10)
        pid = int(registration.read_text().split(",")[0])
        require(os.getpgid(pid) == daemon.pid, "Daemon belongs to another session")
        if cpfg is None:
            with (model / "specifications").open("a") as specs:
                specs.write("\nTest description:\n\tvlabTextEdit description.txt\n")
            original = (model / "description.txt").read_bytes()
        apps = ("browser", "object", "cpfg" if cpfg else "vlabTextEdit")
        ready = "frame-ready" if cpfg else "editor-ready"
        marker = "vlab test " + folder.name
        for name in (("generate",) if cpfg else ("edit", "reopen")):
            phase = folder / name
            phase.mkdir()
            local = dict(env, QT_QPA_GENERIC_PLUGINS="vlabworkflow", QT_PLUGIN_PATH=str(plugins),
                         VLAB_TEST_PHASE=name, VLAB_TEST_DIR=str(phase), VLAB_TEST_MARKER=marker)
            with (phase / "browser.stdout").open("wb") as out, (phase / "browser.stderr").open("wb") as err:
                process = subprocess.Popen([tools / "browser", "-nofork", model], env=local,
                                           cwd=folder, stdout=out, stderr=err, start_new_session=True)
                try:
                    def observe(file):
                        wait_for(lambda: (phase / file).exists(), name + "/" + file,
                                 timeout, process, phase)
                        checkpoint(name + "/" + file)

                    for step in ("selected", "lab", ready):
                        observe(step)
                    for app in apps:
                        info = json.loads((phase / (app + ".json")).read_text())
                        require(Path(info["binary"]).is_relative_to(suite),
                                f"{app} launched from {info['binary']}")
                    lab = Path((phase / "lab").read_text()).resolve()
                    require(lab.parent == folder / "profile/.vlab/tmp", f"Unexpected lab table {lab}")
                    if cpfg:
                        require(Path((phase / ready).read_text()).resolve() == lab,
                                "CPFG opened a different lab table")
                        for asset in cpfg["assets"]:
                            require((lab / asset).read_bytes() == (model / asset).read_bytes(),
                                    f"Lab table asset differs: {asset}")
                    elif name == "edit":
                        first_lab = lab
                        edited = (lab / "description.txt").read_bytes()
                        require(marker.encode() in edited, "Editor did not save to lab table")
                        require((model / "description.txt").read_bytes() == original,
                                "Editor changed OOFS before Save changes")
                        (phase / "save").touch()
                        observe("saved")
                        require((model / "description.txt").read_bytes() == edited,
                                "OOFS does not match the lab table")
                    else:
                        require(first_lab != lab and (lab / "description.txt").read_bytes() == edited,
                                "Fresh lab table lost the edit")
                finally:
                    (phase / "finish").touch()
                    try:
                        process.wait(timeout=10)
                    except subprocess.TimeoutExpired:
                        stop_group(process)
                    (phase / "browser.exit").write_text(f"{process.returncode}\n")
                require(process.returncode == 0, f"Browser exited with {process.returncode}")
                wait_for(lambda: all((phase / (app + ".done")).exists() for app in apps),
                         name + " shutdown", 10)
    finally:
        stop_group(daemon)
        wait_for(lambda: not registration.exists(), "test daemon shutdown", 10)


def exercise_multiview(folder, fixture, tools, env, references, timeout, checkpoint):
    model = folder / "multiview"
    shutil.copytree(fixture, model)
    source = model / "lsystem.l"
    original = source.read_bytes()
    require(b"Start: {" in original, "Missing Multiview Start block")
    source.write_bytes(original.replace(b"Start: {", b"Start: {\n  int invalid_expression = ;", 1))
    command(folder, "invalid", [tools / "lpfg", "-c", "lsystem.l"], model, env, timeout, expected=1)
    diagnostic = "".join((folder / ("invalid." + stream)).read_text(errors="replace")
                         for stream in ("stdout", "stderr"))
    require(re.search(r"lsystem\.l:\d+:\d+: error: .+", diagnostic),
            "Compiler did not identify the invalid expression in lsystem.l")
    checkpoint("invalid model rejected with source location")
    source.write_bytes(original)
    for artifact in ("frame.png", "shape.obj", "shape.mtl"):
        (model / artifact).unlink(missing_ok=True)
    command(folder, "export", [tools / "lpfg", "-out", "shape.obj", "lsystem.l", "view.v",
                               "material.mat"], model, env, timeout)
    for name in ("shape.obj", "shape.mtl"):
        actual = hashlib.sha256((model / name).read_bytes()).hexdigest()
        require(actual == references[name], f"{name}: expected {references[name]}, got {actual}")
        checkpoint(name + " matched")
    command(folder, "render", [tools / "lpfg", "-w", "600", "600", "-out", "frame.png",
                               "lsystem.l", "view.v", "anim.a", "material.mat"], model, env, timeout)
    frame = model / "frame.png"
    require(frame.read_bytes().startswith(b"\x89PNG\r\n\x1a\n"), "Missing Multiview PNG")
    checkpoint("rendered multiview/frame.png")


def derive_string(folder, tools, env, fixture, case, timeout):
    model = folder / "batch"
    shutil.copytree(fixture, model)
    output = model / case["output"]
    output.unlink(missing_ok=True)
    command(folder, "derive", [tools / "cpfg", *case["batch"]], model, env, timeout)
    actual = hashlib.sha256(output.read_bytes()).hexdigest()
    require(actual == case["sha256"], f"{output.name}: expected {case['sha256']}, got {actual}")


def warnings(prefix):
    messages = Counter()
    for stream in ("stdout", "stderr"):
        log = prefix.with_suffix("." + stream)
        if log.is_file():
            for line in log.read_text(errors="replace").splitlines():
                if re.search(r"\bwarning\b", line, re.IGNORECASE):
                    messages[line.strip()] += 1
    return messages


def run(args, folder, plugins):
    suite = args.package
    tools = suite / ("Contents/MacOS/dbin" if MAC else "bin")
    report = dict(commit=args.commit, package=str(suite), platform=platform.platform(),
                  arch=platform.machine(), display=os.getenv("DISPLAY"), steps=[], failures=[],
                  file_limits=resource.getrlimit(resource.RLIMIT_NOFILE), cases={})
    if not MAC and Path("/etc/os-release").is_file():
        report["os"] = next(line.split("=", 1)[1].strip('"') for line in
                            Path("/etc/os-release").read_text().splitlines()
                            if line.startswith("PRETTY_NAME="))

    def checkpoint(step):
        report["steps"].append(f"{name}/{step}")
        print(folder.name, name, step, flush=True)

    env = environment(suite, folder)
    command(folder, "version", [tools / "version", "-v", "-b", "-d"], folder, env, args.timeout)
    report["version"] = (folder / "version.stdout").read_text().strip()
    for name in args.cases:
        case = CPFG_CASES.get(name)
        fixture = args.oofs / (case["fixture"] if case else MULTIVIEW)
        # Keep existing Multiview evidence paths for consumers of the first runner.
        root = folder / name if case else folder
        root.mkdir(exist_ok=True)
        if case:
            env = environment(suite, root)
        result = report["cases"][name] = {"failures": []}
        started = time.monotonic()
        workflows = ("derive", "generate") if case else ("editor", "export")
        for workflow in workflows:
            try:
                if workflow == "derive":
                    derive_string(root, tools, env, fixture, case, args.timeout)
                    checkpoint("derived string matched")
                elif workflow == "export":
                    references = json.loads(args.expected.read_text())
                    exercise_multiview(root, fixture, tools, env, references, args.timeout, checkpoint)
                else:
                    model = root / "Model with spaces"
                    shutil.copytree(fixture, model)
                    exercise_gui(root, suite, tools, env, plugins, model, args.timeout, checkpoint, case)
            except (OSError, ValueError, KeyError, RuntimeError, subprocess.SubprocessError) as error:
                failure = f"{name}/{workflow}: {error}"
                result["failures"].append(failure)
                report["failures"].append(failure)
                print(failure, file=sys.stderr)
        result["seconds"] = round(time.monotonic() - started, 2)
        result["passed"] = not result["failures"]
        if case:
            batch = warnings(root / "derive")
            gui = warnings(root / "generate/browser")
            result["warnings"] = {"batch": batch, "generate": gui,
                                  "batch_only": batch - gui, "generate_only": gui - batch}
        else:
            result["warnings"] = {action: warnings(root / action)
                                  for action in ("edit/browser", "reopen/browser", "export", "render")}
    browser_info = folder / "edit/browser.json"
    if browser_info.exists():
        report["browser"] = json.loads(browser_info.read_text())
    (folder / "results.json").write_text(json.dumps(report, indent=2) + "\n")
    return not report["failures"]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for option in ("package", "oofs", "results"):
        parser.add_argument("--" + option, required=True, type=Path)
    parser.add_argument("--commit", required=True, help="Source commit used to build the package")
    parser.add_argument("--expected", type=Path, default=HERE / "exports.json")
    parser.add_argument("--case", choices=["multiview", *CPFG_CASES],
                        help="Run a single model (default: all)")
    parser.add_argument("--timeout", type=int, default=120, help="Seconds per action or command")
    parser.add_argument("--runs", type=int, choices=range(1, 7), default=2)
    args = parser.parse_args()
    args.cases = [args.case] if args.case else ["multiview", *CPFG_CASES]
    args.package = args.package.resolve()
    args.oofs = args.oofs.resolve()
    args.results.mkdir(parents=True, exist_ok=True)
    folder = Path(tempfile.mkdtemp(prefix="vlab-", dir=args.results)).resolve()
    print("Results:", folder, flush=True)
    plugins = build_driver(folder, args.timeout)
    passed = True
    for index in range(args.runs):
        case = folder / f"run-{index + 1}"
        case.mkdir()
        if not run(args, case, plugins):
            passed = False
    return 0 if passed else 1


if __name__ == "__main__":
    sys.exit(main())
