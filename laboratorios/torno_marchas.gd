extends Node
## 16/12/2026 · Sala de prueba del torno de dos marchas (concepto `torno_marchas`, tanda `fisica_totk`). El embudo abre un caudal limitado al molino;
## el molino tira del torno; E en la palanca cambia de marcha; tierra al torno = cuña. R reinicia.

var puzles: Puzle3D
var torno: TornoMarchas3D
var molino: Node3D
var estado := Label.new()


func _ready() -> void:
	call_deferred("_montar")


func _montar() -> void:
	puzles = Puzle3D.new()
	add_child(puzles)
	puzles.iniciar(get_parent(), "TornoMarchas")
	torno = puzles.pieza("torno").nodo
	molino = puzles.pieza("molino").nodo
	var capa := CanvasLayer.new()
	add_child(capa)
	capa.add_child(estado)
	estado.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)       # todo el ancho, centrado: con CENTER_TOP el texto largo se salía por la izquierda
	estado.position.y = 130         # debajo de la vida y la tinta
	estado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	estado.add_theme_constant_override("outline_size", 6)


func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_R:
		get_tree().reload_current_scene()


func _process(_delta: float) -> void:
	if not is_instance_valid(torno):
		return
	var pista := "Agua al embudo: abre un caudal limitado y el molino gira mientras dura"
	if torno.en_lo_alto:
		pista = "Reja arriba"
	elif torno.tirando and not torno.puede:
		pista = "En rápida el molino no puede con la reja: E en la palanca para la marcha lenta"
	elif torno.puede:
		pista = "Marcha lenta: sube despacio · cuando se acabe el agua, bajará"
	elif torno.subida > 0.0 and not torno.puesta_cuna:
		pista = "Sin agua la reja baja: tierra al engranaje para calzarla"
	elif torno.puesta_cuna and torno.subida < 1.0:
		pista = "Calzada: más agua al embudo y termina"
	estado.text = "TORNO DE DOS MARCHAS   /   marcha %s · fuerza %.0f de %.0f · reja %d %%%s   /   %s\nR reinicia" % [
		"lenta" if torno.lenta else "rápida", torno.fuerza(), torno.pide, roundi(torno.subida * 100.0), " · cuña" if torno.puesta_cuna else "", pista]
