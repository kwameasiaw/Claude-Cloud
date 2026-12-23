from PIL import Image,ImageDraw,ImageFont,ImageFilter
import glob
f=[x for x in glob.glob('/usr/share/fonts/**/NotoSansCJK-B*.ttc',recursive=True)][0]; F=ImageFont.truetype(f,104)
W=['ラーメン','居酒屋','カラオケ','焼肉ホルモン','ホテル東京','寿司','喫茶店','薬局','酒場横丁','ゲーム','天ぷら','電気街','映画館','麻布十番','銀座通り','夜の街']
im=Image.new('L',(2048,1024),0); d=ImageDraw.Draw(im)
for i,w in enumerate(W):
    n=8//(len(w)+1); s=(w+'　')*max(n,1); s=s[:8]
    for k,c in enumerate(s):
        if c in'ー': # vertical long-vowel mark
            t=Image.new('L',(128,128),0); ImageDraw.Draw(t).text((64,60),c,font=F,fill=255,anchor='mm'); im.paste(t.rotate(90),(i*128,k*128))
        elif c!='　': d.text((i*128+64,k*128+60),c,font=F,fill=255,anchor='mm')
im=im.resize((1024,512),Image.LANCZOS); im.convert('RGB').save('/home/user/Claude-Cloud/apex/game/assets/tex/signs.webp',quality=92); print(im.size)
