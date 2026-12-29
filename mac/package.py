"""Build the macOS release zip from committed files.

    python mac/package.py --version 1.5.0 --output release

Writes <output>/Civ-VI-Accessibility-Integration-<version>-macos.zip, holding
one folder of the same name with:

    CivVi-Accessibility-Integration/   the mod: the tracked files of src/
                                       without ideHelpers.lua and todo.md, as
                                       the Windows package has it, but with
                                       mac/audio as Platforms/Windows/audio, and
                                       without modinfo entries for audio that
                                       mac/audio does not have
    libcai.dylib, steam_launch         the signed, notarized native layer
                                       from mac/bin
    steam_launch.sh                    the launch wrapper
    Text/LocalizationDatabase_Data.sql the Czech display language
                                       registration, as in the Windows
                                       package, which install.sh places in
                                       the game's user folder
    install.sh, uninstall.sh           the installer and uninstaller
    licenses/                          third-party license texts
    readme.md

It runs anywhere Python 3 and git run, including the Windows release runner:
nothing is built. The binaries come from mac/bin, which
mac/dev/sign-binaries.sh fills on a Mac, and the zip entries carry Unix
permissions, so the executables keep their executable bit even when the zip
is made on Windows.
"""

import argparse
import pathlib
import re
import subprocess
import sys
import zipfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
MOD_NAME = "CivVi-Accessibility-Integration"
WINDOWS_AUDIO = "src/Platforms/Windows/audio/"
EXCLUDED = {"src/ideHelpers.lua", "src/todo.md"}
EXECUTABLES = {"steam_launch", "steam_launch.sh", "install.sh", "uninstall.sh"}


def fail(message):
    sys.exit("error: " + message)


def git(*args):
    return subprocess.run(["git", "-C", str(ROOT), *args], check=True,
                          capture_output=True, text=True).stdout


def tracked(prefix):
    return [p for p in git("ls-files", "-z", "--", prefix).split("\0") if p]


def check_binaries():
    source = ROOT / "mac/bin/SOURCE"
    if not source.is_file():
        fail("mac/bin/SOURCE is missing; run mac/dev/sign-binaries.sh on a Mac and commit mac/bin")
    built = source.read_text().strip()
    native = git("rev-parse", "HEAD:mac/native").strip()
    if built != native:
        fail("mac/bin was built from mac/native tree " + built + ", but this commit's mac/native is "
             + native + "; run mac/dev/sign-binaries.sh on a Mac and commit mac/bin")


def mac_modinfo(audio):
    # Some described audio exists only for Windows, such as the Spanish set.
    # The Mac game must not be told about files the package does not have.
    present = {("Platforms/Windows/Audio/" + p[len("mac/audio/"):]).lower() for p in audio}
    lines = (ROOT / "src/CivViAccess.modinfo").read_bytes().splitlines(keepends=True)

    def packaged(line):
        m = re.search(rb"<File>(Platforms/Windows/Audio/[^<]+)</File>", line, re.I)
        return not m or m.group(1).decode().lower() in present

    return b"".join(line for line in lines if packaged(line))


def check_supported_build():
    # The installer warns about other game builds and the dylib stays idle on
    # them; both must name the same build.
    install = (ROOT / "mac/install.sh").read_text()
    entry = (ROOT / "mac/native/entry.cpp").read_text()
    a = re.search(r'^SUPPORTED_BUILD="([^"]+)"', install, re.M)
    b = re.search(r'kSupportedBuild = "([^"]+)"', entry)
    if not a or not b or a.group(1) != b.group(1):
        fail("supported game build differs: install.sh says %s, entry.cpp says %s"
             % (a and a.group(1), b and b.group(1)))


def check_version(version):
    modinfo = (ROOT / "src/CivViAccess.modinfo").read_text(encoding="utf-8")
    m = re.search(r'<Mod id="[^"]*" version="([^"]*)"', modinfo)
    if not m or m.group(1) != version:
        fail("requested version %s but src/CivViAccess.modinfo says %s" % (version, m and m.group(1)))


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--version", required=True)
    parser.add_argument("--output", required=True)
    args = parser.parse_args()

    check_version(args.version)
    check_binaries()
    check_supported_build()

    name = "Civ-VI-Accessibility-Integration-%s-macos" % args.version
    entries = []  # (archive path, file path)
    for path in tracked("src"):
        if path in EXCLUDED or path.startswith(WINDOWS_AUDIO):
            continue
        entries.append((MOD_NAME + "/" + path[len("src/"):], path))
    audio = tracked("mac/audio")
    if not audio:
        fail("mac/audio is empty")
    for path in audio:
        entries.append((MOD_NAME + "/Platforms/Windows/audio/" + path[len("mac/audio/"):], path))
    for path in tracked("mac/bin"):
        rel = path[len("mac/bin/"):]
        if rel != "SOURCE":
            entries.append((rel, path))
    for path in ("mac/steam_launch.sh", "mac/install.sh", "mac/uninstall.sh"):
        entries.append((path[len("mac/"):], path))
    for path in tracked("Text"):
        entries.append((path, path))
    entries.append(("readme.md", "readme.md"))

    out_dir = pathlib.Path(args.output)
    out_dir.mkdir(parents=True, exist_ok=True)
    zip_path = out_dir / (name + ".zip")
    with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED) as z:
        for arcname, path in sorted(entries):
            data = mac_modinfo(audio) if path == "src/CivViAccess.modinfo" else (ROOT / path).read_bytes()
            if path.endswith(".sh") and b"\r\n" in data:
                fail(path + " has CRLF line endings; .gitattributes must keep shell scripts LF")
            info = zipfile.ZipInfo(name + "/" + arcname, date_time=(2020, 1, 1, 0, 0, 0))
            info.create_system = 3  # Unix, so the permission bits below are honored
            mode = 0o755 if pathlib.PurePosixPath(arcname).name in EXECUTABLES else 0o644
            info.external_attr = (0o100000 | mode) << 16
            info.compress_type = zipfile.ZIP_DEFLATED
            z.writestr(info, data)
    print("packaged %s (%d files)" % (zip_path, len(entries)))


if __name__ == "__main__":
    main()
