extends "res://presentacion/elementos/agua_base_3d.gd"
## Adaptación local: conserva lectura, regiones, orillas, hielo y cascadas.
## Sólo esta escena solicita el acabado del ensayo. La fábrica global no cambia.
const ModeloRef=preload("res://laboratorios/agua_efecto_referencia/modelo.gd")
const EspumaRef=preload("res://laboratorios/agua_efecto_referencia/espuma.gd")
const INC_FRAGMENTO='\n#include "res://presentacion/elementos/agua_fragmento_orilla.gdshaderinc"'
static var shader_ref: Shader
static var mapas_ref: Array=[]
var modelo=ModeloRef.new()
var efecto: bool=true
var microdetalle: bool=true
var perfil_ref: int=0
var espuma_ref: Node
var listo_ref: bool=false

func _init() -> void:
	acabado_c = false      # 3/12: el modo C de este nivel lo lleva `poner_modo` (A/B/C); el acabado C global de AguaRender3D no se mete aquí

static func crear_shader() -> Shader:
	if shader_ref!=null:return shader_ref
	# Reutiliza el vértice oficial en disco, sin mantener una copia del núcleo
	# de la orilla. Si cambia este contrato, falla la prueba de sus tres marcas.
	var codigo:String=SH_ORILLA_GPU.code
	if not marcas_validas(codigo):
		push_error("Ha cambiado la geometría de orilla: revisar agua_jugable.gd")
		return SH_ORILLA_GPU
	codigo=codigo.replace('void vertex() {','#include "res://laboratorios/agua_efecto_referencia/olas_jugable.gdshaderinc"\nvoid vertex() {')
	codigo=codigo.replace('v_pos = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;', 'vec3 ro=ref_ola(wp)*smoothstep(0.02,0.16,prof_p)*smoothstep(0.0,0.35,campo.x)*(1.0-hielo);\n\tVERTEX.y+=ro.x;\n\tv_grad+=ro.yz;\n\tv_grad0+=ro.yz;\n\tv_pos = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;')
	codigo=codigo.replace('v_alt = altura;','v_alt = altura+ro.x;')
	codigo=codigo.replace(INC_FRAGMENTO,'\n#include "res://laboratorios/agua_efecto_referencia/fragmento_jugable.gdshaderinc"')
	shader_ref=Shader.new()
	shader_ref.code=codigo
	return shader_ref

static func marcas_validas(codigo:String) -> bool:
	return codigo.count(INC_FRAGMENTO)==1 and codigo.count('v_pos = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;')==1 and codigo.count('v_alt = altura;')==1

func enlazar(p_sim:AguaSim3D) -> void:
	super.enlazar(p_sim)
	if _material_redondo==null:return
	if mapas_ref.is_empty():mapas_ref=[ModeloRef.crear_normal(7541,256),ModeloRef.crear_normal(3197,256)]
	if espuma_ref==null:
		espuma_ref=EspumaRef.new()
		add_child(espuma_ref)
	_material_redondo.set_shader_parameter("ref_micro_a",mapas_ref[0])
	_material_redondo.set_shader_parameter("ref_micro_b",mapas_ref[1])
	_material_redondo.set_shader_parameter("ref_mundo",Vector2(sim.ancho,sim.alto)*sim.lado_casilla)
	listo_ref=true
	poner_perfil(perfil_ref)
	poner_efecto(efecto)

func _process(delta:float) -> void:
	super._process(delta)
	if not listo_ref:return
	modelo.tiempo+=delta
	_material_redondo.set_shader_parameter("ref_reloj",modelo.tiempo)
	_material_redondo.set_shader_parameter("ref_espuma",espuma_ref.textura())

func poner_efecto(si:bool) -> void:
	efecto=si
	if _material_redondo!=null:
		_material_redondo.shader=crear_shader() if si and _gpu() else (SH_ORILLA_GPU if _gpu() else SH_REDONDO)
	_aplicar_c(false)
	modo=1 if si else 0

## 3/12/2026 (Pablo: «Sí, monta el C»; docs/REVISION_AGUA_JUGABLE_2026-12-03.md). MODO: 0 = A (agua oficial), 1 = B (este ensayo),
## 2 = C (agua oficial + presentacion/elementos/agua_acabado_c.gdshaderinc: micro-normales de B para chispas con sol virtual, sin el
## especular ancho de A, agua somera visible y lecho teñido). C usa el shader oficial: solo se encienden sus uniformes c_*.
## C_ESPEC (0) y C_DESTELLOS (0,35) son ahora los de AguaRender3D (el acabado C pasó al agua oficial el 3/12); aquí se usan los mismos.
var modo: int = 1

func poner_modo(m:int) -> void:
	m=clampi(m,0,2)
	poner_efecto(m==1)
	modo=m
	_aplicar_c(m==2)

func _aplicar_c(si:bool) -> void:
	if not listo_ref:return
	ajustar("c_activo",1.0 if si else 0.0)
	ajustar("c_micro_a",mapas_ref[0])
	ajustar("c_micro_b",mapas_ref[1])
	ajustar("filtro_espec",C_ESPEC if si else FILTRO_ESPECULAR)
	ajustar("destello_fuerza",C_DESTELLOS if si else 1.0)

func poner_micro(si:bool) -> void:
	microdetalle=si
	if _material_redondo!=null:_material_redondo.set_shader_parameter("ref_micro",ModeloRef.perfil(perfil_ref).micro if si else 0.0)

func poner_perfil(id:int) -> void:
	perfil_ref=clampi(id,0,2)
	if _material_redondo==null:return
	var p:Dictionary=ModeloRef.perfil(perfil_ref)
	for k in ["absorcion","tinte","turbidez","rugosidad"]:_material_redondo.set_shader_parameter("ref_"+k,p[k])
	poner_micro(microdetalle)

func huella(p:Vector3,fuerza:float=0.18) -> void:
	if not listo_ref or sim.profundidad_en(p)<0.04 or sim.hielo_en(p)!=-INF:return
	espuma_ref.impacto(Vector2(p.x,p.z)/(Vector2(sim.ancho,sim.alto)*sim.lado_casilla),fuerza,0.005)

func material_efecto() -> ShaderMaterial:
	return _material_redondo
