"""Draw the 1024x1024 app icon (opaque PNG): two players face to face with a lightning bolt.

py tools/make_icon.py App/Assets.xcassets/AppIcon.appiconset/icon-1024.png
"""
import sys
from PIL import Image, ImageDraw

S = 4  # draw big, then shrink for smooth edges
W = 1024 * S
img = Image.new("RGB", (W, W), (13, 43, 69))
d = ImageDraw.Draw(img)

def quad(p0, c, p1, n=24):
    return [((1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * c[0] + t * t * p1[0],
             (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * c[1] + t * t * p1[1]) for t in (i / n for i in range(n + 1))]

# Two coloured halves split by a slanted edge.
d.polygon([(0, 0), (W * 0.56, 0), (W * 0.44, W), (0, W)], fill=(255, 107, 61))
d.polygon([(W * 0.56, 0), (W, 0), (W, W), (W * 0.44, W)], fill=(63, 180, 255))

# The web drawing is 340x180; scale one head (0..128 wide box around x) to fit each half.
k = W / 270.0
def P(x, y, ox, oy):
    return (ox + x * k, oy + y * k)

def head(ox, oy, cloth):
    pts = []
    pts += quad((-44, 146), (-50, 50), (0, 52))
    pts += quad((0, 52), (50, 50), (44, 146))
    pts += [(28, 146)]
    pts += quad((28, 146), (24, 94), (0, 92))
    pts += quad((0, 92), (-24, 94), (-28, 146))
    d.polygon([P(x, y, ox, oy) for x, y in pts], fill=cloth)
    d.ellipse([P(-26, 82, ox, oy), P(26, 134, ox, oy)], fill=(233, 185, 143))
    brow = quad((-27, 104), (0, 86), (27, 104)) + [(27, 80), (-27, 80)]
    d.polygon([P(x, y, ox, oy) for x, y in brow], fill=cloth)
    d.ellipse([P(-31, 66, ox, oy), P(31, 84, ox, oy)], outline=(27, 27, 27), width=int(7 * k))
    for ex in (-9, 9):
        d.ellipse([P(ex - 3.6, 104.4, ox, oy), P(ex + 3.6, 111.6, ox, oy)], fill=(42, 26, 16))
    smile = quad((-9, 119), (0, 127), (9, 119))
    d.line([P(x, y, ox, oy) for x, y in smile], fill=(42, 26, 16), width=int(3.2 * k), joint="curve")

head(W * 0.25, W * 0.5 - 103 * k, (255, 255, 255))
head(W * 0.75, W * 0.5 - 103 * k, (230, 57, 70))

# Lightning bolt in the middle, gold with a dark outline.
bolt = [(170, 18), (150, 92), (172, 92), (156, 164), (196, 76), (174, 76), (190, 18)]
bk = W / 180.0 * 0.62
bx, by = W / 2 - 173 * bk, W / 2 - 91 * bk
pts = [(bx + x * bk, by + y * bk) for x, y in bolt]
d.polygon(pts, fill=(255, 210, 122), outline=(13, 43, 69), width=int(10 * S))

img = img.resize((1024, 1024), Image.LANCZOS)
img.save(sys.argv[1], "PNG")
print("saved", sys.argv[1], img.size, img.mode)
