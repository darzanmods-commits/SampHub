"""Menentukan versi build dan apakah perlu dirilis.

Versi diambil dari bagian teratas CHANGELOG.md. Jika versi itu sudah dirilis tetapi
berkas aplikasi berubah, angka kedua dinaikkan otomatis. Hasil ditulis ke
$GITHUB_OUTPUT (version, release) dan catatan ke notes.json serta notes.md.
"""
import json
import os
import re
import subprocess
from pathlib import Path

APP_PATHS = ["lib", "android", "assets", "pubspec.yaml", "pubspec.lock"]
VERSION = re.compile(r"\d+(\.\d+)+")


def key(version):
    return tuple(int(part) for part in version.split("."))


def git(*args):
    return subprocess.run(["git", *args], check=True, capture_output=True, text=True).stdout.strip()


def changelog_top(text):
    version, notes = None, []
    for line in text.splitlines():
        heading = re.match(r"##\s+v?(\d+(?:\.\d+)+)\s*$", line)
        if heading:
            if version:
                break
            version = heading.group(1)
        elif version and line.startswith("- "):
            notes.append(line[2:].strip())
    if not version:
        raise SystemExit("CHANGELOG.md tidak punya judul versi seperti '## 1.0'")
    return version, notes


def decide(changelog, released, changed, subjects):
    """Mengembalikan (versi, catatan, perlu_rilis)."""
    version, notes = changelog_top(changelog)
    if not released:
        return version, notes, True
    latest = max(released, key=key)
    if key(version) > key(latest):
        return version, notes, True
    if not changed:
        return latest, notes, False
    major, minor = key(latest)[:2]
    return f"{major}.{minor + 1}", subjects or ["Perbaikan dan peningkatan"], True


def main():
    released = [t[1:] for t in git("tag", "--list", "v*").split() if VERSION.fullmatch(t[1:])]
    changed, subjects = False, []
    if released:
        tag = "v" + max(released, key=key)
        changed = bool(git("diff", "--name-only", tag, "HEAD", "--", *APP_PATHS))
        subjects = git("log", "--no-merges", "--format=%s", f"{tag}..HEAD", "--", *APP_PATHS).splitlines()
    version, notes, release = decide(Path("CHANGELOG.md").read_text(), released, changed, subjects)

    Path("notes.json").write_text(json.dumps(notes))
    Path("notes.md").write_text("".join(f"- {n}\n" for n in notes))
    output = f"version={version}\nrelease={str(release).lower()}\n"
    print(output, end="")
    if "GITHUB_OUTPUT" in os.environ:
        with open(os.environ["GITHUB_OUTPUT"], "a") as handle:
            handle.write(output)


if __name__ == "__main__":
    main()
