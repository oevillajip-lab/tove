extends SceneTree
## En un proyecto temporal de Godot 4.8, importar pombero/walking.fbx y nino/Throw_Object.fbx
## de fuentes/3d (Mixamo). Correr con --rendering-method gl_compatibility --script res://modelo.gd.
## Copiar kurupi.png a mitos/kurupi. Los FBX solo aportan el movimiento.
## La cámara ortográfica mira el perfil. Se exportan solo las siluetas.
var rig: Skeleton3D
var cuerpo := Node3D.new()
var negro := StandardMaterial3D.new()
var andando := false
var atlas := Image.create(2560, 3200, false, Image.FORMAT_RGBA8)
var suelo := 0.0
var manos := []
func _initialize():
	call_deferred("generar")

func punto(b: String) -> Vector3:
	return rig.to_global(rig.get_bone_global_pose(rig.find_bone("mixamorig_" + b)).origin)

func parte(a: Vector3, b: Vector3, ancho: float, punta: float, lateral := 1.0):
	var m := MeshInstance3D.new()
	var eje := b - a
	var forma := CylinderMesh.new()
	forma.radial_segments = 10
	forma.rings = 0
	forma.bottom_radius = ancho
	forma.top_radius = punta
	forma.height = eje.length() + minf(ancho, punta) * 0.72
	m.mesh = forma
	m.material_override = negro
	cuerpo.add_child(m)
	m.position = (a + b) / 2
	m.basis = Basis(Quaternion(Vector3.UP, eje.normalized())).scaled_local(Vector3(lateral, 1, 1))

func ovalo(p: Vector3, r: Vector3):
	var m := MeshInstance3D.new()
	var forma := SphereMesh.new()
	forma.radial_segments = 12
	forma.rings = 6
	m.mesh = forma
	m.material_override = negro
	cuerpo.add_child(m)
	m.position = p
	m.scale = r * 2

func posar():
	for o in cuerpo.get_children():
		o.free()
	var c := punto("Hips")
	var arriba := (punto("Spine2") - c).normalized()
	var pecho := c + arriba * 0.205
	var lado := (punto("LeftArm") - punto("RightArm")).normalized()
	var frente := lado.cross(arriba).normalized()
	var cabeza := pecho + arriba * 0.142 + frente * 0.027
	parte(c, pecho, 0.067, 0.095, 1.25)
	ovalo(pecho - arriba * 0.022, Vector3(0.135,0.078,0.105))
	parte(pecho,cabeza,0.068,0.04)
	ovalo(cabeza,Vector3(0.071,0.084,0.076))
	ovalo(cabeza + frente*0.032 - arriba*0.032,Vector3(0.05,0.047,0.05))
	parte(cabeza + frente*0.069,cabeza + frente*0.093 - arriba*0.019,0.016,0.009)
	for k in 7:
		var raiz := cabeza + lado*(k-3)*0.016 - frente*0.037
		parte(raiz,raiz - frente*(0.054 + 0.008*sin(k)) - Vector3.UP*(0.15+0.054*cos(k*3)),0.032,0.007)
	parte(c-Vector3.UP*0.14,c+arriba*0.042,0.127,0.073)
	for k in 17:
		var dir := Vector3(sin(k*TAU/17),0,cos(k*TAU/17))
		parte(c + dir*0.105 - Vector3.UP*0.103,c + dir*0.139 - Vector3.UP*(0.188+0.034*sin(k*4)),0.03,0.003)
	suelo = INF
	for l in ["Left","Right"]:
		var signol := 1 if l=="Left" else -1
		var hombro := pecho + lado*0.121*signol
		var codo := hombro + (punto(l+"ForeArm")-punto(l+"Arm")).normalized()*0.151
		var mano := codo+(punto(l+"Hand")-punto(l+"ForeArm")).normalized()*0.139
		ovalo(hombro,Vector3(0.059,0.055,0.055))
		parte(hombro,codo,0.051,0.034)
		parte(codo,mano,0.037,0.021)
		ovalo(mano,Vector3(0.03,0.036,0.031))
		if l=="Right":
			manos.append([mano.z-c.z,mano.y])
		var muslo := c + lado*0.055*signol - Vector3.UP*0.033
		var rodilla := muslo+(punto(l+"Leg")-punto(l+"UpLeg")).normalized()*0.205
		var pie := rodilla+(punto(l+"Foot")-punto(l+"Leg")).normalized()*0.201
		var punta := pie+(punto(l+"ToeBase")-punto(l+"Foot")).normalized()*0.101
		parte(muslo,rodilla,0.064,0.04)
		parte(rodilla,pie,0.043,0.023)
		parte(pie,punta,0.033,0.024)
		suelo = minf(suelo,minf(pie.y-0.033,punta.y-0.024))
	cuerpo.position = Vector3(0,-suelo,-c.z)
	manos[-1][1]-=suelo

func generar():
	var v := SubViewport.new()
	v.size = Vector2i(320,320)
	v.transparent_bg = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	v.own_world_3d = true
	root.add_child(v)
	v.add_child(cuerpo)
	var cam := Camera3D.new()
	v.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.24
	cam.position = Vector3(-3,0.55,0)
	cam.look_at(Vector3(0,0.55,0))
	negro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	negro.albedo_color = Color.BLACK
	var idx := 0
	for f in ["walking","Throw_Object"]:
		andando = f=="walking"
		var m=load("res://"+f+".fbx").instantiate()
		root.add_child(m)
		m.hide()
		var a=m.find_children("*","AnimationPlayer")[0]
		rig=m.find_children("*","Skeleton3D")[0]
		a.play(a.get_animation_list()[0])
		a.pause()
		for j in (20 if andando else 60):
			a.seek(j*1.4/20 if andando else j*4.8/60,true)
			posar()
			await RenderingServer.frame_post_draw
			var img=v.get_texture().get_image()
			atlas.blit_rect(img,Rect2i(0,0,320,320),Vector2i(idx%8,idx/8)*320)
			if idx in [4,20,32,50]:
				img.save_png("res://pose%d.png"%idx)
			idx+=1
		m.free()
	atlas.save_png("res://kurupi.png")
	print("Lanzamiento ",manos[50])
	quit()
