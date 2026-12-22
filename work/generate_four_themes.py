"""Generate crisp, supersampled transparent-alpha RGBA PNG assets for the 4 ForeverSuite themes.

Themes:
  01 - Celestial Titan     (Arcane Gold & Astral Blue)
  02 - Void Forge          (Obsidian Iron & Void Ember)
  03 - Emerald Dream       (Ancient Grove & Jade Silver)
  04 - Die-Hard Minimalist (Pro Hardcore - Sleek Slate & High-Contrast Cyan)

Run with Python 3.12 + Pillow:
  python work/generate_four_themes.py
"""
from __future__ import annotations

import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
THEMES_DIR = ROOT / "Assets" / "Themes"
MINIMAP_DIR = ROOT / "Assets" / "Minimap"
ATLAS_PATH = ROOT / "Assets" / "Menu" / "FantasyAtlas.png"

THEMES = [
    {
        "index": 1,
        "name": "Celestial Titan",
        "subtitle": "Arcane Gold & Astral Blue",
        "bg_top": (11, 22, 43, 245),
        "bg_bot": (6, 13, 27, 250),
        "btn_top": (24, 44, 78, 248),
        "btn_bot": (11, 22, 42, 250),
        "metal_hi": (246, 217, 134, 255),
        "metal_mid": (196, 150, 66, 255),
        "metal_lo": (106, 75, 25, 255),
        "accent": (74, 216, 255, 255),
        "accent_hi": (196, 245, 255, 255),
        "accent_glow": (48, 190, 245, 110),
        "inner_seam": (74, 216, 255, 115),
        "style": "celestial",
    },
    {
        "index": 2,
        "name": "Void Forge",
        "subtitle": "Obsidian Iron & Void Ember",
        "bg_top": (24, 18, 31, 246),
        "bg_bot": (14, 10, 19, 252),
        "btn_top": (44, 34, 56, 248),
        "btn_bot": (22, 17, 29, 250),
        "metal_hi": (152, 143, 166, 255),
        "metal_mid": (92, 84, 104, 255),
        "metal_lo": (38, 33, 46, 255),
        "accent": (192, 104, 255, 255),
        "accent_hi": (236, 200, 255, 255),
        "accent_glow": (176, 76, 248, 120),
        "inner_seam": (192, 104, 255, 125),
        "ember": (224, 82, 34, 65),
        "style": "void",
    },
    {
        "index": 3,
        "name": "Emerald Dream",
        "subtitle": "Ancient Grove & Jade Silver",
        "bg_top": (12, 30, 21, 246),
        "bg_bot": (7, 19, 13, 252),
        "btn_top": (25, 58, 39, 248),
        "btn_bot": (12, 31, 20, 250),
        "metal_hi": (192, 222, 184, 255),
        "metal_mid": (122, 160, 126, 255),
        "metal_lo": (50, 78, 56, 255),
        "accent": (72, 232, 138, 255),
        "accent_hi": (200, 255, 220, 255),
        "accent_glow": (46, 212, 114, 115),
        "inner_seam": (72, 232, 138, 110),
        "style": "emerald",
    },
    {
        "index": 4,
        "name": "Die-Hard Minimalist",
        "subtitle": "Sleek Slate & High-Contrast Cyan",
        "bg_top": (26, 31, 38, 248),
        "bg_bot": (19, 23, 29, 252),
        "btn_top": (36, 43, 53, 250),
        "btn_bot": (26, 31, 39, 252),
        "metal_hi": (84, 96, 114, 255),
        "metal_mid": (58, 68, 82, 255),
        "metal_lo": (34, 41, 51, 255),
        "accent": (34, 211, 238, 255),
        "accent_hi": (186, 246, 255, 255),
        "accent_glow": (34, 211, 238, 70),
        "inner_seam": (72, 84, 100, 110),
        "style": "minimalist",
    },
]


def lerp(a: int, b: int, t: float) -> int:
    return int(round(a + (b - a) * t))


def lerp_rgba(c1: tuple[int, ...], c2: tuple[int, ...], t: float) -> tuple[int, int, int, int]:
    return tuple(lerp(c1[i], c2[i], t) for i in range(4))


def chamfer_poly(x0: float, y0: float, x1: float, y1: float, cut: float) -> list[tuple[float, float]]:
    return [
        (x0 + cut, y0),
        (x1 - cut, y0),
        (x1, y0 + cut),
        (x1, y1 - cut),
        (x1 - cut, y1),
        (x0 + cut, y1),
        (x0, y1 - cut),
        (x0, y0 + cut),
    ]


def vertical_gradient(size: int, top: tuple[int, int, int, int], bot: tuple[int, int, int, int]) -> Image.Image:
    grad = Image.new("RGBA", (1, size))
    px = grad.load()
    for y in range(size):
        px[0, y] = lerp_rgba(top, bot, y / max(1, size - 1))
    return grad.resize((size, size), Image.Resampling.BILINEAR)


