"""Qué ramas de un árbol del arte se alcanzan desde el suelo y de rama en rama (salto real del niño).
Uso: python3 herramientas/alcance_ramas.py <pieza> <alto>   (desde la raíz del repo)"""
import json, sys
from PIL import Image
def ramas(p, alto, hundir=0.16):
    W,H=Image.open(f'vegetacion/arboles/{p}.png').size; k=alto/H
    out=[]
    for r in json.load(open(f'vegetacion/arboles/{p}.json'))['ramas']:
        out.append([((q[0]-W/2)*k, alto*((H-q[1])/H-hundir)) for q in r])
    return out
def h_en(r, x):
    for (x0,y0),(x1,y1) in zip(r, r[1:]):
        if min(x0,x1)<=x<=max(x0,x1):
            t=0 if x1==x0 else (x-x0)/(x1-x0); return y0+t*(y1-y0)
    return None
def alcanza(A, B, piso=None):
    xsA = [x for x in range(-400,401,5)] if A is None else [x for x in range(int(min(p[0] for p in A)), int(max(p[0] for p in A))+1, 5)]
    for x in xsA:
        ha = (piso(x) if piso else 0) if A is None else h_en(A,x)
        if ha is None: continue
        for dx in (0,30,-30,20,-20):
            hb=h_en(B,x+dx)
            if hb is not None and 95<=hb-ha<=205: return True
    return False
def informe(p, alto, piso=None):
    rs=ramas(p,alto); n=len(rs)
    llega=set(i for i in range(n) if alcanza(None,rs[i],piso))
    cambio=True
    while cambio:
        cambio=False
        for i in range(n):
            if i not in llega and any(alcanza(rs[j],rs[i]) for j in llega): llega.add(i); cambio=True
    for i,r in enumerate(rs):
        print(i, 'h=%d x=%d..%d'%(max(q[1] for q in r), min(q[0] for q in r), max(q[0] for q in r)), 'SI' if i in llega else 'no')
if __name__=='__main__':
    informe(sys.argv[1], float(sys.argv[2]))
