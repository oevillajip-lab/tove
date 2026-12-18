import bpy, math, json, os
bpy.ops.wm.open_mainfile(filepath='/tmp/tj/teju_rig.blend')
arm=bpy.data.objects['Esqueleto']
sc=bpy.context.scene
sc.render.engine='BLENDER_WORKBENCH'
sc.display.shading.light='FLAT'; sc.display.shading.color_type='SINGLE'; sc.display.shading.single_color=(0,0,0)
sc.render.film_transparent=True; sc.render.resolution_x=500; sc.render.resolution_y=500
cam=bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera=cam
cam.data.type='ORTHO'; cam.data.ortho_scale=1.5
cam.location=(0,-3,0.4); cam.rotation_euler=(math.pi/2,0,0)
P=arm.pose.bones
for pb in P: pb.rotation_mode='XYZ'
N=6
DEST='/home/claude/tove/mitos/teju_jagua'
def ease(x): x=min(1,max(0,x)); return x*x*(3-2*x)
def reset():
    for pb in P: pb.rotation_euler=(0,0,0)
def rot(n,x=0,y=0,z=0):
    r=P[n].rotation_euler; P[n].rotation_euler=(r[0]+x,r[1]+y,r[2]+z)
def agachado(c):        # c: 0 de pie .. 1 agazapado con las cabezas recogidas abajo
    rot('pecho',x=-0.35*c); rot('brazo_d',x=0.35*c); rot('brazo_i',x=0.35*c)
    for k in range(N):
        rot(f'cuello{k}a',x=-0.55*c); rot(f'cuello{k}b',x=-0.35*c)
def respira(t,f=1.0):    # cada cuello se mece a su ritmo; la cola se mueve
    for k in range(N):
        a=2*math.pi*(t+k/N)
        rot(f'cuello{k}a',x=-0.12*f*math.sin(a),z=0.12*f*math.sin(a*0.5+k))
        rot(f'cuello{k}b',x=-0.1*f*math.sin(a+1),z=0.08*f*math.cos(a+k))
        rot(f'cabeza{k}',x=0.15*f*math.sin(a+2))
    for i in range(5): rot(f'cola{i}',x=0.08*f*math.sin(2*math.pi*t+i*0.6))
ANIMS={}
def asomar(t):
    agachado(1-ease(t*1.3)); respira(t,0.6)
    for k in range(N):   # las cabezas se levantan de a una, hasta erguirse
        rot(f'cuello{k}a',x=0.3*ease(t*1.6-k*0.1))
def mirar(t):
    respira(t,1.0)
    for k in range(N): rot(f'cuello{k}a',x=0.3)   # erguidas, mirando al niño
def empujar(t):
    s=math.sin(math.pi*min(1,t))
    respira(t,0.4)
    rot('brazo_d',x=-0.8*s); rot('antebrazo_d',x=0.5*s); rot('pecho',x=-0.12*s)
    for k in range(N): rot(f'cuello{k}a',x=0.3-0.55*s)   # se inclinan con el empujón
def irse(t):
    agachado(ease(t)); respira(t,0.5)
    for k in range(N): rot(f'cuello{k}a',x=0.3*(1-ease(t*1.4-k*0.08)))
for nombre,f,n,fps,bucle in [('asomar',asomar,20,10,False),('mirar',mirar,24,10,True),('empujar',empujar,14,12,False),('irse',irse,20,10,False)]:
    d=os.path.join(DEST,nombre); os.makedirs(d,exist_ok=True)
    for i in range(n):
        reset(); f(i/(n-1 if not bucle else n)); bpy.context.view_layer.update()
        sc.render.filepath=os.path.join(d,f'{i:02d}.png'); bpy.ops.render.render(write_still=True)
    json.dump({"fps":fps,"bucle":bucle,"ancla":[217,383],"escala":1.6},open(os.path.join(d,'anim.json'),'w'),indent='\t')
print('listo')
