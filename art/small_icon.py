#!/usr/bin/env python3
# Media/icon.tga: the portal drawn for about 30 pixels (minimap button, settings header, addon list). The full icon breaks up when shrunk that far,
# so this one has a plain, thicker gold ring that nothing crosses, and the middle of the painted portal, larger and with more contrast.
# 64 px on purpose: the game doesn't smooth a TGA shrunk to less than half its size.
import os
import numpy as np
from PIL import Image
from scipy import ndimage as nd
here=os.path.dirname(os.path.abspath(__file__)); N=512; ZOOM=1.25; IN,OUT=.815,.95 # the ring's edges, of the half size
y,x=np.mgrid[:N,:N]; X=(x-N/2+.5)/(N/2); Y=(y-N/2+.5)/(N/2); r=np.hypot(X,Y)
def ss(a,b,v): t=np.clip((v-a)/(b-a),0,1); return t*t*(3-2*t)
def lay(im,c,m): return im*(1-m[...,None])+c*m[...,None]
P=np.array(Image.open(here+'/design/portal.png').convert('RGB')).astype(float); q=.80/ZOOM
l=nd.map_coordinates(nd.gaussian_filter(P.mean(2),2.5),[Y*q*512+511.5,X*q*512+511.5],order=1,mode='nearest')
lo,hi=np.percentile(l[r<IN],[14,95]); t=np.clip((l-lo)/(hi-lo),0,1.2)
k=[0,.3,.6,.9,1.2]; C=np.array([(14,6,30),(58,24,112),(138,68,214),(198,138,250),(246,230,255)],float)
im=np.dstack([np.interp(t,k,C[:,i]) for i in range(3)])*(1-.75*ss(.62,IN,r))[...,None]
m=(r-IN)/(OUT-IN); v=np.interp(m,[0,.12,.38,.62,.9,1],[.45,.8,1.14,.98,.6,.4])*(.76+.32*(-(X+Y)/r/2**.5)) # light from the upper left
im=lay(im,np.array([214,158,76.])*v[...,None]+np.clip(v-1,0,1)[...,None]*130,ss(IN-.005,IN+.005,r))
im=lay(im,np.array([10,6,4.]),ss(OUT-.005,OUT+.005,r)); a=np.where(r<OUT,1,.75*(1-ss(OUT,1,r)))
Image.fromarray(np.dstack([im,a*255]).round().clip(0,255).astype(np.uint8),'RGBA').resize((64,64),Image.LANCZOS).save(here+'/../Media/icon.tga',compression=None)
