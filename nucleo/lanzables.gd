class_name Lanzables
extends RefCounted

## LANZABLES (10/11, Juego; docs/PROPUESTA_CONSUMIBLES.md §2 y §8, primera tanda): los objetos de `uso = lanzar` de `objetos.tsv`. Se eligen en la rueda
## (`Estado.rueda`, la rellena la mochila) y la G lanza el elegido en arco hacia el ratón (`Jugador3D._lanzar_objeto` crea un `Lanzable3D`). Al caer, `aplicar`
## hace lo que diga su `efecto`:
##   lanza=luz     ilumina la casilla (`Mundo3D.iluminar`, estado de zona `oscuridad`) `dura` s y deja una luz visible ese rato
##   lanza=fuego   el mismo impacto de fuego que un hechizo en esa casilla (`Lanzador3D.impacto_filtrado`: suelo, hierba, agua) + los objetos de la casilla
##                 reaccionan como a un hechizo de fuego (`on_spell_hit`, la Materia del fuego) + `dano` a los enemigos de la casilla
##   lanza=hielo   lo mismo con hielo: hiela el agua de la casilla y lo que se hiela con hielo
##   lanza=humo    11/11: los enemigos a ≤ `radio` casillas pierden de vista a la jugadora `dura` s (`Combate3D.perder_de_vista`) y van a buscarla donde la vieron;
##                 si la jugadora está dentro del humo, también los que la perseguían desde más lejos. No borra la alerta: investigan
##   lanza=baba    11/11: la casilla y sus cuatro vecinas quedan PEGAJOSAS `dura` s (`EstadosSuelo3D.PEGAJOSA`, frena ×0,4 a quien la pise, también a ti)
##   lanza=cebo    11/11: los animales de `atrae` (loberno, canouro) a ≤ `radio` casillas dejan lo que hacían y van a comer `dura` s (`Combate3D.atraer`)
##   lanza=rayo    lo mismo con rayo (electrifica lo mojado, activa lo que se activa con rayo) + `dano` a los enemigos Y a la jugadora si está a menos de
##                 RADIO_PROPIO u (es el riesgo del fruto chispa)
## No gasta tinta ni pide glifos: es un hechizo de una casilla, sin más. Gasta UNA unidad de la mochila al lanzarlo (`lanzar`).
## El límite es la pila del objeto (5): «pila o tarros» sigue por decidir (§8).

const ALCANCE_CASILLAS: float = 6.0   ## casillas máximas de un lanzamiento (Terreno3D.casilla = 2,3 u: unas 14 u)
const ALCANCE_MIN_CASILLAS: float = 1.0   ## casillas mínimas: más cerca, cae a esta distancia en la dirección del ratón
const VEL: float = 16.0               ## u/s en el plano: un lanzamiento a 6 casillas tarda ~0,9 s
const ALTO_ARCO: float = 2.0          ## u que sube el arco en su punto más alto
const RADIO_ENEMIGO_CASILLAS: float = 0.6   ## casillas (en el plano) a las que el impacto alcanza a un enemigo: su casilla y poco más
const RADIO_PROPIO_CASILLAS: float = 1.45   ## casillas a las que el rayo del fruto chispa alcanza a la jugadora: tu casilla y las ocho de alrededor (la diagonal mide 1,41)
const LUZ_ENERGIA: float = 1.6
const LUZ_ALCANCE_CASILLAS: float = 3.0     ## lo mismo que cuenta `Mundo3D.iluminada` (`ilumina_casillas` de la oscuridad)
const RUNAS: Dictionary = {
	"agua": "res://nucleo/water_rune.tres",
	"tierra": "res://nucleo/earth_rune.tres",
	"viento": "res://nucleo/wind_rune.tres",
	"magma": "res://nucleo/magma_rune.tres",
	"naturaleza": "res://nucleo/naturaleza_rune.tres",
	"fuego": "res://nucleo/fire_rune.tres",
	"hielo": "res://nucleo/ice_rune.tres",
	"rayo": "res://nucleo/lightning_rune.tres",
}


## Lo que hace `id` al caer ("" si no es un lanzable o no tiene `lanza`).
static func efecto(id: String) -> String:
	return String(Objetos.efecto(id).get("lanza", "")) if Objetos.es_lanzable(id) else ""


## Por qué no se puede lanzar `id` ahora ("" = se puede).
static func motivo_no(id: String, e: Estado = null) -> String:
	var est: Estado = e if e != null else Estado.i()
	if id == "":
		return "La rueda no tiene nada elegido"
	if not Objetos.es_lanzable(id):
		return "Eso no se lanza"
	if est.cuenta(id) <= 0:
		return "No te quedan"
	# La síntesis puede incorporar un objeto antes que su interacción con el mundo.
	# No consumirlo mientras esa interacción siga pendiente.
	if bool(Objetos.efecto(id).get("lanzamiento_pendiente", false)):
		return "Lanzamiento pendiente de implementar"
	return ""


