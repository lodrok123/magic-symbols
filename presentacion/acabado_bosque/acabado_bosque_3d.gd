extends Node
## Acabado visual de serie de los bosques (16/12/2026). Son las mejoras V1–V10 del
## laboratorio de Bosque 01 (commit a7b424b7, laboratorios/BosqueVisual.tscn), que
## ahora monta prueba_test2.gd en todo mapa de estilo «bosque» (interruptor
## `acabado_bosque`). Solo cambia lo que se ve: ni colisiones, ni navegación, ni el
## estado mojado del suelo.
##
##   V1  Base          suelo: hierba con vigor, camino que se funde, ribera húmeda
##   V2  Pulido        sombra de copas en el suelo, huella del camino, playa, cantos
##   V3  Transiciones  verde frío, bordes de tierra irregulares, limo, talud del río
##   V4  Sotobosque    raíces y hojas al pie de los árboles, helechos, flores, juncos
##   V5  Agua          profundidad, corriente y reflejos del río
##   V6  Orilla        perfil de la orilla sin escalones y franja de contacto
##   V7  Río vivo      reflejo verde de las copas, espuma tras los cantos, hojas que bajan
##   V8  Luz           motas de sol entre ramas, sombra fría, borde de luz en las copas
##   V9  Brisa         rachas más vivas, hojas al vuelo y polen
##   V10 Diorama       desenfoque de lente, color sin dominante amarilla y contraste
##   V11 Copas         cada árbol con su giro, tamaño y matiz; interior de la copa más frío
##   V12 Musgo         musgo en lo abrigado y desgaste claro en el camino
##   V13 Atmósfera     bruma baja que se mueve y haces de luz cálida
##   V14 Huellas       los pasos de la jugadora marcan el suelo y aplastan la hierba (12 s)
##   V15 Elementos     los impactos dejan su marca: agua, fuego, hielo, rayo, tierra, viento;
##                     y el suelo mojado, quemado o helado del juego se ve con ese mismo aspecto
## (V11–V15: commit 72fbd2ca del laboratorio; en el laboratorio las huellas y las marcas se
## pintaban con el ratón, aquí las ponen `Jugador3D.pisada` y `Vfx3D.impacto`.)
##
## Cada capa tiene tres interruptores (los mismos que las teclas del laboratorio).
## Las del suelo y la hierba se activan con `capas`; las demás, con su vector.
## Es la misma lógica que el laboratorio: el laboratorio solo le pone botones.

const AguaViva := preload("res://presentacion/acabado_bosque/agua_viva.gd")
const Brisa := preload("res://presentacion/acabado_bosque/brisa.gd")
const Diorama := preload("res://presentacion/acabado_bosque/diorama.gd")
const Luz := preload("res://presentacion/acabado_bosque/luz.gd")
const PerfilRio := preload("res://presentacion/acabado_bosque/perfil_rio.gd")
const Sotobosque := preload("res://presentacion/acabado_bosque/sotobosque.gd")
const Rejilla := preload("res://presentacion/acabado_bosque/rejilla.gd")
const Rastros := preload("res://presentacion/acabado_bosque/rastros.gd")
const ULTIMA := 15