def draw_gem(
    img: Image.Image,
    cx: float,
    cy: float,
    rx: float,
    ry: float,
    t: dict,
    angle: float = 0.0,
    shape: str = "diamond",
) -> None:
    glow = Image.new("RGBA", img.size, (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse((cx - rx * 1.9, cy - ry * 1.9, cx + rx * 1.9, cy + ry * 1.9), fill=t["accent_glow"])
    glow = glow.filter(ImageFilter.GaussianBlur(max(2.0, (rx + ry) * 0.45)))
    img.alpha_composite(glow)

    d = ImageDraw.Draw(img)
    ca, sa = math.cos(angle), math.sin(angle)

    def rot(px: float, py: float) -> tuple[float, float]:
        return (cx + px * ca - py * sa, cy + px * sa + py * ca)

    if shape == "leaf":
        pts = [
            rot(0, -ry),
            rot(rx * 0.85, -ry * 0.2),
            rot(rx * 0.65, ry * 0.45),
            rot(0, ry),
            rot(-rx * 0.65, ry * 0.45),
            rot(-rx * 0.85, -ry * 0.2),
        ]
        inner = [
            rot(0, -ry * 0.62),
            rot(rx * 0.46, -ry * 0.1),
            rot(0, ry * 0.6),
            rot(-rx * 0.46, -ry * 0.1),
        ]
    else:
        pts = [rot(0, -ry), rot(rx, 0), rot(0, ry), rot(-rx, 0)]
        inner = [rot(0, -ry * 0.56), rot(rx * 0.56, 0), rot(0, ry * 0.56), rot(-rx * 0.56, 0)]

    d.polygon(pts, fill=t["accent"], outline=t["metal_hi"])
    d.polygon(inner, fill=t["accent_hi"])


def draw_panel_or_button(t: dict, kind: str) -> Image.Image:
    """Render 512x512 9-slice panel or button (supersampled at 1024x1024).

    Important 9-slice rule: UI/Themes.lua uses UVs {0, 0.18, 0.82, 1.0}.
    All corner ornaments stay cleanly inside [0..0.18] and [0.82..1.0] (0..184px and 840..1024px at 2x),
    while the middle [0.18..0.82] edge rails remain completely uniform so stretching never distorts!
    """
    S = 1024
    is_btn = kind == "Button"
    style = t["style"]
    pad = 0
    cut = 14 if style == "minimalist" else (32 if is_btn else 28)
    rail = 14 if style == "minimalist" else (36 if is_btn else 34)

    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))

    # Interior fill mask
    mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(mask).polygon(chamfer_poly(pad, pad, S - pad, S - pad, cut), fill=255)
    fill_grad = vertical_gradient(S, t["btn_top"] if is_btn else t["bg_top"], t["btn_bot"] if is_btn else t["bg_bot"])

    # Subtle theme-specific atmosphere inside the panel (kept subtle so text stays crisp)
    atmo = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ad = ImageDraw.Draw(atmo)
    if style == "celestial":
        # Subtle starry sheen at top + faint nebula glow
        ad.ellipse((140, -120, 884, 420), fill=(40, 120, 210, 34))
        atmo = atmo.filter(ImageFilter.GaussianBlur(60))
        ad2 = ImageDraw.Draw(atmo)
        for sx, sy, sr, sa in (
            (240, 260, 2, 120), (410, 210, 3, 140), (680, 280, 2, 120),
            (790, 390, 2, 110), (310, 620, 2, 90), (620, 710, 3, 115),
            (490, 480, 2, 95), (760, 740, 2, 105),
        ):
            ad2.ellipse((sx - sr, sy - sr, sx + sr, sy + sr), fill=(190, 238, 255, sa))
    elif style == "void":
        # Faint amethyst top wash & subtle ember glow at bottom
        ad.ellipse((120, -140, 904, 340), fill=(140, 58, 220, 34))
        ad.ellipse((100, 700, 924, 1160), fill=(215, 74, 28, 36 if not is_btn else 24))
        atmo = atmo.filter(ImageFilter.GaussianBlur(70))
    elif style == "emerald":
        ad.ellipse((120, -120, 904, 380), fill=(42, 180, 102, 32))
        ad.ellipse((160, 680, 864, 1120), fill=(24, 120, 68, 28))
        atmo = atmo.filter(ImageFilter.GaussianBlur(70))
    elif style == "minimalist":
        # Crisp top sheen on buttons
        if is_btn:
            ad.rectangle((pad + 10, pad + 10, S - pad - 10, pad + 140), fill=(255, 255, 255, 14))

    fill_grad.alpha_composite(atmo)
    img.paste(fill_grad, (0, 0), mask)

    # Metallic / Slate Outer Frame Ring (uniform across 0.18..0.82)
    outer_mask = Image.new("L", (S, S), 0)
    od = ImageDraw.Draw(outer_mask)
    od.polygon(chamfer_poly(pad, pad, S - pad, S - pad, cut), fill=255)
    od.polygon(chamfer_poly(pad + rail, pad + rail, S - pad - rail, S - pad - rail, max(8, cut - rail * 0.65)), fill=0)

    bevel = vertical_gradient(S, t["metal_hi"], t["metal_lo"])
    # Mid-band specular ridge
    bd = ImageDraw.Draw(bevel)
    if style == "minimalist":
        bd.rectangle((0, 0, S, S), fill=t["metal_mid"])
    else:
        for y in range(S):
            # Subtle 3D curved metal sheen along edges
            pass
    img.paste(bevel, (0, 0), outer_mask)

    d = ImageDraw.Draw(img)

    # Outer dark outline, inner highlight ridge, inner seam glow (uniform along all edges)
    def outline_poly(inset: float, cut_val: float, color: tuple[int, int, int, int], width: int) -> None:
        pts = chamfer_poly(pad + inset, pad + inset, S - pad - inset, S - pad - inset, max(4, cut_val))
        pts.append(pts[0])
        d.line(pts, fill=color, width=width, joint="curve")

    outline_poly(1, cut, (10, 12, 16, 230), 4)
    if style == "minimalist":
        outline_poly(4, cut - 2, t["metal_hi"], 3)
        outline_poly(rail - 2, max(6, cut - rail * 0.6), t["metal_lo"], 3)
        outline_poly(rail + 3, max(6, cut - rail * 0.65), t["inner_seam"], 2)
    else:
        outline_poly(5, cut - 3, t["metal_hi"], 5)
        outline_poly(rail * 0.5, cut - rail * 0.35, t["metal_mid"], 4)
        outline_poly(rail - 2, max(6, cut - rail * 0.65), t["metal_lo"], 5)
        outline_poly(rail + 5, max(6, cut - rail * 0.72), t["inner_seam"], 3)

    # Corner ornaments — strictly inside [0..176] and [848..1024] so 9-slice locks them cleanly!
    def draw_corner_ornament(fx: int, fy: int) -> None:
        """fx, fy in {0, 1} for left/right and top/bottom."""
        def pt(lx: float, ly: float) -> tuple[float, float]:
            return (S - lx if fx else lx, S - ly if fy else ly)

        if style == "celestial":
            # Filigree gold corner bracket + faceted astral-blue diamond gem
            bracket = [pt(8, 148), pt(8, 42), pt(42, 8), pt(148, 8)]
            d.line(bracket, fill=t["metal_hi"], width=14, joint="curve")
            d.line(bracket, fill=t["metal_lo"], width=3, joint="curve")
            inner_arc = [pt(34, 126), pt(34, 62), pt(62, 34), pt(126, 34)]
            d.line(inner_arc, fill=t["metal_mid"], width=6, joint="curve")
            for sx, sy in ((142, 22), (22, 142)):
                cx, cy = pt(sx, sy)
                d.ellipse((cx - 8, cy - 8, cx + 8, cy + 8), fill=t["metal_hi"], outline=t["metal_lo"], width=2)
            gx, gy = pt(50, 50)
            draw_gem(img, gx, gy, 18 if not is_btn else 15, 22 if not is_btn else 18, t, angle=(math.pi / 4 if fx == fy else -math.pi / 4))

        elif style == "void":
            # Jagged forged iron corner armor plate + glowing violet crystal shard
            plate = [pt(4, 4), pt(150, 4), pt(118, 38), pt(58, 58), pt(38, 118), pt(4, 150)]
            d.polygon(plate, fill=t["metal_mid"], outline=t["metal_lo"])
            d.line([pt(6, 144), pt(8, 8), pt(144, 6)], fill=t["metal_hi"], width=5)
            for rx, ry in ((122, 20), (20, 122)):
                cx, cy = pt(rx, ry)
                d.ellipse((cx - 6, cy - 6, cx + 6, cy + 6), fill=t["metal_hi"], outline=(20, 16, 26, 255), width=2)
            shard = [pt(18, 18), pt(76, 36), pt(54, 54), pt(36, 76)]
            glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
            ImageDraw.Draw(glow).polygon(shard, fill=t["accent_glow"])
            glow = glow.filter(ImageFilter.GaussianBlur(12))
            img.alpha_composite(glow)
            d.polygon(shard, fill=t["accent"], outline=t["accent_hi"])
            inner_shard = [pt(26, 26), pt(60, 38), pt(48, 48), pt(38, 60)]
            d.polygon(inner_shard, fill=t["accent_hi"])

        elif style == "emerald":
            # Intertwined jade-silver vine sweep + glowing emerald leaf gem
            vine_outer = [pt(10, 154), pt(16, 80), pt(42, 42), pt(80, 16), pt(154, 10)]
            d.line(vine_outer, fill=t["metal_lo"], width=16, joint="curve")
            d.line(vine_outer, fill=t["metal_hi"], width=9, joint="curve")
            vine_inner = [pt(36, 126), pt(44, 72), pt(72, 44), pt(126, 36)]
            d.line(vine_inner, fill=t["metal_mid"], width=6, joint="curve")
            for lx, ly, ang in ((114, 26, 0.25), (26, 114, 1.3)):
                cx, cy = pt(lx, ly)
                leaf_ang = ang if fx == 0 else math.pi - ang
                if fy:
                    leaf_ang = -leaf_ang
                draw_gem(img, cx, cy, 9, 14, t, angle=leaf_ang, shape="leaf")
            gx, gy = pt(50, 50)
            ang = math.pi / 4 if fx == fy else -math.pi / 4
            draw_gem(img, gx, gy, 17 if not is_btn else 14, 24 if not is_btn else 19, t, angle=ang, shape="leaf")

        elif style == "minimalist":
            # Sleek matte graphite corner finish flush with the outer border (no double border)
            tick = [pt(6, 98), pt(6, 22), pt(22, 6), pt(98, 6)]
            d.line(tick, fill=t["metal_hi"], width=5, joint="curve")
            if is_btn:
                dot_x, dot_y = pt(24, 24)
                d.ellipse((dot_x - 3, dot_y - 3, dot_x + 3, dot_y + 3), fill=t["accent"])

    for fx in (0, 1):
        for fy in (0, 1):
            draw_corner_ornament(fx, fy)

    out = img.resize((512, 512), Image.Resampling.LANCZOS)
    # Guarantee (0,0) has alpha 0
    px = out.load()
    for cx, cy in ((0, 0), (511, 0), (0, 511), (511, 511)):
        px[cx, cy] = (0, 0, 0, 0)
    return out


