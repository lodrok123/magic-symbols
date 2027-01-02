# Pj3D · equipo y ropa: prendas y resguardo, piezas colgadas del esqueleto y de las manos, bastón, arco y flecha, chispas de la mano.
extends "res://jugador/pj/pj_cuerpo.gd"

## Ropa por piezas (Ropa3D) que lleva puesta un personaje al cargarlo: id -> [ids de prenda de arte/modelos/ropa.json]. Sin entrada, el modelo va como viene.
## 12/11 (atuendos, `Atuendos`): se empieza con el atuendo de viaje verde (túnica, capa corta y capucha, recuperadas de git como `capa_verde` y `capucha_verde`);
## el uniforme de Monte Sumicio (`piernas`, `capa`, `capucha`; 11/11) y el atuendo del lobo se compran a la librera y se ponen desde el Vestuario del menú.
const ROPA_POR_DEFECTO: Dictionary = {
	"jugadora_base": ["tunica", "capa_verde", "capucha_verde"],
	"jugadora_intermedia": ["aventurera_int"],
	# 1/1/2027: los habitantes nacen con camisa, pantalón y botas (el cuerpo es un cuerpo en ropa interior). No es ropa FIJA: quien los viste
	# (su oficio) puede quitársela.
	"habitante_mujer": ["conjunto_int"],
	"habitante_varon": ["conjunto_var"],
	"habitante_grueso": ["conjunto_var"],
	"habitante_mujer_voluptuosa": ["conjunto_int"],
	"habitante_mujer_rellena": ["conjunto_int"],
	"habitante_mujer_gruesa": ["conjunto_int"],
	"habitante_mujer_robusta": ["conjunto_int"],
	"habitante_mujer_delgada": ["conjunto_int"],
}

## Ropa FIJA (3/12): prendas que el personaje lleva SIEMPRE debajo de todo y que no cuentan como ropa puesta: ni se quitan (`quitar_ropa`), ni salen en
## `ropa_puesta` (no se guardan en la partida ni las toca el Vestuario). La jugadora nueva es un cuerpo descalzo en ropa interior: su camisa, pantalón y botas.
const ROPA_FIJA: Dictionary = {
	"jugadora_intermedia": ["conjunto_int"],
}

var _chispas: Node3D = null      ## BoneAttachment3D con las partículas de la mano mientras se lanza

## Pone la prenda `prenda_id` (arte/modelos/ropa.json, ver Ropa3D) sobre el cuerpo: sigue el esqueleto y por tanto todas las animaciones. true si quedó puesta.
## Solo para modelos con el esqueleto de jugadora_base (las prendas llevan sus nombres de hueso).
func poner_ropa(prenda_id: String) -> bool:
	if _modelo == null:
		return false
	# 3/12: cada prenda está encajada para UN cuerpo (ropa.json «cuerpo»; sin él, jugadora_base). La del otro cuerpo no se pone: saldría deformada o invisible.
	# 1/1/2027: y ya son tres cuerpos (el habitante varón tiene malla propia): la prenda tiene que ser del cuerpo de ESTE personaje.
	if String(Ropa3D.datos_de(prenda_id).get("cuerpo", "jugadora_base")) != cuerpo_de_ropa(personaje):
		return false
	var puesta := Ropa3D.poner(_modelo, prenda_id, _preparar_prenda) != null
	if puesta and prenda_id in ["aventurera_int", "teja_int", "loberno_int", "tunica_campana_int", "chaleco_rojo_int"]:
		_ajustar_resguardo(true)
	if puesta:
		_atuendo_vigente = false
		_actualizar_pelo_suelto()
	return puesta