## Dónde cae un lanzamiento desde `desde` hacia `hacia`: a lo sumo ALCANCE u y al menos ALCANCE_MIN, al centro de su casilla y a la altura de su suelo.
const Cuestas = preload("res://mundo/cuestas_3d.gd")
static func destino(desde: Vector3, hacia: Vector3) -> Vector3:
	var d: Vector3 = hacia - desde
	d.y = 0.0
	var largo: float = clampf(d.length(), ALCANCE_MIN_CASILLAS * Terreno3D.casilla, ALCANCE_CASILLAS * Terreno3D.casilla)
	var dir: Vector3 = d.normalized() if d.length() > 0.01 else Vector3(0.0, 0.0, 1.0)
	var p: Vector3 = desde + dir * largo
	var c: Vector2i = Terreno3D.celda_de(p)
	var y: float = Cuestas.y_centro(c) if Terreno3D.en_mapa(c) else desde.y      # 22/12: en una rampa, el suelo inclinado
	return Terreno3D.centro_de(c, y)


## Gasta una unidad de `id` y lo lanza desde `desde` hacia `hacia` (crea el `Lanzable3D` en `mundo`). Devuelve el proyectil, o null si no se pudo.
static func lanzar(mundo: Node3D, lanz: Node, jugador: Node3D, id: String, desde: Vector3, hacia: Vector3, e: Estado = null) -> Lanzable3D:
	var est: Estado = e if e != null else Estado.i()
	if mundo == null or motivo_no(id, est) != "" or not est.quitar(id):
		return null
	est.registrar_uso(id)
	var p := Lanzable3D.new()
	p.objeto = id
	p.lanz = lanz
	p.jugador = jugador
	p.desde = desde
	p.hasta = destino(desde, hacia)
	p.mirar_muros()                    # 21/12 (choques): si hay un muro en medio, choca y cae delante
	mundo.add_child(p)
	PlayLog.event("lanzable", {"objeto": id, "celda": [Terreno3D.celda_de(p.hasta).x, Terreno3D.celda_de(p.hasta).y]})
	return p


## Lo que pasa al caer `id` en `punto`. Devuelve {efecto, objetos (cuántos reaccionaron), enemigos (cuántos recibieron daño), jugadora (si la alcanzó)}.
static func aplicar(arbol: SceneTree, lanz: Node, jugador: Node3D, id: String, punto: Vector3) -> Dictionary:
	var ef: Dictionary = Objetos.efecto(id)
	var tipo: String = efecto(id)
	var res: Dictionary = {"efecto": tipo, "objetos": 0, "enemigos": 0, "jugadora": false}
	var c: Vector2i = Terreno3D.celda_de(punto)
	var factor := float(ef.get("factor",1))
	var radio := int(ef.get("radio",0))
	match tipo:
		"luz":
			Mundo3D.iluminar(c, float(ef.get("dura", 60.0)), radio)
		"humo":
			res["enemigos"] = _humo(arbol, jugador, punto, float(ef.get("radio", 2.0)), float(ef.get("dura", 4.0)))
		"baba":
			res["casillas"] = _baba(c, float(ef.get("dura", EstadosSuelo3D.PEGAJOSA_S)), maxi(1,radio))
		"cebo":
			res["enemigos"] = _cebo(arbol, punto, float(ef.get("radio", 6.0)), float(ef.get("dura", 8.0)), Consumibles.lista(ef.get("atrae", "loberno,canouro")))
		"fuego", "hielo", "rayo", "agua", "tierra", "viento", "magma", "naturaleza":
			var zona := _disco(c,radio)
			for celda: Vector2i in zona:
				var destino_impacto := punto if celda == c else Terreno3D.centro_de(celda,punto.y)
				if lanz != null and lanz.has_method("impacto_filtrado"):
					if lanz.get_method_argument_count("impacto_filtrado") >= 3:
						lanz.call("impacto_filtrado", tipo, destino_impacto, factor)
					else:
						lanz.call("impacto_filtrado", tipo, destino_impacto)
				else:
					var accion := AccionElemental.nueva(tipo, destino_impacto)
					accion.factor_sintesis = factor
					Mundo3D.aplicar_accion(accion)
			res["casillas"] = zona.size()
			var direccion := Vector3.ZERO
			if tipo == "viento" and is_instance_valid(jugador):
				direccion = (punto - jugador.global_position).slide(Vector3.UP).normalized()
			res["objetos"] = _objetos(arbol, tipo, zona, direccion, factor)
			var dano: float = float(ef.get("dano", 0.0))
			if dano > 0.0:
				res["enemigos"] = _danar_enemigos(arbol, punto, dano, radio)
			if tipo == "rayo" and jugador != null and is_instance_valid(jugador):
				var d: Vector3 = jugador.global_position - punto
				d.y = 0.0
				if d.length() <= (RADIO_PROPIO_CASILLAS + radio) * Terreno3D.casilla:
					res["jugadora"] = true
					if jugador.has_method("aplicar_estado"):
						jugador.call("aplicar_estado", "rayo", 0.6 * factor)
					if dano > 0.0 and jugador.has_method("dano_ambiental"):
						jugador.call("dano_ambiental", dano, "rayo")
		_:
			return res
	return res


