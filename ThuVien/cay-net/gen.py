# Cây nét mảnh, tán thoáng (theo ref của Nho). Chạy: python3 gen.py <thư mục ra>
import sys, math, random, os
from PIL import Image, ImageDraw
S = 2
LINE, LEAF = (125,125,125,255), (118,118,118,255)

def limb(d, p, q, w0, w1):
    a = math.atan2(q[1]-p[1], q[0]-p[0]) + math.pi/2
    c, s = math.cos(a), math.sin(a)
    l = [(p[0]+c*w0/2, p[1]+s*w0/2), (q[0]+c*w1/2, q[1]+s*w1/2)]
    r = [(q[0]-c*w1/2, q[1]-s*w1/2), (p[0]-c*w0/2, p[1]-s*w0/2)]
    if w0 > 5*S:  # cành to: hai nét, ruột trắng
        d.polygon(l+r, fill=(255,255,255,255))
        d.line(l, fill=LINE, width=int(2.4*S)); d.line(r, fill=LINE, width=int(2.4*S))
    else:
        d.line([p, q], fill=LINE, width=max(S, int(w0*.5)))

def leaves(d, rnd, x, y, r, n, size):
    for _ in range(n):
        a, k = rnd.random()*6.283, rnd.random()**.7*r
        cx, cy = x+math.cos(a)*k, y+math.sin(a)*k*.75
        e = size*(.6+rnd.random()*.8)
        d.ellipse([cx-e, cy-e*.7, cx+e, cy+e*.7], fill=(255,255,255,255) if rnd.random()<.45 else (185,185,185,255), outline=LEAF, width=S)

def grow(d, rnd, p, ang, length, w, depth, box):
    mid = (p[0]+math.cos(ang)*length*.55, p[1]+math.sin(ang)*length*.55)
    ang2 = ang + rnd.uniform(-.22,.22)
    q = (mid[0]+math.cos(ang2)*length*.45, mid[1]+math.sin(ang2)*length*.45)
    limb(d, p, mid, w, w*.85); limb(d, mid, q, w*.85, w*.68)
    if depth <= 2:
        leaves(d, rnd, q[0], q[1], 34*S, 14, 4.2*S)
    if depth == 0: return
    for i, side in enumerate((-1, 1, 0)):
        if side == 0 and rnd.random() < .35: continue
        na = ang2 + side*rnd.uniform(.28,.55) + rnd.uniform(-.15,.15)
        na += (-math.pi/2 - na)*.3  # cành hướng lên
        grow(d, rnd, q if side else mid, na, length*rnd.uniform(.68,.82), w*(.55 if side else .45), depth-1, box)

def save(im, path, h):
    im = im.crop(im.getbbox())
    im = im.resize((max(1,round(im.width*h/im.height)), h), Image.LANCZOS)
    im.save(path, optimize=True)

def tree(seed, path, forks, spread):
    rnd = random.Random(seed)
    W, H = 1800*S, 1800*S
    im = Image.new('RGBA', (W,H)); d = ImageDraw.Draw(im)
    base = (W/2, H-20*S); fork = (W/2+rnd.uniform(-20,20)*S, H-rnd.uniform(380,470)*S)
    limb(d, base, fork, 42*S, 28*S)
    for i in range(forks):
        a = -math.pi/2 + (i/(forks-1)-.5)*spread + rnd.uniform(-.12,.12)
        grow(d, rnd, fork, a, rnd.uniform(270,330)*S, 24*S, 4, None)
    save(im, path, 1024)

def bush(seed, path):
    rnd = random.Random(seed)
    im = Image.new('RGBA', (900*S,600*S)); d = ImageDraw.Draw(im)
    for i in range(7):
        grow(d, rnd, (450*S+rnd.uniform(-40,40)*S, 580*S), -math.pi/2+(i/6-.5)*2.0, rnd.uniform(90,140)*S, 6*S, 2, None)
    save(im, path, 384)

def grass(seed, path):
    rnd = random.Random(seed)
    im = Image.new('RGBA', (600*S,400*S)); d = ImageDraw.Draw(im)
    for _ in range(70):
        a = -math.pi/2 + rnd.uniform(-1.2,1.2); l = rnd.uniform(90,260)*S
        p = (300*S+rnd.uniform(-30,30)*S, 390*S)
        m = (p[0]+math.cos(a)*l*.6, p[1]+math.sin(a)*l*.6)
        q = (p[0]+math.cos(a)*l*1.05, p[1]+math.sin(a)*l*.85)
        d.line([p,m,q], fill=LINE, width=int(1.5*S))
    save(im, path, 192)

out = sys.argv[1]; os.makedirs(out, exist_ok=True)
for i,(s,f,sp) in enumerate([(3,3,1.5),(11,4,1.9),(27,2,.8),(40,3,1.2),(58,4,1.6)], 1): tree(s, f'{out}/cay-{i}.png', f, sp)
bush(5, f'{out}/bui-1.png'); bush(9, f'{out}/bui-2.png')
grass(2, f'{out}/co-1.png'); grass(8, f'{out}/co-2.png')
