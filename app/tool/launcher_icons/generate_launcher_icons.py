#!/usr/bin/env python3
"""Generate Synapse's iOS and Android launcher icons from synapse-icon.svg.

Run on macOS with Pillow installed:

    python3 tool/launcher_icons/generate_launcher_icons.py

The iOS icons use the full-bleed master. Android keeps a full-bleed legacy
icon and adds an adaptive foreground layer with its artwork inside the safe
zone. sips rasterizes the SVG and Pillow performs the resampling.
"""

from __future__ import annotations

import math
import shutil
import subprocess
import tempfile
import xml.etree.ElementTree as ET
from pathlib import Path

from PIL import Image, ImageDraw

SVG_NAMESPACE = "http://www.w3.org/2000/svg"
SOURCE = Path(__file__).with_name("synapse-icon.svg")
APP_ROOT = Path(__file__).resolve().parents[2]
IOS_ICONS = APP_ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset"
ANDROID_RES = APP_ROOT / "android/app/src/main/res"

MASTER_SIZE = 4096
FOREGROUND_SCALE = 0.90

IOS_SIZES = {
    "Icon-App-20x20@1x.png": 20,
    "Icon-App-20x20@2x.png": 40,
    "Icon-App-20x20@3x.png": 60,
    "Icon-App-29x29@1x.png": 29,
    "Icon-App-29x29@2x.png": 58,
    "Icon-App-29x29@3x.png": 87,
    "Icon-App-40x40@1x.png": 40,
    "Icon-App-40x40@2x.png": 80,
    "Icon-App-40x40@3x.png": 120,
    "Icon-App-60x60@2x.png": 120,
    "Icon-App-60x60@3x.png": 180,
    "Icon-App-76x76@1x.png": 76,
    "Icon-App-76x76@2x.png": 152,
    "Icon-App-83.5x83.5@2x.png": 167,
    "Icon-App-1024x1024@1x.png": 1024,
}

ANDROID_DENSITIES = {
    "mdpi": 1.0,
    "hdpi": 1.5,
    "xhdpi": 2.0,
    "xxhdpi": 3.0,
    "xxxhdpi": 4.0,
}

ADAPTIVE_ICON_XML = """\
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background" />
    <foreground android:drawable="@drawable/ic_launcher_foreground" />
</adaptive-icon>
"""

BACKGROUND_XML = """\
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">#2F5D4E</color>
</resources>
"""


def resize(image: Image.Image, size: int) -> Image.Image:
    return image.resize(
        (size, size),
        Image.Resampling.LANCZOS,
        reducing_gap=3.0,
    )


def render(tree: ET.ElementTree, size: int, temp_dir: Path, name: str) -> Image.Image:
    root = tree.getroot()
    root.set("width", str(size))
    root.set("height", str(size))

    svg_path = temp_dir / f"{name}.svg"
    png_path = temp_dir / f"{name}.png"
    tree.write(svg_path, encoding="unicode", xml_declaration=True)
    subprocess.run(
        ["sips", "-s", "format", "png", str(svg_path), "--out", str(png_path)],
        check=True,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.PIPE,
    )
    with Image.open(png_path) as image:
        return image.convert("RGBA")


def make_foreground_tree() -> ET.ElementTree:
    tree = ET.parse(SOURCE)
    root = tree.getroot()
    background = None

    for child in root:
        if (
            child.tag == f"{{{SVG_NAMESPACE}}}rect"
            and child.get("x") == "0"
            and child.get("y") == "0"
            and child.get("width") == "1024"
            and child.get("height") == "1024"
        ):
            background = child
            break

    if background is None:
        raise SystemExit("Could not find the full-bleed background in the SVG")

    root.remove(background)
    children = list(root)
    for child in children:
        root.remove(child)

    group = ET.SubElement(root, f"{{{SVG_NAMESPACE}}}g")
    for child in children:
        group.append(child)

    return tree


def round_icon(master: Image.Image, size: int) -> Image.Image:
    mask = Image.new("L", master.size, 0)
    ImageDraw.Draw(mask).ellipse((0, 0, master.width - 1, master.height - 1), fill=255)
    result = master.convert("RGBA")
    result.putalpha(mask)
    return resize(result, size)


