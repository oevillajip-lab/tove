import bpy, math, json
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.wm.obj_import(filepath="/tmp/tj/teju_liviano.obj")
cuerpo=[x for x in bpy.context.scene.objects if x.type=='MESH'][0]
cuerpo.name='TejuJagua'
CABEZAS=[(-0.42,0.14,0.35),(-0.37,0.14,0.46),(-0.43,0.02,0.23),(-0.40,-0.10,0.37),(-0.29,0.04,0.53),(-0.21,-0.09,0.52)]
arm_data=bpy.data.armatures.new('Esqueleto'); arm=bpy.data.objects.new('Esqueleto',arm_data)
bpy.context.scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active=arm; bpy.ops.object.mode_set(mode='EDIT')
eb=arm_data.edit_bones
def hueso(n,a,b,padre=None,con=True):
    h=eb.new(n); h.head=Vector(a); h.tail=Vector(b)
    if padre: h.parent=eb[padre]; h.use_connect=con and (Vector(a)-eb[padre].tail).length<1e-4
    return n
hueso('cadera',(0.09,0,0.15),(-0.03,0,0.19))
hueso('lomo',(-0.03,0,0.19),(-0.15,0,0.25),'cadera')
hueso('pecho',(-0.15,0,0.25),(-0.22,0,0.31),'lomo')
cola=[(0.09,0,0.15),(0.17,-0.01,0.13),(0.25,-0.02,0.10),(0.33,-0.04,0.075),(0.41,-0.08,0.055),(0.5,-0.15,0.03)]
for i in range(5): hueso(f'cola{i}',cola[i],cola[i+1],'cadera' if i==0 else f'cola{i-1}', i>0)
for lado,y in (('i',1),('d',-1)):
    fy=0.127 if y>0 else -0.103; hy=0.13 if y>0 else -0.093
    fx=-0.28 if y>0 else -0.236; hx=0.046 if y>0 else 0.059
    hueso(f'brazo_{lado}',(fx+0.02,fy*0.8,0.22),(fx+0.01,fy,0.11),'pecho',False)
    hueso(f'antebrazo_{lado}',(fx+0.01,fy,0.11),(fx,fy,0.03),f'brazo_{lado}')
    hueso(f'pierna_{lado}',(hx,hy*0.8,0.17),(hx,hy,0.09),'cadera',False)
    hueso(f'pata_{lado}',(hx,hy,0.09),(hx,hy,0.02),f'pierna_{lado}')
for k,(x,y,z) in enumerate(CABEZAS):
    base=Vector((-0.2,y*0.4,0.3)); cab=Vector((x,y,z)); mid=base.lerp(cab,0.5)+Vector((0.0,0,0.04))
    hueso(f'cuello{k}a',tuple(base),tuple(mid),'pecho',False)
    hueso(f'cuello{k}b',tuple(mid),tuple(cab),f'cuello{k}a')
    hueso(f'cabeza{k}',tuple(cab),tuple(cab+Vector((-0.07,0,0.01))),f'cuello{k}b')
bpy.ops.object.mode_set(mode='OBJECT')
bpy.ops.object.select_all(action='DESELECT'); cuerpo.select_set(True); arm.select_set(True)
bpy.context.view_layer.objects.active=arm
try:
    bpy.ops.object.parent_set(type='ARMATURE_AUTO')
except Exception as e:
    print('AUTO falló', e)
vacios=sum(1 for vv in cuerpo.data.vertices if len(vv.groups)==0)
print('vertices sin peso', vacios, 'de', len(cuerpo.data.vertices))
bpy.ops.wm.save_as_mainfile(filepath='/tmp/tj/teju_rig.blend')
