"""Build Logit's offline static release. Requires Flutter on PATH and Python 3.9+."""

import argparse
import base64
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
from urllib.request import urlopen


ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "build"
WEB = BUILD / "web"
DEST = BUILD / "pwa"
MARKER = ".logit-pwa-build"
FONT_CACHE = ROOT / ".dart_tool" / "logit-pwa-fonts"
SDK_FONT_PATH = Path("engine/src/flutter/txt/third_party/fonts")
FLUTTER_FONTS = (
    "https://raw.githubusercontent.com/flutter/flutter/"
    "ee80f08bbf97172ec030b8751ceab557177a34a6/engine/src/flutter/txt/third_party/fonts/"
)
FONTS = (
    ("Roboto", "Roboto-Regular.ttf", FLUTTER_FONTS + "Roboto-Regular.ttf",
     "79e851404657dac2106b3d22ad256d47824a9a5765458edb72c9102a45816d95"),
    ("Noto Color Emoji", "NotoColorEmoji.ttf", FLUTTER_FONTS + "NotoColorEmoji.ttf",
     "50cd34f78ec3553aaf20c6db140f880d54cc84f06e1377767961743d496a56da"),
    ("Noto Sans SC", "NotoSansSC-Regular.otf",
     "https://raw.githubusercontent.com/notofonts/noto-cjk/Sans2.004/Sans/SubsetOTF/SC/NotoSansSC-Regular.otf",
     "faa6c9df652116dde789d351359f3d7e5d2285a2b2a1f04a2d7244df706d5ea9"),
)


def font_bytes(sdk, name, url, expected):
    cache_file = FONT_CACHE / name
    for path in (cache_file, sdk / SDK_FONT_PATH / name):
        if path.is_file():
            data = path.read_bytes()
            if hashlib.sha256(data).hexdigest() == expected:
                return data
    print(f"Downloading public build font {name}…", flush=True)
    with urlopen(url, timeout=60) as response:
        data = response.read()
    if hashlib.sha256(data).hexdigest() != expected:
        raise RuntimeError(f"Font checksum mismatch: {name}")
    FONT_CACHE.mkdir(parents=True, exist_ok=True)
    cache_file.write_bytes(data)
    return data


def package(output, sdk, base):
    # Only package known public runtime files from this application. A stray
    # JSON export, SQLite file, or old artifact in build/web is never an input.
    paths = [
        "index.html", "flutter_bootstrap.js", "main.dart.js", "manifest.json", "favicon.png",
        "canvaskit/canvaskit.js", "canvaskit/canvaskit.wasm", "assets/FontManifest.json",
        "licenses/Apache-2.0.txt", "licenses/OFL.txt", "licenses/Fonts.txt",
    ]
    paths.extend("icons/" + name for name in (
        "Icon-192.png", "Icon-512.png", "Icon-maskable-192.png", "Icon-maskable-512.png",
        "apple-touch-icon.png",
    ))
    for name in ("AssetManifest.bin", "AssetManifest.bin.json", "AssetManifest.json", "NOTICES", "NOTICES.Z"):
        if (WEB / "assets" / name).is_file():
            paths.append("assets/" + name)
    for shader in ("ink_sparkle.frag", "stretch_effect.frag"):
        if (WEB / "assets/shaders" / shader).is_file():
            paths.append("assets/shaders/" + shader)
    manifest = json.loads((WEB / "assets/FontManifest.json").read_text(encoding="utf-8"))
    for family in manifest:
        for font in family["fonts"]:
            asset = Path(font["asset"])
            if asset.is_absolute() or ".." in asset.parts or asset.suffix.lower() not in (".otf", ".ttf", ".woff2"):
                raise ValueError(f"Unexpected font asset path: {asset}")
            paths.append("assets/" + asset.as_posix())
    for path in paths:
        (output / path).parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(WEB / path, output / path)

    font_dir = output / "assets/fonts"
    font_dir.mkdir(exist_ok=True)
    for family, name, url, expected in FONTS:
        (font_dir / name).write_bytes(font_bytes(sdk, name, url, expected))
        manifest.append({"family": family, "fonts": [{"asset": "fonts/" + name}]})
    (output / "assets/FontManifest.json").write_text(json.dumps(manifest), encoding="utf-8")
    index = output / "index.html"
    html = index.read_text(encoding="utf-8")
    if f'<base href="{base}">' not in html or "<!-- Offline release metadata -->" not in html:
        raise ValueError("Flutter output does not match the requested PWA base path and template.")
    index.write_text(html.replace("<!-- Offline release metadata -->",
                                  '<meta name="logit-offline" content="true">'), encoding="utf-8")
    files = {}
    for file in sorted(output.rglob("*")):
        if file.is_file():
            digest = hashlib.sha256(file.read_bytes()).digest()
            files[file.relative_to(output).as_posix()] = base64.b64encode(digest).decode("ascii")
    script = (ROOT / "tool/pwa/service-worker.js").read_text(encoding="utf-8")
    script = script.replace("__LOGIT_ASSETS__", json.dumps(files, indent=2))
    version = hashlib.sha256(script.encode("utf-8")).hexdigest()
    (output / "service-worker.js").write_text(script.replace("__LOGIT_VERSION__", version), encoding="utf-8")
    (output / MARKER).write_text(version, encoding="ascii")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--base-href", default="/", help="Deployment path, e.g. /logit/ (default: /).")
    parser.add_argument("--no-pub", action="store_true", help="Use already resolved Flutter packages.")
    args = parser.parse_args()
    if not re.fullmatch(r"/(?:[A-Za-z0-9_~-][A-Za-z0-9._~-]*/)*", args.base_href):
        parser.error("Use an absolute site path with leading and trailing slashes, such as /logit/.")
    flutter = shutil.which("flutter")
    if flutter is None:
        parser.error("Flutter was not found on PATH.")
    if DEST.exists() and (DEST.resolve() != BUILD.resolve() / "pwa" or not (DEST / MARKER).is_file()):
        raise RuntimeError(f"Refusing to replace an unrecognized output directory: {DEST}")
    command = [flutter, "build", "web", "--release", "--no-web-resources-cdn", "--base-href", args.base_href]
    if args.no_pub:
        command.append("--no-pub")
    subprocess.run(command, cwd=ROOT, check=True)
    with tempfile.TemporaryDirectory(prefix="logit-release-", dir=BUILD) as temp:
        output = Path(temp) / "pwa"
        output.mkdir()
        package(output, Path(flutter).resolve().parents[1], args.base_href)
        if DEST.exists():
            # Replace only the verified generated output, after the new release is complete.
            if DEST.resolve() != BUILD.resolve() / "pwa" or not (DEST / MARKER).is_file():
                raise RuntimeError(f"Refusing to replace an unrecognized output directory: {DEST}")
            previous = Path(temp) / "previous"
            os.replace(DEST, previous)
            try:
                os.replace(output, DEST)
            except OSError:
                os.replace(previous, DEST)
                raise
        else:
            os.replace(output, DEST)
    print(f"Offline release ready in {DEST} for site path {args.base_href}")


if __name__ == "__main__":
    main()