## Lo que Ropa3D.poner hace con cada prenda antes de colgarla: darle la forma del cuerpo (FORMA_DE) y los materiales del personaje.
func _preparar_prenda(nodo: Node3D) -> void:
	_dar_forma(nodo)
	var desde: int = _juguete.size()
	_preparar_materiales(nodo)
	# 1/1/2027 (cabezas de recambio): una pieza que es CUERPO (material `piel…` o `pelo…`) se ilumina como el cuerpo. Las prendas que se ponen
	# después de cargar se quedan con luz por píxel aunque el cuerpo vaya en luz plana: en la ropa no se nota, pero una cara sombreada sobre un
	# cuello plano se veía más pálida que él, con la costura a la vista.
	for i in range(desde, _juguete.size()):
		var control: StandardMaterial3D = _juguete[i][0]
		if control.resource_name.begins_with("piel") or control.resource_name.begins_with("pelo"):
			control.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if modo_luz == 0 else BaseMaterial3D.SHADING_MODE_PER_PIXEL
			if not _recolor.is_empty():
				MaterialPersonaje3D.recolorear(_juguete[i][1] as ShaderMaterial, _recolor[0] as Color, _recolor[1] as Color)
	sincronizar_juguete()
	# Qué materiales de juguete son de esta prenda (para teñirla: `tenir_prenda`). Ropa3D.poner ya le ha puesto `ropa_id` a la malla.
	for mi in nodo.find_children("*", "MeshInstance3D", true, false):
		if mi.has_meta("ropa_id"):
			var suyos: Array = []
			for i in range(desde, _juguete.size()):
				suyos.append(_juguete[i][1])
			# 2/1/2027 (mouras): el brillo blanco del juguete se suma igual a toda superficie; en tela oscura salía gris y en la crema quemaba el
			# bordado. Una prenda de ropa.json con `brillo` (0..1) se queda con esa parte; sin el campo, todo como siempre.
			var brillo: float = float(Ropa3D.datos_de(String(mi.get_meta("ropa_id"))).get("brillo", 1.0))
			if brillo < 1.0:
				for sm in suyos:
					(sm as ShaderMaterial).set_shader_parameter("matcap_intensidad", MaterialPersonaje3D.MATCAP_INTENSIDAD * brillo)
			_juguete_de_prenda[String(mi.get_meta("ropa_id"))] = suyos

## Da a las mallas con piel de `nodo` (el modelo recién cargado, o una prenda) la forma del cuerpo de este personaje. Antes de `_preparar_materiales`:
## la malla nueva trae los materiales de la original y las superficies en el mismo orden.
func _dar_forma(nodo: Node3D) -> void:
	for forma in String(FORMA_DE.get(personaje, "")).split("+", false):
		if forma == "varon":
			FormaVaron.dar_forma(nodo, _esqueleto())
		elif forma == "cabeza_aparte":
			CabezaAparte.partir(nodo)
		else:
			Silueta.dar_forma(nodo, _esqueleto(), forma)

## Lo último que pidió `colorear` ([pelo, piel]): una cabeza de recambio que se ponga después sale ya con esos colores. Vacío = los de la textura.
var _recolor: Array = []

## COLOR DE PELO Y TONO DE PIEL del cuerpo (1/1/2027, habitantes): `pelo` sustituye al color del pelo de la textura (alfa 0 = el suyo) y `piel` multiplica
## la piel (blanco = la suya). Va por texel en el shader de juguete (MaterialPersonaje3D, RECOLOR), solo en las superficies del CUERPO (`piel*`, `pelo*`):
## la ropa no se toca. Devuelve cuántas superficies coloreó (0 si el personaje no lleva el material de juguete o su cuerpo no es de superficies con nombre).
func colorear(pelo: Color, piel: Color) -> int:
	_recolor = [pelo, piel]
	var n: int = 0
	for e in _juguete:
		var nombre: String = (e[0] as StandardMaterial3D).resource_name
		if nombre.begins_with("piel") or nombre.begins_with("pelo"):
			MaterialPersonaje3D.recolorear(e[1] as ShaderMaterial, pelo, piel)
			n += 1
	return n

