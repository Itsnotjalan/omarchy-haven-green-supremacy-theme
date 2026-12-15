"""Make dark GitHub Desktop and AFFiNE icons from the ones installed here.
Usage: recolor.py <tile.png> <output-folder>   (needs numpy and pillow)"""
import pathlib, sys
import numpy as np
from PIL import Image
tile=Image.open(sys.argv[1]).convert('RGBA'); out=pathlib.Path(sys.argv[2])
github=pathlib.Path('/usr/share/icons/hicolor/512x512/apps/github-desktop.png')
affine=pathlib.Path('/usr/share/pixmaps/affine.png')
ramp=lambda x,a,b: np.clip((x-a)/(b-a),0,1)
yy,xx=np.mgrid[0:512,0:512]
def load(p):
    im=Image.open(p).convert('RGBA')
    return np.asarray(im if im.size==(512,512) else im.resize((512,512),Image.LANCZOS)).astype(float)/255
def save(im,name): im.resize((256,256),Image.LANCZOS).save(out/name); print('made',name)
if github.exists():   # white becomes the original purple, purple becomes black
    g=load(github); mx,mn=g[...,:3].max(2),g[...,:3].min(2); sat=(mx-mn)/np.maximum(mx,1e-3)
    m=(1-ramp(sat,.12,.55))*ramp(mx,.45,.7)*(g[...,3]>.9)*(np.hypot(xx-256,yy-256)<182)
    t=ramp(yy,60,440)[...,None]; col=np.array([148,51,176.])*(1-t)+np.array([94,44,141.])*t
    glyph=Image.fromarray(np.dstack([col,m*255]).astype(np.uint8)).crop((51,51,461,461)).resize((456,456),Image.LANCZOS)
    o=tile.copy(); o.alpha_composite(glyph,(28,28)); save(o,'github-desktop.png')
else: print('skipped github-desktop: not installed')
if affine.exists():   # black and white trade places, the grid stays faint
    a=load(affine); d=1-a[...,:3].mean(2)
    inside=np.zeros((512,512)); inside[36:476,36:476]=1
    al=np.maximum(ramp(d,.45,.8),np.where(d<.4,np.clip(d,0,.2)*.8,0))*inside*(a[...,3]>.98)
    o=tile.copy(); o.alpha_composite(Image.fromarray(np.dstack([np.full((512,512,3),255.),al*255]).astype(np.uint8)))
    q=np.asarray(o).copy(); off=np.hypot(np.maximum(abs(xx-256)-118,0),np.maximum(abs(yy-256)-118,0))>102
    q[off]=np.asarray(tile)[off]; save(Image.fromarray(q),'affine.png')
else: print('skipped affine: not installed')
