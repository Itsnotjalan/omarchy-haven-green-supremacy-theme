"""Draws pixel.gif: a winged knight on a rooftop before a huge moon, in the theme's greens.
pixel.py out.gif preview.png [night]"""
import math, random, sys
from PIL import Image
W,H,N=104,50,48
P=[tuple(int(c[i:i+2],16) for i in (0,2,4)) for c in ('040802','070f03','0d1f0a','163312','235424','3a7a38','63ad59','78d06d','a8ec9c','e9ffe2','39ac83','43d09f')]
if sys.argv[3:]==['night']: P=[tuple(int(c[i:i+2],16) for i in (0,2,4)) for c in ('010206','02040c','0c0f26','1a1a42','33307a','5b4bb0','a77bf0','f09be0','ffe9fa','ffffff','ffc66b','4fd8ff')]
K=["..........#..........","..#......###......#..",".###.....###.....###.",".####....###....####.","..####..#####..####..","..######%%%%%######..","...####%%%%%%%####...","....###%%%%%%%###....",".....##%%%%%%%##.....",".......%%%%%%%.......",".......%%%%%%%....*..",".......%%%.%%%...*...",".......%%%.%%%..*....",".......%%...%%.*....."]
rnd=random.Random(7); stars=[(rnd.randrange(W),rnd.randrange(34),rnd.randrange(N),rnd.choice((4,5,10))) for _ in range(46)]
def sky(seed,lo,hi,wl,wh):
    r=random.Random(seed); x=0; o=[]
    while x<W: w=r.randint(wl,wh); h=r.randint(lo,hi); o.append((x,w,h,r.random())); x+=w
    return o
far,near=sky(3,8,17,5,9),sky(11,4,10,7,13)
rain=[(rnd.randrange(W+20),rnd.randrange(H),rnd.choice((1,2))) for _ in range(34)]
shoot=(12,8)
frames=[]
for f in range(N):
    im=Image.new('RGB',(W,H),P[0]); px=im.load()
    def put(x,y,c):
        if 0<=x<W and 0<=y<H: px[int(x),int(y)]=P[c]
    for y in range(H):
        for x in range(W):
            d=math.hypot(x-66,y-20)
            if d>17 and d<17+9+1.5*math.sin(2*math.pi*f/N) and ((x+y)%2==0 or d<20): px[x,y]=P[2 if d<22 else 1]
            elif y>30 and (x+y)%2==0: px[x,y]=P[1]
    for x,y,p,c in stars:
        v=math.sin(2*math.pi*(f*2+p)/N)
        if v>-.2: put(x,y,c if v<.75 else 8)
    for y in range(H):
        for x in range(W):
            d=math.hypot(x-66,y-20)
            if d<=16.5:
                s=(x-66)*.6+(y-20)*.8; c=8 if s<-9 else 7 if s<-1 else 6 if s<8 else 5
                if abs(s+9)<1 and (x+y)%2: c=7
                if abs(s+1)<1.2 and (x+y)%2: c=6
                if abs(s-8)<1.2 and (x+y)%2: c=5
                for a,b,r in ((58,14,2.6),(73,26,3.4),(70,11,1.6),(61,28,2)):
                    if math.hypot(x-a,y-b)<r: c=max(4,c-1)
                px[x,y]=P[c]
    for i in range(7):
        t=f-20+0; put(shoot[0]+t*3-i*2,shoot[1]+t-i*.7,9 if i==0 else 7 if i<3 else 4) if 0<=t<14 else None
    for L,c,lit in ((far,2,5),(near,1,7)):
        for i,(x,w,h,r) in enumerate(L):
            for yy in range(H-h-(6 if c==2 else 0),H):
                for xx in range(x,min(W,x+w)): px[xx,yy]=P[c] if xx!=x else P[c+1]
            top=H-h-(6 if c==2 else 0)
            for yy in range(top+2,H-2,3):
                for xx in range(x+2,x+w-1,2):
                    q=random.Random(xx*97+yy*31+c); v=q.random()
                    if v<.36 and not (v<.04 and f%24<10): put(xx,yy,lit if v<.2 else 10)
            if r>.7:
                for j in range(4): put(x+w//2,top-1-j,c+2)
                if f%16<8: put(x+w//2,top-5,11)
    # rooftop and knight; the wings beat by a pixel
    for y in range(33,H):
        for x in range(52,82): px[x,y]=P[0] if y>33 else P[4]
    for y in range(37,H-1,3):
        for x in range(55,80,3): put(x,y,[3,7,11][(x*7+y*3)%3] if (x*5+y)%4 else 2)
    bob=1 if math.sin(2*math.pi*f*2/N)>0 else 0
    for j,row in enumerate(K):
        for i,ch in enumerate(row):
            if ch=='.': continue
            wing=ch=='#' and (i<6 or i>14); y=19+j-(bob if wing else 0)
            put(56+i,y,9 if ch=='*' else 0 if ch=='#' else 1)
    put(65,21,11); put(67,21,11)
    if f%24<3: put(72,30,9); put(74,28,9); put(73,28,9); put(75,29,9)
    for x,y,s in rain:
        yy=(y+f*H*s/N)%H; xx=(x-yy*.35)%W; put(xx,yy,5); put(xx,yy-1,3)
    frames.append(im.crop((1,1,103,49))) # the size of its tile: one pixel per half character
frames[0].save(sys.argv[1],save_all=True,append_images=frames[1:],duration=90,loop=0,disposal=1)
frames[6].resize((102*9,48*9),0).save(sys.argv[2])