## TIÑE LA TELA de una prenda puesta (1/1/2027, piezas de los habitantes): la misma túnica en verde, granate o azul sin otra textura. `telas` son hasta dos
## ventanas de color con su cambio (MaterialPersonaje3D.tenir); vacío la deja como viene. Devuelve cuántas superficies tiñó (0 si no la lleva puesta).
## Hay que llamarlo después de `poner_ropa`: una prenda que se quita y se vuelve a poner estrena materiales.
func tenir_prenda(prenda_id: String, telas: Array) -> int:
	if _modelo == null or Ropa3D.puesta(_modelo, prenda_id) == null:
		return 0
	var suyos: Array = _juguete_de_prenda.get(prenda_id, [])
	for m in suyos:
		MaterialPersonaje3D.tenir(m as ShaderMaterial, telas)
	return suyos.size()

## Pone la ropa de serie del personaje (ROPA_POR_DEFECTO). La usa `cargar` y, al leer una partida, quien se quede sin nada puesto (3/12: una partida guardada
## con la jugadora anterior trae prendas que el cuerpo nuevo no admite).
func vestir_por_defecto() -> void:
	for prenda in (ROPA_POR_DEFECTO.get(personaje, []) as Array):
		poner_ropa(String(prenda))

func quitar_ropa(prenda_id: String) -> void:
	if (ROPA_FIJA.get(personaje, []) as Array).has(prenda_id):
		return
	if _modelo != null:
		Ropa3D.quitar(_modelo, prenda_id)
		_atuendo_vigente = false
		if prenda_id in ["aventurera_int", "teja_int", "loberno_int", "tunica_campana_int", "chaleco_rojo_int"]:
			_ajustar_resguardo(false)
		_actualizar_pelo_suelto()

func _actualizar_pelo_suelto() -> void:
	if id != "jugadora_intermedia":
		return
	var sk := _esqueleto()
	var pelo := sk.get_node_or_null("PeloSuelto") if sk != null else null
	if pelo != null:
		var prendas := ropa_puesta()
		pelo.call("activar", prendas.has("aventurera_int") or prendas.has("teja_int") or prendas.has("loberno_int") or prendas.has("capa_roja_v2_int"))

# El imán se consulta por cada pieza de botín. Evitar recorrer el esqueleto por fotograma.
var _atuendo_vigente := false

var _atuendo_cache := ""

func atuendo_actual() -> String:
	if not _atuendo_vigente:
		_atuendo_cache = Atuendos.puesto(self)
		_atuendo_vigente = true
	return _atuendo_cache

## Ids de las prendas que lleva puestas.
func ropa_puesta() -> Array[String]:
	var res: Array[String] = []
	if _modelo != null:
		var fija: Array = ROPA_FIJA.get(personaje, [])
		for p in Ropa3D.puestas(_modelo):
			if not fija.has(p):
				res.append(p)
	return res

## F3: lo que dice la ropa puesta (su `efecto` en objetos.tsv, ver `Ropa3D.efecto_de`): ¿te hace inmune a `estado`? y ¿cuánta DEF suma?
func inmune_a(estado: String) -> bool:
	return Ropa3D.inmune_ids(ropa_puesta(), estado)

func defensa_ropa() -> int:
	return Ropa3D.defensa_ids(ropa_puesta())

## Chamán: el bastón (la pieza de Equipo3D con PiezaApoyada3D) agarrado a la mano (`true`, mientras dura trazar/clavar/lanzar) o plantado en el suelo (`false`, idle y andar). null si no lleva.
func agarrar_baston(si: bool, mezcla: float = 0.15) -> void:
	for p in _equipo:
		if is_instance_valid(p) and p.get_parent() != null:
			var ap: Node = p.get_parent().get_node_or_null("Apoyo")
			if ap is PiezaApoyada3D:
				(ap as PiezaApoyada3D).agarrar(si, mezcla)

## El bastón del chamán (BastonChaman3D) o null.
func baston() -> BastonChaman3D:
	for p in _equipo:
		if is_instance_valid(p) and p is BastonChaman3D:
			return p as BastonChaman3D
	return null

