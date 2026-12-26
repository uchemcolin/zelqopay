#!/usr/bin/env python3
"""Generate ZelqoPay launcher icons from the brand Z mark."""

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
LOGO = ROOT.parent / "logo" / "zelqopay-logo.png"
CANVAS = (5, 7, 10, 255)


def mark_image() -> Image.Image:
    logo = Image.open(LOGO).convert("RGBA")
    mark = logo.crop((198, 256, 827, 575))
    canvas = Image.new("RGBA", (1024, 1024), CANVAS)
    max_side = 640
    mark.thumbnail((max_side, max_side), Image.Resampling.LANCZOS)
    x = (1024 - mark.width) // 2
    y = (1024 - mark.height) // 2
    canvas.paste(mark, (x, y), mark)
    return canvas


def save_png(image: Image.Image, path: Path, size: int) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    image.resize((size, size), Image.Resampling.LANCZOS).save(path, "PNG")


def main() -> None:
    icon = mark_image()
    master = ROOT / "assets" / "app_icon.png"
    save_png(icon, master, 1024)

    android = {
        "mipmap-mdpi": 48,
        "mipmap-hdpi": 72,
        "mipmap-xhdpi": 96,
        "mipmap-xxhdpi": 144,
        "mipmap-xxxhdpi": 192,
    }
    for folder, size in android.items():
        save_png(icon, ROOT / "android" / "app" / "src" / "main" / "res" / folder / "ic_launcher.png", size)

    ios = ROOT / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
    ios_sizes = {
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
    for name, size in ios_sizes.items():
        save_png(icon, ios / name, size)

    macos = ROOT / "macos" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
    for size in (16, 32, 64, 128, 256, 512, 1024):
        save_png(icon, macos / f"app_icon_{size}.png", size)

    ico_path = ROOT / "windows" / "runner" / "resources" / "app_icon.ico"
    ico_path.parent.mkdir(parents=True, exist_ok=True)
    icon.resize((256, 256), Image.Resampling.LANCZOS).save(
        ico_path,
        format="ICO",
        sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)],
    )
    print(f"wrote icons from {LOGO}")


if __name__ == "__main__":
    main()
