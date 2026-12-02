"""New main-menu background, 480x270 pixel art, the game's own 27-colour palette.
Built for the new layout: logo top-centre (clear warm wall + lamp glow behind it),
floating button bar bottom-centre (clear counter + dark cabinets), detail only at the edges."""
from PIL import Image, ImageDraw
import random
random.seed(7)

P = dict(D0="#140905", D1="#26130b", W1="#4a2814", W2="#5c3423", W3="#6a3a1e", B1="#7c3819", B2="#974618",
         B3="#b9662f", B4="#e59a57", C1="#b8a07a", C2="#d9c2a6", C3="#f6e9d5", Y1="#f3bd5f", Y2="#ffd88c",
         Y3="#fff1c2", G1="#346a35", G2="#4f913f", G3="#86c250", R0="#642d2d", R1="#b42229", R2="#e05a5a",
         N1="#1f1a2b", S1="#5e5f68", S2="#9398a3", S3="#c9ccd3", P1="#503a4c", P2="#967176")
W, H = 480, 270
im = Image.new("RGB", (W, H), P["W1"])
d = ImageDraw.Draw(im)
HEX = {k: tuple(int(v[i:i+2], 16) for i in (1, 3, 5)) for k, v in P.items()}
def px(x, y, c):
    if 0 <= x < W and 0 <= y < H: im.putpixel((x, y), HEX[c])
def R(x0, y0, x1, y1, c): d.rectangle([min(x0, x1), min(y0, y1), max(x0, x1), max(y0, y1)], fill=P[c])
def hl(x0, x1, y, c): d.line([x0, y, x1, y], fill=P[c])
def vl(x, y0, y1, c): d.line([x, y0, x, y1], fill=P[c])

COUNTER = 196  # counter top y

# ---- back wall: vertical planks ----
for x in range(0, W, 24):
    R(x, 0, x + 23, COUNTER, "W1")
    vl(x, 0, COUNTER, "D1")
    vl(x + 1, 0, COUNTER, "W3")
    for y in (14, 120):  # nails
        px(x + 12, y + (x * 7) % 9, "D1")
# a few wood grain flecks
for _ in range(220):
    x, y = random.randrange(W), random.randrange(10, COUNTER)
    if im.getpixel((x, y)) in ((0x4a, 0x28, 0x14), (0x5c, 0x34, 0x23)):
        vl(x, y, y + random.randint(3, 9), "W2")

# ---- warm glow behind the logo (ordered dither, 3 rings) ----
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
cx, cy = 240, 62
lift = {(0x4a, 0x28, 0x14): "W2", (0x5c, 0x34, 0x23): "W3", (0x6a, 0x3a, 0x1e): "B1", (0x26, 0x13, 0x0b): "W1"}
lift2 = {(0x4a, 0x28, 0x14): "W3", (0x5c, 0x34, 0x23): "B1", (0x6a, 0x3a, 0x1e): "B1", (0x26, 0x13, 0x0b): "W2"}
for y in range(0, COUNTER):
    for x in range(W):
        r = (((x - cx) / 1.7) ** 2 + (y - cy) ** 2) ** .5
        t = 1 - r / 120
        if t <= 0: continue
        cur = im.getpixel((x, y))
        lvl = t * 2.2 + BAYER[y % 4][x % 4] / 16 - .5
        if lvl > 1.2 and cur in lift2: px(x, y, lift2[cur])
        elif lvl > .45 and cur in lift: px(x, y, lift[cur])

# ---- crown moulding ----
R(0, 0, W, 5, "B1"); hl(0, W, 5, "D1"); hl(0, W, 1, "B2")

# ---- pendant lamps (frame the logo) ----
def lamp(x):
    vl(x, 6, 40, "D1")
    R(x - 9, 41, x + 9, 44, "B2"); R(x - 12, 45, x + 12, 50, "B3"); hl(x - 12, x + 12, 50, "B1")
    hl(x - 9, x + 9, 41, "B4"); R(x - 3, 51, x + 3, 53, "Y3")
    # light cone, dithered
    for y in range(54, 110):
        half = 4 + (y - 54) * .45
        for xx in range(int(x - half), int(x + half) + 1):
            k = 1 - (y - 54) / 56
            if BAYER[y % 4][xx % 4] / 16 < k * .55:
                cur = im.getpixel((xx, y))
                if cur in lift: px(xx, y, lift[cur])
