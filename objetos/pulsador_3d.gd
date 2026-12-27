class_name Pulsador3D
extends Area3D

## PULSADOR (Fase 13.8 · laboratorio de puzles de agua, 15/10, Juego). El DISPARADOR genérico de un puzle (escenas/puzle.gd, 12.3:
## Disparador → Condición → Acción): algo que el jugador activa y que avisa con `pulsado`. Quien lo escucha decide qué pasa.
##
## Tres modos, los tres que pidió Pablo para probar cada puzle por varias vías:
##   · "magia":     un BOTÓN de piedra: lo activa CUALQUIER hechizo que lo golpee (contrato on_spell_hit del Lanzador3D).
##   · "agua":      igual, pero solo reacciona al agua (una planta que hay que regar, una pila que hay que llenar).
##   · "presencia": una PLACA en el suelo: se activa cuando el jugador (o un cuerpo apuntado en `cuerpos`) está en su casilla y
##                  emite `soltado` cuando se va. Sin colisión de hechizos: un hechizo la sobrevuela.
## `rearme` s: 0 = se dispara UNA vez (un botón de piedra que se hunde); > 0 = vuelve a estar disponible pasados esos segundos.
## Quién pisa: el jugador se busca por el Lanzador3D del árbol (grupo "spellcaster" → `jugador`), que es cómo lo encuentran las
## pruebas; así la placa no depende de la maqueta.
##
## Qué NO hace: no abre puertas ni mueve agua. Solo avisa. Se dibuja solo (cilindro o losa) para no depender de ninguna pieza.

signal pulsado(modo: String)
signal soltado

## 16/12/2026 (fase 0 de docs/PRINCIPIOS_PUZLES_2026-12-16.md, R1 «el hechizo no habla con el puzle»): cuarto modo, "palanca": el detonador
## del pack (como la aguja) que la jugadora acciona con E a su lado; los hechizos no le hacen nada. Sustituye al botón de cualquier magia
## que lanzaba las vagonetas. Va JUNTO a lo que mueve, para que se lea qué acciona.
const MODOS: Array = ["magia", "agua", "presencia", "palanca"]
const COLOR: Dictionary = {"magia": Color(0.85, 0.3, 0.25), "agua": Color(0.3, 0.6, 1.0), "presencia": Color(0.95, 0.8, 0.3), "palanca": Color(0.6, 0.45, 0.3)}
const RADIO_BOTON: float = 0.42
const ALTO_BOTON: float = 0.9
const GROSOR_PLACA: float = 0.1
const CADA: float = 0.1                    ## s entre dos lecturas de presencia
const PLACA_CUEVA: String = "res://arte/piezas/placa_presion_cueva.tscn"   ## la losa con anillo y runa de la hoja D2 (1,8 × 1,8, 0,2 de alto)
const HUNDIDO_PLACA: float = 0.04          ## cuánto baja la placa al pisarla
## El color de la pista (`pista`) según su primer sello: tierra ocre, agua azul, fuego naranja (nunca amarillo).
const COLOR_PISTA: Dictionary = {"tierra": Color(0.9, 0.68, 0.42), "agua": Color(0.55, 0.8, 1.0), "fuego": Color(1.0, 0.5, 0.25)}

var modo: String = "magia"
var celda: Vector2i = Vector2i.ZERO
var rearme: float = 0.0
var cuerpos: Array = []                    ## Node3D extra que también pisan la placa (un tronco, un goblin…)
var modelo: String = ""                    ## 23/10: «cueva» = la placa de piedra de la Cueva (PLACA_CUEVA) en vez de la losa ocre; solo en modo presencia
var pista: Array = []                      ## 26/11 (playtest de la balanza: Pablo lanzó la plataforma de tierra, que nace bajo los pies): el hechizo que pide la placa,
                                           ## en sellos y glifos («tierra», «barrera»); se escribe encima, «TIERRA + BARRERA», en el color del primer sello
var peso_min: int = 0                      ## 5/11: > 0 = placa de PESO (solo modo presencia): se pisa con esa suma de `peso_valor` de lo que haya encima (grupo `peso`), no con la jugadora
var solo_pisada: bool = false              ## 8/12 (`pisada=si`, lámina de tierra 4 «la cuña y la compuerta»): la placa solo siente a quien la PISA (la jugadora o los `cuerpos`): la tierra (escalón, tramo, bloque) y lo que pesa
                                           ## ya no la pulsan. Sin esto, dejar un escalón en la placa mantendría abierta una reja que solo debe abrirse mientras alguien está de pie en ella
var _avisado_ligero: bool = false
var activo: bool = false                  ## pulsado y aún sin rearmar (o pisado)
var veces: int = 0                         ## cuántas veces se ha disparado (para las pruebas)
var _t_rearme: float = 0.0
var _t_lectura: float = 0.0
var _cuerpo: Node3D = null                 ## la losa o el botón (un MeshInstance3D) o, con `modelo`, la escena de la placa
var _mat: StandardMaterial3D = null
var _y_sin_peso: float = INF
var cuerdas_rotas: int = 0                 ## 26/12: las de su conexión que se han quemado: pisada, no tira de nada hasta que vuelven (`estructura_cuerda_3d.gd`)
var _hundida_sin_cuerda: bool = false      ## …y sigue hundida mientras tenga peso encima
var _hundimiento_visual: float = 0.0
var _tween_hundimiento: Tween


func preparar(p_celda: Vector2i, p_modo: String = "magia", p_rearme: float = 0.0) -> void:
	celda = p_celda
	modo = p_modo if MODOS.has(p_modo) else "magia"
	rearme = p_rearme
	position = Terreno3D.centro_de(celda, Terreno3D.y_pies(celda))


func _ready() -> void:
	if modo == "agua":
		add_to_group(HechizoVivo.GRUPO_TOCA_AGUA)       # 13/11: el agua de una barrera/volumen que lo cubre lo pulsa (no es Reactivo3D: el contacto no lo veía)
	monitoring = false
	monitorable = true
	collision_mask = 0
	collision_layer = 0 if modo in ["presencia", "palanca"] else Lanzador3D.CAPA_REACTIVO     # 16/12: la palanca no es blanco de hechizos (como la aguja)
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	if modo == "presencia":
		caja.size = Vector3(Terreno3D.casilla * 0.8, GROSOR_PLACA, Terreno3D.casilla * 0.8)
		forma.position = Vector3(0.0, GROSOR_PLACA * 0.5, 0.0)
	else:
		caja.size = Vector3(RADIO_BOTON * 2.2, ALTO_BOTON, RADIO_BOTON * 2.2)
		forma.position = Vector3(0.0, ALTO_BOTON * 0.5, 0.0)
	forma.shape = caja
	add_child(forma)
	_dibujar()
	if _cuerpo != null: _y_sin_peso = _cuerpo.position.y
	# 4/12 (Pablo): sin rótulo fijo encima («CUALQUIER MAGIA», «SOLO AGUA», «PÍSAME», «PESO N»). El estado se tiene que ver a simple vista, sin texto.
	if not pista.is_empty():
		var pi := Label3D.new()
		pi.name = "Pista"
		pi.text = " + ".join(pista.map(func(x) -> String: return String(x).to_upper()))
		pi.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		pi.font_size = 26
		pi.outline_size = 8
		pi.pixel_size = 0.005
		pi.modulate = COLOR_PISTA.get(String(pista[0]), Color(1.0, 0.9, 0.75))
		pi.position = Vector3(0.0, (ALTO_BOTON if modo != "presencia" else 0.0) + 0.55, 0.0)
		add_child(pi)
	set_process(true)


