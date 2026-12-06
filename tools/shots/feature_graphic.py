"""Play feature graphic 1024x500 from the app icon, a real screenshot and Figtree (no drawn art)."""
import sys
from PIL import Image, ImageDraw, ImageFont

lang = sys.argv[1] if len(sys.argv) > 1 else 'en'
W, H = 1024, 500
top, bot = (0x22, 0xC5, 0x5E), (0x16, 0x65, 0x34)  # icon-gradients "forest"
bg = Image.new('RGB', (W, H))
d = ImageDraw.Draw(bg)
for y in range(H):
    t = y / (H - 1)
    d.line([(0, y), (W, y)], fill=tuple(round(a + (b - a) * t) for a, b in zip(top, bot)))
icon = Image.open('assets/Art/Icon.png').convert('RGBA').resize((150, 150), Image.LANCZOS)
m = Image.new('L', (600, 600), 0)
ImageDraw.Draw(m).rounded_rectangle((0, 0, 599, 599), radius=132, fill=255)
icon.putalpha(m.resize((150, 150), Image.LANCZOS))
bg.paste(icon, (64, 70), icon)
f = 'assets/fonts/Figtree-'
title = ImageFont.truetype(f + 'Bold.ttf', 64)
sub = ImageFont.truetype(f + 'Medium.ttf', 34)
text = {'en': ('Weekwheel', 'Bin day reminder,\nthe evening before'),
        'tr': ('Weekwheel', 'Çöp günü hatırlatıcı,\nbir akşam önceden')}[lang]
d.text((64, 250), text[0], font=title, fill='white')
d.multiline_text((64, 330), text[1], font=sub, fill=(0xEC, 0xFD, 0xF5), spacing=8)
shot = Image.open(f'Store/screenshots/{lang}/01.png').convert('RGB').resize((300, 533), Image.LANCZOS)
sm = Image.new('L', (1200, 2132), 0)
ImageDraw.Draw(sm).rounded_rectangle((0, 0, 1199, 2131), radius=96, fill=255)
frame = Image.new('RGBA', (316, 549), (255, 255, 255, 0))
ImageDraw.Draw(frame).rounded_rectangle((0, 0, 315, 548), radius=32, fill=(12, 10, 9, 255))
frame.paste(shot, (8, 8), sm.resize((300, 533), Image.LANCZOS))
bg.paste(frame, (W - 316 - 90, 60), frame)
out = 'Store/graphics/feature_1024x500.png' if lang == 'en' else f'Store/graphics/feature_1024x500_{lang}.png'
bg.save(out)
print(out)
