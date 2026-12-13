extends "res://herramientas/escenario_base.gd"
## 13/12/2026 · Los ATAJOS DE LA LECTURA del agua (AguaRender3D.ATAJOS_LECTURA) dan lo mismo que recorrerlo todo, y la imagen de la
## simulación por tramos sucios de fila (AguaSim3D.imagen) es la misma que la calculada entera.
## Carga un bosque de la demo, enciende `comprobar_atajos` (cada lectura hace el atajo Y la pasada entera, y cuenta las diferencias) y
## mueve el agua de todas las maneras: fuente que corre, agua echada en seco y en mojado, agua quitada, hielo, suelo y pared que cambian.
##   godot --path . -s res://herramientas/prueba_agua_atajos_lectura.gd [-- <Nivel>]

const AguaRender = preload("res://presentacion/agua_render_3d.gd")


func _escenario() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var nivel: String = a[0] if a.size() > 0 else "BosqueProto01"
	await cargar(String(Niveles.ESCENAS.get(nivel, nivel)), true, 4800)
	await avanzar(120)
	var agua: Node = null
	for n in root.find_children("*", "Node3D", true, false):
		var sc: Script = n.get_script() as Script
		if sc != null and sc.resource_path.ends_with("agua_base_3d.gd"):
			agua = n
	_ok("el nivel tiene agua (AguaBase3D)", agua != null)
	if agua == null:
		return
	var sim: AguaSim3D = agua.get("sim")
	_ok("el agua tiene simulación", sim != null)
	if sim == null:
		return
	AguaRender.comprobar_atajos = true
	AguaRender.fallos_atajos = 0
	var lecturas0: int = int(agua.get("_lecturas"))
	var cambios0: int = int(agua.get("cambios_detectados"))
	await _mirando(sim, 90)                                    # el agua como está: la fuente corriendo
	# Sitios: un trocito mojado, uno seco abierto lejos del agua y el borde entre los dos.
	var mojado: int = -1
	var seco: int = -1
	var caja: Rect2i = sim.caja_trabajo()
	for y in range(caja.position.y, caja.end.y):
		for x in range(caja.position.x, caja.end.x):
			var i: int = y * sim.w + x
			if mojado < 0 and sim.cerrado[i] == 0 and sim.prof[i] > 0.2:
				mojado = i
			if sim.cerrado[i] == 0 and sim.prof[i] <= 0.0:
				seco = i
	_ok("hay un trocito mojado y otro seco", mojado >= 0 and seco >= 0)
	if mojado < 0 or seco < 0:
		return
	var p_mojado := _centro(sim, mojado)
	var p_seco := _centro(sim, seco)
	sim.anadir(p_seco, 6.0, 1.5)                         # agua en seco: regiones nuevas, orilla nueva
	await _mirando(sim, 60)
	sim.anadir(p_mojado, 8.0, 2.0)                       # agua en mojado: sube el nivel
	await _mirando(sim, 60)
	sim.quitar(p_mojado, 6.0, 2.0)                       # y baja
	await _mirando(sim, 60)
	sim.helar(p_mojado, 2.5, 1.5)                        # hielo que se suelta solo
	await _mirando(sim, 150)
	sim.quitar(p_seco, 50.0, 3.0)                        # el charco se seca: regiones que se sueltan
	await _mirando(sim, 180)
	# Suelo y pared cambiados por fuera (lo que hace una pieza al moverse): los atajos comparan las tablas, da igual quién las escriba.
	sim.suelo[mojado] += 0.4
	sim.invalidar_imagen()
	await _mirando(sim, 12)
	sim.suelo[mojado] -= 0.4
	sim.invalidar_imagen()
	await _mirando(sim, 12)
	sim.cerrado[mojado] = 1
	sim.invalidar_imagen()
	await _mirando(sim, 12)
	sim.cerrado[mojado] = 0
	sim.invalidar_imagen()
	await _mirando(sim, 30)
	var lecturas: int = int(agua.get("_lecturas")) - lecturas0
	var cambios: int = int(agua.get("cambios_detectados")) - cambios0
	print("lecturas comprobadas: %d · firmas de faldón cambiadas: %d · diferencias: %d" % [lecturas, cambios, AguaRender.fallos_atajos])
	_ok("ha habido lecturas (%d)" % lecturas, lecturas > 50)
	_ok("el agua ha cambiado de verdad (firmas cambiadas: %d)" % cambios, cambios > 0)
	_ok("los atajos dan lo mismo que la pasada entera (diferencias: %d)" % AguaRender.fallos_atajos, AguaRender.fallos_atajos == 0)
	_ok("la imagen del agua por tramos de fila es la entera (%d comparadas, %d distintas)" % [_img_vistas, _img_mal], _img_vistas > 100 and _img_mal == 0)
	AguaRender.comprobar_atajos = false


var _img_vistas: int = 0
var _img_mal: int = 0


## Avanza `n` fotogramas y, cada 3, compara la imagen de la simulación (por caja y tramos sucios) con la calculada entera.
func _mirando(sim: AguaSim3D, n: int) -> void:
	for k in n:
		await avanzar(1)
		if k % 3 == 0:
			_img_vistas += 1
			if sim.imagen().get_data() != sim._datos_imagen_entera().to_byte_array():
				_img_mal += 1


func _centro(sim: AguaSim3D, i: int) -> Vector3:
	return Vector3((float(i % sim.w) + 0.5) * sim.l, 0.0, (float(i / sim.w) + 0.5) * sim.l)
