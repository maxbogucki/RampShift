"""Create a local macOS web player bundle with no project cache or tooling."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
from hashlib import sha256

ROOT = Path(__file__).resolve().parent
BUILD = ROOT / "build"
FILES = ["index.html", "index.js", "index.wasm", "index.pck", "index.png",
         "index.audio.position.worklet.js", "index.audio.worklet.js",
         "index.apple-touch-icon.png", "index.icon.png"]


def main():
    paths = [ROOT / "Play RampShift.command", ROOT / "serve.py", ROOT / "README.md"]
    paths.extend(BUILD / name for name in FILES)
    if any(not p.is_file() or p.is_symlink() for p in paths):
        raise SystemExit("Build is missing required player files")
    archive = BUILD / "RampShift-Mac-Web.zip"
    with ZipFile(archive, "w", compression=ZIP_DEFLATED, compresslevel=5) as z:
        for p in paths:
            z.write(p, Path("RampShift") / p.relative_to(ROOT))
    with ZipFile(archive) as z:
        bad = z.testzip()
        if bad or len(z.namelist()) != len(paths):
            raise SystemExit("Archive validation failed")
        for p in paths:
            name = "RampShift/" + str(p.relative_to(ROOT))
            if sha256(z.read(name)).digest() != sha256(p.read_bytes()).digest():
                raise SystemExit("Archive contents differ from the build")
        if not (z.getinfo("RampShift/Play RampShift.command").external_attr >> 16) & 0o100:
            raise SystemExit("Launcher permission missing")
    print("Player archive verified", archive.name, archive.stat().st_size, "bytes")


if __name__ == "__main__":
    main()
