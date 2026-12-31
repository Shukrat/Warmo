#!/usr/bin/env python3
# Cuts the painted portal (src/portal_gemini.jpg, white background) out: design/portal.png is the whole swirl, a round body with three tips
# past it; design/tips.png is only the tips and their soft shadow, drawn over the ring. The body's edge is at 388/512 of the half size.
import os
here=os.path.dirname(os.path.abspath(__file__))
from PIL import Image, ImageFilter
import numpy as np
from scipy import ndimage as nd
S=here+'/design/'
im=np.array(Image.open(here+'/src/portal_gemini.jpg').convert('RGB')).astype(float);N=1024
y,x=np.mgrid[:N,:N];cx,cy=511,512;rad=np.hypot(x-cx,y-cy)
sm=nd.gaussian_filter(im,(1.2,1.2,0));mx,mn=sm.max(2),sm.min(2);sat=mx-mn
R=388
haze=(rad>330)&((sat<42)&(mx>75)|(mn>105))
arm=(sat>62)&(mn<175)
body=rad<=R
l,n=nd.label(arm&(rad>R-60));keep=np.zeros_like(arm)
for i in range(1,n+1):
    q=l==i
    if (q&(rad>R+14)).sum()>1200:keep|=q
keep=nd.binary_fill_holes(nd.binary_closing(keep,iterations=14)&((sat>38)|(mx<120))|keep);keep=nd.binary_opening(keep,iterations=2)
l,n=nd.label(keep&(rad>R));sz=nd.sum(keep,l,range(1,n+1));print('tips',sorted(sz)[-5:])
tips=np.isin(l,1+np.nonzero(sz>1500)[0])
tipk=np.zeros_like(tips);L2,_=nd.label(keep&(rad>R-60));tipk=np.isin(L2,np.setdiff1d(np.unique(L2[tips]),[0]))
m=body|tips
bad=(haze&~tips)|~m
# take the edge colour from good paint a little inside
good=~nd.binary_dilation(bad,iterations=3)&m
idx=nd.distance_transform_edt(~good,return_distances=False,return_indices=True)
col=np.where(good[...,None],im,im[idx[0],idx[1]])
bl=nd.gaussian_filter(col,(1.5,1.5,0));col=np.where(good[...,None],col,bl)
a=np.clip(nd.gaussian_filter(m.astype(float),1.6)*2-1,0,1)
print('reach',rad[m].max(),rad[m].max()/R,'haze px',(haze&body).sum())
out=np.dstack([col,a*255]).round().clip(0,255).astype(np.uint8)
full=Image.new('RGBA',(N,N));full.paste(Image.fromarray(out,'RGBA'),(512-cx,512-cy));full.save(S+'portal.png')
# the part that goes over the ring: the arms near the edge only
f=np.clip((rad-(R-60))/45,0,1)*nd.gaussian_filter(tipk.astype(float),2)
t=out.copy();t[...,3]=(a*np.clip(f,0,1)*255).astype(np.uint8)
tp=Image.new('RGBA',(N,N));tp.paste(Image.fromarray(t,'RGBA'),(512-cx,512-cy));sh=Image.new('RGBA',(N,N)); sh.putalpha(tp.getchannel('A').filter(ImageFilter.GaussianBlur(10)).point(lambda v:int(v*.6))); sh.alpha_composite(tp); sh.save(S+'tips.png')
