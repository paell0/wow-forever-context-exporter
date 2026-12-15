"""Draw the addon header from procedural geometry. Requires Pillow only to rebuild art."""
from PIL import Image,ImageDraw
from math import hypot,exp,sin
from random import Random
from pathlib import Path
r=Random(139)
im=Image.new('RGB',(1024,128))
d=ImageDraw.Draw(im)
for x in range(1024):
 for y in range(128):
  a=exp(-((x-746)/208)**2-((y-86)/62)**2)
  b=exp(-((x-746)/69)**2-((y-49)/50)**2)
  n=r.uniform(-2,2)
  im.putpixel((x,y),tuple(int(base+a*glow+b*light+n+y*.18) for base,glow,light in [(10,156,62),(19,83,50),(35,46,16)]))
for i in range(250):
 x,y=r.randrange(1024),r.randrange(86)
 d.point((x,y),r.choice(['#697087','#dfc7a6','#46526c']))
for rad in (39,42):d.ellipse((746-rad,48-rad,746+rad,48+rad),outline='#d7a672')
d.ellipse((714,16,778,80),fill='#ffdea0')
for i,color in enumerate(['#865165','#543951','#302a44','#172238']):
 pts=[]
 for x in range(0,1040,8):
  y=64+i*16+12*sin(x/38+i*3)+8*sin(x/14+i)+r.randrange(-5,5)
  pts.append((x,y))
 d.polygon(pts+[(1024,128),(0,128)],fill=color)
ink='#0e1929'
d.polygon([(749,128),(774,101),(804,89),(833,76),(891,72),(960,126)],fill=ink)
for x,y,w in [(804,70,10),(823,53,13),(842,37,15),(858,59,12),(877,47,10),(895,67,8)]:
 d.rectangle((x-w//2,y,x+w//2,90),fill=ink)
 d.polygon([(x-w//2-3,y),(x,y-w*2),(x+w//2+3,y)],fill=ink)
 d.line((x,y-w*2-5,x,y),fill=ink)
 for j in range(y+4,85,10):
  if r.random()<.75:d.line((x-2,j,x-2,j+3),fill='#efac61')
for x in range(0,1024,3):
 base=130-int(20*sin(x/71)**4)
 h=int(7+60*(abs(x-730)/300)**3*r.random()) if x>420 else r.randrange(8,50)
 for j in range(4):
  y=base-h+j*h*.18
  w=h*(.06+j*.028)
  d.polygon([(x,y),(x-w,y+h*.45),(x+w,y+h*.45)],fill='#0a1522')
for x in range(1024):
 for y in range(128):
  alpha=max(0,min(1,(x-270)/345))*min(1,(128-y)/22)
  im.putpixel((x,y),tuple(round(bg*(1-alpha)+a*alpha) for bg,a in zip((10,20,33),im.getpixel((x,y)))))
root=Path(__file__).resolve().parents[1]
im.save(root/'ForeverContext'/'Dusk.tga')
