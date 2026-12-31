"""Render the 61-frame opening animations from Artwork/ into WebP sprites.

Each product composes transparent product renders / derived layers kept in
Artwork/<name>/ into 61 transparent 360x360 frames, packed into an 8-column,
2880x2880 WebP spritesheet at site/artworks/<id>.webp. Run from the repository
root after installing Pillow: python3 scripts/render-artworks.py

Sources:
- Artwork/FreeClip2: HUAWEI FreeClip 2 empty open case and single clip earbud,
  derived from the official rose-gold render (empty case and isolated earbud
  regenerated / cut out, see commit history).
- Artwork/OPPOEncoX4: empty open case reconstructed from the official flash.png
  render, plus left/right earbuds cropped from the official audio2_v1.png render.
- Artwork/vivoTWS5Pro and Artwork/HonorClipPro: official transparent renders.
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


# ---------- crossfade renderers (vivo TWS 5 Pro, HONOR Clip Pro) ----------

def layer_from_trimmed(image, width, bottom=326):
    """Place an alpha-trimmed render centered at x=180 with its bottom at `bottom`."""
    image = trim(image)
    scale = width * SCALE / image.width
    resized = image.resize((round(image.width * scale), round(image.height * scale)), Image.Resampling.LANCZOS)
    layer = Image.new("RGBA", (CANVAS, CANVAS))
    paste_alpha(layer, resized, ANCHOR_X - resized.width / 2, bottom * SCALE - resized.height)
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


def transform(layer, scale=1.0, dx=0.0, dy=0.0):
    """Scale about the bottom-center anchor and translate in supersampled pixels."""
    if abs(scale - 1.0) < 1e-4 and abs(dx) < 1e-3 and abs(dy) < 1e-3:
        return layer
    k = 1.0 / scale
    coeffs = (k, 0, ANCHOR_X * (1 - k) - dx * k, 0, k, ANCHOR_Y * (1 - k) - dy * k)
    return layer.transform((CANVAS, CANVAS), Image.Transform.AFFINE, coeffs, resample=Image.Resampling.BICUBIC)


def composite_frame(parts):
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


def render_honor_clip_pro():
    source = load("HonorClipPro", "honor-clip-pro-id-black.png")
    closed = layer_from_trimmed(source.crop((0, 252, source.width, source.height)), 252)
    # The open-case render includes the clips sticking out above the lid, so its bbox is
    # wider than the case body; scale it so the case body matches the closed render.
    opened = layer_from_trimmed(load("HonorClipPro", "honor-clip-pro.png"), 296)
    return render_open_close(closed, opened)


# ---------- bud-lift renderers (FreeClip 2, OPPO Enco X4) ----------

def draw_shadow(canvas, image, cx, cy, width, angle=0.0, opacity=0.16, dy=5, blur=2.0):
    w = max(1, round(width * SCALE))
    h = max(1, round(w * image.height / image.width))
    tile = image.resize((w, h), Image.Resampling.LANCZOS)
    if angle:
        tile = tile.rotate(angle, Image.Resampling.BICUBIC, expand=True)
    shade = Image.new("RGBA", tile.size, (25, 22, 40))
    shade.putalpha(tile.getchannel("A").point(lambda v: int(v * opacity)))
    layer = Image.new("RGBA", canvas.size)
    x = round(cx * SCALE - tile.width / 2)
    y = round(cy * SCALE - tile.height / 2 + dy * SCALE)
    left, top = max(0, x), max(0, y)
    right, bottom = min(canvas.width, x + shade.width), min(canvas.height, y + shade.height)
    if right > left and bottom > top:
        layer.alpha_composite(shade.crop((left - x, top - y, right - x, bottom - y)), (left, top))
    if blur:
        layer = layer.filter(ImageFilter.GaussianBlur(blur * SCALE / 2))
    canvas.alpha_composite(layer)


def draw_piece(canvas, image, cx, cy, width, angle=0.0):
    w = max(1, round(width * SCALE))
    h = max(1, round(w * image.height / image.width))
    tile = image.resize((w, h), Image.Resampling.LANCZOS)
    if angle:
        tile = tile.rotate(angle, Image.Resampling.BICUBIC, expand=True)
    x = round(cx * SCALE - tile.width / 2)
    y = round(cy * SCALE - tile.height / 2)
    left, top = max(0, x), max(0, y)
    right, bottom = min(canvas.width, x + tile.width), min(canvas.height, y + tile.height)
    if right <= left or bottom <= top:
        return
    canvas.alpha_composite(tile.crop((left - x, top - y, right - x, bottom - y)), (left, top))


def blurred_shadow(image, blur=16):
    alpha = image.getchannel("A").filter(ImageFilter.GaussianBlur(blur))
    shadow = Image.new("RGBA", image.size, SHADOW_COLOR + (0,))
    shadow.putalpha(alpha)
    return shadow


def render_bud_lift(case, left_bud, right_bud, y_rim, spec, *, case_shadow_blur=16):
    """Open empty case pans down/out while two earbuds lift from behind the front lip."""
    Wc, Hc = case.size
    mask = Image.new("L", (Wc, Hc), 0)
    points = [(x, y_rim(x)) for x in range(-40, Wc + 41, 20)] + [(Wc, Hc), (0, Hc)]
    ImageDraw.Draw(mask).polygon(points, fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(1.0))
    front = Image.new("RGBA", (Wc, Hc))
    front.paste(case, (0, 0), mask)
    case_shadow = blurred_shadow(case, case_shadow_blur)

    def render():
        frames = []
        for i in range(FRAMES):
            t = i / (FRAMES - 1)
            pan = smooth((t - 0.05) / 0.85)
            cw = spec["case_width"][0] + (spec["case_width"][1] - spec["case_width"][0]) * pan
            cx = spec["case_x"][0] + (spec["case_x"][1] - spec["case_x"][0]) * pan
            cy = spec["case_y"][0] + (spec["case_y"][1] - spec["case_y"][0]) * pan
            canvas = Image.new("RGBA", (CANVAS, CANVAS))
            draw_piece(canvas, case_shadow, cx, cy + 4, cw)
            draw_piece(canvas, case, cx, cy, cw)
            for side, bud, delay in ((-1, left_bud, spec["delay"][0]), (1, right_bud, spec["delay"][1])):
                lift = smooth((t - delay) / spec["lift_duration"])
                spread = smooth((t - delay - 0.08) / spec["spread_duration"])
                arc = math.sin(lift * math.pi)
                x0 = cx + side * spec["slot_dx"] * cw
                y0 = cy + spec["slot_dy"] * cw
                w0 = spec["bud0_width"] * cw
                a0 = -spec["tilt0"] * side
                x1, y1 = spec["final_pos"][0 if side < 0 else 1]
                w1 = spec["final_width"]
                a1 = spec["tilt1"] * side
                x = x0 + (x1 - x0) * spread + side * spec["swing"] * arc
                y = y0 + (y1 - y0) * lift - spec["arc"] * arc
                w = w0 + (w1 - w0) * spread + spec["grow"] * arc
                ang = a0 + (a1 - a0) * lift + spec["spin"] * side * arc
                draw_shadow(canvas, bud, x, y, w, ang, opacity=0.16 - 0.06 * lift, dy=5, blur=2.2)
                draw_piece(canvas, bud, x, y, w, ang)
            draw_piece(canvas, front, cx, cy, cw)
            frames.append(canvas.resize((SIZE, SIZE), Image.Resampling.LANCZOS))
        return frames

    return render()


def render_freeclip2():
    case = load("FreeClip2", "empty-case.png")
    bud = load("FreeClip2", "bud.png")
    spec = {
        "case_width": (244, 198),
        "case_x": (180, 181),
        "case_y": (173, 208),
        "slot_dx": 0.256,
        "slot_dy": 0.030,
        "bud0_width": 0.285,
        "tilt0": 8,
        "final_pos": [(86, 112), (274, 104)],
        "final_width": 108,
        "tilt1": 16,
        "delay": (0.10, 0.16),
        "lift_duration": 0.60,
        "spread_duration": 0.55,
        "swing": 5,
        "arc": 12,
        "grow": 6,
        "spin": 10,
    }
    return render_bud_lift(case, bud.transpose(Image.Transpose.FLIP_LEFT_RIGHT), bud,
                           lambda x: 784 - 0.000062 * (x - 512) ** 2, spec)


def render_oppo_enco_x4():
    case = load("OPPOEncoX4", "empty-case.png")
    left = load("OPPOEncoX4", "bud-left.png")
    right = load("OPPOEncoX4", "bud-right.png")
    spec = {
        "case_width": (286, 234),
        "case_x": (180, 182),
        "case_y": (202, 234),
        "slot_dx": 0.262,
        "slot_dy": 0.005,
        "bud0_width": 0.235,
        "tilt0": 16,
        "final_pos": [(96, 98), (264, 92)],
        "final_width": 96,
        "tilt1": 20,
        "delay": (0.10, 0.16),
        "lift_duration": 0.60,
        "spread_duration": 0.55,
        "swing": 4,
        "arc": 14,
        "grow": 6,
        "spin": -8,
    }
    return render_bud_lift(case, left, right, lambda x: 383 - 0.00055 * (x - 402) ** 2, spec)


RENDERERS = {
    "clip2": render_freeclip2,
    "vivo-tws-5-pro": render_vivo_tws5pro,
    "honor-clip-pro": render_honor_clip_pro,
    "oppo-enco-x4": render_oppo_enco_x4,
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