## Los objetos de la casilla reaccionan como a un hechizo de `elemento` (`on_spell_hit` con la runa de ese elemento: la Materia hace el resto). Se mira TODO lo que
## cuelga de la escena y sabe recibir un hechizo (reactivos, barriles, colmenas, nidos, lava, cristales...): un lanzamiento es raro, recorrer el árbol una vez no pesa.
## Los enemigos no: a ellos les llega `dano` aparte.
static func _objetos(arbol: SceneTree, elemento: String, zona: Array, direccion: Vector3, factor: float) -> int:
	if arbol == null or arbol.root == null or not RUNAS.has(elemento):
		return 0
	var runa: RuneData = load(String(RUNAS[elemento])) as RuneData
	if factor > 1:
		runa = runa.duplicate() as RuneData
		runa.modificadores = runa.modificadores.duplicate(true)
		runa.empuje *= factor
		runa.persiste *= factor
		for campo in ["temperatura","humedad","conductividad","fuerza_golpe","quema"]:
			if runa.modificadores.has(campo):
				runa.modificadores[campo].valor *= factor
	var n: int = 0
	for o in arbol.root.find_children("*", "Node3D", true, false):
		if not is_instance_valid(o) or not o.has_method("on_spell_hit") or o.is_in_group("combate3d") or o is Lanzable3D:
			continue
		if Terreno3D.celda_de((o as Node3D).global_position) not in zona:
			continue
		# Unos piden (runa, dirección) y otros además el Hechizo: se llama con los que admita.
		if o.get_method_argument_count("on_spell_hit") >= 3:
			o.call("on_spell_hit", runa, direccion, null)
		else:
			o.call("on_spell_hit", runa, direccion)
		n += 1
	return n


static func _enemigos(arbol: SceneTree) -> Array:
	var r: Array = []
	if arbol == null:
		return r
	for e in arbol.get_nodes_in_group("combate3d"):
		if is_instance_valid(e) and e is Node3D and not bool(e.get("muerto")):
			r.append(e)
	return r


static func _en_plano(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## El humo: ciega e investiga a los de dentro del radio y, si la jugadora se ha metido en él, a todos los que la perseguían.
static func _humo(arbol: SceneTree, jugador: Node3D, punto: Vector3, radio_casillas: float, dura: float) -> int:
	var radio: float = radio_casillas * Terreno3D.casilla
	var jugadora_dentro: bool = jugador != null and is_instance_valid(jugador) and _en_plano(jugador.global_position, punto) <= radio
	var n: int = 0
	for e in _enemigos(arbol):
		var cerca: bool = _en_plano((e as Node3D).global_position, punto) <= radio
		var la_perseguia: bool = jugadora_dentro and e.get("objetivo") != null
		if (cerca or la_perseguia) and e.has_method("perder_de_vista"):
			e.call("perder_de_vista", dura)
			n += 1
	return n


## La baba: la casilla y sus cuatro vecinas, pegajosas `dura` s. Devuelve cuántas.
static func _disco(c: Vector2i, radio: int) -> Array[Vector2i]:
	var zona: Array[Vector2i] = [c]
	for x in range(-radio,radio+1):
		for y in range(-radio,radio+1):
			var d := Vector2i(x,y)
			if d != Vector2i.ZERO and d.length_squared() <= radio*radio and Terreno3D.en_mapa(c+d):
				zona.append(c+d)
	return zona

static func _baba(c: Vector2i, dura: float, radio := 1) -> int:
	if Terreno3D.estados == null:
		return 0
	var n: int = 0
	for cc in _disco(c,radio):
		if Terreno3D.en_mapa(cc) and not Terreno3D.es_agua(cc) and not Terreno3D.bloqueada(cc):
			Terreno3D.estados.poner(cc, EstadosSuelo3D.PEGAJOSA, true, 1.0, dura)
			n += 1
	return n


## El cebo: los animales de `atrae` cerca van a comer.
static func _cebo(arbol: SceneTree, punto: Vector3, radio_casillas: float, dura: float, atrae: Array) -> int:
	var radio: float = radio_casillas * Terreno3D.casilla
	var n: int = 0
	for e in _enemigos(arbol):
		var pj: Variant = e.get("pj")
		var id: String = String((pj as Pj3D).id) if pj is Pj3D else ""
		if atrae.has(id) and _en_plano((e as Node3D).global_position, punto) <= radio and e.has_method("atraer"):
			e.call("atraer", punto, dura)
			n += 1
	return n


static func _danar_enemigos(arbol: SceneTree, punto: Vector3, dano: float, radio := 0) -> int:
	if arbol == null:
		return 0
	var n: int = 0
	for e in arbol.get_nodes_in_group("combate3d"):
		if not is_instance_valid(e) or not (e is Node3D) or bool(e.get("muerto")):
			continue
		var d: Vector3 = (e as Node3D).global_position - punto
		d.y = 0.0
		if d.length() > (RADIO_ENEMIGO_CASILLAS + radio) * Terreno3D.casilla:
			continue
		if e.has_method("receive_damage"):
			e.call("receive_damage", dano)
			n += 1
	return n
