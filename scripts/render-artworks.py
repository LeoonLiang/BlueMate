"""Render the extra 61-frame opening animations from Artwork/ into WebP sprites.

Each product composes official transparent product renders from Artwork/<name>/
into 61 transparent 360x360 frames, packed into an 8-column, 2880x2880 WebP
spritesheet at site/artworks/<id>.webp. Run from the repository root after
installing Pillow: python3 scripts/render-artworks.py
"""
import argparse
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
ARTWORK = ROOT / "Artwork"
SITE = ROOT / "site" / "artworks"

FRAMES = 61
SIZE = 360
COLUMNS = 8
SCALE = 2
CANVAS = SIZE * SCALE
ANCHOR_X = CANVAS / 2
ANCHOR_Y = 326 * SCALE
SHADOW_COLOR = (24, 20, 38)


def clamp(x):
    return min(1.0, max(0.0, x))


def smooth(x):
    x = clamp(x)
    return x * x * (3 - 2 * x)


def ease_out(x):
    x = clamp(x)
    return 1 - (1 - x) ** 3


def load(*parts):
    return Image.open(ARTWORK.joinpath(*parts)).convert("RGBA")


def trim(image):
    return image.crop(image.getbbox())


def paste_alpha(dst, src, x, y):
    x, y = round(x), round(y)
    left, top = max(0, x), max(0, y)
    right, bottom = min(dst.width, x + src.width), min(dst.height, y + src.height)
    if right <= left or bottom <= top:
        return
    crop = src.crop((left - x, top - y, right - x, bottom - y))
    dst.alpha_composite(crop, (left, top))


def layer_from_trimmed(image, width, bottom=326):
    """Place an alpha-trimmed render centered at x=180 with its bottom at `bottom`."""
    image = trim(image)
    scale = width * SCALE / image.width
    resized = image.resize((round(image.width * scale), round(image.height * scale)), Image.Resampling.LANCZOS)
    layer = Image.new("RGBA", (CANVAS, CANVAS))
    paste_alpha(layer, resized, ANCHOR_X - resized.width / 2, bottom * SCALE - resized.height)
    return layer


def layer_from_canvas(image, bbox, height, bottom=326):
    """Place a shared-canvas render so bbox maps to height/bottom in the 360 frame."""
    scale = height * SCALE / (bbox[3] - bbox[1])
    resized = image.resize((round(image.width * scale), round(image.height * scale)), Image.Resampling.LANCZOS)
    layer = Image.new("RGBA", (CANVAS, CANVAS))
    ox = ANCHOR_X - (bbox[0] + bbox[2]) / 2 * scale
    oy = bottom * SCALE - bbox[3] * scale
    paste_alpha(layer, resized, ox, oy)
    return layer


def add_shadow(layer, opacity=0.20, blur=12, spread=0.82, drop=3):
    """Soft contact shadow under the bottom edge of a layer."""
    bbox = layer.getchannel("A").getbbox()
    if not bbox:
        return Image.new("RGBA", (CANVAS, CANVAS))
    x0, y0, x1, y1 = bbox
    cx = (x0 + x1) / 2
    w = (x1 - x0) * spread
    h = (x1 - x0) * 0.07
    cy = y1 + drop * SCALE
    mask = Image.new("L", (CANVAS, CANVAS))
    ImageDraw.Draw(mask).ellipse([cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2], fill=round(255 * opacity))
    mask = mask.filter(ImageFilter.GaussianBlur(blur))
    shadow = Image.new("RGBA", (CANVAS, CANVAS), SHADOW_COLOR + (0,))
    shadow.putalpha(mask)
    return shadow


def transform(layer, scale=1.0, dx=0.0, dy=0.0, angle=0.0, center=None, anchor=None):
    """Scale about `anchor` (default bottom-center), rotate about `center`, then translate."""
    ax, ay = anchor or (ANCHOR_X, ANCHOR_Y)
    if abs(scale - 1.0) < 1e-4 and abs(dx) < 1e-3 and abs(dy) < 1e-3 and abs(angle) < 1e-4:
        return layer
    k = 1.0 / scale
    cos_a, sin_a = math.cos(angle), math.sin(angle)
    cx, cy = center or (ax, ay)
    m0 = k * cos_a
    m1 = k * sin_a
    m2 = ax * (1 - k) + k * (cx - cos_a * cx - sin_a * cy - cos_a * dx - sin_a * dy)
    m3 = -k * sin_a
    m4 = k * cos_a
    m5 = ay * (1 - k) + k * (cy + sin_a * cx - cos_a * cy + sin_a * dx - cos_a * dy)
    coeffs = (m0, m1, m2, m3, m4, m5)
    return layer.transform((CANVAS, CANVAS), Image.Transform.AFFINE, coeffs, resample=Image.Resampling.BICUBIC)


