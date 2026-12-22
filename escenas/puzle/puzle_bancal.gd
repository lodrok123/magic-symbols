# Puzle3D, capa 2 de 6: BancalPuzle (los bancales de agua y tierra).
extends "res://escenas/puzle/puzle_datos.gd"

class BancalPuzle extends Node3D:
	signal germino
	signal quemado                             ## 13/12: el fuego quemó el tocón vivo (vuelve a estar pendiente)

	const ESCENA_TOCON_SECO: String = "res://arte/piezas/tronco_seco.tscn"
	const ESCENA_TOCON_VIVO: String = "res://arte/piezas/tronco_musgoso.tscn"
	const POP_INICIO: float = 0.78             ## escala con la que aparece el musgoso (de ahí sube a 1 con rebote)
	const POP_DURA: float = 0.4
	## --- modelo=surco: MODELOS. Cambiar solo la ruta (si el .glb existe se usa solo; si no, el provisional). Origen en el centro de la base, Y arriba, el surco/nudo mirando a +X (se gira hacia `dir`). ---
	## TODO modelo Meshy: arte/meshy/piezas/piedra_surco.glb
	const MODELO_PIEDRA_SURCO: String = "res://arte/meshy/piezas/piedra_surco.glb"
	## TODO modelo Meshy: arte/meshy/piezas/nudo_zarcillos_dormido.glb
	const MODELO_NUDO_DORMIDO: String = "res://arte/meshy/piezas/nudo_zarcillos_dormido.glb"
	## TODO modelo Meshy: arte/meshy/piezas/nudo_zarcillos_vivo.glb   (misma geometría que el dormido: el cambio es de malla/textura)
	const MODELO_NUDO_VIVO: String = "res://arte/meshy/piezas/nudo_zarcillos_vivo.glb"
	const PIEDRA_PROVISIONAL: String = "pila_piedra"       ## id de `PiezaPuzle3D.malla_modelo` (la pila del cuenco); sin ella, un cilindro
	const PIEDRA_ESCALA: float = 1.5           ## la pila mide 1,1 → 1,65 u: ~¾ de la casilla (2,3)
	const PIEDRA_DESPLAZA: float = -0.42       ## u del centro de la casilla hacia `dir` (negativo = hacia atrás)
	const NUDO_DESPLAZA: float = 0.85          ## u del centro hacia `dir` a la que está el nudo (junto al borde de la casilla que da al agua); lateralmente va a PuenteRaices3D.NUDO_LATERAL del eje, del lado de la cámara
	## Hueco de la piedra PROVISIONAL (medidas de `pila_piedra` × PIEDRA_ESCALA, las del cuenco de Reactivo3D). Con el modelo de Meshy hay que ajustar estas tres al hueco real.
	const HUECO_Y: float = 0.27 * PIEDRA_ESCALA           ## nivel del agua: ~0,15 u por debajo del labio (0,37 × escala), a la vista un trozo de pared seca
	const HUECO_FONDO_Y: float = 0.17 * PIEDRA_ESCALA
	## TODO piedra Meshy: centro del hueco respecto al origen de la piedra (x, z en unidades de mundo, ejes del mundo: la pila provisional no se gira con `dir`). MEDIDO A OJO en captura: la malla de la pila es irregular
	## y su caja no da el centro del hueco (los salientes laterales la sesgan); con el .glb de Meshy medirlo de su hueco y ajustar aquí junto a HUECO_Y, HUECO_FONDO_Y y HUECO_RADIO.
	const HUECO_CENTRO: Vector2 = Vector2(0.07, -0.07)
	const HUECO_RADIO: float = 0.36 * PIEDRA_ESCALA       ## semieje del contorno del agua (u): la boca del hueco a su nivel
	## TODO piedra Meshy (hueco en forma de ocho redondeado): el contorno es UNA elipse con lóbulos (HUECO_FORMA = proporción de sus semiejes x/z respecto a HUECO_RADIO; HUECO_LOBULOS = amplitud de los
	## lóbulos de 5 y de 9 picos; 0 = círculo liso). Con el ocho de Meshy: o se aproxima con una elipse (HUECO_FORMA ≈ (1.5, 0.8), lóbulos a 0), o hay que tocar `CODIGO_AGUA_HUECO` y `CODIGO_FONDO_HUECO`
	## (`borde`) para dar dos centros/radios. Fondo del hueco: color de la piedra mojada clara y escala respecto a la boca (el hueco se estrecha hacia abajo).
	const HUECO_FORMA: Vector2 = Vector2(1.0, 1.15)
	const HUECO_LOBULOS: Vector2 = Vector2(0.035, 0.02)
	const HUECO_FONDO_ESCALA: float = 0.78
	const HUECO_FONDO_DESPLAZA: Vector2 = Vector2(0.0, -0.1)      ## el fondo, más profundo, se vería corrido hacia la cámara y asomaría fuera del contorno del agua: se compensa hacia atrás (cámara al norte desde el sur)
	## Agua del hueco: LIMPIA, casi transparente, estilizada (como el filtro del río, `agua_render_3d.gd`): orilla casi invisible que pasa con un degradado largo a un tinte turquesa claro y poco denso hacia el centro,
	## sin bandas; deja ver el FONDO (`CODIGO_FONDO_HUECO`, un disco de piedra mojada con guijarros pintados y cáusticas tenues). Las ondas solo se notan en el brillo; al llenarse, un anillo suave que se expande (`pulso`
	## 0 → 1). El tinte no usa la profundidad real (no hay lectura de pantalla): crece con el radio (más hondo hacia el centro).
	const CODIGO_AGUA_HUECO: String = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform vec3 tinte : source_color = vec3(0.24, 0.62, 0.64);
uniform vec3 brillo : source_color = vec3(0.88, 0.97, 0.96);
uniform vec2 salida = vec2(0.0, 1.0);          // hacia dónde sale el surco: una ondulación muy tenue dentro de la superficie
uniform vec2 forma = vec2(1.0, 1.0);
uniform vec2 lob = vec2(0.035, 0.02);
uniform float pulso = 2.0;
uniform float radio = 0.54;
varying vec2 pxz;
void vertex() {
	pxz = VERTEX.xz;
}
void fragment() {
	vec2 p = pxz / radio / forma;
	float r = length(p);
	float a = atan(p.y, p.x);
	float b = 0.9 + lob.x * sin(a * 5.0 + 1.0) + lob.y * sin(a * 9.0 + 2.0);
	if (r > b) { discard; }
	float d = pow(1.0 - smoothstep(0.0, b, r), 1.4);               // 1 en el centro (hondo), 0 en la orilla
	float alpha = 0.09 + 0.09 * d;                                 // mínimo de tinte: lo que se ve por la orilla siempre se lee «bajo el agua»
	vec3 c = tinte;
	float w = sin(p.x * 7.0 + TIME * 0.7) * sin(p.y * 6.0 - TIME * 0.6) * 0.5 + 0.5;
	float blob = smoothstep(0.28, 0.0, length(p - vec2(-0.28, -0.25))) * (0.65 + 0.35 * w);
	c = mix(c, brillo, blob * 0.5);
	alpha += blob * 0.2;
	float rr = r - pulso * b;
	float anillo = exp(-rr * rr * 50.0) * step(pulso, 1.2);
	c = mix(c, brillo, anillo * 0.5);
	alpha += anillo * 0.12;
	float rz = fract(TIME * 0.45);
	float dz = length(p - salida * 0.78) - rz * 0.5;
	alpha += exp(-dz * dz * 120.0) * (1.0 - rz) * 0.05;
	ALBEDO = c;
	ALPHA = clamp(alpha, 0.0, 0.75) * (1.0 - smoothstep(b - 0.05, b, r));
}
"""
	## RAICES (el nudo y el puente "beben" de la pila): el fondo del hueco es un lecho de raices finas entrelazadas (venas de un Voronoi, dos escalas) del mismo verde que el puente, sobre un fondo oscuro; de el suben unas
	## pocas raices de CONEXION (tubos finos de `ZarcilloMalla`) por la pared hasta la boca del surco y siguen junto al hilo de agua hasta el nudo. DORMIDAS (oliva apagado, #7A8450) hasta regar; al llenarse el agua una
	## onda de SAVIA (uniform `savia` 0 -> 1, T_HILO s) las despierta desde el fondo hacia el nudo (primero el fondo, luego los tubos) y al llegar se abre el nudo. Constantes: RAICES_DENSIDAD, N_RAICES_CONEXION, RAIZ_RADIO,
	## RAIZ_SUBIDA (que fraccion del radio del hueco sube por la pared). El contorno se desvanece hacia el oscuro de la pila (sin borde) y el disco es menor que el agua.
	const CODIGO_FONDO_HUECO: String = """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 dormido : source_color = vec3(0.478, 0.518, 0.314);
