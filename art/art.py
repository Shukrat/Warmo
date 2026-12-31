#!/usr/bin/env python3
# Makes every picture Warmo's window uses, out of warmo/design (Shuklock's own ring, stone and portal): Wuber/Media/kit/*.tga and Wuber/Media/icon.tga
import math,os
from PIL import Image,ImageDraw,ImageFilter,ImageChops
here=os.path.dirname(os.path.abspath(__file__)); src=here+'/design/'; out=here+'/../Media/kit/'
os.makedirs(out,exist_ok=True)
def save(im,name,d=out): im.convert('RGBA').save(d+name+'.tga',compression=None)
def art(n):
    for d in (src,src+'art/'):
        if os.path.exists(d+n+'.png'): return Image.open(d+n+'.png').convert('RGBA')
    raise SystemExit('no '+n)
S={n:art(n) for n in('portal','tips','ring','stone')} # portal and tips: portal_cut.py
for n,im in S.items(): save(im.resize((256,256),Image.LANCZOS),n)
save(art('divider').resize((256,16),Image.LANCZOS),'divider')
# the full icon (CurseForge, page): the portal in the gold ring, its tips over it. The gaps between the arms are darker than on the orb, so it reads when small
def deep(im):
    r,g,b,a=im.split(); lum=im.convert('L'); k=lum.point(lambda v:round(255*min(1,.28+.72*max(0,min(1,(v-35)/75))**1.1)))
    return Image.merge('RGBA',[ImageChops.multiply(c,k) for c in(r,g,b)]+[a])
