"""Generate FreeClip transparent frames with Pillow. Run from the repository root.

The frames are packed into an 8-column, 2880x2880 WebP spritesheet at
site/artworks/clip.webp, then registered via scripts/update-artwork-manifests.py.
"""
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

source = Path('Artwork/FreeClip')
output = Path('Artwork/FreeClip/frames')
output.mkdir(exist_ok=True, parents=True)
scale = 2


def part(name):
    return Image.open(source / f'cn-huawei-freeclip-{name}.png').convert('RGBA')


case = part('design')
left = part('design-1')
right = part('appearance-2')
left = left.crop(left.getbbox())
right = right.crop(right.getbbox())
# Follow the front lip in the design image's 345 x 360 reference coordinates.
rim = [(0, 152), (38, 152), (53, 161), (89, 174), (135, 190),
       (180, 203), (225, 214), (260, 219), (283, 215), (345, 215)]
mask = Image.new('L', case.size)
ImageDraw.Draw(mask).polygon([(round(x * case.width / 345), round(y * case.height / 360))
                              for x, y in rim + [(345, 360), (0, 360)]], fill=255)
front = Image.new('RGBA', case.size)
front.paste(case, mask=mask.filter(ImageFilter.GaussianBlur(0.8)))


def place(canvas, image, x, y, width, angle=0, shadow=0):
    size = round(scale * width), round(scale * width * image.height / image.width)
    tile = image.resize(size, Image.Resampling.LANCZOS)
    if angle:
        tile = tile.rotate(angle, Image.Resampling.BICUBIC, expand=True)
    xy = round(x * scale - tile.width / 2), round(y * scale - tile.height / 2)
    if shadow:
        shade = Image.new('RGBA', tile.size, (29, 22, 65))
        shade.putalpha(tile.getchannel('A').point(lambda a: a * shadow))
        layer = Image.new('RGBA', canvas.size)
        layer.alpha_composite(shade, (xy[0], xy[1]+9))
        canvas.alpha_composite(layer.filter(ImageFilter.GaussianBlur(8)))
    canvas.alpha_composite(tile, xy)


def ease(x):
    u = min(1, max(0, x))
    return u * u * (3 - 2 * u)


for i in range(61):
    t = i / 60
    canvas = Image.new('RGBA', (360*scale, 360*scale))
    pan = ease((t-0.07)/0.87)
    box = (171 + 4*pan, 178 + 51*pan, 320 - 80*pan)
    place(canvas, case, *box)
    for ear, delay, side in [(right, .18, 1), (left, .07, -1)]:
        lift = ease((t-delay)/.70)
        spread = ease((t-delay-.10)/.66)
        arc = math.sin(lift * math.pi)
        x = 152 + side * (52 + 34*spread) + 27*spread
        y = 161 + side*14 - (82 + side*5)*lift - 17*arc
        angle = (-12 + 36*lift) if side < 0 else (51 - 58*lift)
        width = 98 + 33*spread + 12*arc
        place(canvas, ear, x, y, width, angle, .25 - .13*lift)
    place(canvas, front, *box)
    canvas.resize((360, 360), Image.Resampling.LANCZOS).save(output / f'{i:02d}.png')