## 2/12/2026 (docs/ANALISIS_PLACEHOLDERS_RUINAS_2026-12-02.html): modelos de las RUINAS con piezas que ya existían, en vez de las cajas de
## color. La maqueta lo pone a «ruinas» en el estilo ruinas (los pulsadores sin `modelo` lo toman); "" = como siempre. Solo aspecto: la
## colisión, el rótulo, el hundimiento y la lógica no cambian.
##   · placa de PESO -> `placa_peso` (redonda, borde de piedra); placa de presencia -> la losa de la Cueva (`placa_presion_cueva`).
##   · pulsador de AGUA -> la pila de ofrenda tallada con una lámina de agua que se enciende al mojarla.
##   · pulsador de MAGIA -> pedestal y botón hundible de `puzle_dungeon.glb` (`pulsador_base` + `pulsador_boton`) con un aro que brilla.
static var modelo_por_defecto: String = ""
const PLACA_PESO: String = "res://arte/piezas/placa_peso.tscn"
const PILA_OFRENDA: String = "res://arte/piezas/pila_ofrenda.tscn"
const PUZLE_DUNGEON: String = "res://arte/meshy/puzle/puzle_dungeon.glb"
## Medidas a las que se encajan (u): placa = lado de la losa de siempre; pila y pedestal = ancho del botón de siempre.
const ANCHO_PILA: float = 1.05
const ANCHO_PEDESTAL: float = 1.1


## 25/12/2026 · LA CUNA (Pablo: «lo que se empuja es redondo y encaja en un hueco redondo»): la placa de PESO de una casilla es un hueco donde se mete la bola. En ruinas, `go_placa`
## (brocal fijo y losa con cuenco); en el resto, `ca_placa` (marco de tablas). `_cuerpo` = el hijo `tabla`, que es lo que se hunde. Solo aspecto. Sin el modelo, la placa de antes.
const CUNA_RUINAS: Dictionary = {"ruta": "res://arte/gondemunde/go_placa.glb", "escala": 1.0, "alza": 0.0, "tabla": 0.0, "hondo": 0.07, "centro": 0.072, "borde": 0.128}
const CUNA_BOSQUE: Dictionary = {"ruta": "res://arte/bosque03/ca_placa.glb", "escala": 0.9, "alza": 0.06, "tabla": 0.11, "hondo": 0.07, "centro": -0.1, "borde": 0.19}
var _cuna: Dictionary = {}                 ## la de arriba que se ha montado ({} = no hay)
var _hondo_peso: float = HUNDIDO_PESO


func _poner_cuna(c: Dictionary) -> bool:
	if peso_min <= 0 or not bandeja.is_empty() or not ResourceLoader.exists(String(c["ruta"])):
		return false
	var escena: PackedScene = load(String(c["ruta"])) as PackedScene
	var n: Node3D = escena.instantiate() as Node3D if escena != null else null
	if n == null:
		return false
	var tabla: Node3D = n.find_child("tabla", true, false) as Node3D
	if tabla == null:
		n.free()
		return false
	n.name = "cuna"
	n.scale = Vector3.ONE * float(c["escala"])
	n.position.y = float(c["alza"])
	add_child(n)
	tabla.position.y += float(c["tabla"])
	_cuerpo = tabla
	_cuna = c
	_hondo_peso = float(c["hondo"])
	add_to_group("cuna_bola")
	return true


## Cuánto baja (o sube) su dibujo una bola que está en `g`: dentro del cuenco, lo que marque la tabla (baja con ella); al entrar, pasa por encima del marco. 0 = fuera.
func apoyo_bola(g: Vector3) -> float:
	var d: float = Vector2(g.x - global_position.x, g.z - global_position.z).length()
	if _cuna.is_empty() or d >= 1.5 or absf(g.y - global_position.y) > 0.4:
		return 0.0
	var k: float = float(_cuna["escala"])
	var centro: float = float(_cuna["alza"]) + (_cuerpo.position.y + float(_cuna["centro"])) * k
	var borde: float = float(_cuna["alza"]) + float(_cuna["borde"]) * k
	if d >= 1.0:
		return lerpf(borde, 0.0, (d - 1.0) / 0.5)
	return lerpf(centro, borde, clampf((d - 0.2) / 0.8, 0.0, 1.0))


func _dibujar() -> void:
	if modo == "agua" and USAR_EMBUDO:
		_dibujar_embudo()
		return
	if modo == "palanca":
		_dibujar_palanca()
		return
	if (modelo if modelo != "" else modelo_por_defecto) == "ruinas" and _dibujar_ruinas():
		return
	if modo == "presencia" and modelo == "cueva" and ResourceLoader.exists(PLACA_CUEVA):
		_cuerpo = (load(PLACA_CUEVA) as PackedScene).instantiate() as Node3D
		add_child(_cuerpo)
		return
	# 13/12 (Pablo, revisión de reactivos, pulsador de magia: «Mejorar el asset, no es intuitivo»): el botón rojo sobre su pedestal se leía como «písame». En TODOS
	# los biomas pasa a ser el PÓRTICO CON CAMPANA de las ruinas (lo que cuelga y se golpea desde lejos: «dispárame»). Sin el GLB, el botón.
	if modo == "magia" and PiezaPuzle3D.usar_modelos and _dibujar_campana():
		return
	if USAR_PIEZA and PiezaPuzle3D.usar_modelos and _dibujar_pieza():
		return
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = COLOR[modo]
	_mat.roughness = 0.6
	var cuerpo_malla := MeshInstance3D.new()
	_cuerpo = cuerpo_malla
	if modo == "presencia":
		var losa := BoxMesh.new()
		losa.size = Vector3(Terreno3D.casilla * 0.8, GROSOR_PLACA, Terreno3D.casilla * 0.8)
		cuerpo_malla.mesh = losa
		cuerpo_malla.position = Vector3(0.0, GROSOR_PLACA * 0.5, 0.0)
	else:
		var base := CylinderMesh.new()
		base.top_radius = RADIO_BOTON * 1.3
		base.bottom_radius = RADIO_BOTON * 1.4
		base.height = ALTO_BOTON * 0.55
		var pie := MeshInstance3D.new()
		pie.mesh = base
		var mp := StandardMaterial3D.new()
		mp.albedo_color = Color(0.45, 0.45, 0.48)
		pie.material_override = mp
		pie.position = Vector3(0.0, ALTO_BOTON * 0.275, 0.0)
		add_child(pie)
		var boton := CylinderMesh.new()
		boton.top_radius = RADIO_BOTON
		boton.bottom_radius = RADIO_BOTON
		boton.height = ALTO_BOTON * 0.45
		cuerpo_malla.mesh = boton
		cuerpo_malla.position = Vector3(0.0, ALTO_BOTON * 0.55 + ALTO_BOTON * 0.225, 0.0)
	cuerpo_malla.material_override = _mat
	add_child(cuerpo_malla)