## Tiñe el orbe del bastón (ver BastonChaman3D.teñir); no hace nada si no lleva.
func teñir_baston(color: Color, energia: float = 0.0) -> void:
	var b: BastonChaman3D = baston()
	if b != null:
		b.teñir(color, energia)

## Quita y vuelve a poner el equipo (p. ej. tras cambiar Equipo3D.nivel_grimorio).
func reequipar() -> void:
	for p in _equipo:
		if is_instance_valid(p) and p.get_parent() is BoneAttachment3D:
			var anclaje := p.get_parent()
			if id in SUMICIOS:
				# Conservar los materiales hasta que el renderizador termine el fotograma.
				anclaje.hide()
				anclaje.queue_free()
			else:
				anclaje.free()
	_equipo = Equipo3D.equipar(personaje, _modelo)
	_marcar_equipo()
	if id in ["jugadora_intermedia","jugadora_base"]:
		_ajustar_resguardo(true)

## En la manga corta se ve el tubo entero. Sus aros en el GLB están inclinados respecto de Y.
## Alinear su eje y el frente de la piedra con el antebrazo sin cambiar la pose de guardia.
func _ajustar_resguardo(vestida: bool) -> void:
	var br := pieza_equipo(Equipo3D.BRAZAL_ID)
	if br == null:
		return
	if not br.has_meta("encaje_original"):
		br.set_meta("encaje_original", br.transform)
	var original: Transform3D = br.get_meta("encaje_original")
	if not vestida:
		br.transform = original
		_ceñir_manga(Transform3D.IDENTITY,false)
		return
	var tubo := Equipo3D.Engarces.tubo()
	var brazo := Vector3(-0.10, 1.0, 0.0).normalized()
	var costado := brazo.cross(Vector3(-1, 0, 0.42)).normalized()
	var destino := Basis(brazo, deg_to_rad(55.0)) * Basis(costado, brazo, costado.cross(brazo))
	var escala := original.basis.get_scale().y
	# El cuero abraza la manga sin alargar la pieza ni desplazar los engarces.
	var prendas := ropa_puesta()
	# Holgura para el antebrazo descubierto al flexionar el codo.
	var radio := 1.34 if prendas.has("aventurera_int") else 1.19
	if prendas.has("tunica_campana_int"):
		radio = 1.86
	elif prendas.has("chaleco_rojo_int"):
		radio = 1.48
	var forma := Basis.from_scale(Vector3(radio,1.19,radio)*escala)
	br.transform = Transform3D(destino * forma * tubo.transposed(), Vector3(-0.014, 0.091, 0.0) * escala)
	if prendas.has("aventurera_int"):
		br.position += destino * forma * Vector3(-0.003, 0.0, 0.004)
	if id == "jugadora_intermedia":
		_ceñir_manga(br.transform*Transform3D(tubo,Vector3.ZERO),prendas.has("tunica_campana_int") or prendas.has("chaleco_rojo_int"))

