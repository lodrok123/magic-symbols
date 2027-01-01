extends SceneTree
# Regenerar desde la raíz con Godot --headless --path . --script res://escenas/habitantes_terrafina/bases/crear_mouros.gd
const DIR="res://escenas/habitantes_terrafina/bases/"
const MID=preload("res://arte/modelos/jugadora_intermedia.glb")
const CICLOS=["Idle","Idle002","Walking","Running","StandTalkingAngry","cargar_idle","cargar_andar","Readandwrite"]
var atlas:Image
func _initialize():
	generar.call_deferred()

func forma(p:Vector3,c4:bool,cuerpo:bool)->Vector3:
	var h=p.y
	if cuerpo and h>1.26:
		# La deformación continua en los bordes UV evita abrir costuras en las orejas.
		var nuca=(1-smoothstep(-0.06,0.015,p.z))*smoothstep(0.078,0.143,Vector2(p.x,p.z).length())
		var t=clampf((1.51-h)/0.24,0,1)*nuca
		if c4:
			t=maxf(t,smoothstep(0.096,0.135,absf(p.x))*(1-smoothstep(1.295,1.43,h)))
		p.y+=t*(0.106 if c4 else 0.058)
		p.x*=1.0-t*(0.16 if c4 else 0.06)
		var r=smoothstep(1.46,1.63,h)
		p.y+=r*(0.014+0.009*sin(73*p.x+42*p.z))
		p.x+=r*0.012*sin(47*p.z)
		if c4:p.x*=1+0.14*smoothstep(1.28,1.35,h)*(1-smoothstep(1.36,1.47,h))
		return p
	var centro=1-smoothstep(0.17,0.34,absf(p.x))
	if cuerpo:
		var dentro=(1-smoothstep(1.205,1.249,h))*centro
		p.z*=1-0.65*dentro
		p.x*=1-0.21*dentro
	if c4:
		var tronco=smoothstep(0.65,0.87,h)*(1-smoothstep(1.19,1.26,h))
		var cadera=smoothstep(0.47,0.76,h)*(1-smoothstep(0.77,0.91,h))*centro
		p.x*=1+tronco*(0.255+0.045*smoothstep(1.02,1.18,h))*(0.31+0.69*centro)-0.07*cadera
		p.x*=1+0.09*smoothstep(0.87,0.96,h)*(1-smoothstep(0.985,1.09,h))*centro
		p.z+=tronco*centro*(0.12*p.z-0.069*smoothstep(0.04,0.16,p.z)*smoothstep(0.94,1.06,h))
	return p


func adaptar(m:MeshInstance3D,c4:bool):
	var base=m.mesh
	var resultado=ArrayMesh.new()
	var cuerpo=m.name==&"JugadoraIntermedia"
	var zona=0
	for i in base.get_surface_count():
		if cuerpo and base.surface_get_name(i)=="piel_cuerpo":continue
		var a=base.surface_get_arrays(i)
		var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
		var mat=base.surface_get_material(i).duplicate()
		var tintes=PackedColorArray()
		for j in v.size():
			var pelo=false
			if cuerpo and i!=1 and v[j].y>1.24:
				var pix=atlas.get_pixelv(Vector2i(uv[j]*Vector2(atlas.get_size())).clamp(Vector2i.ZERO,atlas.get_size()-Vector2i.ONE))
				pelo=pix.g<0.68*pix.r and (v[j].y>1.452 or v[j].z<0.09 or absf(v[j].x)>0.095)
			v[j]=forma(v[j],c4,cuerpo)
			if not cuerpo and absf(v[j].x)>0.25:
				var sleeve=smoothstep(0.25,0.32,absf(v[j].x))
				v[j].z+=0.012*sleeve
				v[j].x+=signf(v[j].x)*0.007*sleeve
			if cuerpo:
				var piel=Color("f6d5bd") if c4 else Color("e9b08c")
				var cabello=Color("b28b70") if c4 else Color("503d38")
				tintes.append(cabello if pelo else piel)
		a[Mesh.ARRAY_VERTEX]=v
		if cuerpo:
			a[Mesh.ARRAY_COLOR]=tintes
			mat.vertex_color_use_as_albedo=true
			mat.vertex_color_is_srgb=true
		else:
			for vert in v:
				var col=Color.WHITE
				if vert.y>0.31 and vert.y<0.96 and absf(vert.x)<0.23:col=Color("78aec0")
				if vert.y>=0.96 or absf(vert.x)>=0.23:col=Color("efdbc1")
				if vert.y>0.924 and vert.y<0.979 and absf(vert.x)<0.195:col=Color("895633")
				tintes.append(col)
			a[Mesh.ARRAY_COLOR]=tintes
			mat.vertex_color_use_as_albedo=true
			mat.vertex_color_is_srgb=true
		resultado.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},base.surface_get_format(i)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		resultado.surface_set_material(zona,mat)
		resultado.surface_set_name(zona,base.surface_get_name(i))
		zona+=1
	m.mesh=resultado
func generar():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	atlas=load("res://arte/modelos/jugadora_intermedia_Image_0.jpg").get_image()
	if atlas.is_compressed():atlas.decompress()
	var lib=AnimationLibrary.new()
	for id in ["C2","C4"]:
		var n=MID.instantiate()
		root.add_child(n)
		n.scene_file_path=""
		n.name="MouraC2" if id=="C2" else "MouroC4"
		var sk=n.find_children("*","Skeleton3D",true,false)[0]
		if id=="C2":
			var clips=ClipsFamilia.clips_para("jugadora_intermedia",n,sk)
			for k in CICLOS+["saludo","ofrecer","levantar","dejar_objeto","StandAndDrink","agacharse","empujar","OpenDoor"]:
				var clip=clips[k].duplicate()
				clip.loop_mode=Animation.LOOP_LINEAR if k in CICLOS else Animation.LOOP_NONE
				lib.add_animation(k,clip)
			print("anim ",ResourceSaver.save(lib,DIR+"gestos.res",ResourceSaver.FLAG_COMPRESS|ResourceSaver.FLAG_CHANGE_PATH))
		var prenda=preload("res://arte/modelos/ropa_int_conjunto.glb").instantiate()
		var ropa=prenda.find_children("*","MeshInstance3D",true,false)[0]
		ropa.get_parent().remove_child(ropa)
		prenda.free()
		sk.add_child(ropa)
		ropa.name="Ropa_conjunto_int"
		ropa.skeleton=NodePath("..")
		ropa.transform=Transform3D.IDENTITY
		for m in n.find_children("*","MeshInstance3D",true,false):
			m.owner=n
			adaptar(m,id=="C4")
		var ap=AnimationPlayer.new()
		ap.name="Gestos"
		ap.add_animation_library("",lib)
		ap.autoplay="Idle"
		n.add_child(ap)
		ap.owner=n
		var pack=PackedScene.new()
		print(id," ",pack.pack(n)," ",ResourceSaver.save(pack,DIR+id+".scn",ResourceSaver.FLAG_COMPRESS))
		n.free()
	quit()