uniform vec3 vivo : source_color = vec3(0.494, 0.62, 0.271);
uniform vec2 salida = vec2(0.0, 1.0);
uniform float radio = 0.46;
uniform float densidad = 5.5;
uniform float proximidad = 0.0;
uniform float savia = 0.0;
varying vec2 pxz;
vec2 h2(vec2 i) {
	return fract(sin(vec2(dot(i, vec2(127.1, 311.7)), dot(i, vec2(269.5, 183.3)))) * 43758.5453);
}
float venas(vec2 x) {
	vec2 w = x + 0.9 * vec2(sin(x.y * 1.7 + 1.3), cos(x.x * 1.9 + 0.4));
	w += 0.5 * vec2(sin(w.y * 3.1 + TIME * 0.1), cos(w.x * 2.7));
	return abs(sin(w.x * 2.0 + sin(w.y * 1.3) * 1.4)) * 0.55;
}
varying vec3 relieve;
float grano_piedra(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(h2(i).x, h2(i+vec2(1.,0.)).x, f.x),
		mix(h2(i+vec2(0.,1.)).x,h2(i+vec2(1.)).x,f.x),f.y);
}
void vertex() {
	relieve = NORMAL;
	pxz = VERTEX.xz;
}
void fragment() {
	vec2 p = pxz / radio;
	float r = length(p);
	float v = 0.5 * max(1.0 - smoothstep(0.0, 0.09, venas(p * densidad * 0.55)), (1.0 - smoothstep(0.0, 0.07, venas(p * densidad * 0.9 + 7.0))) * 0.7);
	float t = 0.5 + 0.5 * dot(p, normalize(salida));
	float frente = savia * 1.25;
	float vivo_k = 1.0 - smoothstep(frente - 0.12, frente, t);
	float banda = exp(-pow((t - frente + 0.06) * 9.0, 2.0)) * step(0.001, savia) * step(savia, 0.999);
	float tono = 0.93 + 0.14 * (sin(p.x * 17.0 + p.y * 11.0) * 0.5 + 0.5);
	vec3 raiz = mix(dormido, vivo, vivo_k) * tono * 0.55;
	vec3 c = mix(vec3(0.025, 0.05, 0.045), raiz, v) + vec3(0.25, 0.35, 0.1) * banda * v;
	c = mix(c, vec3(0.03, 0.07, 0.09), smoothstep(0.5, 0.95, r));
	float lado = dot(normalize(relieve), normalize(vec3(-0.54,0.65,-0.52)));
	float mineral = grano_piedra(p*5.)*0.39 + grano_piedra(p*16.)*0.23 + grano_piedra(p*55.)*0.23 + grano_piedra(p*145.)*0.15;
	vec3 piedra = mix(vec3(0.058,0.035,0.022),vec3(0.285,0.182,0.096),smoothstep(0.15,0.87,mineral));
	piedra *= (0.62+0.56*lado)*(1.-0.50*smoothstep(0.57,1.1,length(p-vec2(-.055,.23))));
	float surco = max(UV.x,UV.y*0.77);
	piedra *= 1.0-0.90*surco;
	vec3 brillo = vec3(0.045,0.52,0.68)*proximidad;
	piedra += brillo*(smoothstep(0.24,0.86,UV.x)+0.105*UV.y);
	ALBEDO = mix(piedra,c,0.13+0.39*savia);
}
"""
	## Raices de conexion: tubos con el UV.x a lo largo (0 en el fondo, 1 en el nudo); despiertan donde `savia` ha pasado.
	const CODIGO_RAIZ_CONEXION: String = """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 dormido : source_color = vec3(0.478, 0.518, 0.314);
