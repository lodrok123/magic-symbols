extends SceneTree
## RF01 del plan de reactividad (docs/PLAN_REACTIVIDAD_2026-12-14.md): el inspector de `Reactivo3D` (`inspeccion`, `inspeccion_texto`).
## Controles del plan: cuenco, surtidor, placa y seto mojable; distinguir material ausente permitido de identificador mal escrito; y la matriz RM:
##   RM01 piedra con papeles distintos · RM02 dos instancias del mismo tipo · RM03 dos emisores de vapor · RM04 la variante mojable.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_rf01_inspector.gd

const FUEGO := preload("res://nucleo/fire_rune.tres")
const AGUA := preload("res://nucleo/water_rune.tres")

var _fallos: int = 0
var _fx: Vfx3D = null
var _mundo: Node3D = null
var _fila: int = 0


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _pieza(tipo: String, retoques: Array = []) -> Reactivo3D:
	_fila += 1
	var r := Reactivo3D.new()
	var p := PackedStringArray()
	for t in retoques:
		p.append(String(t))
	r.papeles = p
	var c := Vector2i(0, _fila * 12)
	r.preparar(tipo, c, "", _fx, null)
	r.position = Vector3(0.0, 0.0, c.y * Terreno3D.casilla)
	_mundo.add_child(r)
	return r


func _dec(r: Reactivo3D, runa: RuneData) -> Dictionary:
	return r.inspeccion(runa)["decision"]


## Lo que el inspector dice tiene que ser lo mismo que decide el juego (`reaccion_a`).
func _coincide(nombre: String, r: Reactivo3D) -> void:
	for runa in [FUEGO, AGUA]:
		var d: Dictionary = _dec(r, runa)
		_ok("%s: el inspector dice lo mismo que el juego con %s" % [nombre, d["elemento"]], String(d["reaccion"]) == r.reaccion_a(runa), "«%s» · decide %s" % [d["reaccion"], d["por"]])


func _initialize() -> void:
	await process_frame
	_fx = Vfx3D.new()
	root.add_child(_fx)
	_mundo = Node3D.new()
	root.add_child(_mundo)
	var filas: Array[String] = []
	for y in range(160):
		filas.append("......")
	Terreno3D.mapa = filas
	Terreno3D.datos_propios = true

	var cuenco := _pieza("cuenco")
	var surtidor := _pieza("surtidor")
	var placa := _pieza("placa")
	var seto := _pieza("seto")
	var seto_moj := _pieza("seto", ["+mojable"])
	var seto_no := _pieza("seto", ["-inflamable"])
	await process_frame
	for r in [cuenco, surtidor, placa, seto, seto_moj, seto_no]:
		print((r as Reactivo3D).inspeccion_texto(FUEGO))
		print((r as Reactivo3D).inspeccion_texto(AGUA).split("\n")[-1])
	for par in [["cuenco", cuenco], ["surtidor", surtidor], ["placa", placa], ["seto", seto], ["seto mojable", seto_moj], ["seto -inflamable", seto_no]]:
		_coincide(par[0], par[1])

	# RM01 · la misma piedra con papeles distintos: reacciona el papel, no el material.
	var ic: Dictionary = cuenco.inspeccion()
	var ip: Dictionary = placa.inspeccion()
	_ok("RM01 cuenco y placa son la misma piedra", ic["material"] == "piedra" and ip["material"] == "piedra" and ic["material_origen"] == "catalogo")
	_ok("RM01 y con agua hacen cosas distintas, decididas por los papeles", _dec(cuenco, AGUA)["reaccion"] != _dec(placa, AGUA)["reaccion"] and _dec(cuenco, AGUA)["por"] == "papeles",
		"cuenco «%s» · placa «%s»" % [_dec(cuenco, AGUA)["reaccion"], _dec(placa, AGUA)["reaccion"]])

	# RM02 · dos instancias del mismo tipo: el retoque de una no cambia la otra.
	var i_no: Dictionary = seto_no.inspeccion()
	_ok("RM02 el seto con «-inflamable» lo dice: pierde inflamable", (i_no["quitados"] as PackedStringArray).has("inflamable") and (i_no["serie"] as PackedStringArray).has("inflamable"))
	_ok("RM02 con fuego, uno prende y el otro no", _dec(seto, FUEGO)["reaccion"] == "prende" and _dec(seto_no, FUEGO)["reaccion"] != "prende",
		"serie «%s» · retocado «%s»" % [_dec(seto, FUEGO)["reaccion"], _dec(seto_no, FUEGO)["reaccion"]])
	_ok("RM02 el seto de serie no tiene retoques", (seto.inspeccion()["anadidos"] as PackedStringArray).is_empty() and (seto.inspeccion()["quitados"] as PackedStringArray).is_empty())

	# RM03 · dos emisores de vapor: comparten el papel, no el material.
	var isu: Dictionary = surtidor.inspeccion()
	_ok("RM03 cuenco y surtidor comparten «hace_vapor»", (ic["efectivos"] as PackedStringArray).has("hace_vapor") and (isu["efectivos"] as PackedStringArray).has("hace_vapor"))
	_ok("RM03 el surtidor no tiene material y está permitido", isu["material"] == "" and isu["material_origen"] == "sin_material" and bool(isu["tipo_conocido"]))

	# RM04 · la variante mojable.
	var im: Dictionary = seto_moj.inspeccion()
	_ok("RM04 el seto mojable lo dice: gana mojable", (im["anadidos"] as PackedStringArray).has("mojable") and not (im["serie"] as PackedStringArray).has("mojable"))
	_ok("RM04 con agua, el mojable se moja y el de serie no", _dec(seto_moj, AGUA)["reaccion"] == "moja" and _dec(seto, AGUA)["reaccion"] == "",
		"mojable «%s» · serie «%s»" % [_dec(seto_moj, AGUA)["reaccion"], _dec(seto, AGUA)["reaccion"]])
	seto_moj.on_spell_hit(AGUA)
	_ok("RM04 mojado, el inspector lo enseña en el estado", bool(seto_moj.inspeccion()["estado"]["mojado"]))

	# Erratas: papel mal escrito y tipo mal escrito.
	var errata := _pieza("seto", ["+inflamble"])
	var ie: Dictionary = errata.inspeccion()
	_ok("errata de papel: sale en «desconocidos» y no cambia la pieza", (ie["desconocidos"] as PackedStringArray).has("+inflamble") and ie["efectivos"] == seto.inspeccion()["efectivos"])
	var raro := _pieza("cuencoo")
	var ir: Dictionary = raro.inspeccion()
	_ok("errata de tipo: «tipo_desconocido», distinto de «sin_material»", ir["material_origen"] == "tipo_desconocido" and not bool(ir["tipo_conocido"]))
	print(raro.inspeccion_texto())

	# Solo lectura: diez inspecciones no cambian nada.
	var antes: String = JSON.stringify(cuenco.inspeccion(FUEGO))
	for i in range(10):
		cuenco.inspeccion(FUEGO)
		cuenco.inspeccion(AGUA)
		cuenco.inspeccion_texto(FUEGO)
	_ok("inspeccionar diez veces no cambia la pieza", JSON.stringify(cuenco.inspeccion(FUEGO)) == antes)

	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)