const RES := 10
const PARAM := """
uniform sampler2D lab_mapa : filter_linear, repeat_disable;
uniform vec3 lab_activo = vec3(0.0);
uniform vec3 lab_extra = vec3(0.0);
uniform vec3 lab_v3 = vec3(0.0);
uniform sampler2D lab_base : filter_linear, repeat_disable;
uniform float lab_v4 = 0.0;
uniform float lab_nivel = -100.0;
"""
const SUELO := """
	vec3 lab = texture(lab_mapa, pm_real / (celda * lado)).rgb;
	float pasto = w.r * apaga * lab_activo.x;
	col = mix(col, mix(mt(t,m), col, 0.62) * vec3(1.05,0.93,0.81), pasto * (1.0-lab.r));
	col *= mix(vec3(1.0), vec3(0.84,1.08,0.87), pasto * lab.r);
	float margen = smoothstep(0.04,0.94,lab.g + (r.b-0.5)*0.20);
	col = mix(col, mt(t,m), margen * w.r * apaga * lab_activo.y * 0.82);
"""
const RIBERA := """
	float humedad_lab = lab.b * lab_activo.z * (1.0-w.a);
	col = mix(col, mix(col, mt(t,m), 0.38) * vec3(0.53,0.65,0.63), humedad_lab);
	brillo_ribera *= 1.0 - 0.70 * humedad_lab;
	float copa_lab = texture(lab_mapa,pm_real/(celda*lado)).a * lab_extra.x;
	float sombra_lab = copa_lab * (0.72 + 0.28 * lab.r) * (1.0-w.a);
	col *= mix(vec3(1.0), vec3(0.46,0.64,0.68), sombra_lab);
	float huella_lab = lab_extra.y * w.b * smoothstep(0.4,1.0,lab.g) * apaga;
	col = mix(col, col * vec3(1.09,1.16,1.22),huella_lab);
	float playa_lab = lab_extra.z * smoothstep(0.08,0.85,lab.b) * (1.0-w.a);
	col *= mix(vec3(1.0),vec3(0.76,0.86,0.90),playa_lab);
	// Remansos de verde frío y bordes de tierra irregular, anclados al mundo.
	float verde_lab = lab_v3.x * w.r * apaga * (1.0-margen);
	col *= mix(vec3(1.0),vec3(0.76,0.92,1.18),verde_lab*(0.46+0.54*lab.r));
	float motas_lab = texture(campo,espejo(pm_real/(celda*lado)*11.3)).b;
	vec2 paso_lab = vec2(0.13/lado,0.0);
	vec2 uv_lab = pm_real/(celda*lado);
	float suave_lab = (lab.g*2.0 + texture(lab_mapa,uv_lab+paso_lab).g
		+ texture(lab_mapa,uv_lab-paso_lab).g + texture(lab_mapa,uv_lab+paso_lab.yx).g
		+ texture(lab_mapa,uv_lab-paso_lab.yx).g)/6.0;
	float borde_lab = lab_v3.y * apaga * (1.0-w.a) * (1.0-w.g)
		* smoothstep(0.02,0.68,suave_lab) * (1.0-smoothstep(0.32,1.0,w.b));
	float brotes_lab = smoothstep(0.18,0.86,0.38*motas_lab + 0.62*lab.r);
	col = mix(col, mix(mt(t,m),mh(t,m),brotes_lab),borde_lab*0.26);
	// Arena más cálida al secarse, con una banda de limo en la línea de agua.
	float limo_lab = smoothstep(0.84,1.0,lab.b+(motas_lab-0.5)*0.07);
	col *= mix(vec3(1.0),mix(vec3(1.24,1.08,0.93),vec3(0.75,0.81,0.79),limo_lab),playa_lab*lab_v3.z);
	vec3 base_lab = texture(lab_base,uv_lab).rgb * lab_v4;
	float tronco_lab = smoothstep(0.03,0.82,base_lab.g*(0.62+0.76*motas_lab))*w.r;
	col = mix(col,mt(t,m)*vec3(0.64,0.71,0.52),tronco_lab*0.83);
	col = mix(col,vec3(0.19,0.102,0.046),base_lab.b*w.r*0.68);
	col *= mix(vec3(1.0),vec3(0.42,0.46,0.48),base_lab.r);
	float arena_mojada = (1.0-smoothstep(lab_nivel-0.02,lab_nivel+0.10,pm.y))*playa_lab;
	col *= mix(vec3(1.0),vec3(0.57,0.77,0.83),arena_mojada);
	col *= iluminacion_v8(pm_real);
"""
const HIERBA := """
	vec3 lab = textureLod(lab_mapa, uv_e, 0.0).rgb;
	float vigor = mix(1.0, mix(0.42,1.18,lab.r), lab_activo.x);
	vigor *= (1.0-lab.g*lab_activo.y*0.8)*(1.0-lab.b*lab_activo.z*0.65);
	VERTEX *= vigor;
	tinte *= mix(vec3(1.0),mix(vec3(1.16,0.93,0.68),vec3(0.87,1.06,0.91),lab.r),lab_activo.x);
	tinte *= mix(vec3(1.0),vec3(0.53,0.69,0.73),lab_extra.x*textureLod(lab_mapa,uv_e,0.0).a);
	tinte *= mix(vec3(1.0),vec3(0.79,0.96,1.12),lab_v3.x);
	vec3 sotobosque = textureLod(lab_base,uv_e,0.0).rgb*lab_v4;
	VERTEX *= 1.0-0.8*sotobosque.g;
	tinte *= iluminacion_v8(origen.xz);
	tinte *= 1.0-0.38*sotobosque.r;
"""

