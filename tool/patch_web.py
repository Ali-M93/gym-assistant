"""يعدّل ملفات الويب اللي يولّدها `flutter create --platforms web`:
العنوان، اللغة، ألوان التطبيق، وبيانات «أضف للشاشة الرئيسية» بالآيفون.
الأيقونات تنعمل قبله بـ flutter_launcher_icons (tool/icons_web.yaml).
"""
import json
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WEB = os.path.join(ROOT, "web")
NAME = "مساعد الجم"
DESC = "خطط تمارين ومكتبة تمارين بالعربي، ودليل الجمات والكباتن بالعراق"
BG = "#0B0A12"
THEME = "#9B5CFF"

p = os.path.join(WEB, "index.html")
with open(p, encoding="utf-8") as f:
    h = f.read()
h = re.sub(r"<html[^>]*>", '<html lang="ar" dir="rtl">', h, count=1)
h = re.sub(r"<title>.*?</title>", f"<title>{NAME}</title>", h, count=1, flags=re.S)
h = re.sub(r'<meta name="description" content="[^"]*">', f'<meta name="description" content="{DESC}">', h)
h = re.sub(r'<meta name="apple-mobile-web-app-title" content="[^"]*">', f'<meta name="apple-mobile-web-app-title" content="{NAME}">', h)
h = h.replace('content="black"', 'content="black-translucent"')
extra = f'<meta name="theme-color" content="{BG}">\n  <style>body{{background:{BG};}}</style>\n'
if 'name="theme-color"' not in h:
    h = h.replace("</head>", "  " + extra + "</head>", 1)
with open(p, "w", encoding="utf-8") as f:
    f.write(h)

p = os.path.join(WEB, "manifest.json")
with open(p, encoding="utf-8") as f:
    m = json.load(f)
m.update(name=NAME, short_name=NAME, description=DESC, background_color=BG,
         theme_color=THEME, lang="ar", dir="rtl", orientation="portrait")
with open(p, "w", encoding="utf-8") as f:
    json.dump(m, f, ensure_ascii=False, indent=2)
print("web patched")
