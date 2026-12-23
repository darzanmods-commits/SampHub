"""Membuat semua ukuran logo dari branding/logo_source.png. Jalankan: python3 tool/generate_icons.py (butuh Pillow)."""
import math
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
RES = ROOT / "android/app/src/main/res"
BACKGROUND = "#000000"  # sama dengan latar gambar sumber, jadi tepinya tidak terlihat
SOURCE = Image.open(ROOT / "branding/logo_source.png").convert("RGB")

# Kotak isi gambar (piksel yang bukan latar hitam) dan titik tengahnya.
MASK = SOURCE.convert("L").point(lambda v: 255 if v > 40 else 0)
LEFT, TOP, RIGHT, BOTTOM = MASK.getbbox()
CENTER = ((LEFT + RIGHT) / 2, (TOP + BOTTOM) / 2)
# Jarak isi terjauh dari tengah, dipakai agar ikon bulat tidak memotong logo.
REACH = max(
    math.dist(CENTER, (x, y))
    for y in range(TOP, BOTTOM, 2)
    for x in range(LEFT, RIGHT, 2)
    if MASK.getpixel((x, y))
)


def square(side):
    """Potongan persegi berukuran [side] piksel sumber, berpusat pada isi."""
    out = Image.new("RGB", (side, side), BACKGROUND)
    out.paste(SOURCE, (round(side / 2 - CENTER[0]), round(side / 2 - CENTER[1])))
    return out.convert("RGBA")


def badge():
    """Logo dengan sudut membulat dan sedikit ruang di sekeliling isi."""
    img = square(round(max(RIGHT - LEFT, BOTTOM - TOP) * 1.08))
    side = img.width
    mask = Image.new("L", (side * 4, side * 4), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, side * 4 - 1, side * 4 - 1), side * 4 * 0.22, fill=255)
    img.putalpha(mask.resize((side, side), Image.LANCZOS))
    return img


def centered(logo, canvas, size):
    out = Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0))
    offset = (canvas - size) // 2
    out.alpha_composite(logo.resize((size, size), Image.LANCZOS), (offset, offset))
    return out


def save(img, path):
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path, optimize=True)


logo = badge()
# Kanvas adaptive icon 108dp; isi dibatasi radius 35dp (masker bulat beradius 36dp).
adaptive = square(round(REACH * 108 / 35))
save(logo.resize((512, 512), Image.LANCZOS), ROOT / "assets/images/logo.png")

for name, scale in {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}.items():
    px = lambda dp: round(dp * scale)
    save(centered(logo, px(48), px(46)), RES / f"mipmap-{name}/ic_launcher.png")
    save(adaptive.resize((px(108), px(108)), Image.LANCZOS), RES / f"mipmap-{name}/ic_launcher_foreground.png")
    save(logo.resize((px(128), px(128)), Image.LANCZOS), RES / f"drawable-{name}/splash_logo.png")

(RES / "mipmap-anydpi-v26").mkdir(parents=True, exist_ok=True)
(RES / "mipmap-anydpi-v26/ic_launcher.xml").write_text("""<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/brand_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
</adaptive-icon>
""")
(RES / "values").mkdir(exist_ok=True)
(RES / "values/colors.xml").write_text(f"""<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="brand_background">{BACKGROUND}</color>
</resources>
""")
launch = """<?xml version="1.0" encoding="utf-8"?>
<layer-list xmlns:android="http://schemas.android.com/apk/res/android">
    <item android:drawable="@color/brand_background"/>
    <item>
        <bitmap android:gravity="center" android:src="@drawable/splash_logo"/>
    </item>
</layer-list>
"""
for d in ("drawable", "drawable-v21"):
    (RES / d).mkdir(exist_ok=True)
    (RES / d / "launch_background.xml").write_text(launch)

def styles(splash):
    launch_items = (
        """        <item name="android:windowSplashScreenBackground">@color/brand_background</item>
        <item name="android:windowSplashScreenAnimatedIcon">@mipmap/ic_launcher_foreground</item>"""
        if splash
        else """        <item name="android:windowBackground">@drawable/launch_background</item>"""
    )
    return f"""<?xml version="1.0" encoding="utf-8"?>
<resources>
    <style name="LaunchTheme" parent="@android:style/Theme.Black.NoTitleBar">
{launch_items}
    </style>
    <style name="NormalTheme" parent="@android:style/Theme.Black.NoTitleBar">
        <item name="android:windowBackground">@color/brand_background</item>
    </style>
</resources>
"""


# Aplikasi selalu gelap, jadi mode terang dan malam memakai tema yang sama.
for folder in ("values", "values-night", "values-v31", "values-night-v31"):
    (RES / folder).mkdir(exist_ok=True)
    (RES / folder / "styles.xml").write_text(styles(splash=folder.endswith("v31")))
