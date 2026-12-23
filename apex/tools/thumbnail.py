"""thumbnail.py <render 16:9> <out.jpg> : title lockup over a hero render, in the game's own font"""
import sys,io
from PIL import Image,ImageDraw,ImageFont,ImageFilter,ImageEnhance
from fontTools.ttLib import TTFont
import os
F=os.path.dirname(os.path.abspath(__file__))+'/../game/assets/fonts/'
def font(n,s):
    t=TTFont(F+n); t.flavor=None; b=io.BytesIO(); t.save(b); b.seek(0); return ImageFont.truetype(b,s)
im=Image.open(sys.argv[1]).convert('RGB'); w,h=im.size; im=im.crop((int(w*.03),0,int(w*.93),int(h*.9))).resize((1920,1080),Image.LANCZOS); im=ImageEnhance.Contrast(ImageEnhance.Color(im).enhance(1.12)).enhance(1.05)
g=Image.new('L',(1,1080)); [g.putpixel((0,y),int(150*max(0,1-y/520)**1.2)) for y in range(1080)]; im.paste((6,12,26),(0,0),g.resize((1920,1080)))
T=Image.new('RGBA',im.size,(0,0,0,0)); d=ImageDraw.Draw(T); a=font('x800.woff2',250); b=font('x800.woff2',92)
t=d.textbbox((0,0),'APEX',font=a); u=d.textbbox((0,0),'WORLD TOUR',font=b); d.text((90-t[0],64-t[1]),'APEX',font=a,fill=(255,255,255,255)); d.text((92-u[0],64+t[3]-t[1]+26-u[1]),'WORLD TOUR',font=b,fill=(110,205,255,255))
sh=Image.new('RGBA',im.size,(0,0,0,0)); sh.paste((0,8,24,170),(0,6),T.split()[3]); im=Image.alpha_composite(Image.alpha_composite(im.convert('RGBA'),sh.filter(ImageFilter.GaussianBlur(14))),T).convert('RGB'); im.save(sys.argv[2],quality=90,optimize=True)
