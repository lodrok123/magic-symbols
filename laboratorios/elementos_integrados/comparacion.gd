extends "res://laboratorios/agua_vapor_completo/laboratorio.gd"
## Usa la base instalada. Los controles A/B y las trayectorias compartidas
## se mantienen para poder comparar con las capturas del primer ensayo.
var espuma_contacto: bool = true
func _ready() -> void:
	muestras=int(preload("res://nucleo/calidad_elementos.gd").valores().gas_muestras)
	tipo_agua=preload("res://presentacion/elementos/agua_base_3d.gd")
	tipo_vapor=preload("res://presentacion/elementos/vapor_compuesto_3d.gd")
	tipo_campo=preload("res://mundo/campo_gas_3d.gd")
	tipo_gas=preload("res://presentacion/elementos/gas_visual_3d.gd")
	tipo_superficie=preload("res://presentacion/elementos/superficie_liquida.gd")
	shader_liquido=preload("res://presentacion/elementos/liquido_volumen.gdshader")
	super._ready()
	ui_muestras.select([8,12,16,32].find(muestras))
	_boton(ui_agua.get_parent(),"Espuma contacto sí / no",func():
		espuma_contacto=not espuma_contacto
		_aplicar_espuma())

func cambiar_modo(valor: int) -> void:
	super.cambiar_modo(valor)
	_aplicar_espuma()

func _aplicar_espuma() -> void:
	for banco in bancos:
		if banco.chorro!=null: banco.chorro.material_override.set_shader_parameter("espuma_contacto",0.28 if espuma_contacto else 0.0)

func _medir() -> void:
	super._medir()
	if bancos.size()>1 and bancos[1].agua!=null and bancos[1].agua.get_script()==tipo_agua:
		var agua: Node = bancos[1].agua
		metricas[1].text += "\nBase instalada · cola %d · fondo %d creados / %d reutilizados" % [agua.gestor.pendientes.size(),agua.fondo.creados,agua.fondo.reutilizados]
		metricas[1].text += "\nCola compartida: último fotograma %.2f ms (se mide aparte del script A/B)" % [agua.gestor.ultimo_us/1000.0]