def draw_arrow(t: dict) -> Image.Image:
    """Render crisp 256x256 directional waypoint arrow pointing UP (supersampled 512x512)."""
    S = 512
    style = t["style"]
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))

    # Subtle outer glow
    glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    body = [(256, 38), (414, 344), (256, 276), (98, 344)]
    if style == "void":
        body = [(256, 30), (424, 358), (314, 298), (256, 338), (198, 298), (88, 358)]
    elif style == "emerald":
        body = [(256, 34), (398, 326), (318, 286), (256, 354), (194, 286), (114, 326)]
    elif style == "minimalist":
        body = [(256, 44), (402, 344), (256, 286), (110, 344)]

    gd.polygon(body, fill=t["accent_glow"])
    glow = glow.filter(ImageFilter.GaussianBlur(22))
    img.alpha_composite(glow)

    d = ImageDraw.Draw(img)
    # Outer metallic rim
    d.polygon(body, fill=t["metal_mid"], outline=t["metal_lo"])
    # Left lit bevel / Right shaded bevel
    d.polygon([(256, 38), (256, 276), (98, 344)], fill=t["metal_hi"])
    d.polygon([(256, 38), (414, 344), (256, 276)], fill=t["metal_mid"])
    # Core glowing arrow inlay
    core = [(256, 86), (356, 292), (256, 246), (156, 292)]
    d.polygon(core, fill=t["accent"], outline=t["metal_lo"])
    inner_core = [(256, 118), (310, 252), (256, 224), (202, 252)]
    d.polygon(inner_core, fill=t["accent_hi"])

    # Tail gem/accent
    if style != "minimalist":
        draw_gem(img, 256, 392, 26, 38, t, shape="leaf" if style == "emerald" else "diamond")
    else:
        d.polygon([(256, 342), (288, 382), (256, 412), (224, 382)], fill=t["accent"], outline=t["metal_hi"])

    out = img.resize((256, 256), Image.Resampling.LANCZOS)
    px = out.load()
    for cx, cy in ((0, 0), (255, 0), (0, 255), (255, 255)):
        px[cx, cy] = (0, 0, 0, 0)
    return out