# La muñeca de la partida y la del inventario parten del mismo patrón sin deformar.
func _ceñir_manga(tubo: Transform3D, ajustar: bool) -> void:
	for nodo in _modelo.find_children("*","MeshInstance3D",true,false):
		var mi := nodo as MeshInstance3D
		var prenda := String(mi.get_meta("ropa_id",""))
		if prenda not in ["tunica_campana_int","conjunto_int"] or mi.skin == null:
			continue
		if not mi.has_meta("patron_manga"):
			mi.set_meta("patron_manga",mi.mesh)
		var original := mi.get_meta("patron_manga") as ArrayMesh
		if not ajustar:
			mi.mesh = original
			continue
		var enlace := -1
		for i in mi.skin.get_bind_count():
			if String(mi.skin.get_bind_name(i)).ends_with("LeftForeArm"):
				enlace = i
				break
		if enlace<0:
			continue
		var a_local := tubo.affine_inverse()*mi.skin.get_bind_pose(enlace)
		var a_modelo := a_local.affine_inverse()
		var nueva := ArrayMesh.new()
		for s in original.get_surface_count():
			var a := original.surface_get_arrays(s)
			var zona := original.surface_get_name(s)
			var vertices: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var pesos: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var paso := int(pesos.size()/vertices.size())
			if prenda=="tunica_campana_int" or zona in ["camisa_brazo","Conjunto2"]:
				for j in vertices.size():
					var p := a_local*vertices[j]
					var radio := Vector2(p.x,p.z).length()
					if absf(p.y)>0.084 or radio>0.10 or vertices[j].x<0.15:
						continue
					var k := 1.0-smoothstep(0.046,0.084,absf(p.y))
					var factor := lerpf(1.0,minf(1.0,(0.021 if prenda=="conjunto_int" else 0.024)/maxf(radio,0.0001)),k)
					vertices[j] = a_modelo*Vector3(p.x*factor,p.y,p.z*factor)
					# El puño ceñido acompaña el giro del antebrazo.
					var menor := j*paso
					for b in range(menor,menor+paso):
						if indices[b]==enlace:
							menor = b
							break
						if pesos[b]<pesos[menor]:
							menor = b
					var suma := 1.0-pesos[menor] if indices[menor]!=enlace else 1.0
					if indices[menor]!=enlace:
						pesos[menor] = 0.0
						indices[menor] = enlace
					for b in range(j*paso,(j+1)*paso):
						pesos[b] *= (1.0-k)/maxf(0.001,suma)
					pesos[menor] += k
				a[Mesh.ARRAY_VERTEX] = vertices
				a[Mesh.ARRAY_BONES] = indices
				a[Mesh.ARRAY_WEIGHTS] = pesos
			nueva.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if paso==8 else 0)
			nueva.surface_set_name(s,zona)
			nueva.surface_set_material(s,original.surface_get_material(s))
		mi.mesh = nueva

## Cambia el grimorio de la elfa (1 botánico, 2 rúnico, 3 legendario) y la vuelve a equipar.
func set_nivel_grimorio(n: int) -> void:
	Equipo3D.nivel_grimorio = clampi(n, 1, 3)
	reequipar()

## Cada fotograma: si hay un lanzamiento por cast point, congela el clip en el instante (si `sostener`) y al llegar a `fin`.
## 5/11: piezas de Equipo3D que solo se ven en ciertos estados del árbol (la flecha del arquero, solo al disparar: fuera del ataque el proyectil no existe). Con el árbol apagado
## (laboratorios y pruebas que llevan el clip a mano) se ven siempre.
const EQUIPO_SOLO_EN: Dictionary = {"goblin_archer_chibi": {"flecha": ["atacar"]}}   # estados de ArbolAnimPj (atacar = el rol attack)

## 7/12 (Pablo, revisión de animaciones): piezas que DESAPARECEN en ciertos estados del árbol. El bastón del chamán («haz desaparecer el bastón» al ser
## empujado, al morir y al ahogarse; en el suelo se quedaba plantado y firme) y las dagas del asesino al ahogarse. Vuelven al salir del estado
## (el bastón, al acabar de levantarse). Con el árbol apagado (laboratorios) no se ocultan.
const EQUIPO_OCULTO_EN: Dictionary = {
	"goblin_chaman": {"baston_chaman_equipo": ["empujado", "levantarse", "muerto", "drown"]},
	"goblin_asesino": {"daga_asesino_curva": ["drown"], "daga_asesino_recta": ["drown"]},
	# 26/12: al ahogarse sube los brazos y la maza (o la espada) y el escudo se le metían en la cabeza.
	"goblin_warrior_chibi": {"garrote": ["drown"], "escudo": ["drown"]},
	"goblin_espadachin": {"espada_goblin": ["drown"], "escudo": ["drown"]},
	"goblin_tapadero": {"espada_mellada": ["drown"]},
}

var _flecha_soltada := false