## 3/12/2026 (decisión de Pablo, DIARIO: «los pulsadores modelados se usan como interruptores»): fuera de las ruinas y de la Cueva el pulsador
## era un cilindro de color y la placa una losa ocre. Ahora se dibujan con las piezas que ya existían para ellos (PiezaPuzle3D): el BOTÓN con
## pedestal de piedra, teñido según el modo (magia rojo, agua azul), y la PLACA con su runa, que se enciende al pisarla. La placa de PESO usa
## `placa_peso`. El hundimiento, el brillo y la vuelta los hace la propia pieza (sus estados); el sonido y los rótulos siguen siendo los de aquí.
## `USAR_PIEZA = false` vuelve a los cilindros. Las pruebas sin modelos (`PiezaPuzle3D.usar_modelos = false`) tampoco pasan por aquí.
const USAR_PIEZA: bool = true
## 22/12/2026 · BÁSCULA (`bandeja=<casillas>`, con `peso=`): la placa de peso ocupa varias casillas y suma lo que haya en todas. Se dibuja con `bandeja_peso_3d.gd`.
var bandeja: Array = []
var balanza: bool = false        ## 25/12: `balanza=si` con `bandeja=` de dos casillas: se dibuja como balanza de dos platos (`balanza_peso_3d.gd`); la cuenta es la misma
var _bandeja: Node3D = null
var _peso_visto: int = -1
var _pieza: PiezaPuzle3D = null
func _dibujar_pieza() -> bool:
	if modo == "presencia" and peso_min > 0:
		if not bandeja.is_empty():
			_bandeja = (load("res://objetos/balanza_peso_3d.gd" if balanza else "res://objetos/bandeja_peso_3d.gd") as GDScript).new()
			add_child(_bandeja)
			_bandeja.call("montar", bandeja, celda, peso_min)
			return true
		if _poner_cuna(CUNA_BOSQUE):
			return true
		if not ResourceLoader.exists(PLACA_PESO):
			return false
		_cuerpo = (load(PLACA_PESO) as PackedScene).instantiate() as Node3D
		add_child(_cuerpo)
		encajar(_cuerpo, Terreno3D.casilla * 0.8)
		return true
	var familia: String = "placa" if modo == "presencia" else "pulsador"
	var p: PiezaPuzle3D = PiezaPuzle3D.crear(familia, {} if modo == "presencia" else {"tinte": modo})
	if p == null:
		return false
	p.sonido = false
	p.runa_luce = modo != "presencia"        # 13/12 (Pablo: «No es necesaria la runa pintada en amarillo. Quítalo cuando se pisa»): la placa solo se hunde
	add_child(p)
	_pieza = p
	_cuerpo = p.find_child("tapa" if modo == "presencia" else "boton", true, false) as Node3D
	_mat = StandardMaterial3D.new()          # (sin dibujar: `_rechazar` lo pide para el temblor del botón)
	return true


## 3/12/2026 (Pablo: «no nos debería valer un botón de CUALQUIER MAGIA: debe ser legible sin cartel»; arte/meshy/PROMPTS_ACTIVADORES.md): los
## ACTIVADORES de las ruinas que se entienden sin rótulo (arte/meshy/activadores/piezas, Meshy arreglado en Blender):
##   · placa de presencia -> `losa_pisar` (losa con dos huellas talladas: «písame»);
##   · placa de PESO      -> `losa_peso` (losa grande con la huella de un bloque y una argolla: «aquí va algo pesado»);
##   · pulsador de MAGIA  -> `campana_portico` (pórtico con campana: «dale desde lejos»); al acertar, la campana se BALANCEA.
## Con ellos no se pone el rótulo del modo (sí la `pista` y un `etiqueta` puesto a mano). Si falta el GLB, lo de antes.
const ACTIVADOR: String = "res://arte/meshy/activadores/piezas/%s.glb"
const ANCHO_LOSA_PISAR: float = 1.2
const ANCHO_CAMPANA: float = 1.5
var _campana: Node3D = null              ## la campana que cuelga del pórtico (se balancea sobre su gancho)
## 15/12/2026 (idea «campana señuelo» de la tanda reactivos_totk, aceptada por Pablo): la campana del pulsador de MAGIA es un RUIDO del mundo
## (`Combate3D.ruido`, el oído de RF03): los enemigos sin objetivo que estén a `ruido_casillas` o menos van a mirar; el de puesto solo gira la cabeza.
## No depende del sonido ni del modelo. `ruido=0` en el mapa la deja muda.
const RUIDO_CAMPANA: float = 6.0         ## casillas a las que se oye (alcance corto: no vacía un campamento entero)
var ruido_casillas: float = RUIDO_CAMPANA
var ruidos: int = 0                      ## tañidos dados como ruido (las pruebas)
var oyeron: int = 0                      ## enemigos que oyeron el último
var _sin_rotulo: bool = false


static func activador(nombre: String) -> Node3D:
	var ruta: String = ACTIVADOR % nombre
	if not ResourceLoader.exists(ruta):
		return null
	return (load(ruta) as PackedScene).instantiate() as Node3D


