import json, random
from PIL import Image, ImageDraw, ImageFilter
S = 2048
random.seed(7)
# base skin: warm tone with fine noise
base = Image.new("RGB", (S, S), (188, 143, 118))
px = base.load()
noise = Image.effect_noise((S, S), 40).convert("L")
n = noise.load()
for y in range(S):
    for x in range(S):
        d = (n[x, y] - 128) // 3
        r, g, b = px[x, y]
        px[x, y] = (max(0, min(255, r + d)), max(0, min(255, g + d)), max(0, min(255, b + d)))
base = base.filter(ImageFilter.GaussianBlur(0.6))

regions = json.load(open("/tmp/uvregions.json"))
def mask_for(polys, blur=2.0):
    m = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(m)
    for poly in polys:
        pts = [(u * S, (1.0 - v) * S) for u, v in poly]
        if len(pts) >= 3:
            d.polygon(pts, fill=255)
    return m.filter(ImageFilter.GaussianBlur(blur)) if blur else m

def fill(base, polys, color, blur=2.0, strength=1.0):
    m = mask_for(polys, 0)
    m = m.filter(ImageFilter.MaxFilter(7)).filter(ImageFilter.MinFilter(7)).filter(ImageFilter.GaussianBlur(blur))
    if strength != 1.0:
        m = m.point(lambda v: int(v * strength))
    layer = Image.new("RGB", (S, S), color)
    return Image.composite(layer, base, m)

def shade(base, polys, factor, blur=3.0):
    m = mask_for(polys, blur)
    dark = base.point(lambda v: int(v * factor))
    return Image.composite(dark, base, m)

base = shade(base, regions.get("socket", []), 0.90, 9.0)
base = shade(base, regions.get("moutharea", []), 0.97, 8.0)
base = fill(base, regions.get("hair", []), (52, 34, 24), 24.0)
base = fill(base, regions.get("crease", []), (156, 114, 96), 4.0)
base = fill(base, regions.get("brow", []), (48, 32, 22), 6.0, 0.86)
base = fill(base, regions.get("lash", []), (38, 25, 17), 4.0, 0.95)
base = fill(base, regions.get("lips", []), (166, 96, 90), 3.0, 0.82)
# lip seam: darken the middle band of the lip island
lipm = mask_for(regions.get("lips", []), 1.5)
bbox = lipm.getbbox()
if bbox:
    x0, y0, x1, y1 = bbox
    seam = Image.new("L", (S, S), 0)
    ImageDraw.Draw(seam).line([(x0, (y0 + y1) // 2), (x1, (y0 + y1) // 2)], fill=170, width=max(2, (y1 - y0) // 12))
    seam = ImageFilter.GaussianBlur(2).filter(seam) if False else seam.filter(ImageFilter.GaussianBlur(2))
    dark = base.point(lambda v: int(v * 0.80))
    base = Image.composite(dark, base, Image.composite(seam, Image.new("L", (S, S), 0), lipm))
base.save("/downloads/coach3d/assets/textures/face_skin.png")
print("SAVED", base.size, "bbox_lips", bbox)
