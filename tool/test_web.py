"""Run the Flutter Chrome suite, including on Windows SDKs with a CanvasKit path bug."""

import os
import shutil
import subprocess
import sys
from contextlib import contextmanager
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]


@contextmanager
def windows_test_renderer(flutter):
    if os.name != "nt":
        yield
        return

    # Flutter's Windows test server compares a native path to 'canvaskit/'.
    # Its project test-directory handler can serve the same installed files.
    source = Path(flutter).resolve().parent / "cache/flutter_web_sdk/canvaskit/chromium"
    names = ("canvaskit.js", "canvaskit.wasm")
    if not all((source / name).is_file() for name in names):
        raise SystemExit("Missing Flutter web engine files. Run flutter precache --web.")
    renderer = ROOT / "test/canvaskit"
    if renderer.exists():
        raise SystemExit(f"Test renderer directory is already in use: {renderer}")
    renderer.mkdir()
    chromium = renderer / "chromium"
    try:
        chromium.mkdir()
        for name in names:
            shutil.copyfile(source / name, chromium / name)
        yield
    finally:
        for name in names:
            (chromium / name).unlink(missing_ok=True)
        if chromium.is_dir():
            chromium.rmdir()
        renderer.rmdir()


def main():
    flutter = shutil.which("flutter")
    if not flutter:
        raise SystemExit("Flutter is required on PATH.")
    with windows_test_renderer(flutter):
        return subprocess.run(
            [flutter, "--suppress-analytics", "test", "--no-pub", "--platform",
             "chrome", "--reporter", "expanded", *sys.argv[1:]],
            cwd=ROOT,
            check=False,
        ).returncode


if __name__ == "__main__":
    sys.exit(main())
