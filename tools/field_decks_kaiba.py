"""Rellena el exterior de las mesas de Kaiba con la camara Original, que las mira desde arriba.

Por cada mesa, game/assets/fields/<mesa>_deck.webp: la cubierta que la rodea hasta los bordes, con la mesa
transparente. duel_modern_field.gd la pone encima de la mesa (y del suelo de las magias de campo) solo con
esa camara. Todo sale de formulas, como en modern_fields_kaiba.py.

    python tools/field_decks_kaiba.py [arena torre virtual orbital cubo steel]
"""
import sys
from math import sin

import numpy as np

from modern_fields import OUT, SCALE, TABLE, X, Y, arc, box, drawn, fractal, inside, line, mix, ramp, rgb, save, smooth, stroke
from modern_fields_kaiba import F, Surface, blocks, both, brushed, chamfer, circuits, city, cut, either, hexes, pixels, soft


def kc(x, y, s, w):
    """Monograma propio: K y C de trazo recto dentro de un hexagono."""
    def go(dr, k):
        stroke(dr, k, [(x - s * .62, y - s * .5), (x - s * .62, y + s * .5)], w)
        stroke(dr, k, [(x - s * .08, y - s * .5), (x - s * .52, y), (x - s * .08, y + s * .5)], w)
        stroke(dr, k, [(x + s * .66, y - s * .5), (x + s * .3, y - s * .5), (x + s * .1, y - s * .26), (x + s * .1, y + s * .26), (x + s * .3, y + s * .5), (x + s * .66, y + s * .5)], w)
    return drawn(go)


# contorno de cada mesa
BODY={'arena':lambda:chamfer(21,52,567,551,22),'torre':lambda:chamfer(21,52,567,551,34),'virtual':lambda:np.maximum(chamfer(21,52,567,551,30,'ac'),chamfer(21,52,567,551,9,'bd')),'orbital':lambda:box(21,52,567,551,34),'steel':lambda:box(*TABLE,14)}
# cubierta oscura/clara, metal, pieza, luz, segunda luz, pantalla
T={'arena':('3c4c62','7f92aa',.85,'c9d6e4','2f9dff','ffb42e','0a2236'),
   'torre':('161c26','343f4f',.8,'6d7d92','f0b429','ff4a3a','14161c'),
   'virtual':('08205c','1a56c4',.5,'8fc4ff','49c4ff','c08bff','04103a'),
   'orbital':('b9c3cf','eef2f7',.08,'8d99a8','4fb6ff','f0b429','0d1a2a'),
   'steel':('111b28','26384c',.7,'5b748e','57b4ff','9fd4ff','0a1522')}