def icon(px,stone=S['stone'],ring=S['ring'],k=840):
    im=Image.new('RGBA',(k,k)); im.alpha_composite(stone.resize((k,k),Image.LANCZOS)); p=round(k*1.036)
    def lay(n): im.alpha_composite(deep(S[n]).resize((p,p),Image.LANCZOS).crop(((p-k)//2,(p-k)//2,(p-k)//2+k,(p-k)//2+k)))
    lay('portal'); im.alpha_composite(ring.resize((k,k),Image.LANCZOS)); lay('tips'); return im.resize((px,px),Image.LANCZOS)
icon(420).save(here+'/icon.png')
W=(255,255,255,255); Q=8
def white(alpha): r=Image.new('RGBA',alpha.size,(255,255,255,0)); r.putalpha(alpha); return r
def shape(name,draw,px=64,unit=20):
    k=px*Q; a=Image.new('L',(k,k),0); d=ImageDraw.Draw(a); u=k/unit; w=round(2*u)
    def line(*p,close=False):
        pts=[(x*u,y*u) for x,y in p]; pts+=pts[:1] if close else []
        d.line(pts,fill=255,width=w,joint='curve')
        for x,y in pts: d.ellipse((x-w/2,y-w/2,x+w/2,y+w/2),fill=255)
    def ring(x,y,r,fill=False):
        b=((x-r)*u-w/2,(y-r)*u-w/2,(x+r)*u+w/2,(y+r)*u+w/2); d.ellipse(b,outline=255,width=w,fill=255 if fill else None)
    draw(line,ring); save(white(a.resize((px,px),Image.LANCZOS)),name)
def gear(l,r):
    r(10,10,3)
    for a in range(8): c,s=math.cos(a*math.pi/4),math.sin(a*math.pi/4); l((10+5.2*c,10+5.2*s),(10+8*c,10+8*s))
def pin(l,r):
    r(10,8,1.6); l(*[(10+6*math.cos(t),8+6*math.sin(t)) for t in [math.pi*(.85+i*1.3/24) for i in range(25)]]); l((4.6,10.7),(10,18),(15.4,10.7))
shape('gear',gear); shape('pin',pin)
shape('coin',lambda l,r:(r(10,10,7),l((10,6.5),(10,13.5)),l((7.5,8.5),(12.5,8.5))))
shape('gift',lambda l,r:(l((3,8),(17,8),(17,11),(3,11),close=True),l((4.5,11),(4.5,17),(15.5,17),(15.5,11)),l((10,8),(10,17)),l((10,8),(7,3.6),(5,6),(10,8),(13,3.6),(15,6),(10,8))))
shape('x',lambda l,r:(l((5,5),(15,15)),l((15,5),(5,15))))
shape('minus',lambda l,r:l((4,14),(16,14)))
shape('search',lambda l,r:(r(9,9,5.5),l((13.4,13.4),(17,17))))
shape('back',lambda l,r:l((12,4),(6,10),(12,16)))
shape('right',lambda l,r:l((8,5),(13,10),(8,15)))
shape('down',lambda l,r:l((5,8),(10,13),(15,8)))
shape('check',lambda l,r:l((4,10),(8,15),(16,4)))
shape('open',lambda l,r:(l((4,8),(4,4),(8,4)),l((16,12),(16,16),(12,16)),l((4,4),(9,9)),l((16,16),(11,11))))
shape('pause',lambda l,r:(l((7,5),(7,15)),l((13,5),(13,15))))
shape('play',lambda l,r:l((7,4),(15,10),(7,16),close=True))
shape('heart',lambda l,r:l(*[(10+7*math.sin(t)**3,9.4-(5.7*math.cos(t)-2.2*math.cos(2*t)-.9*math.cos(3*t)-.4*math.cos(4*t))) for t in [i*math.pi/30 for i in range(60)]],close=True))
shape('star',lambda l,r:[l(*[(10+q*(7.6 if i%2==0 else 3.3)*math.sin(i*math.pi/5),10.6-q*(7.6 if i%2==0 else 3.3)*math.cos(i*math.pi/5)) for i in range(10)],close=True) for q in (1,.75,.5,.25)])
# round slots: a dark face with black rims, and the rim's own colour as a white ring
k=128*4; a=Image.new('RGBA',(k,k)); px=a.load()
for y in range(k):
    for x in range(k):
        d=math.hypot(x-k/2+.5,y-k/2+.5)/(k/2)
        if d<.99:
            t=min(1,math.hypot(x/k-.35,y/k-.30)/.75); f=tuple(round(p+(q-p)*t) for p,q in zip((58,61,71),(23,24,29)))
            px[x,y]=((0,0,0,255) if d>.79 else f+(255,))
save(a.resize((128,128),Image.LANCZOS),'slot')
a=Image.new('L',(k,k),0); d=ImageDraw.Draw(a); r=k/2*.93; i=k/2*.84
d.ellipse((k/2-r,k/2-r,k/2+r,k/2+r),fill=255); d.ellipse((k/2-i,k/2-i,k/2+i,k/2+i),fill=0); save(white(a.resize((128,128),Image.LANCZOS)),'rim')
a=Image.new('L',(k,k),0); ImageDraw.Draw(a).ellipse((8,8,k-8,k-8),fill=255); save(white(a.resize((128,128),Image.LANCZOS)),'dot')
# the pictures a driver can pick for the list (W.BADGES): a slot with a coloured face and a light shape on it. The rim is drawn over it in the game
def badge(name,lit,deep,draw):
    k=128*4; f=Image.new('RGBA',(k,k)); px=f.load()
    for y in range(k):
        for x in range(k):
            d=math.hypot(x-k/2+.5,y-k/2+.5)/(k/2)
            if d<.99:
                t=min(1,math.hypot(x/k-.36,y/k-.28)/.66)**1.15; e=1-.45*max(0,(d-.55)/.3)
                px[x,y]=((0,0,0,255) if d>.83 else tuple(round((p+(q-p)*t)*e) for p,q in zip(lit,deep))+(255,))
    m=Image.new('L',(k,k),0); d=ImageDraw.Draw(m); u=k/100
    def poly(pts,fill=255): d.polygon([(x*u,y*u) for x,y in pts],fill=fill)
    def oval(x,y,rx,ry=None,fill=255): ry=ry or rx; d.ellipse(((x-rx)*u,(y-ry)*u,(x+rx)*u,(y+ry)*u),fill=fill)
    draw(poly,oval); m=m.filter(ImageFilter.GaussianBlur(k*.004))
    dark=ImageChops.offset(m,0,round(k*.018)).filter(ImageFilter.GaussianBlur(k*.022)).point(lambda v:min(255,round(v*1.15)))
    sh=Image.new('RGBA',(k,k),tuple(round(c*.22) for c in deep)+(0,)); sh.putalpha(dark); f.alpha_composite(sh)
    g=Image.new('RGBA',(k,k)); gd=ImageDraw.Draw(g) # lit from above, as the ring and the stone
    for y in range(k):
        t=max(0,min(1,(y/k-.24)/.54)); gd.line((0,y,k,y),fill=tuple(round(a+(b-a)*t) for a,b in zip((255,252,240),[(c+255)//2 for c in lit]))+(255,))
    g.putalpha(m); f.alpha_composite(g); save(f.resize((128,128),Image.LANCZOS),'badge_'+name)
def curve(*seg,n=24): # cubic curves, end to end
    out=[]
    for a,b,c,e in seg: out+=[tuple(a[i]*(1-t)**3+3*b[i]*t*(1-t)**2+3*c[i]*t*t*(1-t)+e[i]*t**3 for i in(0,1)) for t in [j/n for j in range(n)]]
    return out
def moon(p,o): o(48,50,25); o(59,43,21,fill=0)
def skull(p,o):
    o(50,44,23,21); p([(38,56),(62,56),(61,74),(39,74)]); o(41,46,6,6.5,fill=0); o(59,46,6,6.5,fill=0); p([(50,52),(46.5,59),(53.5,59)],0)
    for x in(44.5,50,55.5): p([(x-.9,67),(x+.9,67),(x+.9,75),(x-.9,75)],0)
def flame(p,o):
    p(curve(((53,20),(56,34),(72,42),(72,58)),((72,58),(72,71),(62,79),(50,79)),((50,79),(38,79),(28,71),(28,58)),((28,58),(28,49),(33,44),(37,38)),((37,38),(38,44),(41,47),(44,47)),((44,47),(48,40),(46,28),(53,20))))
    p(curve(((51,53),(53,59),(60,62),(60,68)),((60,68),(60,74),(55,76),(50,76)),((50,76),(45,76),(40,74),(40,68)),((40,68),(40,61),(49,60),(51,53))),0)
def crystal(p,o):
    p([(50,20),(65,36),(65,62),(50,80),(35,62),(35,36)])
    for a in([(50,20),(48.9,42),(51.1,42)],[(35,36),(49,42),(49,44.2)],[(65,36),(51,42),(51,44.2)],[(48.9,42),(51.1,42),(50.5,79),(49.5,79)]): p(a,0)
badge('bolt',(96,190,255),(14,58,140),lambda p,o:p([(57,19),(31,54),(47,54),(41,81),(69,43),(52,43)]))
badge('star',(205,150,255),(78,26,140),lambda p,o:p([(50+(29 if i%2==0 else 12.5)*math.sin(i*math.pi/5),52-(29 if i%2==0 else 12.5)*math.cos(i*math.pi/5)) for i in range(10)]))
badge('flame',(255,176,80),(160,42,14),flame)
badge('moon',(140,150,255),(34,30,120),moon)
badge('crystal',(255,140,214),(134,24,96),crystal)
badge('skull',(140,226,140),(20,92,50),skull)
# the medals for a driver's rank (W.RANKS, from the second one on): the first frames of Wuber's title_emblems and title_emblems_top (see NOTICE)
R=Image.open(src+'ranks.png').convert('RGBA')
for n in range(15): save(R.crop((n*64,0,n*64+64,64)),'rank_%d'%(n+2))
# the light round the orb: brightest at the ring's edge (at 2/3), gone at the picture's edge
g=Image.new('L',(256,256),0); px=g.load()
for y in range(256):
    for x in range(256):
        d=math.hypot(x-127.5,y-127.5)/128
        px[x,y]=0 if d<.52 or d>=1 else round(255*(min(1,(d-.52)/.10) if d<.62 else (1-(d-.62)/.38)**2))
save(white(g),'glow')
import runpy; runpy.run_path(here+'/small_icon.py') # Media/icon.tga
print('art made:',len(os.listdir(out)))
