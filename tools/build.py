"""Link one logger image from a source tree and write firmware.elf, firmware.map and link.txt."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import shlex
import shutil
import subprocess
import tempfile

ARM = "arm-none-eabi-"
TARGET = ["-mcpu=cortex-m4", "-mthumb", "-mfloat-abi=soft"]
LOCK = Path(__file__).resolve().parent / "toolchain-lock.json"


def run(cmd, cwd):
    result = subprocess.run(cmd, cwd=cwd, env=dict(os.environ, LC_ALL="C", SOURCE_DATE_EPOCH="0"),
                            text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=90)
    if result.returncode:
        raise SystemExit(f"{shlex.join(map(str, cmd))}: exit {result.returncode}\n{result.stdout}")
    return result.stdout


def toolchain():
    prefix = Path(shutil.which(ARM + "gcc")).resolve().parents[1]
    multilib = run([ARM + "gcc", *TARGET, "-print-multi-directory"], "/").strip()
    libc = prefix / "lib/arm-none-eabi/newlib" / multilib / "libc_nano.a"
    libgcc = Path(run([ARM + "gcc", *TARGET, "-print-libgcc-file-name"], "/").strip()).resolve()
    lock = json.loads(LOCK.read_text())
    for library in (libc, libgcc):
        if hashlib.sha256(library.read_bytes()).hexdigest() != lock[library.name]:
            raise SystemExit(f"Unexpected toolchain archive: {library.name}")
    return prefix / "include/newlib", libc, libgcc


def build(source, output):
    mode = (source / "float-link.txt").read_text().strip()
    if mode not in {"on", "off"}:
        raise SystemExit("float-link.txt must contain on or off")
    headers, libc, libgcc = toolchain()
    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp)
        shutil.copytree(source / "src", work / "src")
        (work / "libs").mkdir()
        for library in (libc, libgcc):
            shutil.copyfile(library, work / "libs" / library.name)
        (work / "newlib").symlink_to(headers, target_is_directory=True)
        objects = []
        for name in ("startup", "logger", "ram_io"):
            run([ARM + "gcc", *TARGET, "-Os", "-std=gnu11", "-ffreestanding", "-fno-builtin", "-fno-ident",
                 "-ffunction-sections", "-fdata-sections", "-fno-unwind-tables", "-fno-asynchronous-unwind-tables",
                 "-Wall", "-Wextra", "-Werror", "-isystem", "newlib/nano", "-isystem", "newlib",
                 "-c", f"src/{name}.c", "-o", f"{name}.o"], work)
            objects.append(f"{name}.o")
        link = [ARM + "ld", "-nostdlib", "-z", "max-page-size=4096", "--build-id=none", "--strip-debug",
                "--gc-sections", "-T", "src/memory.ld", "--print-memory-usage", "-Map=firmware.map",
                "-o", "firmware.elf"]
        if mode == "on":
            link += ["-u", "_printf_float"]
        link += objects + ["--start-group", "libs/libc_nano.a", "libs/libgcc.a", "--end-group"]
        usage = run(link, work)
        if run([ARM + "nm", "-u", "firmware.elf"], work).strip():
            raise SystemExit("Unresolved symbols")
        for name in ("firmware.elf", "firmware.map"):
            shutil.copyfile(work / name, output / name)
        (output / "link.txt").write_text("$ " + shlex.join(link) + "\n" + usage)
        print(usage, end="")
    for name in ("firmware.elf", "firmware.map"):
        print(hashlib.sha256((output / name).read_bytes()).hexdigest(), name)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    build(args.source, args.output)