func _actualizar_equipo_solo_en() -> void:
	var reglas: Dictionary = EQUIPO_SOLO_EN.get(id, {})
	var ocultas: Dictionary = EQUIPO_OCULTO_EN.get(id, {})
	if reglas.is_empty() and ocultas.is_empty():
		return
	var libre: bool = _arbol == null or not _arbol.active
	if id == "goblin_archer_chibi":
		var tiempo := -1.0
		if not libre and estado_anim() == "atacar":
			tiempo = _arbol.posicion() + _desde_frac * 1.56
		elif libre and _ap != null and _ap.assigned_animation == "TensarSostenido":
			tiempo = _ap.current_animation_position
		if libre or estado_anim() != "atacar":
			_flecha_soltada = false
		_alinear_tiro(tiempo)
	for p in _equipo:
		if not is_instance_valid(p):
			continue
		var pieza: String = String(p.get_meta("equipo_id", ""))
		if ocultas.has(pieza):
			# 26/12: solo se devuelve lo que escondió esta regla (el escudo de adorno lo esconde `Escudo3D` cuando lleva el de verdad: no puede reaparecer aquí).
			if not libre and estado_anim() in (ocultas[pieza] as Array):
				if p.visible:
					p.visible = false
					p.set_meta("oculto_por_estado", true)
			elif p.has_meta("oculto_por_estado"):
				p.remove_meta("oculto_por_estado")
				p.visible = true
		if reglas.has(pieza):
			# 5/11 (Pablo: «cuando dispare la flecha, que desaparezca de su mano»): dentro de "atacar" la pieza se va al momento del golpe
			# (MOMENTO_GOLPE "attack", fracción del clip: el instante en que Combate3D suelta el proyectil) y no vuelve hasta el siguiente ataque.
			var en_estado: bool = estado_anim() in (reglas[pieza] as Array)
			if en_estado and estado_anim() == "atacar" and _arbol.largo() > 0.0 and _desde_frac + (_arbol.posicion() / _arbol.largo()) * (1.0 - _desde_frac) >= momento_golpe("attack"):   # 5/12: _desde_frac = el arquero empieza el clip más adelante
				en_estado = false
			p.visible = libre or (en_estado and not _flecha_soltada)

# Los anclajes originales corresponden a ArcheryShot. En TensarSostenido
# la muñeca derecha gira casi 90 grados respecto al eje del disparo.
func _alinear_tiro(tiempo: float) -> void:
	var arco: Node3D
	var flecha: Node3D
	for p in _equipo:
		if not is_instance_valid(p):
			continue
		match p.get_meta("equipo_id", ""):
			"arco": arco = p
			"flecha": flecha = p
	if arco == null or flecha == null:
		return
	if tiempo < 0.0 and not arco.has_meta("anclaje_reposo"):
		return
	for p in [arco, flecha]:
		if not p.has_meta("anclaje_reposo"):
			p.set_meta("anclaje_reposo", p.transform)
		p.transform = p.get_meta("anclaje_reposo")
		if tiempo < 0.0:
			p.remove_meta("anclaje_reposo")
	if tiempo < 0.0:
		return
	var izq: Node3D = arco.get_parent()
	var der: Node3D = flecha.get_parent()
	var puno := izq.to_global(Vector3(0.009, 0.094, -0.026))
	var cola := der.to_global(Vector3(-0.009, 0.085, -0.026))
	var escala := izq.global_basis.y.length()
	var arriba := global_basis.y.normalized()
	var eje := (puno + arriba * 0.065 * escala - cola).normalized()
	if eje.cross(arriba).length_squared() < 0.001:
		return
	var lado := arriba.cross(eje).normalized()
	var vertical := eje.cross(lado)
	# Inclinar las palas separa la silueta del torso desde la cámara alta.
	var inclinacion := lerpf(-18.0, -48.0, smoothstep(0.55, 0.91, tiempo))
	var base_arco := Basis(eje, deg_to_rad(inclinacion)) * Basis(-eje, vertical, lado)
	base_arco = base_arco.scaled_local(Vector3(1.2, 1.55, 2.65) * escala)
	var armado := Transform3D(base_arco, puno - base_arco.x * 0.28)
	arco.global_transform = arco.global_transform.interpolate_with(armado, smoothstep(0.41, 0.71, tiempo))
	var base_flecha := Basis(lado, eje, -vertical).scaled_local(Vector3(2.0, 1.95, 2.0) * escala)
	var cargada := Transform3D(base_flecha, cola + base_flecha.y * 0.30)
	flecha.global_transform = flecha.global_transform.interpolate_with(cargada, smoothstep(0.32, 0.73, tiempo))

