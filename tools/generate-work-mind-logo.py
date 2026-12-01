"""Export Work-Mind's vector mark and Android icons. Requires Pillow."""

from pathlib import Path

from PIL import Image, ImageDraw


ROOT = Path(__file__).resolve().parents[1]
RES = ROOT / "mobile/android/app/src/main/res"
PURPLE = "#5B4DFF"
MINT = "#B8F7DD"
POINTS = [(30, 39), (41, 69), (54, 48), (67, 69), (80, 39)]
PATH = "M30,39 L41,69 L54,48 L67,69 L80,39"


def write(relative, content):
    path = ROOT / relative
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content + "\n", encoding="utf-8")


def export_png(path, size):
    # Draw the vector at 4x resolution, then downsample for smooth small icons.
    scale = size * 4 / 108
    image = Image.new("RGBA", (size * 4, size * 4))
    draw = ImageDraw.Draw(image)
    draw.rounded_rectangle(
        (0, 0, size * 4 - 1, size * 4 - 1),
        radius=24 * scale,
        fill=PURPLE,
    )
    points = [(round(x * scale), round(y * scale)) for x, y in POINTS]
    draw.line(points, fill="white", width=round(8 * scale), joint="curve")
    for x, y in POINTS:
        draw.ellipse(
            ((x - 4) * scale, (y - 4) * scale,
             (x + 4) * scale, (y + 4) * scale),
            fill="white",
        )
    draw.ellipse(
        (50.5 * scale, 25.5 * scale, 57.5 * scale, 32.5 * scale), fill=MINT,
    )
    path.parent.mkdir(parents=True, exist_ok=True)
    image.resize((size, size), Image.Resampling.LANCZOS).save(path)


def main():
    write("docs/branding/work-mind.svg", f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 108 108" width="108" height="108" role="img" aria-labelledby="title">
  <title id="title">Work-Mind logo</title>
  <rect width="108" height="108" rx="24" fill="{PURPLE}"/>
  <path d="{PATH}" fill="none" stroke="#FFFFFF" stroke-width="8" stroke-linecap="round" stroke-linejoin="round"/>
  <circle cx="54" cy="29" r="3.5" fill="{MINT}"/>
</svg>''')

    # The foreground fits inside Android's adaptive-icon safe area.
    write("mobile/android/app/src/main/res/drawable/ic_work_mind_foreground.xml", f'''<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp" android:height="108dp"
    android:viewportWidth="108" android:viewportHeight="108">
    <path android:fillColor="#00000000" android:strokeColor="#FFFFFF"
        android:strokeWidth="8" android:strokeLineCap="round" android:strokeLineJoin="round"
        android:pathData="{PATH}" />
    <path android:fillColor="{MINT}"
        android:pathData="M54,25.5 A3.5,3.5 0,1 1,54,32.5 A3.5,3.5 0,1 1,54,25.5 Z" />
</vector>''')
    write("mobile/android/app/src/main/res/values/work_mind_colors.xml", f'''<resources>
    <color name="work_mind_icon_background">{PURPLE}</color>
</resources>''')
    write("mobile/android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml", '''<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/work_mind_icon_background" />
    <foreground android:drawable="@drawable/ic_work_mind_foreground" />
</adaptive-icon>''')
    write("mobile/android/app/src/main/res/mipmap-anydpi-v33/ic_launcher.xml", '''<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/work_mind_icon_background" />
    <foreground android:drawable="@drawable/ic_work_mind_foreground" />
    <monochrome android:drawable="@drawable/ic_work_mind_foreground" />
</adaptive-icon>''')
    for density, size in [("mdpi", 48), ("hdpi", 72), ("xhdpi", 96),
                          ("xxhdpi", 144), ("xxxhdpi", 192)]:
        export_png(RES / f"mipmap-{density}/ic_launcher.png", size)
    export_png(ROOT / "mobile/assets/logo/app_logo.png", 1024)
    print("Exported Work-Mind SVG, Flutter logo, and Android launcher icons.")


if __name__ == "__main__":
    main()
