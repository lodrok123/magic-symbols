extends Control
const Calidad = preload("res://nucleo/calidad_elementos.gd")
const Comparacion = preload("res://laboratorios/elementos_integrados/comparacion.gd")
const Taller = preload("res://laboratorios/elementos_integrados/taller.gd")
var comparacion: Control
var taller: Control
var pestañas: TabContainer

func _ready() -> void:
	Calidad.valores()
	var fondo := ColorRect.new()
	fondo.color=Color("111b27")
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	var columna := VBoxContainer.new()
	columna.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(columna)
	var cabecera := HBoxContainer.new()
	columna.add_child(cabecera)
	var titulo := Label.new()
	titulo.text="  BASE ELEMENTAL · revisión visual  "
	titulo.add_theme_font_size_override("font_size",22)
	cabecera.add_child(titulo)
	var calidad := OptionButton.new()
	for perfil in ["alto","medio","bajo"]: calidad.add_item("Calidad: "+perfil)
	calidad.select(["alto","medio","bajo"].find(Calidad.nombre))
	calidad.item_selected.connect(func(i: int):
		Calidad.elegir(["alto","medio","bajo"][i])
		comparacion.muestras=int(Calidad.valores().gas_muestras)
		comparacion.ui_muestras.select([8,12,16,32].find(comparacion.muestras))
		comparacion.reiniciar()
		taller.reiniciar())
	cabecera.add_child(calidad)
	var detalle := Label.new()
	detalle.text="  Misma física en los tres perfiles · cambios locales, sin guardar partida"
	cabecera.add_child(detalle)
	pestañas=TabContainer.new()
	pestañas.size_flags_vertical=Control.SIZE_EXPAND_FILL
	columna.add_child(pestañas)
	comparacion=Comparacion.new()
	comparacion.name="Agua · vapor · nube · chorro · conjunto"
	pestañas.add_child(comparacion)
	taller=Taller.new()
	taller.name="Materiales · capas · sólidos · jefe · chorro real"
	pestañas.add_child(taller)
	pestañas.tab_changed.connect(_activar)
	_activar(0)

func _activar(i: int) -> void:
	comparacion.process_mode=Node.PROCESS_MODE_INHERIT if i==0 else Node.PROCESS_MODE_DISABLED
	taller.process_mode=Node.PROCESS_MODE_INHERIT if i==1 else Node.PROCESS_MODE_DISABLED
	_vistas(comparacion,i==0)
	_vistas(taller,i==1)

func _vistas(nodo: Node, activa: bool) -> void:
	if nodo is SubViewport: nodo.render_target_update_mode=SubViewport.UPDATE_ALWAYS if activa else SubViewport.UPDATE_DISABLED
	for hijo in nodo.get_children(): _vistas(hijo,activa)
