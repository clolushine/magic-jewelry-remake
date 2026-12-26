"""Render locales 8 and 9 from the stable UI table, without changing old atlases."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import argparse
ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT if (ROOT / "project.godot").is_file() else ROOT / "game"
FONTS = Path("C:/Windows/Fonts")
SPEC = [[90,8],[90,8],[47,7],[91,8],[91,8],[91,8],[49,6.5],[49,6.5],[49,6.5],[17,5],[29,5.6],[78,5.6],[86,10],[86,10],[86,9],[74,7],[74,7],[75,6.4],[50,6],[55,6],[162,6],[45,6.4],[45,6.4],[131,6.4],[140,7],[140,6.4],[140,6.4],[140,6.4],[140,6.4],[106,6],[66,5.4],[66,5.4],[45,6.9],[20,5],[84,8],[54,7],[54,7],[110,7],[40,7],[40,7],[40,7],[54,7],[54,7],[65,7],[145,6.4],[145,6.4],[145,6.4],[85,7],[85,7],[85,7]]
TITLES = ["All Kinds of Everything","Joyful China Festival","Descendants of the Dragon","Rise from Your Grave","Jägerchor","Moonlight on the Colorado","Greensleeves","Speak Softly Love"]
def render():
    rows = [s.split("|") for s in (ROOT / "tools/ui.tsv").read_text(encoding="utf-8-sig").splitlines() if s]
    assert len(rows) == len(SPEC) and all(len(s)==11 for s in rows)
    for locale, filename in [(8,"msjhbd.ttc"),(9,"segoeuib.ttf")]:
        atlas=Image.new("RGBA",(960,70*(len(rows)+8)))
        labels=[(r[locale+1],*SPEC[i]) for i,r in enumerate(rows)]
        labels += [(("歡樂中國節" if i==1 else "龍的傳人" if i==2 else n) if locale==8 else n,127,8) for i,n in enumerate(TITLES)]
        for i,(text,w,h) in enumerate(labels):
            # Use the same per-row width and font size as interface.cjs.
            font=ImageFont.truetype(str(FONTS/filename),round(h*5))
            missing=bytes(font.getmask(chr(0x10ffff)))
            assert all(c.isspace() or bytes(font.getmask(c))!=missing for c in text),(locale,i,text)
            stroke=1 if locale==8 else 0
            l,t,r,b=font.getbbox(text,stroke_width=stroke)
            mask=Image.new("L",(max(1,r-l+4),max(1,b-t+4)))
            ImageDraw.Draw(mask).text((2-l,2-t),text,font=font,fill=255,stroke_width=stroke,stroke_fill=255)
            ink=mask.getbbox()
            assert ink is not None
            mask=mask.crop(ink)
            limit=round(w*5)
            if mask.width>limit:mask=mask.resize((limit,mask.height),Image.Resampling.LANCZOS)
            assert mask.height<=66,(locale,i,text,mask.size)
            rgba=Image.new("RGBA",mask.size,(255,255,255,0));rgba.putalpha(mask)
            x=(960-mask.width)//2;y=i*70+(70-mask.height)//2
            atlas.paste(rgba,(x,y))
        out=GAME / "assets/generated/ui" / f"words{locale}.png"
        atlas.save(out,optimize=True)
        print(locale,atlas.size,atlas.crop((0,18*70,960,19*70)).getbbox())
if __name__=="__main__":render()