def composite_frame(parts):
    """parts: list of (layer, opacity, scale, dx, dy) in supersampled pixels."""
    frame = Image.new("RGBA", (CANVAS, CANVAS))
    for layer, opacity, scale, dx, dy in parts:
        if opacity <= 0.002:
            continue
        moved = transform(layer, scale, dx, dy)
        if opacity < 0.998:
            alpha = moved.getchannel("A").point(lambda a: int(a * opacity))
            moved = moved.copy()
            moved.putalpha(alpha)
        frame.alpha_composite(moved)
    return frame.resize((SIZE, SIZE), Image.Resampling.LANCZOS)


def render_open_close(closed, opened, *, open_start=0.08, open_end=0.38, push=0.04, lift=3.5, bob=1.8):
    """Closed case -> lid opens (crossfade) -> gentle push-in and float."""
    closed_shadow = add_shadow(closed)
    open_shadow = add_shadow(opened)

    def build(t):
        p_open = smooth((t - open_start) / (open_end - open_start))
        settle = 0.985 + 0.015 * smooth(t / open_start)
        scale = 1.0 if t >= open_start else settle
        if 0.0 < p_open < 1.0:
            scale += 0.028 * math.sin(math.pi * p_open)
        scale += push * smooth((t - 0.42) / 0.28)
        scale -= push * 0.5 * smooth((t - 0.78) / 0.22)
        dy = -lift * smooth((t - 0.10) / 0.35)
        if t > 0.45:
            dy += bob * math.sin(2 * math.pi * (t - 0.5) / 0.5) * smooth((t - 0.45) / 0.12)
        dy *= SCALE
        parts = []
        if p_open < 0.999:
            parts.append((closed_shadow, 1.0 - p_open, scale, 0, dy))
            parts.append((closed, 1.0 - p_open, scale, 0, dy))
        parts.append((open_shadow, p_open, scale, 0, dy))
        parts.append((opened, p_open, scale, 0, dy))
        return composite_frame(parts)

    return [build(i / (FRAMES - 1)) for i in range(FRAMES)]


def render_vivo_tws5pro():
    closed = layer_from_trimmed(load("vivoTWS5Pro", "vooc-tws-pc.png"), 230)
    opened = layer_from_trimmed(load("vivoTWS5Pro", "vooc-tws-open-pc.png"), 230)
    popped = layer_from_trimmed(load("vivoTWS5Pro", "design-package-white-pc.png"), 230)
    closed_shadow = add_shadow(closed)
    open_shadow = add_shadow(opened)
    pop_shadow = add_shadow(popped)

    def build(t):
        p_open = smooth((t - 0.08) / 0.26)
        p_pop = smooth((t - 0.52) / 0.14)
        scale = 1.0 if t >= 0.08 else 0.985 + 0.015 * smooth(t / 0.08)
        if 0.0 < p_open < 1.0:
            scale += 0.025 * math.sin(math.pi * p_open)
        if 0.0 < p_pop < 1.0:
            scale += 0.025 * math.sin(math.pi * p_pop)
        scale += 0.035 * smooth((t - 0.70) / 0.30)
        dy = -3.0 * smooth((t - 0.10) / 0.32) - 2.0 * smooth((t - 0.54) / 0.20)
        if t > 0.52:
            dy += 1.6 * math.sin(2 * math.pi * (t - 0.5) / 0.5) * smooth((t - 0.52) / 0.12)
        dy *= SCALE
        parts = []
        if p_open < 0.999:
            parts.append((closed_shadow, 1.0 - p_open, scale, 0, dy))
            parts.append((closed, 1.0 - p_open, scale, 0, dy))
        if p_pop < 0.999:
            parts.append((open_shadow, p_open, scale, 0, dy))
            parts.append((opened, p_open, scale, 0, dy))
        parts.append((pop_shadow, p_pop, scale, 0, dy))
        parts.append((popped, p_pop, scale, 0, dy))
        return composite_frame(parts)

    return [build(i / (FRAMES - 1)) for i in range(FRAMES)]


def render_reveal(image, *, width, twist=1.0):
    layer = layer_from_trimmed(image, width, bottom=322)
    shadow = add_shadow(layer, opacity=0.18, blur=10, spread=0.80, drop=2)
    center = (ANCHOR_X, 480)

    def build(t):
        p = ease_out(t / 0.55)
        scale = 0.80 + 0.20 * p + 0.025 * math.sin(math.pi * p)
        dy = 5 * (1 - p) * SCALE
        angle = math.radians(-twist * 2.2 * (1 - p))
        q = clamp((t - 0.55) / 0.45)
        scale += 0.015 * math.sin(math.pi * q)
        dy -= 3.0 * math.sin(math.pi * q) * SCALE
        frame = Image.new("RGBA", (CANVAS, CANVAS))
        frame.alpha_composite(transform(shadow, scale, 0, dy, angle, center))
        frame.alpha_composite(transform(layer, scale, 0, dy, angle, center))
        return frame.resize((SIZE, SIZE), Image.Resampling.LANCZOS)

    return [build(i / (FRAMES - 1)) for i in range(FRAMES)]


