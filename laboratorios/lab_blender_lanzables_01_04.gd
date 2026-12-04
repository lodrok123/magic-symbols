extends "res://laboratorios/lab_referencias_lanzables.gd"
const CUATRO = preload("res://laboratorios/muestra_blender_01_04.gd")
var sonido_activo: bool = false
var anterior_audio: float = -1


func configuracion() -> Dictionary:
	return {"script":CUATRO,"ids":CUATRO.IDS_REF,"nombres":CUATRO.NOMBRES_REF,"notas":CUATRO.NOTAS_REF,
		"titulo":"LANZABLES 01–04 · BLENDER → GODOT",
		"subtitulo":"Mallas y animaciones de Blender · Espacio pausa · R reinicia · S activa audio de hielo",
		"estado":"Muestra desde Blender · pendiente de aprobación"}


func poner_tiempo(t: float) -> void:
	super.poner_tiempo(t)
	if sonido_activo and not capturando:
		if t<anterior_audio:anterior_audio=-1
		if anterior_audio<0.75 and t>=0.75:sonar("oga_congelar_1.wav",-8)
		if anterior_audio<3.15 and t>=3.15:sonar("hielo_quiebra.wav",-9)
	anterior_audio=t


func sonar(archivo: String, db: float) -> void:
	var p := AudioStreamPlayer.new()
	p.stream=load("res://audio/"+archivo)
	p.volume_db=db
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func _unhandled_key_input(event: InputEvent) -> void:
	super._unhandled_key_input(event)
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_S:
		sonido_activo=not sonido_activo
