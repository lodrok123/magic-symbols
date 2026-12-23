extends "res://herramientas/escenario_base.gd"
## 22/12/2026 · «Una reja cerrada, cierra; una abierta, se ve abierta» (propuesta de equilibrio, regla 2, experimento E11). Mira a la vez lo que se ve (la altura de la hoja)
## y lo que se puede hacer (la jugadora pasa: `Jugador3D._puede_estar`; la casilla bloqueada), no solo `abierta`.
##   1. Reja con una roca dentro (con y sin `atasca=si`): al sacar la roca, la reja sigue cerrando la casilla.
##   2. Reja colgada de una cesta con `abierto=<flag>` ya puesta (nivel vuelto a montar): la hoja no baja y la casilla está libre.
##   3. Reja colgada SIN flag: sube y baja con el peso, y cierra cuando baja.
## Monta un mapa temporal de salas aisladas por muros y lo borra al acabar.
##   python …\turno.py puertas 600 -- --fixed-fps 30 --script res://herramientas/prueba_puertas_cierran.gd

const W: int = 13
const H: int = 9
const NOMBRE: String = "prueba_puertas_cierran"
const RUTA_M: String = "res://mundo/datos_nivel/mapas/prueba_puertas_cierran.txt"
const RUTA_E: String = "res://escenas/prueba_puertas_cierran.tscn"
const FLAG: String = "prueba_puertas_cierran.cf.abierta"
const SALAS: Array = ["ini", "ra", "rn", "cf", "cs"]

var _z: Puzle3D = null
var _donde: Dictionary = {}     ## sala → esquina de dentro (celda)


func _p(sala: String, x: int, y: int) -> Vector2i:
	return (_donde[sala] as Vector2i) + Vector2i(x, y)


func _escribir_nivel() -> void:
	var an: int = SALAS.size() * (W + 2) + 2
	var al: int = H + 4
	var g: Array = []
	for y in al:
		g.append("#".repeat(an))
	var lin: PackedStringArray = []
	for i in SALAS.size():
		var id: String = SALAS[i]
		var o := Vector2i(2 + i * (W + 2), 2)
		_donde[id] = o
		var col_reja: int = 5 if id in ["ra", "rn"] else 10
		for y in H:
			var f: String = "R".repeat(W)
			if id != "ini" and y != 4:
				f = f.substr(0, col_reja) + "#" + f.substr(col_reja + 1)
			g[o.y + y] = (g[o.y + y] as String).substr(0, o.x) + f + (g[o.y + y] as String).substr(o.x + W)
		var ps: Array = []
		match id:
			"ra":
				ps = ["rj puerta 5 4 modelo=reja atasca=si", "ro roca_empujable 6 4 tam=pequena"]
			"rn":
				ps = ["rj puerta 5 4 modelo=reja", "ro roca_empujable 6 4 tam=pequena"]
			"cf":
				ps = ["rj puerta 10 4 modelo=reja abierto=" + FLAG, "cs colgante 8 2 tipo=cesta pide=3 lado=n", "r1 roca_empujable 2 6 tam=pequena"]
			"cs":
				ps = ["rj puerta 10 4 modelo=reja", "cs colgante 8 2 tipo=cesta pide=3 lado=n", "r1 roca_empujable 2 6 tam=mediana", "r2 roca_empujable 2 7 tam=pequena"]
		for p in ps:
			var u: PackedStringArray = String(p).split(" ", false)
			lin.append("; pieza %s_%s %s %d %d %s" % [id, u[0], u[1], o.x + u[2].to_int(), o.y + u[3].to_int(), " ".join(u.slice(4))])
		if id == "cf":
			lin.append("; puzle cf_abre cuando=cf_cs.tira hace=cf_rj.abrir")
		if id == "cs":
			lin.append("; puzle cs_abre cuando=cs_cs.tira hace=cs_rj.abrir")
			lin.append("; puzle cs_cierra cuando=cs_cs.suelta hace=cs_rj.cerrar")
	var o0: Vector2i = _donde["ini"]
	var f0: String = g[o0.y + 4]
	g[o0.y + 4] = f0.substr(0, o0.x + 5) + "S" + f0.substr(o0.x + 6)
	var fa := FileAccess.open(RUTA_M, FileAccess.WRITE)
	fa.store_string("\n".join(PackedStringArray(g)) + "\n; Mapa temporal de herramientas/prueba_puertas_cierran.gd (se borra solo)\n" + "\n".join(lin) + "\n")
	fa.close()
	fa = FileAccess.open(RUTA_E, FileAccess.WRITE)
	fa.store_string("""[gd_scene format=3]

[ext_resource type="Script" path="res://presentacion/camara_perspectiva_3d.gd" id="1_poc"]
[ext_resource type="Script" path="res://escenas/puzle.gd" id="2_pz"]

[node name="PruebaPuertasCierran" type="Node3D"]
script = ExtResource("1_poc")
fuego_nuevo = true
nivel = "%s"
estilo = "bosque"
zona_luz = "bosque"
agua_fisica = true
agua_corre = false
kit = "pruebas"
modo_inicial = 1

[node name="Puzles" type="Node" parent="."]
script = ExtResource("2_pz")
""" % NOMBRE)
	fa.close()