def render_galaxy_buds3_pro():
    closed_img = load("GalaxyBuds3Pro", "cn-galaxy-buds3-pro-r630-thumb-542197777.png")
    open_img = load("GalaxyBuds3Pro", "cn-galaxy-buds3-pro-r630-thumb-542197781.png")
    bbox = open_img.getbbox()
    closed = layer_from_canvas(closed_img, bbox, 272)
    opened = layer_from_canvas(open_img, bbox, 272)
    return render_open_close(closed, opened)


def render_galaxy_buds3():
    closed_img = load("GalaxyBuds3", "cn-galaxy-buds3-r530-thumb-542196547.png")
    open_img = load("GalaxyBuds3", "cn-galaxy-buds3-r530-thumb-542196551.png")
    bbox = open_img.getbbox()
    closed = layer_from_canvas(closed_img, bbox, 272)
    opened = layer_from_canvas(open_img, bbox, 272)
    return render_open_close(closed, opened)


def render_honor_clip_pro():
    source = load("HonorClipPro", "honor-clip-pro-id-black.png")
    closed = layer_from_trimmed(source.crop((0, 252, source.width, source.height)), 252)
    # The open-case render includes the clips sticking out above the lid, so its bbox is
    # wider than the case body; scale it so the case body matches the closed render.
    opened = layer_from_trimmed(load("HonorClipPro", "honor-clip-pro.png"), 296)
    return render_open_close(closed, opened)


def render_freeclip2():
    strip = load("FreeClip2", "huawei-freeclip-2-color-black.png")
    panel = strip.crop((927, 43, 1889, 1385))
    return render_reveal(panel, width=216)


def render_xiaomi_buds4pro():
    return render_reveal(load("XiaomiBuds4Pro", "xiaomi-buds-4-pro-open-gold.png"), width=270)


def render_oppo_enco_x2():
    return render_reveal(load("OPPOEncoX2", "oppo-enco-x2-open-black.png"), width=304)


RENDERERS = {
    "clip2": render_freeclip2,
    "galaxy-buds3-pro": render_galaxy_buds3_pro,
    "galaxy-buds3": render_galaxy_buds3,
    "vivo-tws-5-pro": render_vivo_tws5pro,
    "honor-clip-pro": render_honor_clip_pro,
    "xiaomi-buds-4-pro": render_xiaomi_buds4pro,
    "oppo-enco-x2": render_oppo_enco_x2,
}


def save_sprite(frames, path):
    rows = math.ceil(len(frames) / COLUMNS)
    sheet = Image.new("RGBA", (COLUMNS * SIZE, rows * SIZE))
    for index, frame in enumerate(frames):
        sheet.paste(frame, ((index % COLUMNS) * SIZE, (index // COLUMNS) * SIZE))
    sheet.save(path, "WEBP", quality=82, method=6)


def contact_sheet(frames, path):
    picks = [0, 8, 16, 24, 32, 40, 48, 60]
    sheet = Image.new("RGB", (len(picks) * 180, 186), (240, 240, 242))
    for index, frame_index in enumerate(picks):
        frame = frames[frame_index].resize((180, 180), Image.Resampling.LANCZOS)
        sheet.paste(frame, (index * 180, 0), frame)
    sheet.save(path)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--only", nargs="*", choices=sorted(RENDERERS), help="render only these artworks")
    parser.add_argument("--out", type=Path, default=SITE, help="spritesheet output directory")
    parser.add_argument("--preview", type=Path, help="also write 8-frame contact sheets and a GIF preview here")
    args = parser.parse_args()

    args.out.mkdir(parents=True, exist_ok=True)
    if args.preview:
        args.preview.mkdir(parents=True, exist_ok=True)
    for name in args.only or list(RENDERERS):
        frames = RENDERERS[name]()
        target = args.out / f"{name}.webp"
        save_sprite(frames, target)
        print(f"{name}: {target} {target.stat().st_size // 1024} KB")
        if args.preview:
            contact_sheet(frames, args.preview / f"{name}-frames.png")
            bg = [Image.alpha_composite(Image.new("RGBA", (SIZE, SIZE), (245, 245, 247, 255)), f).convert("RGB") for f in frames]
            bg[0].save(args.preview / f"{name}.gif", save_all=True, append_images=bg[1:], duration=67, loop=0)


if __name__ == "__main__":
    main()
