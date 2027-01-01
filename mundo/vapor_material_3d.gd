extends Area3D
## Vapor recuperable de agua real. La disipación se contabiliza en el campo;
## el frío solo consume la cantidad que efectivamente entra en AguaSim3D.
const Campo = preload("res://mundo/campo_gas_3d.gd")
static var vivas: Array = []
static var presentar: Callable
var campo = Campo.new()
var recuperada: float = 0.0
var sim: AguaSim3D
var visual: Node
var cantidad_inicial: float = 0.0
var bloqueador: Callable
var bloqueo_terreno: bool = false   ## el bloqueador es el del terreno (solo depende de la columna x, z)

static func crear(padre: Node, pos: Vector3, cantidad: float, simulacion: AguaSim3D, guardado: Dictionary = {}) -> Node:
	if guardado.is_empty() and cantidad>0:
		for existente in vivas:
			if is_instance_valid(existente) and not existente.is_queued_for_deletion() and existente.get_parent()==padre and existente.sim==simulacion and existente.global_position.distance_to(pos)<1.0:
				if existente.campo.anadir(existente.to_local(pos)+Vector3.UP*0.3,cantidad)>0: return existente
	var nube = load("res://mundo/vapor_material_3d.gd").new()
	nube.sim = simulacion
	nube.cantidad_inicial = cantidad
	if Terreno3D.hay_mundo() and simulacion == Terreno3D.agua_sim:
		nube.bloqueador = func(p: Vector3) -> bool:
			var c: Vector2i = Terreno3D.celda_de(p)
			return not Terreno3D.en_mapa(c) or p.y < Terreno3D.y_pies(c)-0.02
		nube.bloqueo_terreno = true      # _ready puede consultarlo por columnas (mismo cálculo que el bloqueador de arriba)
	if not guardado.is_empty() and not nube.cargar(guardado):
		nube.free()
		return null
	var posicion_mundo: Vector3 = pos if guardado.is_empty() else nube.position
	nube.position = padre.to_local(posicion_mundo) if padre is Node3D else posicion_mundo
	padre.add_child(nube)
	if Mundo3D.actual != null and nube.bloqueador.is_valid():
		Mundo3D.actual.casilla_cambio.connect(nube._al_cambiar_celda)
	if presentar.is_valid(): presentar.call(nube)
	return nube

func _ready() -> void:
	vivas.append(self)
	collision_layer = 1 << 8 # CAPA_REACTIVO, sin dependencia de la capa magia.
	collision_mask = 0
	var col := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(4.2,4.2,4.2)
	col.shape = caja
	col.position.y = 1.8
	add_child(col)
	if campo.concentracion.is_empty():
		campo.configurar(Vector3i(12,12,12),0.35,Vector3(-2.1,-0.3,-2.1))
		campo.disipacion = 0.04
		if bloqueador.is_valid() and bloqueo_terreno:
			# 20/12 (rendimiento): el bloqueador del terreno solo depende de la columna (x, z) para saber la casilla y su
			# suelo: se consulta una vez por columna (144) en vez de por celda (1728). Mismo resultado y mismo orden de bloqueo.
			var en_mapa: PackedByteArray = PackedByteArray()
			var suelo: PackedFloat64Array = PackedFloat64Array()      # 64 bits: compara igual que y_pies(c) - 0.02
			en_mapa.resize(campo.tam.x * campo.tam.z)
			suelo.resize(campo.tam.x * campo.tam.z)
			for z in range(campo.tam.z):
				for x in range(campo.tam.x):
					var p0: Vector3 = global_position + campo.origen + (Vector3(Vector3i(x, 0, z)) + Vector3.ONE * 0.5) * campo.lado
					var cc: Vector2i = Terreno3D.celda_de(p0)
					var dentro: bool = Terreno3D.en_mapa(cc)
					en_mapa[z * campo.tam.x + x] = 1 if dentro else 0
					suelo[z * campo.tam.x + x] = Terreno3D.y_pies(cc) - 0.02 if dentro else 0.0
			for z in range(campo.tam.z):
				for y in range(campo.tam.y):
					for x in range(campo.tam.x):
						var c := Vector3i(x,y,z)
						var indice_columna: int = z * campo.tam.x + x
						var p: Vector3 = global_position + campo.origen + (Vector3(c)+Vector3.ONE*0.5)*campo.lado
						if en_mapa[indice_columna] == 0 or p.y < suelo[indice_columna]: campo.bloquear(c,true)
		elif bloqueador.is_valid():
			for z in range(campo.tam.z):
				for y in range(campo.tam.y):
					for x in range(campo.tam.x):
						var c := Vector3i(x,y,z)
						var p: Vector3 = global_position + campo.origen + (Vector3(c)+Vector3.ONE*0.5)*campo.lado
						if bloqueador.call(p): campo.bloquear(c,true)
		campo.anadir(Vector3(0,0.3,0),cantidad_inicial)