## --- Estado. De serie, todo encendido (V15 con todos sus interruptores). ---
var version := ULTIMA         ## 0 = original … 15 = elementos (el laboratorio la recorre con V)
var despues := true           ## false = como antes del acabado (A/B del laboratorio)
var capas := Vector3.ONE      ## V1–V4: hierba, camino, ribera
var efectos := Vector3.ONE    ## V5: profundidad, corriente, reflejos
var detalle := Vector3.ONE    ## V7: reflejo verde, espuma, hojas
var iluminacion := Vector3.ONE    ## V8: luz, sombra, copas
var aire := Vector3.ONE       ## V9: ráfagas, hojas al vuelo, polen
var lente := Vector3.ONE      ## V10: enfoque, color, contraste
## Tiempo congelado para fotos comparables (−1 = tiempo real).
var instante_fijo := -1.0
## Capa de lienzo del diorama: 0 en el juego (el HUD encima); el laboratorio usa otra.
var capa_diorama := 0
## Distancia fija de enfoque (−1 = medirla cada fotograma desde la cámara).
var enfoque_fijo := -1.0

var bosque
var materiales: Array[ShaderMaterial] = []
var superficies: Array[ShaderMaterial] = []
var diorama = Diorama.new()
var brisa = Brisa.new()
var luz = Luz.new()
var viva = AguaViva.new()
var vegetacion = Sotobosque.new()
var rastros = Rastros.new()
## true: las huellas y las marcas las ponen la jugadora y los hechizos (el laboratorio, el ratón).
var marcas_del_juego := true
var _jugador_oido: Node = null
var _impactos_oidos := false
var costa_previa: Mesh
var costa_curva: Mesh
var talud: ShaderMaterial
var cantos: MultiMeshInstance3D
var reloj := 2.75
var listo := false
## true al terminar el montaje, salga bien o no (el velo de carga lo espera).
var hecho := false
var _tilt_antes := false
var _vinetas: Array[CanvasLayer] = []
## Milisegundos que tardó en montarse (para medir la carga).
var ms_montaje := 0


## Lo monta prueba_test2.gd al final de su _ready (`acabado_bosque`).
func _ready() -> void:
	if bosque == null:
		bosque = get_parent()
	call_deferred("_montar")


func _montar() -> void:
	if not is_instance_valid(bosque) or bosque._camara == null:
		hecho = true
		return
	var t0 := Time.get_ticks_msec()
	var marcas := []
	# Lo que lee la escena o el servidor de render, aquí; el ruido del mapa y las
	# manchas de los árboles (segundos en un mapa grande), en un hilo que arranca en
	# cuanto el nivel termina su _ready, mientras el velo de «Preparando efectos» está puesto.
	var n: int = bosque._lado * RES
	var sombra: Image = bosque._generar_manta_bosque().get_image()
	sombra.convert(Image.FORMAT_R8)
	sombra.resize(n, n, Image.INTERPOLATE_BILINEAR)
	var puntos := _puntos_costa()
	var principal := Time.get_ticks_msec() - t0
	# Dos tareas a la vez: no comparten datos (mapa del suelo / manchas de los árboles).
	_tareas = [WorkerThreadPool.add_task(_calcular_mapa.bind(sombra.get_data(), puntos), false, "Acabado de bosque: mapa"),
		WorkerThreadPool.add_task(_calcular_arboles, false, "Acabado de bosque: árboles")]
	# Y al menos dos fotogramas: el río recibe su material en los primeros.
	var fotogramas := 0
	while not _tareas.is_empty() and (fotogramas < 2 or not _tareas.all(func(t: int): return WorkerThreadPool.is_task_completed(t))):
		await get_tree().process_frame
		fotogramas += 1
	if _tareas.is_empty():
		return          # el nivel se fue mientras tanto (_exit_tree ya esperó a los hilos)
	_esperar_tareas()
	if not is_instance_valid(bosque) or not is_inside_tree():
		return
	marcas.append("hilos %d y %d" % [_ms_mapa, _ms_arboles])
	_antes_de_preparar()
	t0 = Time.get_ticks_msec()
	var mapa := ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, _bytes_mapa))
	cantos = MultiMeshInstance3D.new()
	if not puntos.is_empty():
		_agrupar_cantos(puntos)
	bosque.add_child(cantos)
	marcas.append("mapa %d" % (Time.get_ticks_msec() - t0))
	bosque.add_child(diorama)
	diorama.preparar(bosque._camara, capa_diorama)
	bosque.add_child(brisa)
	brisa.preparar(bosque)
	if bosque._sol != null:
		luz.preparar(bosque, mapa, instante_fijo >= 0.0)
	else:
		luz.preparar_ruido()
	diorama.acabado.set_shader_parameter("ramas", luz.ruido)
	diorama.acabado.set_shader_parameter("copas", mapa)
	diorama.acabado.set_shader_parameter("ancho_mundo", float(bosque._lado) * bosque.S)
	diorama.acabado.set_shader_parameter("fase_fija", instante_fijo)
	marcas.append("brisa+luz %d" % (Time.get_ticks_msec() - t0))
	viva.preparar(bosque, cantos)
	marcas.append("río vivo %d" % (Time.get_ticks_msec() - t0))
	_preparar_agua(mapa)
	marcas.append("agua %d" % (Time.get_ticks_msec() - t0))
	bosque.add_child(vegetacion)
	vegetacion.terminar(mapa.get_image())
	marcas.append("sotobosque %d" % (Time.get_ticks_msec() - t0))
	_preparar_talud()
	if bosque._orilla_natural != null and bosque._agua_render != null:
		costa_previa = bosque._orilla_natural.mesh
		costa_curva = PerfilRio.new().construir(costa_previa, bosque.ALTO_AGUA, bosque._agua_render.bajada_lamina)
	if bosque._mat_suelo != null:
		_adaptar(bosque._mat_suelo, "void fragment()", "vec3 col = mh(t, m) * w.r + mc(t, m) * w.g", mapa)
	if bosque._hierba != null:
		for mat in [bosque._hierba._mat_matojo, bosque._hierba._mat_tarjeta]:
			if mat != null:
				_adaptar(mat, "void vertex()", "vec2 uv_e = origen.xz / (celda * lado);", mapa)
	for capa in bosque.find_children("Vineta3D", "CanvasLayer", false, false):
		_vinetas.append(capa)
	if bosque.get("_tilt") != null:
		_tilt_antes = bosque._tilt.encendido
	ms_montaje = principal + Time.get_ticks_msec() - t0
	print("Acabado de bosque V%d: %d ms en el hilo principal (%s), %d materiales de suelo/hierba, %d de agua, %d copas" % [version, ms_montaje, ", ".join(marcas), materiales.size(), superficies.size(), luz.copas.size()])
	listo = true
	hecho = true
	aplicar()
	# V8 en el juego: el ciclo de día reescribe el sol y el ambiente después de los _process
	# de los nodos; la luz se corrige justo antes de dibujar cada fotograma.
	if luz.sol != null and not RenderingServer.frame_pre_draw.is_connected(luz.seguir):
		RenderingServer.frame_pre_draw.connect(luz.seguir)