uniform vec3 vivo : source_color = vec3(0.494, 0.62, 0.271);
uniform float savia = 0.0;
uniform bool invertir = false;
uniform vec3 sumergida = vec3(0.75, 1.05, 0.7);
uniform float rim = 0.4;
uniform float nivel = 1.0;
varying float yy;
void vertex() {
	yy = VERTEX.y;
}
void fragment() {
	float f = invertir ? 1.0 - UV.x : UV.x;
	float k = 1.0 - smoothstep(savia - 0.08, savia, f);
	float banda = exp(-pow((f - savia + 0.04) * 12.0, 2.0)) * step(0.001, savia) * step(savia, 0.999);
	float sub = 1.0 - smoothstep(nivel - 0.03, nivel + 0.01, yy);          // la parte bajo la superficie del agua
	vec3 col = mix(dormido, vivo, k) * COLOR.rgb;
	col = mix(col, col * sumergida, sub);
	float franja = smoothstep(nivel - 0.14, nivel - 0.03, yy) * (1.0 - smoothstep(nivel - 0.03, nivel + 0.01, yy));
	col *= 1.0 - 0.3 * franja;                     // transicion suave justo bajo la superficie (no un corte)
	ALBEDO = col + vec3(0.2, 0.3, 0.08) * banda;
	SPECULAR = 0.1;
	RIM = rim;
	RIM_TINT = 0.3;
	EMISSION += col * 0.22 * rim * (1.0 - sub);      // minima autoiluminacion por encima del agua (se lee contra la pared oscura), nada fuerte
	EMISSION += vec3(0.1, 0.18, 0.04) * banda * 2.0;
	ROUGHNESS = 0.9;
}
"""
	## TODO piedra Meshy: compensacion de color de lo SUMERGIDO. El agua (sin luz propia, translucida) blanquea lo que hay debajo (lo que lo lavaba era el tinte turquesa claro del agua sobre raices mas oscuras, no
	## la luz ni el vertex color: sin agua las raices se ven verde puente). Multiplicador RGB que se aplica a las raices por debajo del nivel del agua: menos rojo y azul, algo mas de verde = mas saturacion y menos valor.
	const RAIZ_SUMERGIDA_TINTE: Vector3 = Vector3(0.75, 1.05, 0.7)
	const RAICES_DENSIDAD: float = 5.5          ## densidad de las venas finas pintadas del fondo (relleno entre los tubos)
	## TODO piedra Meshy: el trazado de las raices del fondo y de la conexion sale de HUECO_* y de estas. Pared del hueco (radio a ras del fondo y arriba, y altura del labio), numero de raices del fondo (N_RAICES_FONDO),
	## ramas por raiz (RAMAS_POR_RAIZ) y su grosor (RAIZ_FONDO_RADIO). Con la piedra Meshy remedirlas del modelo.
	const HUECO_PARED_ABAJO: float = 0.30 * PIEDRA_ESCALA
	const HUECO_PARED_ARRIBA: float = 0.40 * PIEDRA_ESCALA
	const HUECO_LABIO_Y: float = 0.37 * PIEDRA_ESCALA
	const N_RAICES_FONDO: int = 6
	const RAMAS_POR_RAIZ: int = 1
	const RAIZ_FONDO_RADIO: float = 0.045
	## TODO piedra Meshy (raices de conexion = 1 PRINCIPAL + 2 SECUNDARIAS): la principal nace en la marana del fondo (mismo punto de arranque que las raices del fondo), sube pegada a la pared interior, apoya en el labio y baja
	## por fuera hasta la base del nudo; las secundarias, mas finas, se separan de ella a distinta altura y se enroscan alrededor (helice). Remedir con el modelo: HUECO_PARED_*, HUECO_EXTERIOR_*, HUECO_LABIO_Y.
	const RAIZ_PRINCIPAL_RADIO: Vector2 = Vector2(0.05, 0.04)        ## grosor al empezar y al acabar (u)
	const RAIZ_SECUNDARIA_RADIO: Vector2 = Vector2(0.03, 0.018)
	const RAIZ_HELICE_RADIO: float = 0.08                            ## radio de la helice de las secundarias alrededor de la principal
	const RAIZ_HELICE_VUELTAS: Vector2 = Vector2(1.5, 1.0)            ## vueltas de cada secundaria
	const RAIZ_SECUNDARIA_DESDE: Vector2 = Vector2(0.2, 0.35)         ## a que fraccion del recorrido de la principal se separa cada una (una bajo el agua, otra cerca del labio)
	const RAIZ_SUBIDA: float = 0.15                                   ## fraccion de la altura (fondo -> labio) a la que la principal llega a la pared
	const RAIZ_SEPARACION: float = 0.075                               ## separacion lateral (u) de cada secundaria respecto a la principal al cruzar el labio (puntos distintos: sin garra); se juntan de nuevo en el nudo
	const RAIZ_REPTA_Y: float = 0.03                                  ## altura del eje de la raiz sobre el suelo en el tramo exterior (la hierba no la tapa)
	const RAIZ_REPTA_ONDA: float = 0.07                               ## serpenteo lateral de ese tramo (u)
	const RAIZ_BORDE_LUZ: float = 0.4                                 ## borde de luz suave (rim) y autoiluminacion minima de lo que va por encima del agua: se lee contra la pared oscura
	const LABIO_APLASTADO: float = 0.3                                ## cuanto se hunde en el labio (fraccion de su grosor): se lee el contacto
	const HUECO_EXTERIOR_ARRIBA: float = 0.52 * PIEDRA_ESCALA         ## radio de la pared EXTERIOR junto al labio y a ras del suelo
	const HUECO_EXTERIOR_ABAJO: float = 0.57 * PIEDRA_ESCALA
	static var _sombreado_agua: Shader = null
	static var _sombreado_fondo: Shader = null
	static var _sombreado_raiz: Shader = null
	const BOCA_DESPLAZA: float = -0.2          ## dónde rebosa el surco: u hacia `dir` desde el centro de la casilla, a BOCA_LATERAL hacia el lado del nudo, y a BOCA_Y de altura
	const BOCA_LATERAL: float = 0.5
	const BOCA_Y: float = 0.52
	const T_AGUA: float = 0.4                  ## el agua sube en el hueco
	const T_HILO: float = 0.5                  ## el hilo baja por el surco hasta el nudo
	const T_NUDO: float = 0.9                  ## el nudo se desenrolla
	const COLOR_NUDO_DORMIDO: Color = Color("7A8450")      ## verde oliva apagado, mate: NO paja (lo seco arde)
	const COLOR_NUDO_VIVO: Color = PuenteRaices3D.COLOR_ZARCILLO         ## el único verde de todo lo vivo del puente (#8FB548)
	const ARTE_ENTORNO = preload("res://presentacion/arte_entorno_3d.gd")     ## su `sin_brote`: con surco no sale la plantita genérica (el nudo es el brote)
	const N_ESPIRAS: int = 4
	const NUDO_ESCALA: float = 1.25            ## el nudo provisional mide ~0,7 de ancho: a 1,25 no se esconde tras el borde de la piedra desde la cámara

	var celda: Vector2i
	var flag: String
	var germinado: bool = false
	var con_tocon: bool = false                ## `modelo=tocon`: lo pone quien monta la pieza, ANTES de añadirla al árbol
	var con_surco: bool = false                ## `modelo=surco`: idem
	var dir_txt: String = "s"                  ## `dir=` (solo con surco): n|e|s|o
	var fx: Vfx3D = null                       ## para las esporas del brote (opcional)
	var _seco: Node3D = null
	var _vivo: Node3D = null
	# --- surco ---
	var _piedra: Node3D = null
	var _agua_hueco: MeshInstance3D = null
	var _mat_agua: ShaderMaterial = null
	var _fondo_hueco: MeshInstance3D = null
	var _mat_fondo: ShaderMaterial = null
	var _raices_fondo: MeshInstance3D = null    ## los tubos que serpentean por el fondo del hueco
	var _mat_raiz_fondo: ShaderMaterial = null
	var _mats_raiz: Array = []                 ## ShaderMaterial de cada raiz de conexion
	var _raices_conexion: Array = []           ## MeshInstance3D de las raices que suben del fondo al nudo
	var _savia_v: float = 0.0                  ## 0 dormidas ... 1 despiertas
	var _hilo: Node3D = null                   ## pivote del hilo de agua (se alarga con su `scale.z`)
	var _nudo: Node3D = null
	var _espiras: Array = []                   ## MeshInstance3D del nudo provisional
	var _mat_nudo: StandardMaterial3D = null
	var _nudo_glb_dormido: Node3D = null
	var _nudo_glb_vivo: Node3D = null
	var nudo_abierto: bool = false
	var t_nudo_abierto: int = -1               ## ms (Time.get_ticks_msec) en que se abrió el nudo: las pruebas lo comparan con el arranque del puente

	func _exit_tree() -> void:
		if con_surco:
			ARTE_ENTORNO.sin_brote.erase(celda)

	func _ready() -> void:
		germinado = Flags.i().tiene(flag)
		if con_tocon:
			_montar_tocon()
			_montar_blanco()
		elif con_surco:
			ARTE_ENTORNO.sin_brote[celda] = true
			_montar_surco()
			if not germinado:
				_montar_boca()
		if germinado:
			Terreno3D.estados.poner_material(celda, "hierba")
		else:
			Terreno3D.estados.germino.connect(_al_germinar)
			Terreno3D.estados.cambio.connect(_al_cambiar)
		set_process(not germinado)

	## 13/12 (Pablo, revisión de reactivos: bancal «esto debería formar un puente», puente de zarcillos «no funciona»): el bancal solo germinaba con el ESTADO «mojada» de su
	## casilla (lo que deja una línea de agua), pero el agua que la jugadora le echa de cerca (el toque básico: agua sola) y la de una tinaja o un charco es agua DE VERDAD en la
	## simulación, que no pone ese estado: se le regaba y no pasaba nada. Ahora también lo riega el agua de verdad en su casilla, con el mismo criterio que el mural (MuralPuzle3D).
	const AGUA_MIN: float = 0.02               ## u de agua en la casilla (simulación) que cuentan como regada
	const CADA_MIRA: float = 0.2
	var _t_mira: float = 0.0

	func _process(delta: float) -> void:
		if germinado:
			set_process(false)
			return
		if ardiendo:
			return
		if con_surco and _mat_fondo != null:
			var pj := Puzle3D.jugador_nodo(get_tree(), get_tree().current_scene)
			var cerca := 0.0
			if pj != null:
				var hacia := pj.global_position - _agua_hueco.global_position
				cerca = 1.0 - smoothstep(1.75, 3.55, Vector2(hacia.x, hacia.z).length())
			_mat_fondo.set_shader_parameter("proximidad", cerca)
		_t_mira -= delta
		if _t_mira > 0.0:
			return
		_t_mira = CADA_MIRA
		if Terreno3D.agua_sim != null and Terreno3D.agua_sim.profundidad_casilla(celda) >= AGUA_MIN:
			Terreno3D.estados.poner_material(celda, "hierba")
			_cerrar()

	# ------------------------------------------------------------------ 13/12: agua y fuego AL TOCÓN ------------------------------------------------------------------
	const T_QUEMA_TOCON: float = 1.8           ## s que arde el tocón vivo antes de volver a raíces secas
	var quemas: int = 0                        ## veces que el fuego lo ha quemado (las pruebas)
	var ardiendo: bool = false
	var _material_seco: String = "tierra"      ## el material de la casilla antes de germinar (al quemarse vuelve a él)
	var _blanco: Area3D = null
	var _combustion: Node3D = null
	var _rescoldo: Node3D = null               ## las últimas llamas, que se apagan solas (el agua las quita ya)

	func _montar_boca() -> void:
		var boca := BocaSurco.new()
		boca.name = "boca_surco"
		boca.bancal = self
		boca.monitoring = false
		boca.collision_mask = 0
		boca.collision_layer = Lanzador3D.CAPA_REACTIVO
		boca.position = _agua_hueco.position
		var forma := CollisionShape3D.new()
		var hueco := CylinderShape3D.new()
		hueco.radius = HUECO_RADIO * 0.72
		hueco.height = HUECO_LABIO_Y + 0.15
		forma.position.y = hueco.height * 0.5 - HUECO_Y
		forma.shape = hueco
		boca.add_child(forma)
		_blanco = boca
		add_child(boca)

	func _montar_blanco() -> void:
		var m0: String = Terreno3D.estados.material_de(celda) if Terreno3D.estados != null else "tierra"
		_material_seco = m0 if m0 in ["tierra", "arena"] else "tierra"
		_blanco = BlancoBancal.new()
		_blanco.name = "blanco"
		_blanco.set("bancal", self)
		_blanco.monitoring = false
		_blanco.monitorable = true
		_blanco.collision_mask = 0
		_blanco.collision_layer = Lanzador3D.CAPA_REACTIVO
		var forma := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		caja.size = Vector3(1.3, 1.2, 1.0)
		forma.shape = caja
		forma.position = Vector3(0.0, 0.6, 0.0)
		_blanco.add_child(forma)
		add_child(_blanco)

	func reacciona_a_via(via: String) -> bool:
		if con_surco:
			return via == "agua" and not germinado
		if ardiendo:
			return false
		return (via == "agua" and not germinado) or (via == "fuego" and germinado)

	func al_hechizo(via: String) -> void:
		if not reacciona_a_via(via):
			return
		if via == "agua":
			Terreno3D.estados.poner_material(celda, "hierba")
			if not con_surco and is_inside_tree() and get_parent() is Node3D:
				VfxPuzle3D.salpicadura(get_parent() as Node3D, global_position + Vector3(0.0, 0.5, 0.0), 1.0)
			if is_instance_valid(_rescoldo):
				_rescoldo.queue_free()
			_cerrar()
		else:
			quemar()

	## FUEGO sobre el tocón vivo: arde T_QUEMA_TOCON s (el fuego de los reactivos) y vuelve a raíces secas: la casilla recupera su tierra, la flag se quita y
	## el bancal vuelve a esperar agua. Devuelve false si no estaba germinado.
	func quemar() -> bool:
		if not germinado or ardiendo or not con_tocon:
			return false
		ardiendo = true
		quemas += 1
		if _vivo != null and is_inside_tree():
			if is_instance_valid(_combustion):
				_combustion.queue_free()
			_combustion = preload("res://presentacion/combustion_objeto_3d.gd").new()
			add_child(_combustion)
			_combustion.set("copiar_materiales", true)
			_combustion.set("cantidad_focos", 5)
			_combustion.set("escala_llamas", 0.7)
			_combustion.call("montar", _vivo, false)
			_combustion.call("prender", Lanzador3D.ultimo_impacto if Lanzador3D.ultimo_impacto.is_finite() else _combustion.call("punto_frontal"))
			Mundo3D.avisar_reaccion(Mundo3D.R_PRENDIDO, global_position, self)
			var tw: Tween = create_tween()
			tw.tween_method(func(f: float) -> void:
				if is_instance_valid(_combustion): _combustion.call("actualizar", f), 0.0, 1.0, T_QUEMA_TOCON)
			tw.tween_callback(_acabar_de_quemar)
		else:
			_acabar_de_quemar()
		return true

	func _acabar_de_quemar() -> void:
		if is_instance_valid(_combustion):
			_combustion.call("consumir")
			var c: Node3D = _combustion
			_rescoldo = c
			if is_inside_tree():
				get_tree().create_timer(0.9).timeout.connect(func() -> void:
					if is_instance_valid(c): c.queue_free())
			else:
				c.queue_free()
			_combustion = null
		if _vivo != null:
			_vivo.queue_free()             # sus materiales quedaron carbonizados: la próxima vez se carga uno nuevo
			_vivo = null
		if _seco == null:
			_seco = _cargar_tocon(ESCENA_TOCON_SECO)
		if _seco != null:
			_seco.visible = true
			if is_inside_tree():
				_seco.scale = Vector3.ONE * 0.85
				create_tween().tween_property(_seco, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		germinado = false
		ardiendo = false
		Flags.i().quitar(flag)
		var e: EstadosSuelo3D = Terreno3D.estados
		e.poner_material(celda, _material_seco)
		if not e.germino.is_connected(_al_germinar):
			e.germino.connect(_al_germinar)
		if not e.cambio.is_connected(_al_cambiar):
			e.cambio.connect(_al_cambiar)
		_t_mira = 1.0                      # un respiro antes de volver a mirar el agua de la casilla
		set_process(true)
		quemado.emit()

	## El tocón: la pieza se coloca en el centro de la casilla (el bancal es un Node3D en el origen del contenedor) y se carga el modelo que toque; al cargar ya germinado
	## solo se crea el musgoso. Se le QUITA el `cuerpo` (StaticBody3D de la escena provisional, capa de bloqueo): una casilla bloqueada no recibe hechizos de suelo y el bancal nunca germinaría.
	func _montar_tocon() -> void:
		var y: float = Terreno3D.y_pies(celda) if Terreno3D.hay_mundo() else 0.0
		position = Terreno3D.centro_de(celda, y)
		if germinado:
			_vivo = _cargar_tocon(ESCENA_TOCON_VIVO)
		else:
			_seco = _cargar_tocon(ESCENA_TOCON_SECO)

	func _cargar_tocon(ruta: String) -> Node3D:
		if not ResourceLoader.exists(ruta):
			return null
		var n: Node3D = (load(ruta) as PackedScene).instantiate() as Node3D
		if n == null:
			return null
		for cuerpo in n.find_children("*", "CollisionObject3D", true, false):
			(cuerpo as Node).get_parent().remove_child(cuerpo as Node)
			(cuerpo as Node).free()
		add_child(n)
		return n

	## 23/11 (decisión de la demo): basta el agua. Mojar la casilla la vuelve hierba (la maqueta pinta con `material_cambiado`).
	func _al_cambiar(c: Vector2i, estado: String, si: bool) -> void:
		if c != celda or germinado or not si or estado != EstadosSuelo3D.MOJADA:
			return
		Terreno3D.estados.poner_material(celda, "hierba")
		_cerrar()

	func _al_germinar(c: Vector2i) -> void:
		if c != celda or germinado:
			return
		_cerrar()

	## Cierre común (agua sola o agua → naturaleza): una sola vez, desconecta ambas señales, flag y aviso.
	func _cerrar() -> void:
		var e: EstadosSuelo3D = Terreno3D.estados
		if e.germino.is_connected(_al_germinar):
			e.germino.disconnect(_al_germinar)
		if e.cambio.is_connected(_al_cambiar):
			e.cambio.disconnect(_al_cambiar)
		germinado = true
		Flags.i().poner(flag)
		if con_surco:
			if is_instance_valid(_blanco):
				_blanco.set_deferred("collision_layer", 0)
			var fondo := _mat_fondo
			var luz := float(fondo.get_shader_parameter("proximidad"))
			create_tween().tween_method(func(v: float): fondo.set_shader_parameter("proximidad", v), luz, 0.0, T_AGUA)
			_germinar_surco()          # `germino` sale cuando el nudo empieza a abrirse
			return
		if con_tocon:
			_brotar_tocon()
		germino.emit()

	## Cambia la malla seca por la musgosa con un pop de escala (y unas esporas si hay Vfx3D).
	func _brotar_tocon() -> void:
		if _seco != null:
			_seco.visible = false
		if _vivo == null:
			_vivo = _cargar_tocon(ESCENA_TOCON_VIVO)
		if _vivo == null:
			return
		if is_inside_tree():
			_vivo.scale = Vector3.ONE * POP_INICIO
			var tw: Tween = create_tween()
			tw.tween_property(_vivo, "scale", Vector3.ONE, POP_DURA).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			if fx != null and is_instance_valid(fx):
				var efectos: Array = [fx.esporas(global_position + Vector3(0.0, 0.6, 0.0)),
					fx.destellos(global_position + Vector3(0.0, 0.9, 0.0), Vfx3D.COLOR.get("naturaleza", Color(0.45, 0.8, 0.3)))]
				var vfx: Vfx3D = fx
				get_tree().create_timer(1.2).timeout.connect(func() -> void:        # esporas y destellos se quedan emitiendo: los suelta quien los pide
					for ef in efectos:
						if is_instance_valid(vfx) and is_instance_valid(ef):
							vfx.apagar(ef as Node3D))

	# ------------------------------------------------------------------ modelo=surco ------------------------------------------------------------------

	## Hacia dónde mira el surco (eje del mundo).
	func dir_v() -> Vector3:
		match dir_txt:
			"n": return Vector3(0.0, 0.0, -1.0)
			"e": return Vector3(1.0, 0.0, 0.0)
			"o": return Vector3(-1.0, 0.0, 0.0)
		return Vector3(0.0, 0.0, 1.0)

	func _material_agua() -> ShaderMaterial:
		if _sombreado_agua == null:
			_sombreado_agua = Shader.new()
			_sombreado_agua.code = CODIGO_AGUA_HUECO
		var m := ShaderMaterial.new()
		m.shader = _sombreado_agua
		m.set_shader_parameter("radio", HUECO_RADIO)
		m.set_shader_parameter("forma", HUECO_FORMA)
		m.set_shader_parameter("lob", HUECO_LOBULOS)
		m.render_priority = 1            # por encima del fondo
		return m

	func _material_raiz() -> ShaderMaterial:
		if _sombreado_raiz == null:
			_sombreado_raiz = Shader.new()
			_sombreado_raiz.code = CODIGO_RAIZ_CONEXION
		var m := ShaderMaterial.new()
		m.shader = _sombreado_raiz
		m.set_shader_parameter("dormido", COLOR_NUDO_DORMIDO)
		m.set_shader_parameter("vivo", COLOR_NUDO_VIVO)
		m.set_shader_parameter("savia", 0.0)
		m.set_shader_parameter("sumergida", RAIZ_SUMERGIDA_TINTE)
		m.set_shader_parameter("nivel", _piedra.position.y + HUECO_Y)
		m.set_shader_parameter("rim", RAIZ_BORDE_LUZ)
		return m

	## Savia 0 -> 1: el fondo despierta en la primera mitad y las raices de conexion en la segunda.
	func _savia(v: float) -> void:
		_savia_v = v
		_mat_fondo.set_shader_parameter("savia", clampf(v * 2.0, 0.0, 1.0))
		if _mat_raiz_fondo != null:
			_mat_raiz_fondo.set_shader_parameter("savia", clampf(v * 2.0, 0.0, 1.0))
		for m in _mats_raiz:
			(m as ShaderMaterial).set_shader_parameter("savia", clampf(v * 2.0 - 1.0, 0.0, 1.0))

	func _material_fondo() -> ShaderMaterial:
		if _sombreado_fondo == null:
			_sombreado_fondo = Shader.new()
			_sombreado_fondo.code = CODIGO_FONDO_HUECO
		var m := ShaderMaterial.new()
		m.shader = _sombreado_fondo
		m.set_shader_parameter("radio", HUECO_RADIO * HUECO_FONDO_ESCALA)
		m.set_shader_parameter("dormido", COLOR_NUDO_DORMIDO)
		m.set_shader_parameter("vivo", COLOR_NUDO_VIVO)
		m.set_shader_parameter("densidad", RAICES_DENSIDAD)
		m.set_shader_parameter("savia", 0.0)
		return m

	## Un .glb de Meshy ya instanciado y sin colisiones (null si no existe el archivo).
	func _cargar_glb(ruta: String) -> Node3D:
		if not ResourceLoader.exists(ruta):
			return null
		var ps: PackedScene = load(ruta) as PackedScene
		var n: Node3D = ps.instantiate() as Node3D if ps != null else null
		if n == null:
			return null
		for cuerpo in n.find_children("*", "CollisionObject3D", true, false):
			(cuerpo as Node).get_parent().remove_child(cuerpo as Node)
			(cuerpo as Node).free()
		return n

	## Monta todo en su estado inicial (agua, hilo y nudo dormido) o, si ya está germinado, en el final. Los modelos de Meshy, si existen, sustituyen a los provisionales.
	func _montar_surco() -> void:
		var y: float = Terreno3D.y_pies(celda) if Terreno3D.hay_mundo() else 0.0
		position = Terreno3D.centro_de(celda, y)
		var d: Vector3 = dir_v()
		var giro: float = atan2(-d.z, d.x)         # el eje +x del modelo mira hacia `d`
		# La piedra (sin colisión).
		_piedra = Node3D.new()
		_piedra.name = "piedra_surco"
		_piedra.position = d * PIEDRA_DESPLAZA
		add_child(_piedra)
		var glb: Node3D = _cargar_glb(MODELO_PIEDRA_SURCO)
		if glb != null:
			glb.rotation.y = giro
			_piedra.add_child(glb)
		else:
			var mi := MeshInstance3D.new()
			var malla: Mesh = PiezaPuzle3D.malla_modelo(PIEDRA_PROVISIONAL)
			if malla != null:
				mi.mesh = malla
				mi.scale = Vector3.ONE * PIEDRA_ESCALA
			else:
				var cil := CylinderMesh.new()
				cil.top_radius = 0.5 * PIEDRA_ESCALA
				cil.bottom_radius = 0.55 * PIEDRA_ESCALA
				cil.height = 0.37 * PIEDRA_ESCALA
				var piedra_mat := StandardMaterial3D.new()
				piedra_mat.albedo_color = Color(0.58, 0.56, 0.52)
				piedra_mat.roughness = 0.95
				cil.material = piedra_mat
				mi.mesh = cil
				mi.position.y = cil.height * 0.5
			_piedra.add_child(mi)
		# El agua del hueco: shader propio (CODIGO_AGUA_HUECO) sobre un disco un poco más pequeño que la boca. Oculto hasta regar. (La pared mojada se insinúa con el degradado a turquesa oscuro del propio shader; un cilindro aparte sobresalía de la pila.)
		var disco := CylinderMesh.new()
		disco.top_radius = HUECO_RADIO * maxf(HUECO_FORMA.x, HUECO_FORMA.y) * 1.05       # el disco ha de contener el contorno (elipse con lóbulos)
		disco.bottom_radius = disco.top_radius
		disco.height = 0.01
		disco.radial_segments = 32
		disco.rings = 1
		_agua_hueco = MeshInstance3D.new()
		_agua_hueco.name = "agua_hueco"
		_agua_hueco.mesh = disco
		_mat_agua = _material_agua()
		_agua_hueco.material_override = _mat_agua
		_agua_hueco.position = _piedra.position + Vector3(HUECO_CENTRO.x, HUECO_Y, HUECO_CENTRO.y)
		_agua_hueco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_agua_hueco.visible = false
		add_child(_agua_hueco)
		_mat_fondo = _material_fondo()
		_fondo_hueco = MeshInstance3D.new()
		_fondo_hueco.name = "fondo_hueco"
		_fondo_hueco.mesh = preload("res://objetos/fondo_surco.gd").malla()
		_fondo_hueco.material_override = _mat_fondo
		_fondo_hueco.position = _piedra.position + Vector3(HUECO_CENTRO.x + HUECO_FONDO_DESPLAZA.x, HUECO_FONDO_Y, HUECO_CENTRO.y + HUECO_FONDO_DESPLAZA.y)
		_fondo_hueco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_fondo_hueco)
		# El hilo de agua: del reborde del surco al nudo. Pivote en la boca, mirando al nudo; su `scale.z` lo alarga.
		var lat: Vector3 = Vector3(-d.z, 0.0, d.x) * PuenteRaices3D.lado_nudo(d)        # hacia el lado del nudo (el de la cámara)
		var boca: Vector3 = d * BOCA_DESPLAZA + lat * BOCA_LATERAL + Vector3(0.0, BOCA_Y, 0.0)
		var hacia: Vector3 = boca - _agua_hueco.position
		_mat_agua.set_shader_parameter("salida", Vector2(hacia.x, hacia.z).normalized())
		var fin: Vector3 = d * NUDO_DESPLAZA + lat * PuenteRaices3D.NUDO_LATERAL + Vector3(0.0, 0.28, 0.0)
		_mat_fondo.set_shader_parameter("salida", Vector2(hacia.x, hacia.z).normalized())
		_montar_raices_fondo(boca)
		_montar_raices_conexion(boca, fin)
		_hilo = Node3D.new()
		_hilo.name = "hilo_agua"
		add_child(_hilo)
		_hilo.look_at_from_position(boca, fin, Vector3.UP)
		var largo: float = boca.distance_to(fin)
		var cilh := CylinderMesh.new()
		cilh.top_radius = 0.075
		cilh.bottom_radius = 0.065
		cilh.height = largo
		cilh.radial_segments = 8
		cilh.rings = 1
		cilh.material = Reactivo3D.material_caudal(false, 3.5, 3.0, true)       # opaco: el mismo agua que el cuenco, que se ve
		var hm := MeshInstance3D.new()
		hm.mesh = cilh
		hm.rotation.x = PI * 0.5
		hm.position = Vector3(0.0, 0.0, -largo * 0.5)
		hm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_hilo.add_child(hm)
		_hilo.visible = false
		# El nudo (en el borde de +dir).
		_nudo = Node3D.new()
		_nudo.name = "nudo"
		_nudo.position = d * NUDO_DESPLAZA + lat * PuenteRaices3D.NUDO_LATERAL
		_nudo.rotation.y = giro
		_nudo.scale = Vector3.ONE * NUDO_ESCALA
		add_child(_nudo)
		_nudo_glb_dormido = _cargar_glb(MODELO_NUDO_DORMIDO)
		_nudo_glb_vivo = _cargar_glb(MODELO_NUDO_VIVO)
		if _nudo_glb_dormido != null and _nudo_glb_vivo != null:
			_nudo.add_child(_nudo_glb_dormido)
			_nudo.add_child(_nudo_glb_vivo)
			_nudo_glb_vivo.visible = false
		else:
			if _nudo_glb_dormido != null:
				_nudo_glb_dormido.free()
			if _nudo_glb_vivo != null:
				_nudo_glb_vivo.free()
			_nudo_glb_dormido = null
			_nudo_glb_vivo = null
			_montar_nudo_provisional()
		if germinado:
			_poner_estado_final_surco()

	## Nudo provisional: una espiral de zarcillo (2,5 vueltas, de fuera a dentro) partida en N_ESPIRAS arcos, más una cola que apunta a +x (hacia el puente). Un material compartido que cambia de color al abrirse.
	func _montar_nudo_provisional() -> void:
		_mat_nudo = StandardMaterial3D.new()
		_mat_nudo.albedo_color = COLOR_NUDO_DORMIDO
		_mat_nudo.roughness = 0.95
		_mat_nudo.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mat_nudo.vertex_color_use_as_albedo = true            # tono por espira y falso oscurecimiento de ZarcilloMalla
		_mat_nudo.emission_enabled = true                      # solo el destello del despertar; en reposo, sin emisión
		_mat_nudo.emission = COLOR_NUDO_VIVO
		_mat_nudo.emission_energy_multiplier = 0.0
		var pasos_por: int = 14
		var total: int = N_ESPIRAS * pasos_por
		var vueltas: float = 2.5
		for k in range(N_ESPIRAS):
			var pts: PackedVector3Array = PackedVector3Array()
			if k == 0:
				pts.append(Vector3(0.66, 0.075, 0.0))        # la cola: sale hacia +x y entra en la espiral por fuera
				pts.append(Vector3(0.5, 0.075, 0.0))
			for s in range(pasos_por + 1):
				var f: float = float(k * pasos_por + s) / float(total)
				var a: float = f * vueltas * TAU
				var r: float = 0.34 * (1.0 - 0.72 * f)
				pts.append(Vector3(cos(a) * r, 0.085 + 0.15 * f, -sin(a) * r))
			var zm := ZarcilloMalla.new()
			zm.tubo(pts, 0.075 - 0.01 * float(k), 0.075 - 0.01 * float(k + 1), 7, k == 0 or k == N_ESPIRAS - 1)
			var mi := MeshInstance3D.new()
			mi.name = "espira_%d" % k
			mi.mesh = zm.malla()
			mi.material_override = _mat_nudo
			_nudo.add_child(mi)
			_espiras.append(mi)

	func color_nudo() -> Color:
		return _mat_nudo.albedo_color if _mat_nudo != null else Color(0, 0, 0, 0)

	## RAICES DEL FONDO: N_RAICES_FONDO tubos curvos (ZarcilloMalla, grosor decreciente a la punta) que serpentean desde la zona de la boca del surco hacia el resto del hueco y se ramifican (RAMAS_POR_RAIZ), con alguna
	## punta enroscada. Un solo mesh y un material (CODIGO_RAIZ_CONEXION con `invertir`: la savia va de las puntas hacia la boca). Todo relativo al centro/radio/forma del fondo (HUECO_*).
	func _montar_raices_fondo(boca: Vector3) -> void:
		var f: Vector3 = _fondo_hueco.position
		var h: Vector3 = Vector3(boca.x - f.x, 0.0, boca.z - f.z).normalized()
		var radio: float = HUECO_RADIO * HUECO_FONDO_ESCALA * 0.8
		var escala: Vector3 = Vector3(HUECO_FORMA.x, 1.0, HUECO_FORMA.y)
		var zm := ZarcilloMalla.new()
		var y: float = f.y - 0.026  # Bajo el punto más profundo del grabado.
		var inicio: Vector3 = f + h * radio * 0.9 * escala
		inicio.y = y
		var base_ang: float = atan2(-h.z, -h.x)           # hacia el lado opuesto a la boca
		for k in range(N_RAICES_FONDO):
			var a: float = base_ang + (float(k) - float(N_RAICES_FONDO - 1) * 0.5) * (PI * 1.5 / float(maxi(1, N_RAICES_FONDO - 1)))
			var dir: Vector3 = Vector3(cos(a), 0.0, sin(a))
			var largo: float = radio * (1.15 + 0.35 * sin(float(k) * 2.1))
			var pts := PackedVector3Array()
			var pasos: int = 12
			for i in range(pasos + 1):
				var t: float = float(i) / float(pasos)
				var q: Vector3 = inicio + dir * largo * t
				q += Vector3(-dir.z, 0.0, dir.x) * sin(t * 6.0 + float(k)) * 0.07 * (0.3 + t)      # serpentea
				var rel: Vector3 = (q - f) / escala
				rel.y = 0.0
				if rel.length() > radio:                                                      # no salirse del fondo
					q = f + rel.normalized() * radio * escala
				q.y = y + 0.012 * t
				pts.append(q)
			zm.tubo(pts, RAIZ_FONDO_RADIO, RAIZ_FONDO_RADIO * 0.28, 5, true)
			for r in range(RAMAS_POR_RAIZ):
				var ti: int = 5 + r * 3
				var lado: float = 1.0 if (k + r) % 2 == 0 else -1.0
				var da: float = a + lado * 0.7
				var d2: Vector3 = Vector3(cos(da), 0.0, sin(da))
				var pr := PackedVector3Array()
				for i in range(8):
					var t2: float = float(i) / 7.0
					var q2: Vector3 = (pts[ti] as Vector3) + d2 * largo * 0.4 * t2 + Vector3(-d2.z, 0.0, d2.x) * sin(t2 * 5.0) * 0.04
					var rel2: Vector3 = (q2 - f) / escala
					rel2.y = 0.0
					if rel2.length() > radio:
						q2 = f + rel2.normalized() * radio * escala
					q2.y = y + 0.012
					pr.append(q2)
				zm.tubo(pr, RAIZ_FONDO_RADIO * 0.55, RAIZ_FONDO_RADIO * 0.18, 5, true)
			if k % 2 == 0:                                                                     # algunas puntas, enroscadas
				var punta: Vector3 = pts[pasos]
				var sale: Vector3 = (punta - (pts[pasos - 1] as Vector3)).normalized()
				zm.rizo(punta, sale, Vector3.UP, 0.05, 1.3, RAIZ_FONDO_RADIO * 0.2, 4)
		_raices_fondo = MeshInstance3D.new()
		_raices_fondo.name = "raices_fondo"
		_raices_fondo.mesh = zm.malla()
		_mat_raiz_fondo = _material_raiz()
		_mat_raiz_fondo.set_shader_parameter("invertir", true)
		_raices_fondo.material_override = _mat_raiz_fondo
		_raices_fondo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_raices_fondo)

	## RAICES DE CONEXION (1 principal + 2 secundarias): ver las constantes RAIZ_*. La principal arranca del mismo punto que las raices del fondo (sin costura), se pega a la pared interior (radio de la pared menos su grosor
	## y 0,015 de holgura, con un leve serpenteo), se APOYA en el labio (hundida LABIO_APLASTADO en el borde) y baja por fuera pegada a la pared exterior hasta meterse en la base del nudo. Las secundarias salen de ella a
	## distinta altura y se enroscan a su alrededor (helice) hasta el mismo final: ninguna punta queda a la vista. Sin colision. El UV.x de cada tubo es su recorrido (la savia lo sigue).
	func _montar_raices_conexion(boca: Vector3, fin: Vector3) -> void:
		var c: Vector3 = _agua_hueco.position
		var base_y: float = _piedra.position.y
		var y0: float = base_y + HUECO_FONDO_Y
		var yl: float = base_y + HUECO_LABIO_Y
		var h: Vector3 = Vector3(boca.x - c.x, 0.0, boca.z - c.z).normalized()
		var escala: Vector3 = Vector3(HUECO_FORMA.x, 1.0, HUECO_FORMA.y)
		var r0: float = RAIZ_PRINCIPAL_RADIO.x
		var inicio: Vector3 = _fondo_hueco.position + h * (HUECO_RADIO * HUECO_FONDO_ESCALA * 0.8) * 0.9 * escala      # = el de las raices del fondo
		inicio.y = _fondo_hueco.position.y - 0.026
		var lado: Vector3 = Vector3(-h.z, 0.0, h.x)
		var claves: Array = [inicio + h * 0.05]
		# pared interior: sube desde el fondo hasta cerca del labio, pegada a ella, serpenteando un poco
		var pasos: int = 6
		for i in range(pasos + 1):
			var t: float = float(i) / float(pasos)
			var yy: float = lerpf(y0 + (yl - y0) * RAIZ_SUBIDA, yl - 0.1, t)
			var tp: float = clampf((yy - y0) / (yl - y0), 0.0, 1.0)
			var rp: float = lerpf(HUECO_PARED_ABAJO, HUECO_PARED_ARRIBA, tp) - lerpf(RAIZ_PRINCIPAL_RADIO.x, RAIZ_PRINCIPAL_RADIO.y, 0.4) - 0.015
			var q: Vector3 = c + (h * rp + lado * sin(t * 7.0) * 0.035 * (1.0 - t)) * escala
			q.y = yy
			claves.append(q)
		# el labio: ABRAZANDO la piedra (arco bajo y asimetrico: entra casi recta y se tumba hacia fuera con una curva mas larga)
		var rr: float = RAIZ_PRINCIPAL_RADIO.y
		var rl: float = HUECO_PARED_ARRIBA + 0.04
		var entra: Vector3 = c + h * (HUECO_PARED_ARRIBA - rr * 0.5) * escala
		entra.y = yl - 0.02
		claves.append(entra)
		var sobre: Vector3 = c + h * (rl + 0.035) * escala
		sobre.y = yl + rr * (1.0 - LABIO_APLASTADO) + 0.005
		claves.append(sobre)
		var tumba: Vector3 = c + h * (rl + 0.16) * escala
		tumba.y = yl - 0.035
		claves.append(tumba)
		# por fuera: en diagonal por la pared exterior hasta el suelo
		var ext2: Vector3 = c + (h * (HUECO_EXTERIOR_ARRIBA + 0.04) + lado * 0.03) * escala
		ext2.y = yl - 0.26
		claves.append(ext2)
		var ext3: Vector3 = c + (h * (HUECO_EXTERIOR_ABAJO + 0.05)) * escala
		ext3.y = base_y + RAIZ_REPTA_Y + 0.02
		claves.append(ext3)
		# repta por el suelo con una curva suave hasta la base del nudo
		var base_nudo: Vector3 = fin + Vector3(0.0, -0.17, 0.0)
		var dir_suelo: Vector3 = Vector3(base_nudo.x - ext3.x, 0.0, base_nudo.z - ext3.z)
		var lado_s: Vector3 = Vector3(-dir_suelo.z, 0.0, dir_suelo.x).normalized()
		for i in range(1, 4):
			var tt: float = float(i) / 4.0
			var q2: Vector3 = ext3.lerp(base_nudo, tt) + lado_s * sin(tt * 5.5) * RAIZ_REPTA_ONDA
			q2.y = base_y + RAIZ_REPTA_Y
			claves.append(q2)
		claves.append(base_nudo)
		# polilinea densa (Catmull-Rom)
		var guia: Array = [(claves[0] as Vector3) + ((claves[0] as Vector3) - (claves[1] as Vector3)).normalized() * 0.05] + claves + [base_nudo + (base_nudo - (claves[claves.size() - 2] as Vector3)).normalized() * 0.1]
		var pp := PackedVector3Array()
		for i in range(1, guia.size() - 2):
			for j in range(5):
				pp.append(PuenteRaices3D._catmull(guia[i - 1], guia[i], guia[i + 1], guia[i + 2], float(j) / 5.0))
		pp.append(base_nudo)
		_conexion_tubo("raiz_principal", pp, RAIZ_PRINCIPAL_RADIO.x, RAIZ_PRINCIPAL_RADIO.y)
		# donde cruza el labio (el punto mas alto)
		var n: int = pp.size()
		var i_lip: int = 0
		for i in range(n):
			if pp[i].y > pp[i_lip].y and (pp[i] - c).length() < rl + 0.5:
				i_lip = i
		# secundarias: helice suelta alrededor de la principal ANTES del labio, cruzan el borde a ambos lados de ella (RAIZ_SEPARACION) y vuelven a juntarse con ella en el nudo
		for k in range(2):
			var u0: float = RAIZ_SECUNDARIA_DESDE[k]
			var vueltas: float = RAIZ_HELICE_VUELTAS[k]
			var fase: float = 1.3 + float(k) * 2.4
			var signo: float = -1.0 if k == 0 else 1.0
			var ps := PackedVector3Array()
			for i in range(int(u0 * float(n - 1)), n):
				var w: float = (float(i) / float(n - 1) - u0) / (1.0 - u0)
				var tg: Vector3 = (pp[mini(i + 1, n - 1)] - pp[maxi(i - 1, 0)]).normalized()
				var nn: Vector3 = tg.cross(Vector3.UP)
				if nn.length() < 0.2:
					nn = tg.cross(Vector3.RIGHT)
				nn = nn.normalized()
				var bb: Vector3 = tg.cross(nn).normalized()
				var ro: float = RAIZ_HELICE_RADIO * smoothstep(0.0, 0.15, w) * (1.0 - smoothstep(float(i_lip) - 6.0, float(i_lip) - 1.0, float(i)))
				var ph: float = fase + vueltas * TAU * w
				var off: Vector3 = (nn * cos(ph) + bb * sin(ph)) * ro
				var lat: Vector3 = Vector3.UP.cross(tg)
				if lat.length() < 0.3:
					lat = lado
				lat = lat.normalized()
				var u_ext: float = clampf(float(i - i_lip) / float(maxi(1, n - 1 - i_lip)), 0.0, 1.0)
				var sep: float = RAIZ_SEPARACION * signo * smoothstep(float(i_lip) - 7.0, float(i_lip) - 2.0, float(i)) * (1.0 - smoothstep(0.7, 1.0, u_ext))
				ps.append(pp[i] + off + lat * sep)
			_conexion_tubo("raiz_secundaria_%d" % k, ps, RAIZ_SECUNDARIA_RADIO.x, RAIZ_SECUNDARIA_RADIO.y)

	func _conexion_tubo(nombre: String, pts: PackedVector3Array, r0: float, r1: float) -> void:
		var zm := ZarcilloMalla.new()
		zm.tubo(pts, r0, r1, 6, true)
		var mi := MeshInstance3D.new()
		mi.name = nombre
		mi.mesh = zm.malla()
		var mat: ShaderMaterial = _material_raiz()
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_raices_conexion.append(mi)
		_mats_raiz.append(mat)

	## Estado final sin animación (cargado ya germinado, o sin árbol): agua llena, hilo entero, nudo abierto.
	func _poner_estado_final_surco() -> void:
		if _agua_hueco == null:
			return
		_agua_hueco.visible = true
		_agua_hueco.position.y = _piedra.position.y + HUECO_Y
		_agua_hueco.scale = Vector3.ONE
		_mat_agua.set_shader_parameter("pulso", 2.0)
		_savia(1.0)
		_hilo.visible = true
		_hilo.scale = Vector3.ONE
		_abrir_nudo_ya()

	func _abrir_nudo_ya() -> void:
		nudo_abierto = true
		if _mat_nudo != null:
			_mat_nudo.albedo_color = COLOR_NUDO_VIVO
			_mat_nudo.roughness = 0.85
			_mat_nudo.emission_energy_multiplier = 0.0
		if _nudo_glb_vivo != null:
			_nudo_glb_dormido.visible = false
			_nudo_glb_vivo.visible = true

	## La secuencia: agua sube → hilo → nudo se abre (y entonces `germino`).
	func _germinar_surco() -> void:
		if _agua_hueco == null or not is_inside_tree():
			if _agua_hueco != null:
				_poner_estado_final_surco()
			t_nudo_abierto = Time.get_ticks_msec()
			germino.emit()
			return
		var base_y: float = _piedra.position.y + HUECO_Y
		_agua_hueco.visible = true
		_agua_hueco.position.y = _piedra.position.y + HUECO_FONDO_Y
		_agua_hueco.scale = Vector3(0.35, 1.0, 0.35)
		_mat_agua.set_shader_parameter("pulso", 2.0)
		if fx != null and is_instance_valid(fx):
			fx.salpicadura(global_position + Vector3(_agua_hueco.position.x, base_y, _agua_hueco.position.z), 0.7)
		_hilo.scale = Vector3(1.0, 1.0, 0.001)
		var tw: Tween = create_tween()
		tw.tween_property(_agua_hueco, "position:y", base_y, T_AGUA).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(_agua_hueco, "scale", Vector3.ONE, T_AGUA).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func() -> void:
			_hilo.visible = true)
		tw.tween_property(_hilo, "scale:z", 1.0, T_HILO).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.parallel().tween_method(func(v: float) -> void: _mat_agua.set_shader_parameter("pulso", v), 0.0, 1.1, T_HILO)
		tw.parallel().tween_method(_savia, 0.0, 1.0, T_HILO)       # la savia recorre fondo -> raices -> nudo mientras baja el hilo
		tw.tween_callback(_despertar_nudo)

	## El nudo se abre: color lima, pop con rebote, las espiras se desenrollan girando, esporas. Aquí sale `germino`.
	func _despertar_nudo() -> void:
		nudo_abierto = true
		t_nudo_abierto = Time.get_ticks_msec()
		_nudo.scale = Vector3.ONE * NUDO_ESCALA * 0.8
		var tw: Tween = create_tween()
		tw.tween_property(_nudo, "scale", Vector3.ONE * NUDO_ESCALA, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if _mat_nudo != null:
			tw.parallel().tween_property(_mat_nudo, "albedo_color", COLOR_NUDO_VIVO, 0.3)
			tw.parallel().tween_property(_mat_nudo, "roughness", 0.85, 0.3)
			tw.parallel().tween_property(_mat_nudo, "emission_energy_multiplier", 0.0, 0.6).from(0.7)
			for k in range(_espiras.size()):
				var e: MeshInstance3D = _espiras[k]
				e.rotation.y = -0.55 * float(k + 1)            # cada arco parte desfasado y se asienta: el nudo «se desenrolla»
				e.scale = Vector3(0.72, 1.0, 0.72)
				var te: Tween = create_tween()
				te.tween_interval(0.07 * float(k))
				te.tween_property(e, "rotation:y", 0.0, T_NUDO).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
				te.parallel().tween_property(e, "scale", Vector3.ONE, T_NUDO * 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			_nudo_glb_dormido.visible = false
			_nudo_glb_vivo.visible = true
			var giro_final: float = _nudo.rotation.y
			_nudo.rotation.y = giro_final - 1.0
			tw.parallel().tween_property(_nudo, "rotation:y", giro_final, T_NUDO).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		if fx != null and is_instance_valid(fx):
			var centro: Vector3 = _nudo.global_position + Vector3(0.0, 0.3, 0.0)
			var efectos: Array = [fx.esporas(centro), fx.destellos(centro + Vector3(0.0, 0.2, 0.0), Vfx3D.COLOR.get("naturaleza", Color(0.45, 0.8, 0.3)))]
			var vfx: Vfx3D = fx
			get_tree().create_timer(1.2).timeout.connect(func() -> void:
				for ef in efectos:
					if is_instance_valid(vfx) and is_instance_valid(ef):
						vfx.apagar(ef as Node3D))
		germino.emit()