def draw_crest(t: dict) -> Image.Image:
    """Render 256x64 centered top crest ornament for major windows (supersampled 512x128)."""
    W, H = 512, 128
    style = t["style"]
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx, cy = W // 2, H // 2 + 8

    if style == "celestial":
        # Sculpted gold wing/filigree crest with glowing astral-cyan star diamond
        wings = [
            (cx, cy - 34), (cx + 42, cy - 12), (cx + 150, cy - 6), (cx + 216, cy + 4),
            (cx + 148, cy + 14), (cx + 46, cy + 18), (cx, cy + 36),
            (cx - 46, cy + 18), (cx - 148, cy + 14), (cx - 216, cy + 4),
            (cx - 150, cy - 6), (cx - 42, cy - 12),
        ]
        d.polygon(wings, fill=t["metal_mid"], outline=t["metal_lo"])
        d.line([(cx - 196, cy + 4), (cx - 46, cy - 8), (cx, cy - 28), (cx + 46, cy - 8), (cx + 196, cy + 4)], fill=t["metal_hi"], width=5)
        draw_gem(img, cx, cy, 22, 30, t, shape="diamond")
        for dx in (-118, 118):
            draw_gem(img, cx + dx, cy + 3, 9, 9, t, shape="diamond")

    elif style == "void":
        # Forged obsidian spiked crown crest with glowing amethyst crystal
        crown = [
            (cx, cy - 42), (cx + 34, cy - 12), (cx + 76, cy - 26), (cx + 96, cy - 4),
            (cx + 206, cy + 6), (cx + 104, cy + 16), (cx + 44, cy + 20), (cx, cy + 36),
            (cx - 44, cy + 20), (cx - 104, cy + 16), (cx - 206, cy + 6),
            (cx - 96, cy - 4), (cx - 76, cy - 26), (cx - 34, cy - 12),
        ]
        d.polygon(crown, fill=t["metal_mid"], outline=(20, 15, 26, 255))
        d.line([(cx - 192, cy + 6), (cx - 74, cy - 20), (cx, cy - 36), (cx + 74, cy - 20), (cx + 192, cy + 6)], fill=t["metal_hi"], width=4)
        draw_gem(img, cx, cy - 2, 20, 32, t, shape="diamond")
        for dx in (-76, 76):
            draw_gem(img, cx + dx, cy - 4, 8, 14, t, shape="diamond")

    elif style == "emerald":
        # Intertwined jade-silver leaf crest with central emerald gem
        d.line([(cx - 210, cy + 6), (cx - 120, cy - 6), (cx - 44, cy + 4), (cx, cy - 22), (cx + 44, cy + 4), (cx + 120, cy - 6), (cx + 210, cy + 6)], fill=t["metal_lo"], width=14, joint="curve")
        d.line([(cx - 204, cy + 6), (cx - 120, cy - 6), (cx - 44, cy + 4), (cx, cy - 22), (cx + 44, cy + 4), (cx + 120, cy - 6), (cx + 204, cy + 6)], fill=t["metal_hi"], width=7, joint="curve")
        for dx, ang in ((-92, -0.5), (92, 0.5), (-148, -0.7), (148, 0.7)):
            draw_gem(img, cx + dx, cy - 2, 10, 16, t, angle=ang, shape="leaf")
        draw_gem(img, cx, cy - 2, 20, 30, t, shape="leaf")

    elif style == "minimalist":
        # Precision dark-slate trim with crisp glowing high-contrast cyan strip & micro-chevron
        glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        ImageDraw.Draw(glow).rectangle((cx - 160, cy - 2, cx + 160, cy + 6), fill=t["accent_glow"])
        glow = glow.filter(ImageFilter.GaussianBlur(8))
        img.alpha_composite(glow)
        d.polygon([(cx - 180, cy + 6), (cx - 162, cy - 6), (cx + 162, cy - 6), (cx + 180, cy + 6), (cx + 162, cy + 12), (cx - 162, cy + 12)], fill=t["metal_lo"], outline=t["metal_hi"])
        d.rectangle((cx - 132, cy, cx + 132, cy + 5), fill=t["accent"])
        d.polygon([(cx, cy - 10), (cx + 14, cy + 3), (cx, cy + 14), (cx - 14, cy + 3)], fill=t["accent_hi"])

    out = img.resize((256, 64), Image.Resampling.LANCZOS)
    px = out.load()
    for x, y in ((0, 0), (255, 0), (0, 63), (255, 63)):
        px[x, y] = (0, 0, 0, 0)
    return out


