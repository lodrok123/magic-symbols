extends "res://herramientas/generar_niveles_bosque.gd"
## SONDA (28/11/2026): ¿caben Bosque 01 y Bosque 02 de la demo, tal como están propuestos en docs/MAPA CONCEPTUAL DEMO.xlsx, en el generador? NO exporta ni toca ningún mapa:
## solo genera en memoria con cada configuración y prueba a colocar la lista de puzles en orden (el mismo `_colocar` que usa `generar_niveles_bosque.gd`), semilla a semilla.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/sonda_bosques_demo.gd [-- semillas=8] [-- solo=<nombre>]
## Imprime, por configuración: en qué semilla cabe todo (o por qué no en cada una), cuántos claros libres da y cuánto tarda.

const P01: Array = ["braseros_premio", "piedra_premio", "braseros_puerta", "contrafuego", "rele_braseros", "piedra_pista", "dragon_brasero", "puente_cuerda", "setas_veneno", "rebote_brasero_pared"]
const P02: Array = ["gotera_brasero", "vagoneta_curva", "puente_aliviadero", "cofre_balsa", "rocas_dos_placas", "roca_tras_seto", "peso_y_brasero", "roca_tapa_chorro", "pista_dos_piedras", "buscar_farol_movil", "riega_pulsador", "dos_riegos"]
const COMUN01: Dictionary = {"sinuosidad": 45, "bucles_claros": 25, "apertura": 60, "rio": "ns", "paso_tierra": 0, "enemigos": 0.6, "arqueros": 25, "jarrones": 3.0, "campamentos": 0, "barreras": 0, "tesoro": true, "kit": "demo_inicio"}
const COMUN02: Dictionary = {"sinuosidad": 60, "bucles_claros": 60, "apertura": 40, "rio": "ns", "paso_tierra": 0, "enemigos": 0.8, "arqueros": 30, "jarrones": 3.0, "campamentos": 1, "barreras": 0, "tesoro": false, "kit": "demo"}

## nombre, puzles, params propios (se suman a los comunes)
const SONDAS: Array = [
	["B01_propuesta_80x80_13claros_t5", P01, COMUN01, {"ancho": 80, "alto": 80, "claros": 13, "tamano_claro": 5}],
	["B01_80x80_13claros_t6", P01, COMUN01, {"ancho": 80, "alto": 80, "claros": 13, "tamano_claro": 6}],
	["B01_96x80_13claros_t6", P01, COMUN01, {"ancho": 96, "alto": 80, "claros": 13, "tamano_claro": 6}],
	["B02_propuesta_80x80_15claros_t5_jefe", P02, COMUN02, {"ancho": 80, "alto": 80, "claros": 15, "tamano_claro": 5, "sala_jefe": "jefe_elemental"}],
	["B02_96x84_15claros_t6_jefe", P02, COMUN02, {"ancho": 96, "alto": 84, "claros": 15, "tamano_claro": 6, "sala_jefe": "jefe_elemental"}],
	["B02_96x84_15claros_t6_sin_jefe", P02, COMUN02, {"ancho": 96, "alto": 84, "claros": 15, "tamano_claro": 6}],
]


func _escenario() -> void:
	var n_sem: int = 6
	var solo: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("semillas="):
			n_sem = int(a.substr(9))
		elif a.begins_with("solo="):
			solo = a.substr(5)
	Catalogo.recargar()
	for sd in SONDAS:
		var nombre: String = String(sd[0])
		if solo != "" and nombre != solo:
			continue
		var cfg: Dictionary = {"nombre": "Sonda", "params": {}, "puzles": sd[1], "cofre": "comun", "avisos_ok": ["NO se puede resolver con las runas elegidas", "quedaban aisladas del resto"]}   # los kits demo/demo_inicio aún no dan rebote ni buscar: se acepta el aviso para ver si el resto cabe
		(cfg["params"] as Dictionary).merge(sd[2] as Dictionary, true)
		(cfg["params"] as Dictionary).merge(sd[3] as Dictionary, true)
		print("==== %s · %d puzles" % [nombre, (sd[1] as Array).size()])
		var cabe: int = 0
		for s in range(1, n_sem + 1):
			var t0: int = Time.get_ticks_msec()
			var par: Dictionary = _parametros(cfg, s)
			var base: Dictionary = Generador.new().generar(par)
			var libres: Array = (base["salas"] as Array).filter(func(x: Dictionary) -> bool: return String(x["rol"]) == "")
			var roles: Dictionary = {}
			for x in base["salas"]:
				roles[String(x["rol"])] = int(roles.get(String(x["rol"]), 0)) + 1
			var lados: Array = []
			for x in libres:
				var r: Rect2i = x["rect"]
				lados.append("%dx%d" % [r.size.x, r.size.y])
			var motivos: PackedStringArray = PackedStringArray()
			var res: Array = _colocar(par, cfg, motivos)
			var dt: float = (Time.get_ticks_msec() - t0) / 1000.0
			print("  sem %d: %s · %.1f s · salas %d (libres %d) roles %s · errores %s" % [s, "CABE TODO" if not res.is_empty() else "NO", dt, (base["salas"] as Array).size(), libres.size(), str(roles), str(base["errores"])])
			if s == 1:
				print("    claros libres (rect): %s" % ", ".join(lados))
				print("    avisos base: %s" % str((base["avisos"] as Array).slice(0, 4)))
			if res.is_empty():
				print("    motivo: %s" % (motivos[motivos.size() - 1] if motivos.size() > 0 else "?"))
			else:
				cabe += 1
				var orden: Array = []
				var asign: Dictionary = res[0]
				for sala in (res[1]["salas"] as Array):
					if asign.has(int(sala["id"])):
						orden.append([int(sala["dist"]), String(asign[int(sala["id"])])])
				orden.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
				print("    orden desde la entrada: %s" % ", ".join(orden.map(func(o: Array) -> String: return String(o[1]))))
				print("    avisos: %s" % str((res[1]["avisos"] as Array).slice(0, 6)))
		print("  RESUMEN %s: cabe en %d de %d semillas" % [nombre, cabe, n_sem])