## Para el laboratorio (pausa y quita el HUD justo antes de preparar).
func _antes_de_preparar() -> void:
	pass


## Pone en los materiales lo que digan `version`, `despues` y los interruptores.
func aplicar() -> void:
	if not listo:
		return
	var activas := capas if despues else Vector3.ZERO
	var etapa := version if despues else 0
	var lente_activa := lente if etapa >= 10 else Vector3.ZERO
	diorama.aplicar(lente_activa, etapa >= 13)
	if etapa >= 13:
		diorama.enfocar(_enfoque())
	for copa in luz.copas:
		copa.set_shader_parameter("copa_v11", 1.0 if etapa >= 11 else 0.0)
	rastros.actualizar(etapa)
	# El diorama sustituye al tilt-shift y a la viñeta (el laboratorio los quitaba).
	var sustituye := lente_activa != Vector3.ZERO
	if bosque.get("_tilt") != null:
		bosque._tilt.encendido = false if sustituye else _tilt_antes
	for capa in _vinetas:
		capa.visible = not sustituye
	brisa.aplicar(aire if despues and version >= 9 else Vector3.ZERO, instante_fijo)
	if luz.sol != null:
		luz.aplicar(iluminacion if despues and version >= 8 else Vector3.ZERO)
	var perfil := version >= 6 and activas.z > 0.0 and costa_curva != null
	if costa_curva != null:
		bosque._orilla_natural.mesh = costa_curva if perfil else costa_previa
		cantos.position.y = -0.055 if perfil else 0.0
		if bosque._orilla_cantos != null:
			bosque._orilla_cantos.position.y = -0.055 if perfil else 0.0
	for mat in materiales:
		mat.set_shader_parameter("lab_nivel", bosque.ALTO_AGUA - bosque._agua_render.bajada_lamina if perfil else -100.0)
		mat.set_shader_parameter("lab_activo", activas)
		mat.set_shader_parameter("lab_extra", activas if version >= 2 else Vector3.ZERO)
		mat.set_shader_parameter("lab_v3", activas if version >= 3 else Vector3.ZERO)
		mat.set_shader_parameter("lab_v4", activas.x if version >= 4 else 0.0)
	vegetacion.visible = version >= 4 and activas.x > 0
	var v5 := despues and version >= 5 and not superficies.is_empty()
	for mat in superficies:
		mat.set_shader_parameter("capas_v7", detalle if despues and version >= 7 else Vector3.ZERO)
		_poner_hojas(mat, viva.posiciones(reloj))
		mat.set_shader_parameter("contacto_v6", 1.0 if perfil else 0.0)
		mat.set_shader_parameter("efectos_lab", efectos if v5 else Vector3.ZERO)
	cantos.visible = version >= 2 and activas.z > 0.0
	if talud != null:
		bosque._orilla_natural.set_surface_override_material(1, talud if version >= 3 and activas.z > 0 else null)