def draw_minimap_ring(t: dict) -> Image.Image:
    """Render 256x256 hollow circular minimap overlay (supersampled at 1024x1024)."""
    S = 1024
    cx = cy = S / 2
    style = t["style"]
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))

    outer_r = 458 if style == "minimalist" else 462
    inner_r = 426 if style == "minimalist" else 414

    # Base hollow metallic ring with top-left metallic gradient
    ring_mask = Image.new("L", (S, S), 0)
    rd = ImageDraw.Draw(ring_mask)
    rd.ellipse((cx - outer_r, cy - outer_r, cx + outer_r, cy + outer_r), fill=255)
    rd.ellipse((cx - inner_r, cy - inner_r, cx + inner_r, cy + inner_r), fill=0)

    metal = vertical_gradient(S, t["metal_hi"], t["metal_lo"])
    img.paste(metal, (0, 0), ring_mask)

    d = ImageDraw.Draw(img)
    # Crisp outer dark lip, mid bevel, inner glowing ring
    d.ellipse((cx - outer_r, cy - outer_r, cx + outer_r, cy + outer_r), outline=(12, 14, 18, 235), width=6)
    d.ellipse((cx - (outer_r - 6), cy - (outer_r - 6), cx + (outer_r - 6), cy + (outer_r - 6)), outline=t["metal_hi"], width=5)
    d.ellipse((cx - (inner_r + 4), cy - (inner_r + 4), cx + (inner_r + 4), cy + (inner_r + 4)), outline=t["accent"], width=5 if style != "minimalist" else 3)
    d.ellipse((cx - inner_r, cy - inner_r, cx + inner_r, cy + inner_r), outline=(10, 12, 16, 240), width=4)

    def polar(r: float, angle: float) -> tuple[float, float]:
        return (cx + math.cos(angle) * r, cy + math.sin(angle) * r)

    if style == "celestial":
        # 4 major astrolabe compass spikes with astral-blue diamond gems + 4 minor gold spikes
        for i in range(8):
            angle = i * math.pi / 4 - math.pi / 2
            major = i % 2 == 0
            tip_r = 506 if major else 480
            base_r = inner_r + 2
            side_ang = 0.085 if major else 0.048
            mid_r = outer_r + (10 if major else 2)
            pts = [
                polar(tip_r, angle),
                polar(mid_r, angle + side_ang),
                polar(base_r, angle),
                polar(mid_r, angle - side_ang),
            ]
            d.polygon(pts, fill=t["metal_hi"] if major else t["metal_mid"], outline=t["metal_lo"])
            if major:
                gx, gy = polar(outer_r + 12, angle)
                draw_gem(img, gx, gy, 18, 28, t, angle=angle + math.pi / 2)

    elif style == "void":
        # 12 forged iron spikes around the perimeter + 4 glowing violet crystal cardinal shards
        for i in range(12):
            angle = i * math.tau / 12 - math.pi / 2
            cardinal = i % 3 == 0
            tip_r = 506 if cardinal else 482
            side_ang = 0.095 if cardinal else 0.055
            pts = [
                polar(tip_r, angle),
                polar(outer_r + 4, angle + side_ang),
                polar(inner_r + 4, angle),
                polar(outer_r + 4, angle - side_ang),
            ]
            d.polygon(pts, fill=t["metal_mid"], outline=(20, 16, 26, 255))
            d.line([polar(tip_r, angle), polar(outer_r + 4, angle - side_ang)], fill=t["metal_hi"], width=4)
            if cardinal:
                gx, gy = polar(outer_r + 14, angle)
                draw_gem(img, gx, gy, 18, 30, t, angle=angle + math.pi / 2)

    elif style == "emerald":
        # Braided organic vine arcs wrapping the ring + 4 glowing emerald leaf gems
        for i in range(16):
            a0 = i * math.tau / 16
            a1 = (i + 1) * math.tau / 16
            amid = (a0 + a1) / 2
            r_wave = outer_r + (14 if i % 2 == 0 else -14)
            pts = [polar(outer_r - 8, a0), polar(r_wave, amid), polar(outer_r - 8, a1)]
            d.line(pts, fill=t["metal_lo"], width=18, joint="curve")
            d.line(pts, fill=t["metal_hi"], width=9, joint="curve")
        for i in range(4):
            angle = i * math.pi / 2 - math.pi / 2
            gx, gy = polar(outer_r + 6, angle)
            draw_gem(img, gx, gy, 24, 38, t, angle=angle + math.pi / 2, shape="leaf")
        for i in range(4):
            angle = i * math.pi / 2 - math.pi / 4
            gx, gy = polar(outer_r + 4, angle)
            draw_gem(img, gx, gy, 12, 20, t, angle=angle + math.pi / 2, shape="leaf")

    elif style == "minimalist":
        # Clean cardinal compass badges (N / E / S / W) matching ForeverSuiteThemes.jpeg Theme 04
        labels = ("N", "E", "S", "W")
        for i in range(4):
            angle = i * math.pi / 2 - math.pi / 2
            bx, by = polar(outer_r + 6, angle)
            rad = 38 if i == 0 else 32
            d.ellipse((bx - rad, by - rad, bx + rad, by + rad), fill=(26, 32, 41, 252), outline=t["accent"] if i == 0 else t["metal_hi"], width=5)
            d.text((bx, by), labels[i], anchor="mm", fill=t["accent_hi"] if i == 0 else (216, 224, 236, 255), font_size=34 if i == 0 else 28)

    # Guarantee hollow center & corners remain completely transparent
    center_clear = Image.new("L", (S, S), 255)
    ImageDraw.Draw(center_clear).ellipse((cx - (inner_r - 3), cy - (inner_r - 3), cx + (inner_r - 3), cy + (inner_r - 3)), fill=0)
    alpha = img.getchannel("A")
    # Multiply alpha by center_clear
    alpha = Image.composite(alpha, Image.new("L", (S, S), 0), center_clear)
    img.putalpha(alpha)

    out = img.resize((256, 256), Image.Resampling.LANCZOS)
    px = out.load()
    for x, y in ((0, 0), (255, 0), (0, 255), (255, 255), (128, 128)):
        px[x, y] = (0, 0, 0, 0)
    return out