func _al_cambiar_celda(c: Vector2i, _tipo: String) -> void:
	if not bloqueador.is_valid(): return
	for z in range(campo.tam.z):
		for x in range(campo.tam.x):
			var base: Vector3 = global_position+campo.origen+Vector3(x+0.5,0,z+0.5)*campo.lado
			if Terreno3D.celda_de(base)!=c: continue
			for y in range(campo.tam.y):
				var celda := Vector3i(x,y,z)
				var cerrado: bool = bool(bloqueador.call(base+Vector3.UP*(y+0.5)*campo.lado))
				if (campo.bloqueada[campo.indice(celda)]!=0)!=cerrado: campo.bloquear(celda,cerrado)

func _exit_tree() -> void:
	vivas.erase(self)

func _process(dt: float) -> void:
	if Terreno3D.hay_mundo(): campo.viento = Microclima3D.viento_para_vapor(Terreno3D.celda_de(global_position), campo.viento) # R8: dentro de un vendaval, la nube se va con él
	campo.paso(dt)
	if is_instance_valid(visual): visual.actualizar(dt)
	if campo.total() < 0.00001: queue_free()

func condensar(cantidad: float = INF) -> float:
	if sim == null or cantidad <= 0: return 0
	var disponible: float = minf(cantidad,campo.total())
	if disponible <= 0: return 0
	var antes: float = sim.volumen_total()
	sim.anadir(global_position,disponible,0.6)
	var aceptada: float = clampf(sim.volumen_total()-antes,0,disponible)
	if aceptada <= 0: return 0
	var factor: float = maxf(0,1.0-aceptada/campo.total())
	for i in range(campo.concentracion.size()): campo.concentracion[i]*=factor
	campo.version+=1
	recuperada+=aceptada
	return aceptada

## El lanzador consulta también dirección y receta; el vapor no las necesita.
## Mantener la firma del contrato evita errores al cruzar el aliento con agua.
func spell_reacts(runa: RuneData, _direccion: Vector3 = Vector3.ZERO, _hechizo: Hechizo = null) -> bool:
	return runa != null and (runa.tags.has("frio") or runa.tags.has("viento"))

func on_spell_hit(runa: RuneData, direccion: Vector3 = Vector3.ZERO, _hechizo: Hechizo = null) -> void:
	if not spell_reacts(runa): return
	if runa.tags.has("frio"): condensar()
	if runa.tags.has("viento"): campo.viento = direccion.normalized()*2.5+Vector3.UP*0.6

func a_dic() -> Dictionary:
	return {"pos":[global_position.x,global_position.y,global_position.z],"densidad":Array(campo.concentracion),"bloqueos":Array(campo.bloqueada),"inyectado":campo.inyectado,"perdida":campo.perdida,"recuperada":recuperada,"viento":[campo.viento.x,campo.viento.y,campo.viento.z]}

func cargar(d: Dictionary) -> bool:
	if not (d.get("pos") is Array) or d.pos.size()!=3: return false
	if not (d.get("densidad") is Array) or d.densidad.size()!=1728: return false
	if not (d.get("bloqueos") is Array) or d.bloqueos.size()!=1728: return false
	for n in d.pos:
		if not is_finite(float(n)): return false
	for k in ["inyectado","perdida","recuperada"]:
		if not is_finite(float(d.get(k,0))) or float(d.get(k,0))<0: return false
	for n in d.bloqueos:
		if int(n) not in [0,1]: return false
	for n in d.densidad:
		if not is_finite(float(n)) or float(n)<0: return false
	campo.configurar(Vector3i(12,12,12),0.35,Vector3(-2.1,-0.3,-2.1))
	campo.disipacion=0.04
	campo.concentracion=PackedFloat32Array(d.densidad)
	campo.bloqueada=PackedByteArray(d.bloqueos)
	campo.inyectado=float(d.get("inyectado",campo.total()))
	campo.perdida=float(d.get("perdida",0))
	recuperada=float(d.get("recuperada",0))
	var v: Array = d.get("viento",[0.4,1.8,0])
	if v.size()==3: campo.viento=Vector3(float(v[0]),float(v[1]),float(v[2]))
	position=Vector3(float(d.pos[0]),float(d.pos[1]),float(d.pos[2]))
	return true
