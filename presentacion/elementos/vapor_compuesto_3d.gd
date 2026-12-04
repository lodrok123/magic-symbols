extends Node3D
## Tres variantes del vapor real, con los mismos emisores del juego.
## Cada material modificado es una copia: no toca cachés globales de HumoRegla.
const SUAVE = preload("res://presentacion/elementos/vapor_suave.gdshader")
const Arte = preload("res://presentacion/arte_entorno_3d.gd")
const HumoContacto = preload("res://presentacion/elementos/humo_suave_3d.gd")
const Recursos = preload("res://presentacion/elementos/recursos_elementales.gd")
const Norn = preload("res://presentacion/elementos/norn/materiales.gd")
const EmisionNorn = preload("res://presentacion/elementos/norn/emision_vapor.gd")
const CONTACTO: String = "res://presentacion/elementos/contacto.gdshaderinc"
var variante: int = 2 # 0 hoja, 1 procedural, 2 combinación
var contacto: bool = true
var densidad: float = 0.65


func emitir(pos: Vector3, esc: float = 1.0) -> void:
	if Norn.activo():
		# Cuatro campos como máximo; no crece sin límite al repetir el hechizo.
		if get_child_count()>=4: return
		var nube := EmisionNorn.new()
		add_child(nube)
		nube.position=pos
		nube.preparar(esc)
		return
	# Las partículas antiguas se liberan solas; esta cota también limita los
	# emisores nuevos cuando se pulsa repetidamente el botón de comparación.
	if get_child_count() >= 16:
		return
	if variante != 1:
		var emisor: GPUParticles3D = Arte.vapor_emisor(self, pos, esc, false, 0.4)
		emisor.draw_pass_1 = emisor.draw_pass_1.duplicate()
		emisor.draw_pass_1.material = Recursos.vapor(Recursos.HOJA,densidad if variante==2 else 1.0,contacto)
		if variante == 2:
			emisor.amount = 5
	if variante != 0:
		var e := HumoContacto.new()
		e.materia = HumoRegla.Materia.VAPOR
		e.montar(24 if variante == 2 else 40, {"escala": esc, "arrastre": 1.1, "vida": 1.4})
		e.preparar_contacto(densidad if variante == 2 else 1.0, contacto)
		add_child(e)
		e.global_position = to_global(pos)
		e.set_process(false)
		e.anadir_fuente({"local": Vector3(0, 0.1 * esc, 0), "caja": Vector3(0.35, 0.1, 0.35) * esc, "dir": Vector3.UP, "v": Vector2(1.6, 3.2) * esc, "abanico": 28.0, "ritmo": 30.0 if variante == 2 else 50.0, "temp": HumoRegla.T_SALIDA, "tam_k": 1.0, "dura": 0.5})
		e.cerrar()


func avanzar_humos(dt: float) -> void:
	for hijo in get_children():
		if hijo is HumoRegla:
			hijo.avanzar(dt)

func _process(dt: float) -> void:
	avanzar_humos(dt)