func _process(delta: float) -> void:
	if not listo:
		return
	if instante_fijo < 0.0 and version >= 7 and despues and detalle.z > 0.0 and not superficies.is_empty():
		reloj += delta
		var posiciones: PackedVector4Array = viva.posiciones(reloj)
		for mat in superficies:
			_poner_hojas(mat, posiciones)
	if despues and version >= 10 and (lente.x > 0.0 or version >= 13):
		diorama.enfocar(_enfoque())
	if despues and version >= 14:
		if marcas_del_juego:
			_oir_juego()
		if instante_fijo < 0.0:
			rastros.tiempo += delta
		rastros.actualizar(version)


func _enfoque() -> float:
	return enfoque_fijo if enfoque_fijo >= 0.0 else _distancia_suelo()


## V14/V15 en el juego: los pasos de la jugadora y los impactos de los hechizos. La jugadora
## (Jugador3D) la crea el Juego después de la maqueta: se busca hasta encontrarla.
func _oir_juego() -> void:
	if not is_instance_valid(_jugador_oido):
		_jugador_oido = bosque.get_node_or_null("Jugador3D")
		if _jugador_oido != null and _jugador_oido.has_signal("pisada"):
			_jugador_oido.pisada.connect(_al_pisar)
		else:
			_jugador_oido = null
	if not _impactos_oidos and bosque.has_signal("impacto_suelo"):
		# Todo hechizo que llega al suelo pasa por la maqueta (_al_impactar), sea proyectil, flecha o toque.
		bosque.impacto_suelo.connect(_al_impacto)
		_impactos_oidos = true


func _al_pisar(lado: int, punto: Vector3, _correr: bool, _superficie: String) -> void:
	if despues and version >= 14:
		rastros.pisar(Vector2(punto.x, punto.z), lado)


## Solo lo que pasa cerca de la jugadora (lo que se ve): los hechizos persistentes de otras
## zonas del mapa marcan su casilla cada segundo y mantendrían vivas las marcas sin fin.
const RADIO_MARCAS := 16.0

func _al_impacto(elemento: String, punto: Vector3) -> void:
	if not (despues and version >= 15):
		return
	if is_instance_valid(_jugador_oido) and Vector2(punto.x, punto.z).distance_to(Vector2(_jugador_oido.global_position.x, _jugador_oido.global_position.z)) > RADIO_MARCAS:
		return
	var tenue: bool = elemento == "fuego" and bosque.has_method("hierba_empapada") and bosque.hierba_empapada(punto)
	rastros.impacto(Vector2(punto.x, punto.z), elemento, 10.45 if tenue else 0.0)


## De la cámara al suelo del centro de la pantalla, a lo largo del eje óptico.
func _distancia_suelo() -> float:
	var cam: Camera3D = bosque._camara
	var eje := -cam.global_basis.z
	if absf(eje.y) < 0.01:
		return 40.0
	return clampf((bosque.ALTO - cam.global_position.y) / eje.y, 1.0, 400.0)


func _poner_hojas(mat: ShaderMaterial, posiciones: PackedVector4Array) -> void:
	for i in posiciones.size():
		mat.set_shader_parameter("h%d_v7" % i, posiciones[i])


# El río usa dos materiales de instancia, uno para el interior y otro para
# las regiones de orilla. No modificar los recursos de shader compartidos.
func _preparar_agua(mapa: Texture2D) -> void:
	var rio = bosque._agua_render
	if rio == null or rio.material_override == null:
		return
	_adaptar_agua(rio.material_override, mapa)
	if rio.get("_material_redondo") != null:
		_adaptar_agua(rio._material_redondo, mapa)