lamp(112); lamp(368)

# ---- hanging ivy, top corners ----
def ivy(x0, direction):
    hl(min(x0, x0 + direction * 60), max(x0, x0 + direction * 60), 6, "G1")
    for i in range(6):
        x = x0 + direction * (4 + i * 10 + random.randint(-2, 2))
        length = random.choice([18, 26, 34, 44, 52, 30])
        y = 6
        while y < 6 + length:
            x += random.choice([-1, 0, 0, 1]); px(x, y, "G1"); px(x, y + 1, "G1")
            if y % 6 == 2:
                side = 1 if (y // 6) % 2 else -1
                for (dx, dy, c) in [(1, 0, "G2"), (2, 0, "G2"), (1, 1, "G2"), (2, 1, "G1"), (1, -1, "G3"), (3, 0, "G1")]:
                    px(x + side * dx, y + dy, c)
            y += 2
ivy(4, 1); ivy(476, -1)

# ---- shelves at the sides ----
def shelf(x0, x1, y):
    R(x0, y, x1, y + 3, "B2"); hl(x0, x1, y, "B4"); hl(x0, x1, y + 4, "D1")
    vl(x0 + 6, y + 4, y + 10, "D1"); vl(x1 - 6, y + 4, y + 10, "D1")
def jar(x, yb, lid, body):
    R(x, yb - 13, x + 9, yb - 1, body); R(x + 1, yb - 16, x + 8, yb - 14, lid)
    vl(x, yb - 13, yb - 1, "D0"); vl(x + 9, yb - 13, yb - 1, "D0"); hl(x, x + 9, yb - 1, "D0")
    vl(x + 2, yb - 11, yb - 4, "C3")
shelf(14, 128, 106); shelf(14, 128, 150)
for i, (lid, body) in enumerate([("R1", "C2"), ("G2", "C2"), ("Y1", "C2"), ("R1", "C1"), ("B3", "C2"), ("G2", "C1")]):
    jar(20 + i * 17, 106, lid, body)
# plates standing on the lower left shelf
for i in range(3):
    x = 24 + i * 12
    d.ellipse([x, 128, x + 14, 149], fill=P["C3"], outline=P["D0"]); d.ellipse([x + 4, 133, x + 10, 144], outline=P["C2"])
# cookbook stack
R(78, 140, 120, 149, "R1"); hl(78, 120, 140, "R2"); R(82, 132, 116, 139, "G1"); hl(82, 116, 132, "G2"); R(86, 126, 112, 131, "Y1")
for yy in (149, 139, 131): hl(78, 120, yy, "D0")

# right side: pot rail with copper pans
hl(352, 466, 84, "S1"); hl(352, 466, 83, "S2")
for i, rr in enumerate([10, 13, 9]):
    x = 366 + i * 36
    vl(x, 85, 89, "S1"); R(x - 1, 86, x + 1, 90, "B1")
    d.ellipse([x - rr, 90, x + rr, 90 + rr * 2], fill=P["B3"], outline=P["D0"])
    d.ellipse([x - rr + 3, 93, x - rr + 7, 97], fill=P["B4"])
shelf(352, 466, 150)
# spice row + plant on the right shelf
for i, c in enumerate(["R1", "Y1", "G2", "C3", "B3"]):
    x = 358 + i * 12
    R(x, 140, x + 7, 149, c); hl(x, x + 7, 139, "D0"); vl(x, 140, 149, "D0"); vl(x + 7, 140, 149, "D0")
R(430, 140, 446, 149, "B3"); hl(430, 446, 140, "B4"); vl(430, 140, 149, "D0"); vl(446, 140, 149, "D0")
for (x, y) in [(434, 132), (440, 128), (428, 128), (444, 134), (436, 124), (431, 135)]:
    R(x, y, x + 4, y + 3, "G2"); px(x + 1, y, "G3")

# ---- counter ----
R(0, COUNTER, W, COUNTER + 7, "B3"); hl(0, W, COUNTER, "B4"); hl(0, W, COUNTER + 1, "Y1"); hl(0, W, COUNTER + 8, "D0")
R(0, COUNTER + 9, W, H, "W2")
# cabinet doors
for x in range(6, W - 40, 78):
    R(x, COUNTER + 16, x + 70, H - 14, "W3")
    d.rectangle([x, COUNTER + 16, x + 70, H - 14], outline=P["D1"])
    hl(x + 1, x + 69, COUNTER + 17, "B1")
    R(x + 33, COUNTER + 26, x + 37, COUNTER + 28, "Y1"); px(x + 33, COUNTER + 28, "B2")
R(0, H - 12, W, H, "D1"); hl(0, W, H - 12, "D0")

# ---- left counter: laptop with code + mug ----
R(34, 160, 100, 193, "S1"); d.rectangle([34, 160, 100, 193], outline=P["D0"])
R(38, 164, 96, 189, "N1")
for i, (w, c) in enumerate([(22, "R2"), (34, "Y2"), (16, "G3"), (28, "C2"), (20, "Y2")]):
    off = 0 if i in (0, 4) else 6
    hl(42 + off, 42 + off + w, 168 + i * 4, c)
px(42 + 6 + 30, 184, "C3"); px(42 + 6 + 31, 184, "C3")
R(28, 193, 106, 196, "S2"); hl(28, 106, 193, "S3"); hl(28, 106, 196, "D0")
R(112, 180, 122, 195, "R1"); hl(112, 122, 180, "R2"); vl(123, 184, 190, "R1"); px(124, 184, "R1"); px(124, 190, "R1")
for y in range(172, 179, 2): px(116 + (y // 2) % 2, y, "C2")

# ---- right counter: cutting board, tomato, chalk sign, sleeping cat ----
R(340, 190, 392, 195, "B4"); hl(340, 392, 190, "Y2"); hl(340, 392, 195, "B1")
d.ellipse([348, 180, 360, 191], fill=P["R1"], outline=P["D0"]); px(352, 183, "R2"); R(353, 178, 355, 180, "G2")
R(366, 186, 380, 189, "C3"); hl(366, 380, 189, "C1")
# chalkboard sign
R(404, 160, 446, 194, "B1"); R(407, 163, 443, 191, "N1")
for i, w in enumerate([24, 30]):
    hl(411, 411 + w, 170 + i * 8, "C3")
d.line([424, 194, 418, 196], fill=P["B1"]); d.line([428, 194, 434, 196], fill=P["B1"])
# cat
d.ellipse([452, 184, 476, 197], fill=P["B4"], outline=P["D0"])
d.ellipse([446, 184, 458, 195], fill=P["B4"], outline=P["D0"])
d.polygon([(447, 186), (449, 181), (452, 185)], fill=P["B4"], outline=P["D0"])
d.polygon([(452, 185), (455, 181), (457, 186)], fill=P["B4"], outline=P["D0"])
hl(449, 451, 190, "D0"); hl(453, 455, 190, "D0")
for x in (460, 465, 470): vl(x, 186, 189, "B3")
hl(473, 478, 195, "B4")

# ---- soft vignette at the very bottom (helps the floating bar) ----
for y in range(H - 60, H):
    for x in range(W):
        if BAYER[y % 4][x % 4] / 16 < (y - (H - 60)) / 60 * .5:
            cur = im.getpixel((x, y))
            dark = {(0x5c, 0x34, 0x23): "W1", (0x6a, 0x3a, 0x1e): "W2", (0x4a, 0x28, 0x14): "D1", (0x7c, 0x38, 0x19): "W3"}
            if cur in dark: px(x, y, dark[cur])

im.save("main_menu_bg_v9.png")
im.resize((1920, 1080), Image.NEAREST).save("bg_4x.png")
print("ok")
