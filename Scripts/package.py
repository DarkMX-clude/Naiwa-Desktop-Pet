"""Package the signed app with UTF-8 filenames and verify it after extraction."""

from pathlib import Path
from subprocess import run
from tempfile import TemporaryDirectory
from zipfile import ZipFile, ZIP_DEFLATED

BUILD = Path(__file__).resolve().parents[1] / "build"
PROJECT = BUILD / "奶蛙"
APP = PROJECT / "奶蛙.app"
ARCHIVE = BUILD / "Naiwa-Desktop-Pet-macOS.zip"


def main():
    with TemporaryDirectory(dir=BUILD) as temp:
        package = Path(temp) / ARCHIVE.name
        files = [PROJECT, PROJECT / "使用说明.txt", APP, *sorted(APP.rglob("*"))]
        with ZipFile(package, "w", compression=ZIP_DEFLATED, compresslevel=9) as archive:
            for path in files:
                if path.is_symlink() or path.name.startswith("."):
                    raise ValueError(f"Unexpected package entry: {path}")
                archive.write(path, path.relative_to(BUILD).as_posix())

        # Test the same extraction path used on macOS. Check the signed bundle
        # byte for byte as well as the execute bit on the app's main program.
        unpacked = Path(temp) / "unpacked"
        run(["ditto", "-x", "-k", package, unpacked], check=True)
        restored = unpacked / PROJECT.name / APP.name
        run(["diff", "-qr", APP, restored], check=True)
        run(["test", "-x", restored / "Contents/MacOS/奶蛙"], check=True)
        run(["codesign", "--verify", "--all-architectures", "--deep", "--strict", restored],
            check=True)
        package.replace(ARCHIVE)


if __name__ == "__main__":
    main()
