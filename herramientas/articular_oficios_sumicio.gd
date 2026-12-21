extends SceneTree
# Divide por islas conectadas en las coordenadas originales. La malla de reposo se conserva.
const DIR := "res://arte/meshy/piezas/sumicio_oficios_"
func _initialize():
	for nombre in ["amasado","mortero","rueca","balanza","henil","lanas","botica"]:
		if not separar(nombre):
			quit(1)
			return
	quit()

func raiz(p:Dictionary,k:Vector3i) -> Vector3i:
	while p[k]!=k:
		p[k]=p[p[k]]
		k=p[k]
	return k

func grupo(nombre:String,c:AABB) -> String:
	var p:=c.get_center()*1000.
	var s:=c.size*1000.
	match nombre:
		"botica":
			if p.x>10 and absf(p.y-225)<23 and p.z>7 and s.x<115: return "Cajon"
		"amasado":
			if p.x>25 and s.y>20: return "Masa"
		"mortero":
			if c.end.y>.39: return "Mano"
		"rueca":
			if p.x<0 and c.position.y>.096 and c.position.z>-.046 and c.end.z<-.009: return "Rueda"
			if s.x>40 and p.y>138 and p.x>70 and s.y>26: return "Bobina"
		"balanza":
			if absf(p.x)>50:
				if p.y>303: return "Brazo"
				return "Izq" if p.x<0 else "Der"
		"henil":
			if s.x>195 and s.x<230 and s.y>100: return "Heno"
		"lanas":
			if p.y>150 and p.x>20 and c.end.y>.229: return "Ovillo"
	return "Base"

func separar(nombre:String) -> bool:
	var original:Mesh=load(DIR+nombre+".res")
	var a:=original.surface_get_arrays(0)
	var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var ix:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	var p:Dictionary={}
	var claves:Array[Vector3i]=[]
	for vert in v:
		var k:=Vector3i((vert*100000.).round())
		p[k]=k
		claves.append(k)
	for i in range(0,ix.size(),3):
		for j in [1,2]:
			p[raiz(p,claves[ix[i+j]])]=raiz(p,claves[ix[i]])
	var cajas:Dictionary={}
	for i in v.size():
		var k:=raiz(p,claves[i])
		cajas[k]=cajas.get(k,AABB(v[i],Vector3.ZERO)).expand(v[i])
	var grupos:Dictionary={}
	for i in range(0,ix.size(),3):
		var g:=grupo(nombre,cajas[raiz(p,claves[ix[i]])])
		if not grupos.has(g): grupos[g]=[]
		grupos[g].append_array([ix[i],ix[i+1],ix[i+2]])
	var modelo:=Node3D.new()
	modelo.name="Mecanismo"
	for g in grupos:
		var indices:=PackedInt32Array()
		var mapa:Dictionary={}
		for i in grupos[g]:
			if not mapa.has(i): mapa[i]=mapa.size()
			indices.append(mapa[i])
		var b:=[]
		b.resize(Mesh.ARRAY_MAX)
		b[Mesh.ARRAY_INDEX]=indices
		for ch in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT,Mesh.ARRAY_TEX_UV]:
			if a[ch]==null: continue
			var datos=a[ch].slice(0,0)
			for i in mapa:
				if ch==Mesh.ARRAY_TANGENT:
					for j in 4: datos.append(a[ch][4*i+j])
				else: datos.append(a[ch][i])
			b[ch]=datos
		var m:=ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,b)
		m.surface_set_material(0,original.surface_get_material(0))
		var pieza:=MeshInstance3D.new()
		pieza.mesh=m
		pieza.name=g
		modelo.add_child(pieza)
		pieza.owner=modelo
		print(nombre," ",g," ",indices.size()/3," ",m.get_aabb())
	var escena:=PackedScene.new()
	var ok:=grupos.size()>1 and escena.pack(modelo)==OK
	modelo.free()
	return ok and ResourceSaver.save(escena,DIR+nombre+"_movil.scn",ResourceSaver.FLAG_COMPRESS)==OK