def deck(name):
    a,b,met,piece,l1,l2,scr=T[name]
    s=Surface(rgb(a))
    st=brushed(71,.16)
    s.color=ramp(a,b,smooth(.2,.85,fractal(72,110,5)))*st[...,None]
    s.metal[:]=met
    s.gloss[:]=.6
    s.z[:]=6
    body=BODY[name]()
    # planchas grandes: juntas que siguen los cantos de la mesa
    q=[[(0,34),(66,34),(84,46),(84,60)],[(66,34),(66,0)],[(118,0),(118,30),(132,44),(132,60)],[(118,30),(180,30)],[(420,0),(420,32),(436,46),(436,60)],[(420,32),(500,32),(514,46),(514,60)],[(500,32),(500,0)],[(0,150),(24,150)],[(0,246),(24,246)],[(0,354),(24,354)],[(0,450),(24,450)],[(566,150),(570,150)]]
    seam=drawn(lambda dr,k:[stroke(dr,k,[(x if e else 590-x,y if e else 600-y) for x,y in p],1.0) for e in(0,1) for p in q])
    s.groove(seam,2,.72)
    # foso con luz pegado a la mesa
    s.plate(cut(body-7,body),-4.5,1.6,color=rgb(scr),metal=.4,gloss=.7)
    s.lamp(line(body-3.6,1.0),l1,.85)
    dash=either(lambda x,y:np.where((x+y)%15<8,1.,0))
    rim=cut(body-10.5,body-7)
    s.plate(rim,2.4,1.1,color=rgb(piece),metal=max(met,.4),gloss=.9)
    # esquinas arriba-izquierda y abajo-derecha: modulo con el emblema
    c=both(lambda x,y:chamfer(-20,-20,62,30,12,'c',x,y))
    c=np.maximum(c,-(body-12))
    m=s.plate(c,4,1.8,color=rgb(b)*1.12,metal=met,gloss=.75)
    s.lamp(line(c+3.2,.8),l1,.55)
    r=both(lambda x,y:np.hypot(x-31,y-14.5)-12.5).astype(F)
    s.plate(r,3,1.8,color=rgb(piece),metal=1,gloss=.95)
    r2=r+2.6
    n=s.plate(r2,-2.4,1,color=rgb(scr),metal=.3,gloss=.95)
    s.dim(inside(r2))
    s.lamp(line(r2+.9,.8),l1,.8)
    s.lamp(np.maximum(kc(31.6,14.5,8.4,1.6),kc(559.4,585.5,8.4,1.6)),'eaf6ff' if name!='torre' else l1,.95)
    # las otras dos esquinas: pantallas de datos
    p=both(lambda x,y:chamfer(505,5,590,37,7,'ad',x,y))
    s.plate(cut(p-3,p),4.5,1.4,color=rgb(piece),metal=max(met,.4),gloss=.9)
    n=s.plate(p,-2.6,.8,color=rgb(scr),metal=.1,gloss=1)
    s.dim(inside(p))
    rng=np.random.default_rng(6)
    hs=rng.uniform(.2,1,15)
    def ui(dr,k):
        for e in(0,1):
            f=lambda x,y:(x if e else 590-x,y if e else 600-y)
            for i,h in enumerate(hs):
                (x0,y0),(x1,y1)=f(512+i*2.1,33-14*h),f(513.4+i*2.1,33)
                dr.rectangle([min(x0,x1)*k,min(y0,y1)*k,max(x0,x1)*k,max(y0,y1)*k],fill=210)
            stroke(dr,k,[f(511+i*2.2,14-3*(sin(i * 1.3) + .6 * sin(i * 2.9))) for i in range(15)],.8)
            x,y=f(556,21)
            [stroke(dr,k,arc(x,y,z,z,0,360),.8) for z in(11,7,3)]
            stroke(dr,k,[(x-13,y),(x+13,y)],.5)
            stroke(dr,k,[(x,y-13),(x,y+13)],.5)
            stroke(dr,k,[(x,y),(x+8,y-7)],1.4)
    s.lamp(drawn(ui)*inside(p+1),l1,.9)
    s.lamp((np.sin(Y*2.6)>0)*inside(p+1.),l1,.045)
    # rejillas y franjas de aviso en los tramos de arriba y abajo
    for x0,x1 in((74,112),(440,492)):
        v=both(lambda x,y:chamfer(x0,8,x1,25,5,'abcd',x,y))
        s.plate(cut(v-1.8,v),2,1,color=rgb(piece),metal=max(met,.4),gloss=.85)
        n=s.plate(v,-3,1,color=rgb('0a0f16'),metal=.3)
        sl=either(lambda x,y:np.where((x+y*.6)%6<2.8,1.,0)*np.where((y>8)&(y<25)&(x>x0)&(x<x1),1.,0))
        s.plate(np.maximum(v+1,.5-sl),2.4,.8,color=rgb(piece)*.7,metal=.9,gloss=.7)
    hz=both(lambda x,y:np.maximum(np.maximum(134-x,x-176),abs(y-37)-4)).astype(F)
    st2=either(lambda x,y:np.where((x+y)%11<5.5,1.,0))
    s.paint(inside(hz),ramp('10151c',l2,st2),.15,.5)
    # conductos por los lados, con pilotos
    pipe=either(lambda x,y:np.sqrt(np.maximum(9-(x-7)**2,0))*np.where((y>62)&(y<540),1.,0))
    pm=(pipe>0).astype(F)
    s.z+=pipe*1.1
    s.paint(pm,rgb(piece),max(met,.55),.95)
    for y in(98,202,300,398,502):
        cl=both(lambda x,yy:chamfer(1,y-7,14,y+7,3,'abcd',x,yy))
        s.plate(cl,3.2,1.4,color=rgb(b)*1.15,metal=met,gloss=.8)
        s.lamp(inside(both(lambda x,yy:np.maximum(abs(x-7.5)-1.3,abs(yy-y)-3.6)).astype(F)),l1 if y!=300 else l2,1.0)
    # flechas de luz en las cuatro esquinas de la mesa, como las del original
    for x,y,sx,sy in((66,41,1,1),(520,42,-1,1)):
        tr=both(lambda a,b_:np.maximum(np.maximum(-(a-x)*sx,-(b_-y)*sy),((a-x)*sx+(b_-y)*sy-9)*.7071)).astype(F)
        s.dim(inside(tr-1))
        s.lamp(inside(tr),l2,.9)
    s.bolts([(x,y) for a,c_ in((5,40),(60,40),(124,8),(174,8),(428,8),(495,40),(125,24)) for x,y in((a,c_),(590-a,600-c_))],1.7)
    if name=='torre':   # ciudad entre las vigas
        town=city(5)
        for x0,x1 in((180,418),):
            h=both(lambda x,y:chamfer(x0,-9,x1,30,8,'cd',x,y))
            n=inside(h)
            s.plate(cut(h-3,h),3,1.4,color=rgb(piece),metal=1,gloss=.8)
            s.dim(n)
            s.z=s.z*(1-n)
            s.metal*=1-n
            s.color=mix(s.color,town*.55,n)
            s.glow+=np.clip(town-.34,0,1)*n[...,None]*.9
            tr=np.maximum(np.minimum(abs((X+Y)%34-17),abs((X-Y)%34-17))*.7071-1.2,h)
            t=s.plate(tr,2.6,.9,base=6,color=rgb(piece),metal=1,gloss=.8)
            s.dim(t)
    elif name=='orbital':
        p=both(lambda x,y:np.maximum(np.maximum(184-x,x-414),abs(y-14)-10)).astype(F)
        s.plate(cut(p-2,p),2,1,color=rgb(piece),metal=1,gloss=.9)
        n=s.plate(p,-1.6,.7,color=ramp('0a1c5c','2b4fc4',smooth(.2,.9,.5+.5*np.sin(X*.21+Y*.35))),metal=.55,gloss=1)
        s.paint(either(lambda a_,b_:np.maximum(line((a_-184)%11.5-.3,.6),line(abs(b_-14)-3.3,.6)))*n,rgb('e8c675'),.9)
    else:
        tr=circuits(75,(186,2,414,46),60,6,.7,1.4)
        tr=np.maximum(tr,tr[::-1,::-1])
        w=inside(both(lambda x,y:np.maximum(np.maximum(184-x,x-414),abs(y-19)-16)).astype(F))
        s.groove(tr*w,1.2,.5)
        s.lamp(tr*w,l1,.35)
        if name=='virtual':
            d,i=hexes(14)
            r0=(np.sin(i*45.1)*43758.5453)%1
            o=inside(-(body-12))
            s.z+=o*(np.clip(d/1.2,0,1)+r0*1.6)
            s.color*=(1-o*.28*r0)[...,None]
            s.lamp(o*(r0>.88)*inside(1.6-d),l1,.45)
    img,_=s.render(1.0,.8)
    sh=soft(np.roll(inside(body),(26,16),(0,1)),9)*(1-inside(body))
    return img*(1-.5*sh)[...,None],inside(body+.4)