## Balanceo de la campana: `fuerza` en radianes del primer vaivén (acierto 0,5; golpe que no vale 0,15).
func _tanir(fuerza: float) -> void:
	if _campana == null or not is_inside_tree():
		return
	var tw: Tween = create_tween()
	var a: float = fuerza
	for i in range(4):
		tw.tween_property(_campana, "rotation:x", a, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		a = -a * 0.55
	tw.tween_property(_campana, "rotation:x", 0.0, 0.2).set_trans(Tween.TRANS_SINE)


## El pórtico con campana del pulsador de MAGIA (3/12 en las ruinas; 13/12 en todos los biomas). false si falta el GLB.
func _dibujar_campana() -> bool:
	var portico: Node3D = activador("campana_portico")
	if portico == null:
		return false
	add_child(portico)
	encajar(portico, ANCHO_CAMPANA)
	_campana = portico.find_child("campana", true, false) as Node3D
	_cuerpo = _campana
	_mat = StandardMaterial3D.new()      # (sin dibujar: `_rechazar` lo pide)
	_sin_rotulo = true
	return true


## Las piezas de las ruinas (ver `modelo_por_defecto`). false si falta alguna: se dibuja como siempre.
func _dibujar_ruinas() -> bool:
	match modo:
		"presencia":
			if _poner_cuna(CUNA_RUINAS):
				_sin_rotulo = true
				return true
			var losa: Node3D = activador("losa_peso" if peso_min > 0 else "losa_pisar")
			if losa != null:
				add_child(losa)
				encajar(losa, Terreno3D.casilla * 0.8 if peso_min > 0 else ANCHO_LOSA_PISAR)
				_cuerpo = losa
				_sin_rotulo = true
				return true
			var ruta: String = PLACA_PESO if peso_min > 0 else PLACA_CUEVA
			if not ResourceLoader.exists(ruta):
				return false
			_cuerpo = (load(ruta) as PackedScene).instantiate() as Node3D
			add_child(_cuerpo)
			encajar(_cuerpo, Terreno3D.casilla * 0.8)
			return true
		"agua":
			if not ResourceLoader.exists(PILA_OFRENDA):
				return false
			var pila: Node3D = (load(PILA_OFRENDA) as PackedScene).instantiate() as Node3D
			add_child(pila)
			var alto: float = encajar(pila, ANCHO_PILA)
			# La lámina de agua: es la parte que se hunde un poco y brilla al mojarla.
			var lamina := MeshInstance3D.new()
			var disco := CylinderMesh.new()
			disco.top_radius = ANCHO_PILA * 0.3
			disco.bottom_radius = ANCHO_PILA * 0.3
			disco.height = 0.02
			lamina.mesh = disco
			_mat = StandardMaterial3D.new()
			_mat.albedo_color = Color(0.3, 0.55, 0.85, 0.85)
			_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_mat.roughness = 0.1
			lamina.material_override = _mat
			lamina.position = Vector3(0.0, alto * 0.82, 0.0)
			add_child(lamina)
			_cuerpo = lamina
			return true
		"magia":
			if _dibujar_campana():
				return true
			if not ResourceLoader.exists(PUZLE_DUNGEON):
				return false
			var glb: Node = (load(PUZLE_DUNGEON) as PackedScene).instantiate()
			var base: Node3D = glb.find_child("pulsador_base", true, false) as Node3D
			var boton: Node3D = glb.find_child("pulsador_boton", true, false) as Node3D
			if base == null or boton == null:
				glb.free()
				return false
			# Las dos piezas van juntas en el GLB: se sacan conservando su posición relativa y se encaja el pedestal.
			var juntas := Node3D.new()
			add_child(juntas)
			var desplaza: Vector3 = base.position
			for pieza in [base, boton]:
				var p: Node3D = (pieza as Node3D).duplicate() as Node3D
				p.position -= Vector3(desplaza.x, 0.0, desplaza.z)
				juntas.add_child(p)
				if pieza == boton:
					_cuerpo = p
			glb.free()
			var alto_m: float = encajar(juntas, ANCHO_PEDESTAL)
			var aro := MeshInstance3D.new()
			var toro := TorusMesh.new()
			toro.inner_radius = ANCHO_PEDESTAL * 0.36
			toro.outer_radius = ANCHO_PEDESTAL * 0.42
			aro.mesh = toro
			_mat = StandardMaterial3D.new()
			_mat.albedo_color = COLOR[modo].darkened(0.3)
			_mat.roughness = 0.5
			aro.material_override = _mat
			aro.position = Vector3(0.0, alto_m * 0.55, 0.0)
			aro.scale = Vector3(1.0, 0.4, 1.0)
			add_child(aro)
			return true
	return false


## --- PALANCA (16/12/2026) ---
## El detonador del pack Lost Cave (el mismo de la aguja, `Aguja3D.montar_detonador`): al accionarlo con E, el asa en T BAJA (el émbolo) y lo
## que mueve se pone en marcha; al rearmarse, sube. Sin el pack, un poste con un mango. El aviso «E · accionar» sale solo con la jugadora al lado.
const ALCANCE_PALANCA: float = 2.7          ## u (como la aguja)
var _aviso_palanca: Label3D = null


func _dibujar_palanca() -> void:
	_mat = StandardMaterial3D.new()          # (sin dibujar: el hundimiento genérico de `_disparar` le pone brillo y no se ve)
	_sin_rotulo = true
	var partes: Dictionary = Aguja3D.montar_detonador(self, Vector3.ZERO)
	if not partes.is_empty():
		_cuerpo = partes["asa"]               # el asa baja con el hundimiento genérico de `_disparar` y sube con `_rearmar`
		return
	var madera := StandardMaterial3D.new()
	madera.albedo_color = COLOR["palanca"]
	var poste := MeshInstance3D.new()
	var bp := BoxMesh.new()
	bp.size = Vector3(0.5, 0.5, 0.5)
	poste.mesh = bp
	poste.material_override = madera
	poste.position = Vector3(0.0, 0.25, 0.0)
	add_child(poste)
	var mango := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.5, 0.08, 0.08)
	mango.mesh = bm
	mango.material_override = madera
	mango.position = Vector3(0.0, 0.75, 0.0)
	add_child(mango)
	_cuerpo = mango


func _jugadora_cerca(alcance: float) -> bool:
	if not is_inside_tree():
		return false
	var j: Node3D = Puzle3D.jugador_nodo(get_tree(), null)
	if j == null:
		return false
	var d: Vector3 = j.global_position - global_position
	d.y = 0.0
	return d.length() <= alcance


func _unhandled_input(ev: InputEvent) -> void:
	if modo != "palanca" or not ev.is_action_pressed("interactuar", false):     # E, sin repetición
		return
	if _jugadora_cerca(ALCANCE_PALANCA):
		pulsar()
		get_viewport().set_input_as_handled()


func _ver_aviso_palanca() -> void:
	if _aviso_palanca == null:
		_aviso_palanca = Label3D.new()
		_aviso_palanca.text = "E · accionar"
		_aviso_palanca.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_aviso_palanca.no_depth_test = true
		_aviso_palanca.font_size = 40
		_aviso_palanca.pixel_size = 0.006
		_aviso_palanca.outline_size = 10
		_aviso_palanca.modulate = Color(1.0, 0.92, 0.6)
		_aviso_palanca.position = Vector3(0.0, 1.5, 0.0)
		add_child(_aviso_palanca)
	_aviso_palanca.visible = not activo and _jugadora_cerca(ALCANCE_PALANCA)


