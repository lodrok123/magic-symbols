extends "res://herramientas/escenario_base.gd"
## Fotos de «DÉJALA SIN AGUA» (escenas/PruebaLagoCocaSinAgua.tscn, 30/11) con la cámara del juego: lo que tiene que leerse desde la orilla.
## NECESITA VENTANA:
##   godot --path . --resolution 1136x644 --script res://herramientas/captura_coca_sin_agua.gd      (deja las fotos en res://docs/capturas/coca_sin_agua)

var _dir: String = "res://docs/capturas/coca_sin_agua"
var co: Coca3D = null
var sa: CocaSinAgua = null


func _foto(archivo: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(_dir.path_join(archivo + ".png"))
	print("foto ", archivo, "  fase ", co.fase, "  ", img.get_size())


func _escenario() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir))
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaLagoCocaSinAgua.tscn", true)
	if maqueta == null:
		return
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	co = z.nodo("coca") as Coca3D
	sa = co.sin_agua
	(jugador as Jugador3D).vida = 1.0e9
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	Coca3D.FASE_2_VIDA = 0.0
	Coca3D.FASE_3_VIDA = 0.0
	Coca3D.BAJO_AGUA_S = 999.0
	Coca3D.ACECHA_S = 999.0
	Coca3D.VARADA_S = 999.0
	CocaSinAgua.CALOR_S = 9999.0
	colocar_jugador(Vector2i(5, 9))
	# 1 · la arena al empezar: tres pozas con su aro y su mojón (faroles apagados) y el caño echando agua
	co._cambiar(Coca3D.Fase.SUMERGIDA)
	await avanzar_s(1.0)
	await _foto("01_arena_fria")
	# 2 · una poza caliente (disco, vapor, farol) y ella asomada por otra
	sa.calentar(Vector2i(2, 6))
	co._salir_por(Vector2i(8, 6), false)
	await avanzar_s(Coca3D.EMERGE_S + 2.0)
	await _foto("02_una_caliente")
	# 3 · una caliente a medio enfriar junto a otra recién calentada: la altura del vapor
	sa.calentar(Vector2i(5, 5))
	sa.calor[Vector2i(2, 6)] = CocaSinAgua.CALOR_S * 0.3
	await avanzar_s(2.5)
	await _foto("03_vapor_segun_calor")
	# 4 · las tres calientes: varada en el bajío, runa encendida
	co._cambiar(Coca3D.Fase.SUMERGIDA)
	for c in sa.pozas:
		sa.calentar(c)
	co._salir_por(Vector2i(4, 6), true)
	await avanzar_s(Coca3D.EMERGE_S + 2.5)
	await _foto("04_tres_calientes_varada")
	# 5 · mezcla: dos tapadas con losa y una caliente
	co._cambiar(Coca3D.Fase.HUNDE)
	await avanzar_s(Coca3D.HUNDE_S + 0.3)
	var a: Array[Vector2i] = [Vector2i(2, 6)]
	var b: Array[Vector2i] = [Vector2i(8, 6)]
	lanzador.levantar_plataforma_tierra(a, 600.0, Terreno3D.alto_suelo)
	lanzador.levantar_plataforma_tierra(b, 600.0, Terreno3D.alto_suelo)
	sa.calentar(Vector2i(5, 5))
	await avanzar_s(2.0)
	await _foto("05_mezcla_tapas_y_calor")
	# 6 · el caño taponado y el lago bajo
	for pl in lanzador._plataformas_tierra.duplicate():
		lanzador._deshacer_plataforma_tierra(pl)
	sa.reiniciar()
	CocaSinAgua.TAPON_S = 40.0
	sa.taponar()
	await avanzar_s(CocaSinAgua.VACIAR_S + 1.0)
	await _foto("06_cano_taponado_lago_seco")