def cube_wall():
    """La mesa del cubo: el muro de cubos llega hasta el borde."""
    gold=ramp('a8742a','ffe2a0',smooth(.2,.8,fractal(511,70,4)))
    s=Surface(rgb('0a0612'))
    h,r,r2,e=blocks(11,3.,7)
    far=np.clip(np.maximum(np.maximum(21-X,X-567),np.maximum(52-Y,Y-551))/50,0,1)
    m=np.clip(e*SCALE,0,1).astype(F)
    s.z=5+h*(1+1.2*far)
    s.paint(m,ramp('15101f','4a3c66',r),.55,.85)
    s.metal[:]=.55
    s.paint(m*(r2>.92),gold,1,1)
    s.paint(m*((r2>.86)&(r2<=.92)),rgb('efe9ff'),.2,.9)
    s.lamp(np.clip((.55-e)*SCALE,0,1)*smooth(.42,.7,fractal(521,70,4)),'ff7ad0',.7)
    s.paint((r>.7)*line(e-2.6,.5),rgb('e8c675'),1)
    for a,c in((33,24),(557,576),(536,24),(54,576)):
        z=17
        u,v=X-a,Y-c
        hx=np.maximum(abs(u)-z*.866,(abs(u)*.5+abs(v)*.866)-z*.866)
        mm=inside(hx)
        an=np.arctan2(v,u)
        f=np.where((an>-np.pi*5/6)&(an<-np.pi/6),0,np.where((an>=-np.pi/6)&(an<np.pi/2),1,2))
        s.dim(mm)
        s.z=s.z*(1-mm)+16*mm
        s.paint(mm,np.choose(f,(1.15,.55,.8))[...,None]*gold,.35,.9)
        s.lamp(line(hx+1.5,.8),'ffd9a0',.6)
        s.lamp(line(hx+7,.9),'ff9ad8',.7)
    return s.render()[0], inside(np.maximum(np.maximum(26 - X, X - 563), np.maximum(57 - Y, Y - 546)).astype(F))


def main(names):
    for name in names or ["cubo", *T]:
        image, table = cube_wall() if name == "cubo" else deck(name)
        save(OUT / f"{name}_deck.webp", pixels(np.dstack([image, 1 - table])), 88)
        print(name, flush=True)


if __name__ == "__main__":
    main(sys.argv[1:])
