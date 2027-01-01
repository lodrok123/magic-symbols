extends Combate3D
## 25/12/2026 · LO QUE DE LA VÍBORA PROVISIONAL SE PUEDE HERIR. Sin `class_name`: se usa con `preload`.
##
## Es un `Combate3D` de verdad (no un nodo que imita su interfaz): el golpe F (`GolpeCuerpo`), la flecha devuelta de la guardia y otros sitios hacen `as Combate3D`
## y a lo que no lo es se lo saltan o revientan. Pero NO llama a su `_ready` ni a su `_physics_process`: no tiene modelo (`pj`), IA, botín ni está en «goblins».
##
## Hay dos clases de instancia:
##   MAESTRA  una por víbora: la vida, los estados, el daño (`golpe` y `receive_damage` de siempre), la barra y el número flotante. No está en ningún grupo ni choca.
##   PARTE    varias a lo largo del cuerpo (la boca del agujero, la cabeza y cuatro segmentos): son las que están en «combate3d» y en la capa de los hechizos. No
##            tienen vida: lo que les llega se lo pasan a la víbora (`vibora`), que descarta el mismo golpe repetido por tocar varias partes.

const ORO_VIBORA: int = 6                  ## como el loberno (27/12)
const RADIO_PARTE: float = 0.36            ## u de la cápsula de cada parte
const ALTO_PARTE: float = 1.1              ## u: desde el suelo (la flecha sale a la altura de la mano)
const ALTO_BARRA_VIBORA: float = 1.35      ## u: la barra va `ALTO_BARRA_EXTRA` por encima de esto, sobre la cabeza

var vibora: Node3D = null                  ## pt_vibora_provisional.gd
var maestra: Combate3D = null              ## null = esta es la maestra
var parte: int = 0
var activa: bool = false
var tope: float = INF                      ## solo la maestra: lo más que puede quitarle lo que está llegando ahora (zonas y fuego)
var factor: float = 1.0                    ## solo la maestra: por cuánto se multiplica el golpe que está llegando (agua y tierra)
var inmune_hielo: bool = true              ## `Lanzador3D.atrapar` no la mete en un bloque (ni le pega una costra a la parte)


func _ready() -> void:
	top_level = true                        # su `position` es la del mundo (los números salen ahí)
	collision_layer = 0
	collision_mask = 0
	monitoring = false
	monitorable = true
	empujable_golpe = false                 # el golpe F hiere pero no la mueve
	nombre = "Víbora"
	tinte = Color.WHITE
	if maestra == null:
		altura = ALTO_BARRA_VIBORA
		tabla_botin = "vibora"
		oro = ORO_VIBORA
		_construir_barra()
		_marca_debil.visible = false       # sin debilidades: sin rombo
		poner_barra_visible(false)
	else:
		altura = ALTO_PARTE
		var forma := CapsuleShape3D.new()
		forma.radius = RADIO_PARTE
		forma.height = ALTO_PARTE
		var cs := CollisionShape3D.new()
		cs.shape = forma
		cs.position = Vector3(0.0, ALTO_PARTE * 0.5, 0.0)
		add_child(cs)
		_col = cs
	set_physics_process(false)


func _physics_process(_delta: float) -> void:
	pass


## Solo las partes: entrar o salir de lo que los hechizos pueden tocar.
func activar(si: bool) -> void:
	if si == activa:
		return
	activa = si
	collision_layer = Lanzador3D.CAPA_REACTIVO if si else 0
	if si:
		add_to_group("combate3d")
	else:
		remove_from_group("combate3d")


func poner_barra_visible(si: bool) -> void:
	for n in [_barra_fondo, _barra_perdida, _barra_vida]:
		(n as Node3D).visible = si
	if not si:
		_nombre_etiqueta.visible = false
		for icono in _iconos_estado:
			icono.letra.visible = false
			icono.barra.visible = false


# ---- Lo que le llega ----

func on_spell_hit(rune_data: RuneData, direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	if maestra == null or muerto or rune_data == null:
		return
	if hechizo == null and vibora.ya_dado_por_zona(self, rune_data):
		return
	var h: Hechizo = hechizo if hechizo != null else Hechizo.construir(rune_data, {})
	if h == null:
		return
	# Con Hechizo, un golpe por hechizo; sin él (el primer pulso de una zona), uno por la runa de la zona.
	var clave: String = "h%d" % hechizo.get_instance_id() if hechizo != null else "z%d" % rune_data.get_instance_id()
	vibora.golpe_en(self, clave, h, direccion, hechizo == null)          # sin Hechizo es el pulso de una zona


func recibir_golpe_cuerpo(dir: Vector3, dano: float, fuerza: float, factor_escudo: float = 0.5) -> Dictionary:
	if maestra == null:
		return super(dir, dano, fuerza, factor_escudo)
	return vibora.golpe_f_en(self, dir, dano, fuerza)


func receive_damage(cantidad: float, _desde_nivel: int = 0) -> void:
	if maestra != null:
		vibora.continuo_en(self, cantidad)        # zonas (`Dano.continuo`) y arcos: llegan directos, sin pasar por `golpe`
		return
	var antes: float = health
	var elemento: String = _num_elemento
	cantidad = minf(cantidad * factor, tope)
	if cantidad <= 0.001:
		return
	tope -= cantidad
	super(cantidad, _desde_nivel)
	if health < antes:
		vibora.registrar_herida(antes - health, elemento)


func prender_por_contacto(segundos: float = QUEMA_CONTACTO) -> bool:
	if maestra != null:
		return maestra.prender_por_contacto(segundos)
	return super(segundos)


func envenenar(dps: float, segundos: float) -> bool:
	if maestra != null:
		return maestra.envenenar(dps, segundos)
	return super(dps, segundos)


# ---- Lo que NO le hace nada: ni se mueve, ni patina, ni sube ----

func push(_direccion: Vector3, _fuerza: float, _suelo: bool = false, _dano: float = -1.0, _debil: bool = false) -> void:
	pass


func elevar(_altura_u: float, _dt: float = 0.0) -> void:
	pass


func patinar(_dir: Vector3 = Vector3.ZERO) -> bool:
	return false


func _vecino_llamarada() -> Combate3D:
	return null                               # el viento sobre ella ardiendo no se prende a sus propias partes


func _arco_cercano(dano: float, alcance: float = ARCO_ALCANCE, _ligero: bool = false) -> void:
	# El arco del rayo salta a OTRO, nunca a una parte de ella misma.
	var mejor: Combate3D = null
	var dmin: float = alcance
	for n in get_tree().get_nodes_in_group("combate3d"):
		var c := n as Combate3D
		if c == null or c.muerto or (n.get("vibora") == vibora):
			continue
		var dd: float = position.distance_to(c.position)
		if dd < dmin:
			dmin = dd
			mejor = c
	if mejor != null:
		FeedbackReaccion3D.salto(self, mejor, false)
		mejor.receive_damage(dano)


## 27/12 (Pablo: «sala de enemigos con su botin al derrotarlos»): lo mismo que cualquier enemigo al morir: cuenta para las misiones y suelta su tabla, tinta y savia.
func soltar_lo_suyo() -> void:
	Estado.i().enemigo_muerto.emit(Vector2(position.x, position.z), nombre)
	_soltar_botin()


## Solo la maestra llega aquí. Sin caída de goblin: la muerte la hace la víbora.
func _morir(_ahogado: bool = false) -> void:
	if muerto:
		return
	muerto = true
	vibora.morir()