# El efecto de combate puede adelantarse un fotograma al árbol de animación.
func soltar_flecha_visual(respaldo: Vector3) -> Vector3:
	for p in _equipo:
		if is_instance_valid(p) and p.get_meta("equipo_id", "") == "flecha" and p.has_meta("anclaje_reposo"):
			_flecha_soltada = true
			p.visible = false
			return p.global_position
	return respaldo

func _poner_chispas(elemento: String, mano: String = "derecha") -> void:
	var sks: Array[Node] = _modelo.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return
	var sk: Skeleton3D = sks[0] as Skeleton3D
	var h: int = Equipo3D._hueso(sk, "RightHand" if mano == "derecha" else "LeftHand")
	if h < 0:
		return
	var at := BoneAttachment3D.new()
	at.bone_name = sk.get_bone_name(h)
	sk.add_child(at)
	# Las partículas se miden en el mundo (para un personaje de una unidad de alto) y se pasan al espacio del hueso.
	var mundo: float = alto_modelo() * scale.y
	var local: float = maxf(at.global_transform.basis.get_scale().y, 0.0001)
	var v := Vfx3D.new()
	var gp: GPUParticles3D = v.chispas_mano(elemento, mundo / local)
	v.free()
	at.add_child(gp)
	_chispas = at

## La primera pieza de equipo puesta con ese id (null si no la lleva). 9/12: para el Brazal del Resguardo, que Guardia enciende.
func pieza_equipo(pieza: String) -> Node3D:
	for p in _equipo:
		if is_instance_valid(p) and String(p.get_meta("equipo_id", "")) == pieza:
			return p
	return null

## Muestra u oculta la pieza de equipo `pieza` (el id de `Equipo3D.EQUIPO`: «escudo», «garrote»…). Devuelve cuántas cambió. Lo usa el escudo del goblin (`Escudo3D`)
## para que el de adorno del brazo no se duplique con el de verdad.
func poner_equipo_visible(pieza: String, visible_: bool) -> int:
	var n: int = 0
	for p in _equipo:
		if is_instance_valid(p) and String(p.get_meta("equipo_id", "")) == pieza:
			p.visible = visible_
			n += 1
	return n

## Cuelga una pieza de Equipo3D.pieza(id) en una mano (por defecto la derecha) a un tamaño relativo al personaje; devuelve el
## nodo. Las que ya cuelgan del esqueleto (arma, escudo, grimorio) no se tocan. `Pj3D.equipar("pocion")` = poción en la mano.
## `PIEZAS_MANO` da por id: [hueso, posición, giro en grados, alto relativo al personaje].
const PIEZAS_MANO: Dictionary = {
	"pocion": ["LeftHand", Vector3(0.0, 0.08, 0.04), Vector3(0.0, 0.0, 0.0), 0.225],
}

var _piezas_mano: Dictionary = {}