func _borrar_nivel() -> void:
	for r in [RUTA_M, RUTA_E, RUTA_M + ".uid", RUTA_E + ".uid", RUTA_M + ".import"]:
		if FileAccess.file_exists(r):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(r))


func _escenario() -> void:
	_escribir_nivel()
	Flags.nuevo()
	Estado.nuevo()
	Flags.i().poner(FLAG)             # la reja «cf» se recordó abierta en una partida anterior: el nivel se vuelve a montar con la flag puesta
	await cargar(RUTA_E, false)
	if maqueta == null:
		_borrar_nivel()
		return
	await avanzar(20)
	_z = maqueta.get_node_or_null("Puzles") as Puzle3D
	_ok("el nivel tiene Puzle3D", _z != null)
	if _z != null:
		jugador.set("vida", 99999.0)
		await _roca("ra")
		await _roca("rn")
		await _colgada_con_flag()
		await _colgada_sin_flag()
	_borrar_nivel()


func _nd(sala: String, id: String) -> Node:
	return _z.nodo(sala + "_" + id) as Node


## ¿Puede la jugadora estar en el centro de esa casilla? (lo que de verdad decide si «pasa»)
func _pasa(c: Vector2i) -> bool:
	return bool(jugador.call("_puede_estar", Terreno3D.centro_de(c, Terreno3D.y_pies(c))))


func _sube(rj: Node) -> float:
	var losa: Node3D = rj.get("_losa") as Node3D
	return losa.position.y - float(rj.get("_y0")) if losa != null else -99.0


## 1. La roca entra en el hueco de la reja abierta, la reja se cierra con ella dentro y luego sale la roca.
func _roca(sala: String) -> void:
	var rj: Node = _nd(sala, "rj")
	var ro: BloqueEmpujable3D = _nd(sala, "ro") as BloqueEmpujable3D
	var cv: Vector2i = _p(sala, 5, 4)
	rj.call("poner", true)
	await avanzar_s(1.0)
	colocar_jugador(_p(sala, 7, 4))
	await avanzar(3)
	ro.empujar(Vector2i(-1, 0), true)
	await avanzar_s(3.0)
	_ok("%s: la roca queda en el hueco de la reja" % sala, ro.celda == cv, "celda %s" % str(ro.celda - cv))
	rj.call("poner", false)
	await avanzar_s(2.0)
	colocar_jugador(_p(sala, 2, 4))
	await avanzar(3)
	ro.empujar(Vector2i(1, 0), true)
	await avanzar_s(3.0)
	_ok("%s: la roca ha salido del hueco" % sala, ro.celda != cv, "celda %s" % str(ro.celda - cv))
	_ok("%s: reja cerrada tras salir la roca: no abierta, casilla bloqueada y la jugadora no pasa" % sala,
		not bool(rj.get("abierta")) and Terreno3D.bloqueada(cv) and not _pasa(cv), "abierta %s · bloqueada %s · pasa %s" % [str(rj.get("abierta")), str(Terreno3D.bloqueada(cv)), str(_pasa(cv))])
	_ok("%s: la hoja está abajo (se ve cerrada)" % sala, absf(_sube(rj)) < 0.05 or float(rj.get("_t_atasco")) == 0.0 and _sube(rj) < 0.6, "hoja %.2f u sobre el cierre" % _sube(rj))


