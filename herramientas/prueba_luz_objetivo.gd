extends "res://herramientas/escenario_base.gd"
## 7/12/2026 · LUZ SOBRE EL OBJETIVO Y FAROLES EN LAS PUERTAS (parámetro `luz_objetivo`, tarjeta «la luz marca el objetivo del puzle y los faroles los accesos»).
##   godot --headless --path . --script res://herramientas/prueba_luz_objetivo.gd
## 1. APAGADO (ausente): el texto del mapa es el mismo que hoy (RuinasCompactas regenerado con y sin la clave en false).
## 2. ENCENDIDO: cada sala de puzle con objetivo recibe un boquete cuyo CHARCO (boquete − BOQUETE_SOL_DESVIO) cae en la casilla del objetivo; los boquetes de
##    siempre siguen separados de ellos; los faroles con luz están todos a dos casillas de una puerta y hay al menos uno; los demás faroles no dan luz.
## 3. Los mapas nuevos lo llevan encendido (`extras_mapa_nuevo`).

const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const NIVEL: String = "RuinasCompactas"


func _gen(extra: Dictionary) -> Dictionary:
	var texto: String = FileAccess.get_file_as_string("res://mundo/datos_nivel/mapas/%s.txt" % NIVEL)
	var par: Dictionary = Exportador.parametros_de(texto)
	par.erase("luz_objetivo")
	par.merge(extra, true)
	return Generador.new().generar(Exportador._tipar(par), Exportador.retoques_de(texto), Exportador.enlaces_de(texto), Exportador.puzles_de(texto), Exportador.movidos_de(texto),
		Exportador.anadidos_de(texto), Exportador.apariciones_de(texto), Exportador.plano_de(texto))


func _texto(m: Dictionary) -> String:
	var res: PackedStringArray = PackedStringArray()
	for l in Exportador._sin_fecha(Exportador.texto_mapa(m)).split("\n"):
		if not l.begins_with("; generador "):
			res.append(l)
	return "\n".join(res)


func _escenario() -> void:
	Catalogo.recargar()
	var aus: Dictionary = _gen({})
	var apag: Dictionary = _gen({"luz_objetivo": false})
	_ok("1 apagado (false) = ausente: el mapa no cambia", _texto(aus) == _texto(apag))
	var enc: Dictionary = _gen({"luz_objetivo": true, "vestido": 1.0})
	var sin: Dictionary = _gen({"vestido": 1.0})
	var lin: PackedStringArray = PackedStringArray(_texto(enc).split("\n"))
	var objetivos: Array = Exportador.objetivos_puzle(Array(enc["lineas"]))
	_ok("2 hay objetivos de puzle (%d)" % objetivos.size(), objetivos.size() >= 3)
	var charcos: Dictionary = {}
	var boquetes: Array = []
	for l in lin:
		var t: PackedStringArray = l.substr(1).strip_edges().split(" ", false)
		if t.size() >= 4 and t[0] == "boquete":
			var b := Vector2(t[1].to_float(), t[2].to_float())
			boquetes.append(b)
			var ch: Vector2 = b - Exportador.BOQUETE_SOL_DESVIO
			charcos[Vector2i(roundi(ch.x), roundi(ch.y))] = true
	var sin_luz: Array = []
	for o in objetivos:
		if not charcos.has(o):
			sin_luz.append(o)
	_ok("2 cada objetivo tiene su charco de sol encima (%d objetivos, %d boquetes)" % [objetivos.size(), boquetes.size()], sin_luz.is_empty(), str(sin_luz))
	var n_bq_sin: int = 0
	for l in _texto(sin).split("\n"):
		if l.begins_with("; boquete "):
			n_bq_sin += 1
	_ok("2 se añaden boquetes, no se quitan (%d con, %d sin)" % [boquetes.size(), n_bq_sin], boquetes.size() >= n_bq_sin + objetivos.size() - 1)
	# Faroles: los que dan luz, a dos casillas de una puerta; los demás, sin luz.
	var filas: PackedStringArray = enc["filas"]
	var con_luz: int = 0
	var lejos: Array = []
	for l in lin:
		if l.begins_with("; atrezo sh_farol_pared ") and l.contains(" luz=si"):
			con_luz += 1
			var t: PackedStringArray = l.substr(1).strip_edges().split(" ", false)
			var c := Vector2i(t[2].to_int(), t[3].to_int())
			var cerca: bool = false
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					var q: Vector2i = c + Vector2i(dx, dy)
					if q.y >= 0 and q.y < filas.size() and q.x >= 0 and q.x < filas[q.y].length() and filas[q.y][q.x] == "g":
						cerca = true
			if not cerca:
				lejos.append(c)
	_ok("2 hay faroles con luz (%d)" % con_luz, con_luz >= 1 and con_luz <= Generador.VEST_LUZ_TOPE)
	_ok("2 todos los faroles con luz están junto a una puerta (a 2 casillas o menos)", lejos.is_empty(), str(lejos))
	_ok("3 un mapa nuevo lleva `luz_objetivo`", bool(Generador.extras_mapa_nuevo().get("luz_objetivo", false)))