def make_android_foreground(temp_dir: Path) -> Image.Image:
    foreground_tree = make_foreground_tree()
    base = render(foreground_tree, 1024, temp_dir, "foreground-base")
    bounds = base.getchannel("A").getbbox()
    if bounds is None:
        raise SystemExit("The SVG foreground is empty")

    left, top, right, bottom = bounds
    center_x = (left + right) / 2
    center_y = (top + bottom) / 2
    group = foreground_tree.getroot().find(f"{{{SVG_NAMESPACE}}}g")
    assert group is not None
    group.set(
        "transform",
        f"translate(512 512) scale({FOREGROUND_SCALE:g}) "
        f"translate({-center_x:g} {-center_y:g})",
    )

    foreground = render(foreground_tree, MASTER_SIZE, temp_dir, "foreground")
    bounds = foreground.getchannel("A").getbbox()
    if bounds is None:
        raise SystemExit("The scaled SVG foreground is empty")

    left, top, right, bottom = bounds
    margin = min(left, top, MASTER_SIZE - right, MASTER_SIZE - bottom)
    safe_margin = MASTER_SIZE * (108 - 66) / 2 / 108
    if margin < safe_margin:
        raise SystemExit("Adaptive foreground extends outside Android's 66dp safe zone")

    radius = math.hypot(right - left, bottom - top) / 2
    if radius > MASTER_SIZE * (72 / 2) / 108:
        raise SystemExit("Adaptive foreground extends outside the 72dp circular viewport")

    return foreground


def write_android_xml() -> None:
    (ANDROID_RES / "values").mkdir(parents=True, exist_ok=True)
    (ANDROID_RES / "values/ic_launcher_background.xml").write_text(
        BACKGROUND_XML, encoding="utf-8", newline="\n"
    )

    adaptive_dir = ANDROID_RES / "mipmap-anydpi-v26"
    adaptive_dir.mkdir(parents=True, exist_ok=True)
    for name in ("ic_launcher.xml", "ic_launcher_round.xml"):
        (adaptive_dir / name).write_text(
            ADAPTIVE_ICON_XML, encoding="utf-8", newline="\n"
        )


def main() -> None:
    if shutil.which("sips") is None:
        raise SystemExit("sips is required. Run this generator on macOS.")
    if not SOURCE.exists():
        raise SystemExit(f"Missing source SVG: {SOURCE}")

    with tempfile.TemporaryDirectory() as temp_name:
        temp_dir = Path(temp_name)
        master = render(ET.parse(SOURCE), MASTER_SIZE, temp_dir, "master")
        alpha_range = master.getchannel("A").getextrema()
        if alpha_range != (255, 255):
            raise SystemExit("The full-bleed master has transparent pixels")
        foreground = make_android_foreground(temp_dir)

    IOS_ICONS.mkdir(parents=True, exist_ok=True)
    for filename, size in IOS_SIZES.items():
        resize(master.convert("RGB"), size).save(
            IOS_ICONS / filename, format="PNG", optimize=True
        )

    for density, factor in ANDROID_DENSITIES.items():
        mipmap_dir = ANDROID_RES / f"mipmap-{density}"
        drawable_dir = ANDROID_RES / f"drawable-{density}"
        mipmap_dir.mkdir(parents=True, exist_ok=True)
        drawable_dir.mkdir(parents=True, exist_ok=True)

        legacy_size = round(48 * factor)
        resize(master.convert("RGB"), legacy_size).save(
            mipmap_dir / "ic_launcher.png", format="PNG", optimize=True
        )
        round_icon(master, legacy_size).save(
            mipmap_dir / "ic_launcher_round.png", format="PNG", optimize=True
        )

        foreground_size = round(108 * factor)
        resize(foreground, foreground_size).save(
            drawable_dir / "ic_launcher_foreground.png",
            format="PNG",
            optimize=True,
        )

    write_android_xml()
    print(
        f"Generated {len(IOS_SIZES)} iOS icons and "
        f"{len(ANDROID_DENSITIES)} Android densities."
    )


if __name__ == "__main__":
    main()
