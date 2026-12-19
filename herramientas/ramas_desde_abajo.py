"""Marca las ramas de un árbol del arte desde abajo: en cada columna, lo primero que toca el niño subiendo
(el borde de abajo de la rama más su grosor). Sirve para las acacias de la flora (a10_*, a18_*), de ramas abiertas.
Uso: python3 herramientas/ramas_desde_abajo.py <pieza> ...   (escribe vegetacion/arboles/<pieza>.json y una vista en /tmp/c)
Después: python3 herramientas/alcance_ramas.py <pieza> <alto>"""
import json, sys
from PIL import Image, ImageDraw
def auto(n, paso=4, grosor=6, salto=6, minimo=6):
    a=Image.open(f'vegetacion/arboles/{n}.png').split()[-1]; W,H=a.size
    cols={}
    for x in range(2,W-2,paso):
        y=H-1
        while y>0 and a.getpixel((x,y))<=128: y-=1
        if y<=0 or y>H*0.72: continue   # tronco o raíces: no es rama
        top=y
        while top>y-grosor and a.getpixel((x,top-1))>128: top-=1
        cols[x]=top
    runs=[];cur=[]
    for x in sorted(cols):
        if cur and (x-cur[-1][0]>paso or abs(cols[x]-cur[-1][1])>salto):
            runs.append(cur); cur=[]
        cur.append([x,cols[x]])
    runs.append(cur)
    rs=[r for r in runs if len(r)>=minimo]
    json.dump({"nota":"ramas marcadas desde abajo (lo primero que se toca subiendo)","ramas":rs}, open(f'vegetacion/arboles/{n}.json','w'), indent='\t')
    im=Image.open(f'vegetacion/arboles/{n}.png').convert('RGBA');im=im.resize((W*2,H*2))
    bg=Image.new('RGBA',im.size,'white');bg.alpha_composite(im);d=ImageDraw.Draw(bg)
    for r in rs: d.line([(p[0]*2,p[1]*2) for p in r],fill=(255,0,0),width=5)
    bg.convert('RGB').save(f'/tmp/{n}_auto.png')
for n in sys.argv[1:]: auto(n)