func _adaptar_agua(mat: ShaderMaterial, mapa: Texture2D) -> void:
	var codigo := mat.shader.code
	for archivo in ["agua_fragmento", "agua_fragmento_orilla"]:
		var ruta := "res://presentacion/elementos/%s.gdshaderinc" % archivo
		var incluir := '#include "%s"' % ruta
		if codigo.contains(incluir):
			codigo = codigo.replace(incluir, (load(ruta) as ShaderInclude).code)
	var marca := "float pf = max(vprof_f, 0.0);" if codigo.contains("float pf = max(vprof_f") else "float pf = max(v_prof, 0.0);"
	if not codigo.contains(marca) or not codigo.contains("v_spec = mix(filtro_espec, 1.0, hielo);"):
		push_warning("Acabado de bosque: no se reconoce el filtro del agua; el río queda como estaba")
		return
	var sh := Shader.new()
	codigo = codigo.replace("void fragment() {", """
		uniform sampler2D costa_lab : filter_linear, repeat_disable;
		uniform float ancho_lab;
		uniform vec3 efectos_lab = vec3(1.0);
		uniform float contacto_v6 = 0.0;
		""" + AguaViva.PARAM + luz.codigo() + Rastros.PARAM + """
		void fragment() {
	""")
	codigo = codigo.replace(marca, marca + """
			vec4 costa_v5 = texture(costa_lab,pm.xz/ancho_lab);
			float agua_v5 = (1.0-hielo)*(1.0-cauce_f)*smoothstep(0.01,0.12,pf);
			float margen_v5 = smoothstep(0.12,0.99,costa_v5.b);
			float hondo_v5 = smoothstep(0.18,0.85,pf)*(1.0-margen_v5);
			float sombra_v5 = smoothstep(0.05,0.88,costa_v5.a);
			pf *= mix(1.0,1.0+0.20*hondo_v5-0.58*margen_v5,efectos_lab.x*agua_v5);
	""")
	var final_filtro := "v_spec = mix(filtro_espec, 1.0, hielo);"
	codigo = codigo.replace(final_filtro, final_filtro + """
			float tinte_v5 = efectos_lab.x*agua_v5*(1.0-a_x);
			vec3 color_v5 = mix(vec3(0.82,0.92,0.96),vec3(0.99,1.12,0.96),margen_v5);
			EMISSION *= mix(vec3(1.0),color_v5,tinte_v5);
			EMISSION += vec3(0.025,0.105,0.06)*margen_v5*tinte_v5;
			// El ruido avanza con las dos fases de la corriente del río.
			float remolino_v5 = mix(ruido((pm.xz-dir*avance*fase1)*3.1),
				ruido((pm.xz-dir*avance*fase0)*3.1),peso0);
			float orla_v5 = smoothstep(0.88,0.994,costa_v5.b+0.09*(remolino_v5-0.5));
			float hilo_v5 = orla_v5*smoothstep(0.35,0.76,remolino_v5);
			// Una franja discontinua en la zona de contacto, siguiendo las olas.
			float roce_v6 = smoothstep(0.953,0.999,costa_v5.b+0.06*(remolino_v5-0.5));
			hilo_v5 += contacto_v6 * roce_v6 * smoothstep(0.31,0.70,remolino_v5)*0.82;
			float estela_v5 = franjas*(1.0-margen_v5)*0.065;
			EMISSION += vec3(0.68,0.98,0.93)*(0.23*hilo_v5+estela_v5)*efectos_lab.y*agua_v5*(1.0-a_x);
			float luz_v5 = efectos_lab.z*agua_v5;
			EMISSION *= 1.0-0.26*luz_v5*sombra_v5;
			EMISSION -= c_fx*(1.0-a_x)*luz_v5*(0.35+0.34*sombra_v5);
			v_spec *= 1.0-luz_v5*(0.46+0.40*sombra_v5);
			""" + AguaViva.EFECTOS + Rastros.AGUA + """
			EMISSION *= mix(vec3(1.0),iluminacion_v8(pm.xz),0.66*agua_v5);

	""")
	codigo = codigo.replace("v_dest = d_dest.w;", "v_dest = d_dest.w*(1.0-efectos_lab.z*(1.0-hielo)*(0.34+0.54*texture(costa_lab,pm.xz/ancho_lab).a));")
	if instante_fijo >= 0.0:
		codigo = codigo.replace("TIME", "(%s)" % instante_fijo)
	sh.code = codigo
	mat.shader = sh
	mat.set_shader_parameter("costa_lab", mapa)
	mat.set_shader_parameter("ancho_lab", float(bosque._lado) * bosque.S)
	mat.set_shader_parameter("roca_v7", viva.piedras)
	mat.set_shader_parameter("region_v7", viva.zona)
	luz.enlazar(mat)
	rastros.enlazar(mat)
	superficies.append(mat)