func equipar(pieza_id: String) -> Node3D:
	if _modelo == null or not PIEZAS_MANO.has(pieza_id):
		return null
	desequipar(pieza_id)
	var sks: Array[Node] = _modelo.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return null
	var sk: Skeleton3D = sks[0] as Skeleton3D
	var d: Array = PIEZAS_MANO[pieza_id]
	var h: int = Equipo3D._hueso(sk, String(d[0]))
	if h < 0:
		return null
	var escala: float = 1.0
	var n: Node = sk
	while n != null and n != _modelo:
		if n is Node3D:
			escala *= (n as Node3D).scale.y
		n = n.get_parent()
	var at := BoneAttachment3D.new()
	at.name = "Mano_" + pieza_id
	at.bone_name = sk.get_bone_name(h)
	sk.add_child(at)
	var p: Node3D = Equipo3D.pieza(pieza_id)
	var tam_modelo: float = Equipo3D.MEDIDA_PIEZA.get(pieza_id, 0.4)
	# alto relativo: la pieza mide `tam_modelo` en unidades del goblin (1,7); se lleva a (alto rel × alto del personaje) en el mundo.
	var f: float = (float(d[3]) * maxf(alto_modelo(), 0.01)) / maxf(tam_modelo, 0.0001)
	p.position = (d[1] as Vector3) / maxf(escala, 0.0001)
	p.rotation_degrees = d[2] as Vector3
	p.scale = Vector3.ONE * f / maxf(escala, 0.0001)
	at.add_child(p)
	_marcar_pieza(p)
	_piezas_mano[pieza_id] = at
	return p

func desequipar(pieza_id: String = "") -> void:
	if pieza_id == "":
		for k in _piezas_mano.keys():
			desequipar(String(k))
		return
	var at: Variant = _piezas_mano.get(pieza_id)
	if at != null and is_instance_valid(at):
		(at as Node).queue_free()
	_piezas_mano.erase(pieza_id)

func _quitar_chispas() -> void:
	if _chispas != null and is_instance_valid(_chispas):
		_chispas.queue_free()
	_chispas = null

## 27/12/2026: AGARRE DESLIZANTE del bastón: a qué distancia de la punta lo coge la mano derecha (algunos clips lo cogen más abajo que Equipo3D.BASTON_CHAMAN_AGARRE).
## Desplaza la pieza a lo largo de su eje (+Z del hueso) en la transformación que usa PiezaApoyada3D al agarrar; plantado no cambia. `ya` = sin mezcla (capturas).
const VEL_AGARRE: float = 1.6      ## u/s del deslizamiento (27/12/2026)

var _agarre_baston: float = Equipo3D.BASTON_CHAMAN_AGARRE

var _agarre_meta: float = Equipo3D.BASTON_CHAMAN_AGARRE

func poner_agarre_baston(distancia: float, ya: bool = false) -> void:
	_agarre_meta = distancia
	if ya:
		_actualizar_agarre_baston(100.0)

func _actualizar_agarre_baston(delta: float) -> void:
	if is_equal_approx(_agarre_baston, _agarre_meta):
		return
	_agarre_baston = move_toward(_agarre_baston, _agarre_meta, VEL_AGARRE * delta)
	for p in _equipo:
		if is_instance_valid(p) and p.get_parent() != null:
			var ap := p.get_parent().get_node_or_null("Apoyo") as PiezaApoyada3D
			if ap != null:
				ap.poner_agarre(_agarre_baston, Equipo3D.BASTON_CHAMAN_AGARRE)

## 27/12/2026: los clips de AnimacionesChamanDruida llevan el bastón EN LA MANO: al pedirlos se agarra, y al salir a un clip de andar o reposo se vuelve a plantar
## (solo si lo agarró esto: `trazar`, `clavar` y `lanzar` los siguen gobernando ChamanRitual y Chaman3D).
var _baston_por_clip: bool = false

func _baston_segun_clip(nombre: String) -> void:
	_agarre_meta = AnimacionesChamanDruida.agarre_de(nombre)      # 27/12/2026: el agarre deslizante (se mezcla en _actualizar_agarre_baston)
	if AnimacionesChamanDruida.ROLES.has(nombre):
		agarrar_baston(true, MEZCLA_CLIPS)
		_baston_por_clip = true
	elif _baston_por_clip:
		_baston_por_clip = false
		if not AnimacionesChaman.ROLES.has(nombre):
			agarrar_baston(false, 0.25)
