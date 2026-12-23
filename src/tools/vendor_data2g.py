#!/usr/bin/env python3
# Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
"""Copy the Data2G FM native core and zlib into src/native/third_party/data2g.

Usage:
    python tools/vendor_data2g.py <path-to-Data2G-checkout> <zlib-1.3.2.tar.gz>

The files are copied as-is, then a targeted Apple compatibility patch is
applied. Only what hook/data2g.dart compiles is kept:
native/core without its device backends (rig, monitor and the qt / android /
miniaudio audio drivers) or the HF tables the FM profile replaces,
native/profiles/fm, pocketfft, Data2G's license
files, and zlib's deflate/inflate sources (Data2G's own cmake/zlib.cmake set).
UPSTREAM.md records the Data2G revision and the zlib hash.
"""

import hashlib
import shutil
import subprocess
import sys
import tarfile
from pathlib import Path

ZLIB_VERSION = "1.3.2"
ZLIB_SHA256 = "bb329a0a2cd0274d05519d61c667c062e06990d72e125ee2dfa8de64f0119d16"
ZLIB_FILES = [
    "adler32.c", "compress.c", "crc32.c", "deflate.c", "infback.c", "inffast.c",
    "inflate.c", "inftrees.c", "trees.c", "uncompr.c", "zutil.c",
    "crc32.h", "deflate.h", "gzguts.h", "inffast.h", "inffixed.h", "inflate.h",
    "inftrees.h", "trees.h", "zconf.h", "zlib.h", "zutil.h", "LICENSE",
]
CORE_EXCLUDE = (
    ("rig",),
    ("monitor",),
    ("audio", "qt"),
    ("audio", "android"),
    ("audio", "miniaudio"),
)
SOURCE_SUFFIXES = {".cpp", ".hpp", ".h"}


def git(repo: Path, *args: str) -> str:
    return subprocess.check_output(["git", "-C", str(repo), *args], text=True).strip()


def copy_tree(src: Path, dst: Path, exclude=()) -> int:
    count = 0
    for f in sorted(src.rglob("*")):
        if not f.is_file() or f.suffix not in SOURCE_SUFFIXES:
            continue
        rel = f.relative_to(src)
        if any(rel.parts[: len(e)] == e for e in exclude):
            continue
        out = dst / rel
        out.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(f, out)
        count += 1
    return count


def main() -> int:
    if len(sys.argv) != 3:
        print(__doc__)
        return 2
    repo = Path(sys.argv[1]).resolve()
    tarball = Path(sys.argv[2]).resolve()
    native = repo / "native"
    if not (native / "core" / "arq" / "engine.hpp").is_file():
        print(f"{repo} is not a Data2G checkout")
        return 1
    if git(repo, "status", "--porcelain", "--", "native", "LICENSE", "LICENSE_exception", "LICENSE_ion"):
        print("The Data2G checkout has local changes under native/; vendor a clean revision.")
        return 1
    digest = hashlib.sha256(tarball.read_bytes()).hexdigest()
    if digest != ZLIB_SHA256:
        print(f"{tarball}: sha256 {digest}, expected {ZLIB_SHA256}")
        return 1

    script = Path(__file__).resolve()
    project = script.parents[2]
    dest = script.parents[1] / "native" / "third_party" / "data2g"
    if dest.exists():
        shutil.rmtree(dest)
    n = copy_tree(native / "core", dest / "core", CORE_EXCLUDE)
    n += copy_tree(native / "profiles" / "fm", dest / "profiles" / "fm")
    # The FM profile's tables replace HF's same-named ones (Data2G's CMake does
    # the same): drop HF's, so only FM's can be compiled or included.
    for f in (dest / "profiles" / "fm" / "generated").iterdir():
        hf = dest / "core" / "generated" / f.name
        if hf.exists():
            hf.unlink()
            n -= 1
    n += copy_tree(native / "third_party" / "pocketfft", dest / "third_party" / "pocketfft")
    shutil.copyfile(native / "third_party" / "pocketfft" / "LICENSE", dest / "third_party" / "pocketfft" / "LICENSE")
    for name in ("LICENSE", "LICENSE_exception", "LICENSE_ion"):
        shutil.copyfile(repo / name, dest / name)
    subprocess.run(
        ["git", "apply", "--ignore-space-change", str(script.with_name("data2g-apple-charconv.patch"))],
        cwd=project,
        check=True,
    )

    zdest = dest / "third_party" / "zlib"
    zdest.mkdir(parents=True)
    with tarfile.open(tarball) as tar:
        prefix = f"zlib-{ZLIB_VERSION}/"
        for name in ZLIB_FILES:
            member = tar.getmember(prefix + name)
            (zdest / name).write_bytes(tar.extractfile(member).read())

    rev = git(repo, "rev-parse", "HEAD")
    version = ""
    for line in (native / "CMakeLists.txt").read_text(encoding="utf-8").splitlines():
        if line.startswith('set(DATA2G_VERSION "'):
            version = line.split('"')[1]
    (dest / "UPSTREAM.md").write_text(
        "# Vendored Data2G (FM profile)\n\n"
        "Copies of upstream files plus `tools/data2g-apple-charconv.patch`,\n"
        "applied by `python tools/vendor_data2g.py`. The patch keeps Data2G\n"
        "buildable at the macOS 12 and iOS 15 deployment targets by using\n"
        "locale-independent round-trip formatting for recorder JSON where\n"
        "floating-point `std::to_chars` is unavailable. It does not affect the\n"
        "modem protocol. HTCommander's C ABI shim is `native/data2g_fm_ffi.cpp`.\n\n"
        f"- Data2G: https://github.com/arodland/Data2G at `{rev}`\n"
        f"- Data2G version: `{version}`\n"
        "- Copied: `native/core/` without `rig/`, `monitor/` and the `audio/qt`,\n"
        "  `audio/android`, `audio/miniaudio` backends, and without the\n"
        "  `core/generated/` files that `profiles/fm/generated/` replaces; `native/profiles/fm/`;\n"
        "  `native/third_party/pocketfft/`; `LICENSE`, `LICENSE_exception`, `LICENSE_ion`.\n"
        f"- zlib {ZLIB_VERSION}: deflate/inflate sources only (Data2G's `cmake/zlib.cmake` set),\n"
        f"  from `zlib-{ZLIB_VERSION}.tar.gz`, sha256 `{ZLIB_SHA256}`.\n\n"
        "Licenses: Data2G is Artistic License 2.0 with the Data2G Interface\n"
        "Exception (`LICENSE`, `LICENSE_exception`); parts derived from Ion are\n"
        "Apache 2.0 (`LICENSE_ion`); pocketfft is BSD-3-Clause; zlib is the zlib license.\n",
        encoding="utf-8",
        newline="\n",
    )
    print(f"Vendored Data2G {version} ({rev[:8]}): {n} files, zlib {ZLIB_VERSION} -> {dest}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