func _preparar_talud() -> void:
	var costa: MeshInstance3D = bosque._orilla_natural
	if costa == null or costa.mesh == null or costa.mesh.get_surface_count() < 2:
		return
	var base := costa.get_active_material(1) as ShaderMaterial
	if base == null or base != bosque._mat_lecho_agua:
		return
	# Solo se modifica la cara sumergida de la ribera, nunca el fondo del río.
	talud = base.duplicate()
	var shader := Shader.new()
	shader.code = base.shader.code.replace("void fragment()", "uniform float nivel_lab;\nvoid fragment()").replace("ALBEDO = col * brillo;", """
		float franja_lab = smoothstep(nivel_lab-0.26,nivel_lab,v_pos.y);
		ALBEDO = col * brillo * mix(vec3(1.0),vec3(0.36,0.44,0.45),franja_lab);
	""")
	talud.shader = shader
	talud.set_shader_parameter("nivel_lab", bosque.ALTO_AGUA)


func _adaptar(mat: ShaderMaterial, cabecera: String, marca: String, mapa: Texture2D) -> void:
	var codigo := mat.shader.code
	var pos := codigo.find(marca)
	if pos < 0 or not codigo.contains(cabecera):
		push_warning("Acabado de bosque: el shader ha cambiado (falta «%s»); ese material queda como estaba" % marca)
		return
	var fin := codigo.find(";", pos) + 1
	var nuevo := Shader.new()
	nuevo.code = codigo.insert(fin, SUELO if mat == bosque._mat_suelo else HIERBA + Rastros.HIERBA).replace(cabecera, PARAM + luz.codigo() + Rastros.PARAM + cabecera)
	if mat == bosque._mat_suelo:
		nuevo.code = nuevo.code.replace("ALBEDO = col * brillo", RIBERA + Rastros.SUELO + "ALBEDO = col * brillo")
		nuevo.code = nuevo.code.replace("NORMAL_MAP_DEPTH = fuerza * 2.2;", """
		NORMAL_MAP_DEPTH = fuerza * 2.2 * (1.0-0.76*huella_lab) * (1.0-0.64*playa_lab);
		ROUGHNESS = mix(ROUGHNESS, 0.94, playa_lab*0.91);
		ROUGHNESS = mix(ROUGHNESS,0.97,lab_v3.z*smoothstep(0.02,0.3,lab.b)*(1.0-w.a));
		NORMAL_MAP_DEPTH *= 1.0 - 0.46*borde_lab;
		ROUGHNESS = mix(ROUGHNESS,0.67,max(f15.agua,f15.hielo));
		NORMAL_MAP_DEPTH *= 1.0-0.72*max(f15.agua,f15.hielo);
		NORMAL_MAP_DEPTH *= 1.0-0.64*f15.pisada;
		""")
	mat.shader = nuevo
	mat.set_shader_parameter("lab_mapa", mapa)
	mat.set_shader_parameter("lab_base", vegetacion.mapa)
	luz.enlazar(mat)
	rastros.enlazar(mat)
	materiales.append(mat)


## Puntos de la línea de agua de la playa (en casillas). Lee la malla: hilo principal.
func _puntos_costa() -> Dictionary:
	var puntos := {}
	var costa: MeshInstance3D = bosque._orilla_natural
	if costa != null and costa.mesh != null:
		for p: Vector3 in costa.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if absf(p.y - (bosque.ALTO_AGUA - 0.012)) < 0.001:
				puntos[Vector2(p.x, p.z) / bosque.S] = true
	return puntos


var _bytes_mapa := PackedByteArray()
var _ms_mapa := 0
var _ms_arboles := 0
var _tareas: Array[int] = []


func _exit_tree() -> void:
	# Si se cambia de nivel con los hilos en marcha, esperarlos: escriben en este nodo.
	_esperar_tareas()
	if RenderingServer.frame_pre_draw.is_connected(luz.seguir):
		RenderingServer.frame_pre_draw.disconnect(luz.seguir)


func _esperar_tareas() -> void:
	for t in _tareas:
		WorkerThreadPool.wait_for_task_completion(t)
	_tareas.clear()


## En un hilo: el mapa del suelo.
func _calcular_mapa(copas: PackedByteArray, puntos: Dictionary) -> void:
	var t0 := Time.get_ticks_msec()
	_bytes_mapa = _mapa(copas, puntos)
	_ms_mapa = Time.get_ticks_msec() - t0


