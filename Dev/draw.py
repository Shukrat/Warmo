#!/usr/bin/env python3
# Pictures of what the pages drew (KIT_TRACE of warmo/smoke_pages.lua): python3 warmo/draw.py <trace folder> <picture folder>
import sys,os,glob
from PIL import Image,ImageDraw,ImageFont
Z=2; root=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); M=root+'/Media/kit/'
FONT=next((f for f in glob.glob('/usr/share/fonts/**/*.ttf',recursive=True) if 'DejaVuSansCondensed.ttf' in f or 'LiberationSansNarrow-Regular' in f),None) or '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
fonts={}
def font(s): return fonts.setdefault(s,ImageFont.truetype(FONT,int(s*Z*.98)))
def num(v):
    try: return float(v)
    except: return 0.
def col(v): c=[num(x) for x in v.split(',')]; c+=[1]*(4-len(c)); return tuple(int(255*min(1,max(0,x))) for x in c[:4])
def strip(t):
    import re; return re.sub(r'\|c\w{8}|\|r','',t)
def cut(t,f,w):
    if w<=0 or f.getlength(t)<=w: return t
    while t and f.getlength(t+'...')>w: t=t[:-1]
    return t+'...'
def wrap(t,f,w):
    out=[]
    for p in t.split('\n'):
        cur=''
        for x in p.split(' '):
            n=(cur+' '+x).strip()
            if cur and f.getlength(n)>w: out.append(cur); cur=x
            else: cur=n
        out.append(cur)
    return out
