"""ВРЕМЕННО: снимки → base64 в журнал. emit.py DIR [plain]; без plain пары *-was/*-now склеиваются."""
import base64, sys
from pathlib import Path
folder = Path(sys.argv[1])
files = sorted(folder.glob("*.jpg"))
if len(sys.argv) < 3:
    from PIL import Image, ImageDraw, ImageFont
    font, files = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 26), []
    for was in sorted(folder.glob("*-was.jpg")):
        a, b = Image.open(was), Image.open(str(was).replace("-was", "-now"))
        image = Image.new("RGB", (a.width * 2 + 10, a.height + 44), "white"); draw = ImageDraw.Draw(image)
        for i, (part, title) in enumerate(((a, "Было"), (b, "Стало"))):
            image.paste(part, (i * (a.width + 10), 44)); draw.text((i * (a.width + 10) + 12, 6), title, font=font, fill="black")
        out = folder / was.name.replace("-was", "-pair"); image.save(out, quality=78); files.append(out)
for f in files:
    data = base64.b64encode(f.read_bytes()).decode()
    print("SIZE", f.stem, len(data))
    for i in range(0, len(data), 6000): print("IMG", f.stem, data[i:i + 6000])