## En otro hilo: las manchas y hojas de los árboles del sotobosque.
func _calcular_arboles() -> void:
	var t0 := Time.get_ticks_msec()
	vegetacion.pintar_arboles(bosque)
	_ms_arboles = Time.get_ticks_msec() - t0


# R vigor vegetal, G sendero, B línea de agua, A cobertura de copas (bytes RGBA).
func _mapa(copas: PackedByteArray, puntos: Dictionary) -> PackedByteArray:
	var n: int = bosque._lado * RES
	# El mismo ruido que `_vruido(p, 217)` y `_vruido(p, 419)`, leído de rejillas
	# precalculadas y escrito en bytes: el laboratorio pintaba píxel a píxel.
	var w1: int = ceili(bosque._lado * 0.72) + 2
	var w2: int = ceili(bosque._lado * 2.7) + 2
	var t1: PackedFloat64Array = bosque._rejilla_azar(w1, 217)
	var t2: PackedFloat64Array = bosque._rejilla_azar(w2, 419)
	var datos := PackedByteArray()
	datos.resize(n * n * 4)
	var i := 0
	for y in n:
		for x in n:
			var p := (Vector2(x, y) + Vector2.ONE * 0.5) / RES
			var v: float = bosque._vruido_t(p * 0.72, t1, w1) * 0.73 + bosque._vruido_t(p * 2.7, t2, w2) * 0.27
			var vigor := clampf((v - 0.27) / 0.44, 0.0, 1.0)
			datos[i] = int(vigor * vigor * (3.0 - 2.0 * vigor) * 255.0)     # trunca, como set_pixel en RGBA8
			datos[i + 3] = copas[y * n + x]
			i += 4
	for y in bosque._lado:
		for x in bosque._lado:
			if bosque._letra(Vector2i(x, y)) == "g":
				_extender(datos, n, Rect2(x, y, 1, 1), 0.53, 1)
	for p: Vector2 in puntos:
		_extender(datos, n, Rect2(p, Vector2.ZERO), 0.83, 2)
	return datos


# Muestrea la malla de playa para apoyar cada grupo en el borde real.
func _agrupar_cantos(puntos: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 731
	var centros := {}          # rejilla de 1,35 u (antes una lista recorrida entera)
	var piezas: Array[Transform3D] = []
	for p: Vector2 in puntos:
		var centro: Vector2 = p * bosque.S
		if rng.randf() > 0.22:
			continue
		if Rejilla.cerca(centros, Vector3(centro.x, 0.0, centro.y), 1.35):
			continue
		Rejilla.poner(centros, Vector3(centro.x, 0.0, centro.y), 1.35)
		var giro := rng.randf() * TAU
		var tam := rng.randf_range(0.20, 0.36)
		for i in 3:
			var escala := tam * [1.0, 0.61, 0.39][i] as float
			var punto := centro + Vector2.from_angle(giro + i * 2.15) * tam * (0.0 if i == 0 else 0.72)
			var pos := Vector3(punto.x, bosque.ALTO_AGUA + escala * 0.08, punto.y)
			var base := Basis(Vector3.UP, rng.randf() * TAU).scaled_local(Vector3(escala, escala * 0.62, escala * 0.79))
			piezas.append(Transform3D(base, pos))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = BordePiedras3D._malla_canto(true)
	mm.instance_count = piezas.size()
	for i in piezas.size():
		mm.set_instance_transform(i, piezas[i])
		mm.set_instance_color(i, Color("605b52").lerp(Color("ac9976"), rng.randf()))
	cantos.multimesh = mm



## Sobre los bytes RGBA del mapa (antes get/set_pixel: el mismo resultado, más rápido).
func _extender(datos: PackedByteArray, n: int, zona: Rect2, radio: float, canal: int) -> void:
	var limites := Rect2i((zona.position * RES).floor(), zona.size * RES)
	limites = limites.grow(ceili(radio * RES) + 1).intersection(Rect2i(0, 0, n, n))
	for y in range(limites.position.y, limites.end.y):
		for x in range(limites.position.x, limites.end.x):
			var p := (Vector2(x, y) + Vector2.ONE * 0.5) / RES
			var d := p.distance_to(p.clamp(zona.position, zona.end))
			var k := (y * n + x) * 4
			var ancho := radio * (0.78 + 0.44 * datos[k] / 255.0)
			if d >= ancho:
				continue
			var t := d / ancho
			var valor := int((1.0 - t * t * (3.0 - 2.0 * t)) * 255.0)
			if valor > datos[k + canal]:
				datos[k + canal] = valor