def main(src,dst):
    os.makedirs(dst,exist_ok=True)
    for path in sorted(glob.glob(src+'/*.txt')):
        rows=[l.rstrip('\n').split('\t') for l in open(path)]; cs=[r for r in rows if r[0]=='canvas']
        if not cs: continue
        L=min(num(c[4]) for c in cs)-60; T=max(num(c[5]) for c in cs)+90; R=max(num(c[4])+num(c[6]) for c in cs)+20; B=min(num(c[5])-num(c[7]) for c in cs)-20
        W,H=int((R-L)*Z),int((T-B)*Z)
        if W>3000 or H>3000: print('too large',path,W,H); continue
        im=Image.new('RGBA',(W,H),(43,48,41,255)); ox=oy=0; clip=None; done=set()
        def paste(p,x,y):
            t=Image.new('RGBA',(W,H)); t.paste(p,(int(x),int(y)))
            if clip: k=Image.new('RGBA',(W,H)); k.paste(t.crop(clip),clip[:2]); t=k
            im.alpha_composite(t)
        def text(x,y,w,s,c,t,j,wr):
            f=font(s); t=strip(t); ls=wrap(t,f,w*Z) if wr and w else [cut(t,f,w*Z)]
            tl=Image.new('RGBA',(W,H)); d=ImageDraw.Draw(tl)
            for i,l in enumerate(ls):
                lw=f.getlength(l); xx=ox+x*Z+(0 if j=='LEFT' or not w else (w*Z-lw)/(2 if j=='CENTER' else 1))
                d.text((xx,oy+y*Z+i*s*1.2*Z),l,font=f,fill=c)
            if clip: k=Image.new('RGBA',(W,H)); k.paste(tl.crop(clip),clip[:2]); tl=k
            im.alpha_composite(tl)
        def rect(x,y,w,h,c,edge=None):
            t=Image.new('RGBA',(max(1,int(w*Z)),max(1,int(h*Z))),c)
            if edge: ImageDraw.Draw(t).rectangle((0,0,t.width-1,t.height-1),outline=edge)
            paste(t,ox+x*Z,oy+y*Z)
        for r in rows:
            k=r[0]
            if k=='canvas':
                ox=(num(r[2])-L)*Z; oy=(T-num(r[3]))*Z; ox=int(ox); oy=int(oy); clip=None
                cx,cy=int((num(r[4])-L)*Z),int((T-num(r[5]))*Z); full=(cx,cy,cx+int(num(r[6])*Z),cy+int(num(r[7])*Z))
                if r[1] in done: clip=None if r[1] in('header','settings','small') else full; continue
                done.add(r[1])
                if r[1]=='header':
                    box=(ox,oy,ox+424*Z,oy+540*Z); im.alpha_composite(Image.new('RGBA',(424*Z,540*Z),(11,8,14,242)),(ox,oy)); ImageDraw.Draw(im).rectangle(box,outline=(199,163,77,255))
                    big=140 if any(q[0]=='canvas' and q[1] in('Drive',) for q in rows) else 84
                    for n,s in(('stone',1),('portal',.795),('ring',1)):
                        p=Image.open(M+n+'.tga').convert('RGBA').resize((int(big*s*Z),)*2); im.alpha_composite(p,(int(ox+212*Z-p.width/2),int(oy+14*Z-p.height/2)))
                elif r[1]=='settings':
                    im.alpha_composite(Image.new('RGBA',(int(num(r[6])*Z),int(num(r[7])*Z)),(11,8,14,242)),(ox,oy)); ImageDraw.Draw(im).rectangle(full,outline=(199,163,77,255))
                elif r[1]=='small':
                    for n,s in(('stone',1),('portal',.795),('ring',1)):
                        p=Image.open(M+n+'.tga').convert('RGBA').resize((int(112*s*Z),)*2); im.alpha_composite(p,(int(ox+100*Z-p.width/2),int(oy+100*Z-p.height/2)))
                else: clip=full
            elif k=='rect': rect(*map(num,r[1:5]),col(r[5]))
            elif k=='pic':
                x,y,w,h=map(num,r[1:5]); f=r[6]; c=col(r[5]); q=M+f+'.tga'
                if 'icon' in f and '\\' in f: q=root+'/Media/icon.tga'
                if os.path.exists(q):
                    p=Image.open(q).convert('RGBA').resize((max(1,int(w*Z)),max(1,int(h*Z))),Image.LANCZOS); a=p.split()
                    p=Image.merge('RGBA',[a[i].point(lambda v,m=c[i]:v*m//255) for i in range(4)]); paste(p,ox+x*Z,oy+y*Z)
                else: rect(x,y,w,h,(120,90,60,255))
            elif k=='text': text(num(r[1]),num(r[2]),num(r[3]),num(r[4]),col(r[5]),r[6],r[7],r[8]=='true')
            elif k=='button':
                x,y,w,h=map(num,r[1:5]); ink=col(r[5]); lab=r[6]; s=num(r[10])
                if r[9]!='true': rect(x,y,w,h,(80,64,0,120) if r[8]=='true' else (0,0,0,140),(199,163,77,150 if r[5] else 60))
                if lab and lab!='nil': text(x+3,y+(h-s*1.2)/2,w-6,s,ink,lab,r[11] if r[11]!='nil' else 'CENTER',False)
                if r[7]!='nil':
                    p=Image.open(M+r[7]+'.tga').convert('RGBA').resize((14*Z,14*Z)); a=p.split(); p=Image.merge('RGBA',[a[i].point(lambda v,m=ink[i]:v*m//255) for i in range(4)]); paste(p,ox+(x+w/2-7)*Z,oy+(y+h/2-7)*Z)
            elif k=='edit':
                x,y,w,h=map(num,r[1:5]); rect(x,y,w,h,(0,0,0,255),(199,163,77,150)); t=r[6] if r[6]!='' else r[7]; text(x+7,y+(h-14)/2 if h<40 else y+5,w-12,11,(255,255,255,255) if r[6] else (168,159,142,255),t,'LEFT',h>40)
            elif k=='slider':
                x,y,w,h=map(num,r[1:5]); ww=num(r[8]); v=num(r[6]); rect(x,y+6,w-ww,4,(199,163,77,90)); rect(x+(w-ww-14)*v,y+1,14,14,(255,210,90,255)); text(x+w-ww,y,ww-4,12,(255,255,255,255),r[7],'RIGHT',False)
        im.convert('RGB').save(dst+'/'+os.path.basename(path)[:-4]+'.png')
main(*sys.argv[1:3])
