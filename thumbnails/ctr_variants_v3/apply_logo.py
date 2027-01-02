"""Composite the official marvel_pixel_heroes_logo.png onto 16:9 thumbnails
matching the exact bottom-right inset placement of image0-branded-inset.png."""

import os
import sys
from PIL import Image, ImageFilter

REPO_ROOT = r"c:\Users\ducan\Visual studio code\Superhero-Pixel-Legends"
LOGO_PATH = os.path.join(REPO_ROOT, "thumbnails", "marvel_pixel_heroes_logo.png")


def brand_thumbnail(src_path: str, branded_dst: str, clean_dst: str | None = None) -> tuple[int, int]:
    bg = Image.open(src_path).convert("RGBA")
    logo = Image.open(LOGO_PATH).convert("RGBA")
    bw, bh = bg.size

    os.makedirs(os.path.dirname(branded_dst), exist_ok=True)
    if clean_dst:
        os.makedirs(os.path.dirname(clean_dst), exist_ok=True)
        bg.convert("RGB").save(clean_dst, "PNG", optimize=True)

    # Exact relative inset measured from thumbnails/image0-branded-inset.png
    target_w = int(round(bw * 0.565))
    target_h = int(round(logo.height * (target_w / logo.width)))
    logo_resized = logo.resize((target_w, target_h), Image.Resampling.LANCZOS)

    px = bw - target_w - int(round(bw * 0.035))
    py = bh - target_h - int(round(bh * 0.046))

    shadow = Image.new("RGBA", (bw, bh), (0, 0, 0, 0))
    alpha = logo_resized.getchannel("A")
    black_logo = Image.new("RGBA", logo_resized.size, (0, 0, 0, 190))
    black_logo.putalpha(alpha)
    shadow.paste(black_logo, (px + 4, py + 6))
    shadow = shadow.filter(ImageFilter.GaussianBlur(radius=6))

    out = Image.alpha_composite(bg, shadow)
    out.alpha_composite(logo_resized, (px, py))
    out.convert("RGB").save(branded_dst, "PNG", optimize=True)
    return (bw, bh)


if __name__ == "__main__":
    if len(sys.argv) < 3:
        print("Usage: python apply_logo.py <src_image> <branded_out.png> [clean_out.png]")
        sys.exit(1)
    size = brand_thumbnail(sys.argv[1], sys.argv[2], sys.argv[3] if len(sys.argv) > 3 else None)
    print(f"Branded {sys.argv[2]} ({size[0]}x{size[1]})")