def draw_preview(t: dict, panel: Image.Image, button: Image.Image, arrow: Image.Image, crest: Image.Image, minimap: Image.Image) -> Image.Image:
    """Render 1024x1024 Preview PNG (top 1024x640 showcase + transparent bottom 640..1024)."""
    def nine_slice(src: Image.Image, w: int, h: int, c: int = 24) -> Image.Image:
        sw, sh = src.size
        sc = int(round(sw * 0.18))
        out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        c = min(c, w // 3, h // 3)
        mw, mh = w - 2 * c, h - 2 * c
        # Corners
        out.paste(src.crop((0, 0, sc, sc)).resize((c, c), Image.Resampling.LANCZOS), (0, 0))
        out.paste(src.crop((sw - sc, 0, sw, sc)).resize((c, c), Image.Resampling.LANCZOS), (w - c, 0))
        out.paste(src.crop((0, sh - sc, sc, sh)).resize((c, c), Image.Resampling.LANCZOS), (0, h - c))
        out.paste(src.crop((sw - sc, sh - sc, sw, sh)).resize((c, c), Image.Resampling.LANCZOS), (w - c, h - c))
        # Edges
        out.paste(src.crop((sc, 0, sw - sc, sc)).resize((mw, c), Image.Resampling.LANCZOS), (c, 0))
        out.paste(src.crop((sc, sh - sc, sw - sc, sh)).resize((mw, c), Image.Resampling.LANCZOS), (c, h - c))
        out.paste(src.crop((0, sc, sc, sh - sc)).resize((c, mh), Image.Resampling.LANCZOS), (0, c))
        out.paste(src.crop((sw - sc, sc, sw, sh - sc)).resize((c, mh), Image.Resampling.LANCZOS), (w - c, c))
        # Center
        out.paste(src.crop((sc, sc, sw - sc, sh - sc)).resize((mw, mh), Image.Resampling.LANCZOS), (c, c))
        return out

    img = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
    band = vertical_gradient(640, t["bg_top"], t["bg_bot"]).resize((1024, 640))
    img.paste(band, (0, 0))
    d = ImageDraw.Draw(img)

    title_col = (242, 246, 252, 255) if t["style"] == "minimalist" else t["metal_hi"]
    d.text((34, 18), f"0{t['index']}  /  {t['name'].upper()}", fill=title_col, font_size=26)
    d.text((34, 50), t["subtitle"], fill=t["accent_hi"], font_size=15)

    # Top-center experience bar sample
    xp_panel = nine_slice(button, 540, 28, 10)
    img.alpha_composite(xp_panel, (454, 24))
    d.rectangle((466, 31, 796, 45), fill=t["accent"])
    d.rectangle((796, 31, 882, 45), fill=t["accent_glow"])
    for i in (1, 2, 3):
        mx = 466 + int((516 * i) / 4)
        d.line([(mx, 32), (mx, 44)], fill=(255, 255, 255, 190), width=1)
    d.text((696, 31), "XP 68%", fill=(255, 255, 255, 255), font_size=12)

    # Main sample Control Center panel (left)
    main_panel = nine_slice(panel, 620, 480, 26)
    img.alpha_composite(main_panel, (30, 104))
    img.alpha_composite(crest, (30 + (620 - 256) // 2, 76))
    d.text((64, 134), "ForeverSuite Control Center", fill=title_col, font_size=20)
    d.text((466, 140), t["name"], fill=t["accent"], font_size=14)

    card_img = nine_slice(panel, 266, 134, 18)
    cards = [
        (60, 182, "Unit Frames", "Health & power inside bars"),
        (354, 182, "Action Bars", "Clean plates & themed icons"),
        (60, 336, "Map & Minimap", "Custom ring & gathering nodes"),
        (354, 336, "Bags & Vendor", "Smart categories & junk review"),
    ]
    for cx, cy, title, desc in cards:
        img.alpha_composite(card_img, (cx, cy))
        d.text((cx + 22, cy + 20), title, fill=(242, 246, 252, 255), font_size=16)
        d.text((cx + 22, cy + 50), desc, fill=(182, 196, 214, 255), font_size=13)
        d.text((cx + 22, cy + 92), "ENABLED", fill=t["accent"], font_size=12)

    # Right column: Minimap ring + Waypoint arrow + Sample button
    right_panel = nine_slice(panel, 324, 366, 22)
    img.alpha_composite(right_panel, (670, 104))
    mm_small = minimap.resize((216, 216), Image.Resampling.LANCZOS)
    img.alpha_composite(mm_small, (724, 132))
    arr_small = arrow.resize((68, 68), Image.Resampling.LANCZOS)
    img.alpha_composite(arr_small, (798, 372))

    btn_sample = nine_slice(button, 324, 92, 18)
    img.alpha_composite(btn_sample, (670, 492))
    d.text((776, 526), "Apply Style", fill=(244, 248, 255, 255), font_size=20)

    assert img.getpixel((512, 900))[3] == 0
    return img


def rebuild_menu_atlas() -> None:
    """Repack the existing Blender-rendered 3D menu icon rows into the 5 active theme rows:
      Row 0: Legacy               <- old row 0 (Legacy)
      Row 1: Celestial Titan      <- old row 1 (Celestial Forge)
      Row 2: Void Forge           <- old row 3 (Obsidian Arcana, contrast-tuned for Void Forge)
      Row 3: Emerald Dream        <- old row 4 (Verdant Relic, saturation-tuned for Emerald Dream)
      Row 4: Die-Hard Minimalist  <- old row 2 (Titanium Signal, crisp slate/cyan tuning)
    """
    import io
    import subprocess

    CELL, COLUMNS, ATLAS = 36, 27, 1024
    ROW_PAIR_H = CELL * 2  # 72 px per theme (54 icons = 2 rows of 27)
    old = Image.open(ATLAS_PATH).convert("RGBA")
    # If already repacked (row 5 empty), fetch the 12-row source atlas from git HEAD if available
    if old.crop((0, 5 * ROW_PAIR_H, COLUMNS * CELL, 6 * ROW_PAIR_H)).getchannel("A").getextrema()[1] == 0:
        res = subprocess.run(["git", "show", "HEAD:Assets/Menu/FantasyAtlas.png"], cwd=ROOT, capture_output=True)
        if res.returncode == 0 and res.stdout:
            cand = Image.open(io.BytesIO(res.stdout)).convert("RGBA")
            if cand.crop((0, 5 * ROW_PAIR_H, COLUMNS * CELL, 6 * ROW_PAIR_H)).getchannel("A").getextrema()[1] > 0:
                old = cand
            else:
                return
        else:
            return
    new_atlas = Image.new("RGBA", (ATLAS, ATLAS), (0, 0, 0, 0))

    mapping = [
        (0, 0, None),
        (1, 1, None),
        (2, 3, "void"),
        (3, 4, "emerald"),
        (4, 2, "minimalist"),
    ]
    for dst_row, src_row, grade in mapping:
        band = old.crop((0, src_row * ROW_PAIR_H, COLUMNS * CELL, (src_row + 1) * ROW_PAIR_H))
        if grade == "void":
            rgb = band.convert("RGB")
            rgb = ImageEnhance.Contrast(rgb).enhance(1.12)
            rgb = ImageEnhance.Color(rgb).enhance(1.18)
            band = Image.merge("RGBA", (*rgb.split(), band.getchannel("A")))
        elif grade == "emerald":
            rgb = band.convert("RGB")
            rgb = ImageEnhance.Color(rgb).enhance(1.16)
            band = Image.merge("RGBA", (*rgb.split(), band.getchannel("A")))
        elif grade == "minimalist":
            rgb = band.convert("RGB")
            rgb = ImageEnhance.Contrast(rgb).enhance(1.10)
            band = Image.merge("RGBA", (*rgb.split(), band.getchannel("A")))
        new_atlas.paste(band, (0, dst_row * ROW_PAIR_H))

    new_atlas.save(ATLAS_PATH)


def main() -> None:
    THEMES_DIR.mkdir(parents=True, exist_ok=True)
    MINIMAP_DIR.mkdir(parents=True, exist_ok=True)

    # Remove retired themes 05..11
    for i in range(5, 12):
        for kind in ("Panel", "Button", "Arrow", "Preview", "Crest"):
            p = THEMES_DIR / f"{i:02d}-{kind}.png"
            if p.exists():
                p.unlink()
        m = MINIMAP_DIR / f"{i:02d}-Round.png"
        if m.exists():
            m.unlink()

    for t in THEMES:
        idx = t["index"]
        panel = draw_panel_or_button(t, "Panel")
        button = draw_panel_or_button(t, "Button")
        arrow = draw_arrow(t)
        crest = draw_crest(t)
        minimap = draw_minimap_ring(t)
        preview = draw_preview(t, panel, button, arrow, crest, minimap)

        panel.save(THEMES_DIR / f"{idx:02d}-Panel.png")
        button.save(THEMES_DIR / f"{idx:02d}-Button.png")
        arrow.save(THEMES_DIR / f"{idx:02d}-Arrow.png")
        crest.save(THEMES_DIR / f"{idx:02d}-Crest.png")
        preview.save(THEMES_DIR / f"{idx:02d}-Preview.png")
        minimap.save(MINIMAP_DIR / f"{idx:02d}-Round.png")
        print(f"Generated theme {idx:02d}: {t['name']}")

    rebuild_menu_atlas()
    print("Rebuilt Assets/Menu/FantasyAtlas.png for Legacy + 4 themes")


if __name__ == "__main__":
    main()