## 2. Colgada con `abierto=<flag>` puesta al montar: hoja arriba y casilla libre, con el peso en reposo.
func _colgada_con_flag() -> void:
	var rj: Node = _nd("cf", "rj")
	var cs: PesoColgante3D = _nd("cf", "cs") as PesoColgante3D
	var cv: Vector2i = _p("cf", 10, 4)
	await avanzar_s(1.5)
	_ok("cf: el peso está en reposo", cs.bajada < 0.05, "bajada %.2f" % cs.bajada)
	_ok("cf: reja colgada y recordada abierta", bool(rj.get("colgada")) and bool(rj.get("abierta")))
	_ok("cf: la hoja no baja (se ve abierta)", _sube(rj) > PesoColgante3D.SUBE_REJA * 0.95, "hoja %.2f u" % _sube(rj))
	_ok("cf: la casilla está libre y la jugadora pasa", not Terreno3D.bloqueada(cv) and _pasa(cv), "bloqueada %s · pasa %s" % [str(Terreno3D.bloqueada(cv)), str(_pasa(cv))])


## 3. Colgada sin flag: cerrada en reposo, sube con el peso y baja al soltarlo, siempre con la hoja y la casilla de acuerdo.
func _colgada_sin_flag() -> void:
	var rj: Node = _nd("cs", "rj")
	var cs: PesoColgante3D = _nd("cs", "cs") as PesoColgante3D
	var r1: Node3D = _nd("cs", "r1") as Node3D
	var cv: Vector2i = _p("cs", 10, 4)
	var r2: Node3D = _nd("cs", "r2") as Node3D          # mediana (2) + pequeña (1) = lo que pide la cesta (3)
	var lejos: Vector2i = Terreno3D.celda_de(r1.global_position)
	var lejos2: Vector2i = Terreno3D.celda_de(r2.global_position)
	await avanzar_s(1.0)
	_ok("cs: en reposo la hoja está abajo y la casilla cerrada", _sube(rj) < 0.05 and Terreno3D.bloqueada(cv) and not _pasa(cv), "hoja %.2f · bloqueada %s · pasa %s" % [_sube(rj), str(Terreno3D.bloqueada(cv)), str(_pasa(cv))])
	r1.global_position = Terreno3D.centro_de(cs.celda, Terreno3D.y_pies(cs.celda))
	r2.global_position = Terreno3D.centro_de(cs.celda, Terreno3D.y_pies(cs.celda))
	await avanzar_s(3.0)
	_ok("cs: con el peso puesto la hoja sube y se pasa", _sube(rj) > PesoColgante3D.SUBE_REJA * 0.95 and not Terreno3D.bloqueada(cv) and _pasa(cv), "hoja %.2f · bloqueada %s · pasa %s · carga %.1f bajada %.2f · roca en %s, cesta en %s" % [_sube(rj), str(Terreno3D.bloqueada(cv)), str(_pasa(cv)), cs.carga, cs.bajada, str(Terreno3D.celda_de(r1.global_position)), str(cs.celda)])
	r1.global_position = Terreno3D.centro_de(lejos, Terreno3D.y_pies(lejos))
	r2.global_position = Terreno3D.centro_de(lejos2, Terreno3D.y_pies(lejos2))
	await avanzar_s(3.0)
	_ok("cs: al quitar el peso la hoja baja y la casilla se cierra", _sube(rj) < 0.05 and Terreno3D.bloqueada(cv) and not _pasa(cv), "hoja %.2f · bloqueada %s · pasa %s" % [_sube(rj), str(Terreno3D.bloqueada(cv)), str(_pasa(cv))])