## 7/12/2026 (decisión de Pablo, DIARIO; arte/meshy/PROMPTS_ACTIVADOR_AGUA.md): el pulsador de AGUA es un EMBUDO de bronce sobre un pie de
## piedra, con la boca abierta hacia arriba («échame agua»). Al mojarlo se llena un instante y el agua se va por el surco hasta la columna
## con flotador junto a lo que abre (objetos/conexiones_puzle_3d.gd). Piezas simples hasta que lleguen los GLB de Meshy. En todos los
## biomas. `USAR_EMBUDO = false` vuelve a la pila y al botón azul.
const USAR_EMBUDO: bool = true
const BRONCE: Color = Color(0.66, 0.52, 0.3)
var _embudo_agua: MeshInstance3D = null      ## la lámina de agua de la boca (se ve al mojarlo)
var _mat_lamina: StandardMaterial3D = null


## 7/12/2026: con el GLB de Meshy (AcueductoMeshy), la boca mide `DIAMETRO_BOCA` u; la lámina de agua sigue la pared medida.
const DIAMETRO_BOCA: float = 0.95
var _embudo_modelo: Node3D = null            ## el GLB (escalado); su +X es el caño: se gira hacia donde sale el surco
var _nivel_embudo: float = 0.0
var t_vaciar: float = 0.9                    ## 7/12: lo que tarda en vaciarse por el caño (ConexionesPuzle3D lo iguala a lo que tarda el agua en recorrer el surco)


func _dibujar_embudo() -> void:
	if AcueductoMeshy.hay("embudo"):
		_dibujar_embudo_meshy()
		return
	var piedra := StandardMaterial3D.new()
	piedra.albedo_color = Color(0.42, 0.4, 0.42)
	piedra.roughness = 0.85
	var pie := MeshInstance3D.new()
	var bp := BoxMesh.new()
	bp.size = Vector3(0.62, 0.42, 0.62)
	pie.mesh = bp
	pie.material_override = piedra
	pie.position = Vector3(0.0, 0.21, 0.0)
	add_child(pie)
	var cano := MeshInstance3D.new()
	var bc := BoxMesh.new()
	bc.size = Vector3(0.16, 0.12, 0.32)
	cano.mesh = bc
	cano.material_override = piedra
	cano.position = Vector3(0.0, 0.1, 0.4)
	cano.name = "Caño"
	add_child(cano)
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = BRONCE
	_mat.metallic = 0.25
	_mat.roughness = 0.5
	var cono := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.52
	cm.bottom_radius = 0.13
	cm.height = 0.5
	cm.radial_segments = 20
	cono.mesh = cm
	cono.material_override = _mat
	cono.position = Vector3(0.0, 0.42 + 0.25, 0.0)
	cono.rotation = Vector3(deg_to_rad(-12.0), 0.0, 0.0)       # un poco inclinado hacia la cámara
	add_child(cono)
	_cuerpo = cono
	var borde := MeshInstance3D.new()
	var tb := TorusMesh.new()
	tb.inner_radius = 0.46
	tb.outer_radius = 0.56
	borde.mesh = tb
	borde.material_override = _mat
	borde.position = Vector3(0.0, 0.25, 0.0)
	cono.add_child(borde)
	# La boca: un hueco oscuro y, encima, la lámina de agua (invisible en seco).
	var hueco := MeshInstance3D.new()
	var dh := CylinderMesh.new()
	dh.top_radius = 0.47
	dh.bottom_radius = 0.47
	dh.height = 0.01
	hueco.mesh = dh
	var mh := StandardMaterial3D.new()
	mh.albedo_color = Color(0.08, 0.07, 0.06)
	hueco.material_override = mh
	hueco.position = Vector3(0.0, 0.245, 0.0)
	cono.add_child(hueco)
	_embudo_agua = MeshInstance3D.new()
	var dl := CylinderMesh.new()
	dl.top_radius = 0.45
	dl.bottom_radius = 0.45
	dl.height = 0.01
	_embudo_agua.mesh = dl
	_mat_lamina = StandardMaterial3D.new()
	_mat_lamina.albedo_color = Color(0.32, 0.6, 0.9, 0.0)
	_mat_lamina.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_lamina.roughness = 0.1
	_mat_lamina.emission_enabled = true
	_mat_lamina.emission = Color(0.32, 0.6, 0.9)
	_mat_lamina.emission_energy_multiplier = 0.3
	_embudo_agua.material_override = _mat_lamina
	_embudo_agua.position = Vector3(0.0, 0.252, 0.0)
	cono.add_child(_embudo_agua)
	_sin_rotulo = true


func _dibujar_embudo_meshy() -> void:
	var me: Dictionary = AcueductoMeshy.m("embudo")
	var giro := Node3D.new()
	giro.name = "Caño"                         # ConexionesPuzle3D lo gira hacia el surco (orientar_cano)
	add_child(giro)
	_embudo_modelo = AcueductoMeshy.pieza("embudo")
	giro.add_child(_embudo_modelo)
	var k: float = DIAMETRO_BOCA / (2.0 * float(me["radio_boca"]))
	_embudo_modelo.scale = Vector3(k, k, k)
	_cuerpo = _embudo_modelo
	_mat = StandardMaterial3D.new()          # (sin dibujar: `_rechazar` lo pide para el temblor)
	_embudo_agua = MeshInstance3D.new()
	_embudo_agua.name = "Lamina"
	_embudo_agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_embudo_agua.material_override = AcueductoMeshy.material_agua()     # el agua aprobada (su nivel lo da la malla, no la transparencia)
	_embudo_modelo.add_child(_embudo_agua)   # en unidades del GLB: la malla sale de sus medidas
	_poner_nivel_embudo(0.0)
	_sin_rotulo = true


## Nivel del embudo de 0 (seco: fondo) a 1 (casi rebosa por la parte baja del borde, la de delante).
func _poner_nivel_embudo(n: float) -> void:
	_nivel_embudo = n
	if _embudo_agua == null or _embudo_modelo == null:
		return
	var me: Dictionary = AcueductoMeshy.m("embudo")
	var fondo: float = float(me["fondo_alto"])
	var nivel: float = lerpf(fondo + 0.004, fondo + (float(me["rebosa_alto"]) - fondo) * 0.85, n)
	_embudo_agua.mesh = AcueductoMeshy.lamina(me, nivel) if n > 0.01 else null


## Gira el embudo para que su caño (+X del GLB) mire hacia `d` (planta) y, si se da `por`, lo corre de lado hasta que la boca del caño
## caiga en la recta que pasa por `por` con esa dirección (la del surco).
func orientar_cano(d: Vector3, por: Vector3 = Vector3.INF) -> void:
	var giro: Node3D = find_child("Caño", false, false) as Node3D
	if giro == null or _embudo_modelo == null:
		return
	d.y = 0.0
	if d.length() < 0.01:
		return
	d = d.normalized()
	giro.rotation.y = atan2(-d.z, d.x)
	giro.position = Vector3.ZERO
	if por != Vector3.INF:
		var off: Vector3 = salida_cano() - por
		off.y = 0.0
		var lado: Vector3 = off - d * off.dot(d)
		giro.global_position -= lado


## Punto global de la boca del caño (abajo, donde el agua sale al surco). Sin el GLB, el centro.
func salida_cano() -> Vector3:
	if _embudo_modelo == null:
		return global_position
	return _embudo_modelo.global_transform * AcueductoMeshy.v3(AcueductoMeshy.m("embudo")["cano_salida"])


## El agua entra en el embudo: la boca se llena, salpica y se vacía por el caño (en ~1 s).
func _llenar_embudo() -> void:
	if _embudo_agua == null or not is_inside_tree():
		return
	if _embudo_modelo != null:
		# Se llena de golpe y se vacía por el fondo: lento al principio (arriba la boca es ancha) y rápido al final (Torricelli en un cono).
		var tw_m: Tween = create_tween()
		tw_m.tween_method(_poner_nivel_embudo, _nivel_embudo, 1.0, 0.12).set_ease(Tween.EASE_OUT)
		tw_m.tween_interval(0.1)
		tw_m.tween_method(_poner_nivel_embudo, 1.0, 0.0, t_vaciar).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		if get_parent() is Node3D:
			var boca: Vector3 = _embudo_modelo.global_transform * AcueductoMeshy.v3(AcueductoMeshy.m("embudo")["boca_centro"])
			preload("res://presentacion/feedback_objeto_3d.gd").rafaga(get_parent() as Node3D, boca + Vector3(0.0, 0.05, 0.0), "gota", Color(0.45, 0.7, 1.0), 10, 1.3)
		return
	var tw: Tween = create_tween()
	tw.tween_property(_mat_lamina, "albedo_color:a", 0.9, 0.08)
	tw.tween_interval(0.35)
	tw.tween_property(_mat_lamina, "albedo_color:a", 0.0, 0.7)
	if get_parent() is Node3D:
		preload("res://presentacion/feedback_objeto_3d.gd").rafaga(get_parent() as Node3D, global_position + Vector3(0.0, 0.95, 0.0), "gota", Color(0.45, 0.7, 1.0), 10, 1.3)


## Escala `n` (uniforme) para que su huella mayor mida `ancho` y apoya su base en y = 0. Devuelve la altura resultante.
static func encajar(n: Node3D, ancho: float) -> float:
	var caja: AABB = aabb_de(n)
	if caja.size == Vector3.ZERO:
		return 0.0
	var k: float = ancho / maxf(caja.size.x, caja.size.z)
	n.scale *= k
	n.position += Vector3(-(caja.get_center().x) * k, -caja.position.y * k, -(caja.get_center().z) * k)
	return caja.size.y * k


## La caja de todas las mallas de `n`, en el espacio de `n` (sin su propia escala).
static func aabb_de(n: Node3D) -> AABB:
	var caja := AABB()
	var primera: bool = true
	for h in n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = h as MeshInstance3D
		if mi.mesh == null:
			continue
		var t := Transform3D.IDENTITY
		var x: Node = mi
		while x != null and x != n:
			if x is Node3D:
				t = (x as Node3D).transform * t
			x = x.get_parent()
		var c: AABB = t * mi.mesh.get_aabb()
		caja = c if primera else caja.merge(c)
		primera = false
	return caja


## --- Contrato con los hechizos (magia y agua) ---

func on_spell_hit(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	if modo == "palanca":
		return                           # 16/12: la palanca solo se acciona con E
	if spell_reacts(rune_data, _direccion, hechizo):
		_disparar(modo)
	elif rune_data != null:
		# 15/10 (Pablo: «pulsando este botón no pasa nada»): un golpe que NO vale también se contesta, para que se sepa que ha llegado.
		_rechazar("YA PULSADO" if activo else ("SOLO AGUA" if modo == "agua" else "NO"))


func spell_reacts(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
	if rune_data == null or modo == "presencia" or modo == "palanca" or activo:
		return false
	if modo == "agua":
		return Materia.riega(Materia.de(hechizo if hechizo != null else rune_data))
	return true


## 7/12/2026 (Pablo: «que no moje todo el grid»): el embudo se bebe el agua que le entra (la manda por su surco); el hechizo que para en él no
## deja charco ni suelo mojado alrededor (HechizoVivo._lo_bebe). Solo el agua: el hielo o el fuego que lo golpean siguen como siempre.
func bebe_materia(elemento: String) -> bool:
	return _embudo_agua != null and elemento == "agua"


func carried_element() -> RuneData:
	return null


func nivel_altura() -> int:
	return 0 if modo == "presencia" else 1


func punto_activacion() -> Vector3:
	return to_global(Vector3(0.0, ALTO_BOTON if modo != "presencia" else GROSOR_PLACA, 0.0))


## Para las pruebas y los botones de la interfaz: dispararlo sin hechizo.
func pulsar() -> void:
	if not activo:
		_disparar(modo)


func _disparar(como: String) -> void:
	activo = true
	veces += 1
	Sfx.play(self, "boton_clic")     # 13/11 (inventario SFX): antes no sonaba
	_t_rearme = rearme
	if modo == "magia" and ruido_casillas > 0.0 and is_inside_tree():
		ruidos += 1
		oyeron = Combate3D.ruido(get_tree(), global_position, ruido_casillas * Terreno3D.casilla)
	if _pieza != null:
		_pieza.poner_estado("hundida" if modo == "presencia" else "hundido")      # 3/12: la pieza modelada se hunde y se enciende sola
	elif _campana != null:
		_tanir(0.5)
	elif _embudo_agua != null:
		_llenar_embudo()                 # 7/12: el embudo no se hunde: se llena y el agua se va por el surco
	elif _cuerpo != null:
		if is_inf(_y_sin_peso): _y_sin_peso = _cuerpo.position.y
		# 3/12 (Pablo: «deja un clic visible cuando pones peso y una animación de meterse para dentro»): la placa de PESO se hundía entre 1,4 y 5 cm en
		# 0,09 s, que desde la cámara no se ve. Ahora baja `HUNDIDO_PESO` (10 cm, según el peso), se pasa un poco y se asienta (el «clac»).
		var hondo: float = 0.12 if modo != "presencia" else (_hondo_peso if peso_min > 0 else HUNDIDO_PLACA)
		_hundimiento_visual = hondo * (clampf(float(peso_en_casilla())/float(peso_min),0.5,1.25) if peso_min>0 else 1.0)
		if _tween_hundimiento != null and _tween_hundimiento.is_valid(): _tween_hundimiento.kill()
		_tween_hundimiento = create_tween()
		if peso_min > 0 and modo == "presencia":
			_tween_hundimiento.tween_property(_cuerpo,"position:y",_y_sin_peso-_hundimiento_visual,0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			_tween_hundimiento.tween_property(_cuerpo,"position:y",_y_sin_peso-_hundimiento_visual,0.09)
		if _mat != null:
			_mat.emission_enabled = true
			_mat.emission = COLOR[modo]
			_mat.emission_energy_multiplier = 0.8
	if modo == "presencia":
		_clic_visible()
	_rotulo(("¡CLAC!" if peso_min > 0 else "PISADA") if modo == "presencia" else "¡CLIC!", Color(0.7, 1.0, 0.7))
	pulsado.emit(como)


## 3/12 (Pablo: «un clic visible cuando pones peso»): lo que se VE al hundirse una placa: un aro de luz que se abre desde el borde y se apaga,
## una nubecilla de polvo y el golpe sordo de la piedra. Vale para la placa de peso y para la de presencia.
const T_ASIENTA: float = 0.35            ## 6/12: s entre el hundimiento de la placa y el asentamiento del mecanismo (revisión SFX R12)
const HUNDIDO_PESO: float = 0.16         ## (3/12, Pablo: «hunde un poco el interruptor hacia el suelo cuando está pisado»: de 0,10 a 0,16; la placa mide 0,245 de alto)
func _clic_visible() -> void:
	if not is_inside_tree():
		return
	Sfx.play(self, "placa_hunde")
	# 6/12 revisión SFX R12: el mecanismo se asienta T_ASIENTA s después del hundimiento (el montaje aprobado). Si ya la han soltado, no suena.
	var asienta: Tween = create_tween()
	asienta.tween_interval(T_ASIENTA)
	asienta.tween_callback(func() -> void:
		if activo:
			Sfx.play(self, "mecanismo_asienta"))
	var radio: float = Terreno3D.casilla * 0.4
	var toro := TorusMesh.new()
	toro.inner_radius = radio * 0.88
	toro.outer_radius = radio
	toro.rings = 24
	toro.ring_segments = 6
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.96, 0.96, 0.92, 0.8)      # 13/12: blanco piedra (era amarillo pálido; Pablo no quiere amarillo en la placa pisada)
	var aro := MeshInstance3D.new()
	aro.mesh = toro
	aro.material_override = mat
	aro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	aro.position = Vector3(0.0, 0.08, 0.0)
	aro.scale = Vector3(0.75, 0.3, 0.75)
	add_child(aro)
	var tw: Tween = create_tween()
	tw.tween_property(aro, "scale", Vector3(1.3, 0.3, 1.3), 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.4)
	tw.tween_callback(aro.queue_free)
	if get_parent() is Node3D:
		preload("res://presentacion/feedback_objeto_3d.gd").rafaga(get_parent() as Node3D, global_position + Vector3(0.0, 0.05, 0.0), "polvo", Color(0.6, 0.58, 0.52), 6, 0.7)


## Feedback de un golpe que no activa: el botón tiembla, se enciende gris un instante y dice por qué (rótulo que se desvanece).
func _rechazar(motivo: String) -> void:
	if _cuerpo == null or _mat == null or not is_inside_tree():
		return
	if _campana != null:
		_tanir(0.15)
		_rotulo(motivo, Color(1.0, 0.85, 0.6))
		return
	var tw: Tween = create_tween()
	tw.tween_property(_cuerpo, "position:x", 0.05, 0.05).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_cuerpo, "position:x", -0.05, 0.05)
	tw.tween_property(_cuerpo, "position:x", 0.0, 0.05)
	var col: Color = _mat.albedo_color
	_mat.albedo_color = Color(0.8, 0.8, 0.8)
	tw.parallel().tween_property(_mat, "albedo_color", col, 0.35)
	_rotulo(motivo, Color(1.0, 0.85, 0.6))


## Un rótulo que sube y se desvanece sobre el pulsador (feedback que se ve desde la cámara del juego).
func _rotulo(texto: String, color: Color) -> void:
	if not is_inside_tree():
		return
	var rot := Label3D.new()
	rot.text = texto
	rot.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rot.font_size = 40
	rot.outline_size = 8
	rot.pixel_size = 0.005
	rot.modulate = color
	rot.position = Vector3(0.0, ALTO_BOTON + 0.5, 0.0)
	add_child(rot)
	var tr: Tween = create_tween()
	tr.tween_property(rot, "position:y", ALTO_BOTON + 1.2, 1.0)
	tr.parallel().tween_property(rot, "modulate:a", 0.0, 1.0)
	tr.tween_callback(rot.queue_free)


## La placa o el botón vuelve arriba (solo lo que se ve).
func _subir() -> void:
	if _pieza != null:
		_pieza.poner_estado("arriba")
	elif _embudo_agua != null:
		pass                             # 7/12: el embudo ya se vació; lo que baja es el flotador de la columna
	elif _cuerpo != null:
		if is_inf(_y_sin_peso): _y_sin_peso = _cuerpo.position.y
		if _tween_hundimiento != null and _tween_hundimiento.is_valid(): _tween_hundimiento.kill()
		_tween_hundimiento = create_tween()
		_tween_hundimiento.tween_property(_cuerpo,"position:y",_y_sin_peso,0.14)
		if _mat != null:
			_mat.emission_enabled = false


func _rearmar() -> void:
	activo = false
	_hundida_sin_cuerda = cuerdas_rotas > 0 and _alguien_encima()
	if not _hundida_sin_cuerda:
		_subir()
	# 6/12/2026: `soltado` sale también al rearmarse una pila (`modo=agua rearme=N`) o un botón de magia: «la reja que se seca» cierra cuando la pila deja de estar mojada. Antes solo lo emitía la placa de presencia.
	soltado.emit()


func _process(delta: float) -> void:
	if modo == "presencia":
		_t_lectura -= delta
		if _t_lectura <= 0.0:
			_t_lectura = CADA
			var pisada: bool = _alguien_encima()
			if _hundida_sin_cuerda and not pisada:
				_hundida_sin_cuerda = false
				_subir()
			var tira: bool = pisada and cuerdas_rotas <= 0
			if tira and not activo:
				_hundida_sin_cuerda = false
				_disparar("presencia")
			elif not tira and activo:
				_rearmar()
			if peso_min > 0:
				# algo encima que pesa menos de lo que pide: se avisa UNA vez («POCO PESO») y se vuelve a avisar si luego se quita y se pone otra cosa
				var p: int = peso_en_casilla()
				var ligero: bool = p > 0 and p < peso_min
				if _bandeja != null:
					if p != _peso_visto:
						_bandeja.call("poner_peso", p)
						if _peso_visto >= 0 and p > _peso_visto and p < peso_min:      # 24/12: al cargar con peso ya puesto, callada
							Sfx.play(self, "placa_hunde", 0.7)
						_peso_visto = p
				elif ligero and not _avisado_ligero:
					_rotulo("POCO PESO (%d de %d)" % [p, peso_min], Color(1.0, 0.85, 0.6))
				_avisado_ligero = ligero
		return
	if modo == "palanca":
		_ver_aviso_palanca()
	if modo == "agua":
		_t_agua -= delta
		if _t_agua <= 0.0:
			_t_agua = CADA_AGUA
			entra_agua = _agua_que_entra()
			if entra_agua:
				if not activo:
					_disparar("agua")
				else:
					_t_rearme = rearme           # mientras le entra agua sigue lleno: el reloj de vaciado no corre
				if _embudo_agua != null and _nivel_embudo < 0.3:
					_llenar_embudo()             # sigue entrando: la boca vuelve a llenarse (y a vaciarse por el caño)
	if activo and rearme > 0.0:
		_t_rearme -= delta
		if _t_rearme <= 0.0:
			_rearmar()


## --- EL EMBUDO SE LLENA CON CUALQUIER AGUA (16/12/2026, fase 0 de docs/PRINCIPIOS_PUZLES_2026-12-16.md, R1 y R2) ---
## Antes solo lo llenaba el GOLPE de un hechizo de agua (y el volumen de agua de un hechizo que lo cubre). Ahora también el agua del mundo:
##   · el chorro de una tinaja que cae en su casilla (`Reactivo3D.vierte_en`);
##   · una fuente del simulador que vierte en su casilla (un caño, el cauce de una tinaja, un manantial: `AguaSim3D.caudal_en`);
##   · el agua simulada que lo cubre hasta la boca, en su casilla o en una vecina (una sala inundada: `PROFUNDIDAD_BOCA`).
## Es un ESTADO: mientras le entra agua sigue lleno (el `rearme` no corre); cuando deja de entrar, se vacía en `rearme` s (la columna gotea)
## y emite `soltado`. Con `rearme=0` se queda lleno para siempre, como antes. El golpe de agua sigue valiendo igual.
const CADA_AGUA: float = 0.2                 ## s entre dos miradas
const PROFUNDIDAD_BOCA: float = 0.6          ## u de agua simulada que cubren la boca del embudo
var _t_agua: float = 0.0
var entra_agua: bool = false                 ## la última mirada encontró agua entrando (las pruebas)
var fuente_agua: String = ""                 ## de dónde vino la última: "tinaja", "fuente" o "inundada" (las pruebas)


func _agua_que_entra() -> bool:
	if not is_inside_tree():
		return false
	for n in get_tree().get_nodes_in_group("reactivo3d"):
		if n != null and is_instance_valid(n) and n.has_method("vierte_en"):
			var p: Vector3 = n.call("vierte_en")
			if p != Vector3.INF and Terreno3D.celda_de(p) == celda:
				fuente_agua = "tinaja"
				return true
	var sim = Terreno3D.agua_sim
	if sim == null:
		return false
	if sim.caudal_en(celda) > 0.0:
		fuente_agua = "fuente"
		return true
	if sim.profundidad_casilla(celda) >= PROFUNDIDAD_BOCA:      # solo su casilla: un río hondo al lado NO lo llena (no resolvería solo puzles aceptados)
		fuente_agua = "inundada"
		return true
	return false


## 5/11/2026 · PLACA DE PESO (`peso_min` > 0, docs/ROCAS_EMPUJABLES_2026-11-05.md): lo que hay en su casilla del grupo `peso` suma su `peso_valor` (roca pequeña 1, mediana 2, bloque de piedra 3;
## cualquier otro «peso», p. ej. el bloque de tierra del hechizo, vale 1). Se pisa con `peso_min` o más. La jugadora y `cuerpos` NO cuentan: la placa pide carga, no presencia.
## 22/12: la cuenta es la común (`nucleo/peso_3d.gd`): también pesan un barril (1) y un enemigo (1).
const Peso = preload("res://nucleo/peso_3d.gd")
func peso_en_casilla() -> int:
	if bandeja.is_empty() or not is_inside_tree():
		return Peso.en_casilla(get_tree(), celda) if is_inside_tree() else 0
	var total: int = 0
	for c in bandeja:
		total += Peso.en_casilla(get_tree(), c)
	return total


## ¿Pisa esta placa la casilla `c`? (la suya, o cualquiera de su bandeja).
func cubre(c: Vector2i) -> bool:
	return c == celda or bandeja.has(c)


## ¿Hay tierra de un hechizo en la casilla de la placa? Lo sabe el lanzador (`Lanzador3D.hay_tierra_en`).
func _tierra_de_hechizo() -> bool:
	if not is_inside_tree():
		return false
	for grupo in ["spellcaster", "player"]:
		var lanz: Node = get_tree().get_first_node_in_group(grupo)
		if lanz != null and lanz.has_method("hay_tierra_en"):
			return bool(lanz.call("hay_tierra_en", celda))
	return false


## 15/12 (pruebas de física): con `goblins=si` en la plantilla, un goblin vivo en la casilla también la pisa.
var acepta_goblins := false


func _alguien_encima() -> bool:
	if peso_min > 0:
		return peso_en_casilla() >= peso_min
	if acepta_goblins and is_inside_tree():
		for g in get_tree().get_nodes_in_group("combate3d"):
			if g is Combate3D and g.es_goblin and not g.muerto and Terreno3D.celda_de(g.global_position) == celda:
				return true
	for n in cuerpos:
		if is_instance_valid(n) and Terreno3D.celda_de((n as Node3D).global_position) == celda:
			return true
	# 27/10: lo que PESA (el bloque de tierra de un hechizo, grupo «peso») también la pisa: la barrera de tierra puesta a distancia sujeta una placa.
	if is_inside_tree() and not solo_pisada:
		for n in get_tree().get_nodes_in_group("peso"):
			if n is Node3D and is_instance_valid(n) and Terreno3D.celda_de((n as Node3D).global_position) == celda:
				return true
	if not solo_pisada and is_inside_tree() and Peso.Choques.PESO_COMUN and Peso.barriles_en(get_tree(), celda) > 0:
		return true                       # 22/12: un barril encima también la pisa
	if not solo_pisada and is_inside_tree() and Peso.Quimica.vale(Peso.REGLA_PESO_CAJAS) and Peso.rompibles_en(get_tree(), celda) > 0:
		return true                       # 22/12 (regla `peso_cajas`): una caja o un jarrón lleno también; si no, la placa sin peso era la única que no los sentía
	if not solo_pisada and _tierra_de_hechizo():
		return true                       # 6/12: cualquier tierra en la casilla la pisa (ver `peso_en_casilla`)
	for grupo in ["spellcaster", "player"]:
		var lanz: Node = get_tree().get_first_node_in_group(grupo)
		if lanz != null and lanz.get("jugador") != null:
			var j: Node3D = lanz.get("jugador") as Node3D
			# El muñeco (`pj`) es el que anda; Jugador3D solo adopta su posición cuando lo mueven desde fuera (15/10: la placa no notaba
			# al jugador andando, solo al teletransportarlo).
			var quien: Node3D = (j.get("pj") as Node3D) if j.get("pj") != null else j
			return Terreno3D.celda_de(quien.global_position) == celda
	return false
