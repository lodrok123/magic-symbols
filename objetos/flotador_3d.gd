extends RigidBody3D
class_name Flotador3D
## Cosa que flota (Fase 11.6, 12/10). Lo escribe el Juego. Troncos, cajas y empujables que caen al agua.
##
## Técnica de las SONDAS (CaptainProton42/DynamicWaterDemo, pedida por Pablo el 12/10): 4 puntos por objeto, en las
## esquinas y a media altura, y en cada uno se mira cuánto de la columna del objeto está bajo la superficie del agua.
## Aplicar la fuerza en cada sonda, y no en el centro, hace que el objeto se incline solo: la esquina más hundida empuja más.
##
## 3/12/2026 (decisión de Pablo «Destellos y flotación», ideas del agua IWS; el código es nuestro):
##   · DENSIDAD: `densidad` es la parte del alto que queda bajo el agua en reposo (0,7 = tronco, 0,45 = caja hueca).
##     Más de 1 = se hunde (una piedra): el agua le quita peso y lo frena, pero no lo aguanta.
##       columna = clamp(sumergido_sonda + alto/2, 0, alto)        (lo que hay de la sonda hacia abajo bajo el agua)
##       empuje  = max(0, K · columna − C · velocidad_vertical)    K = m·g / (4 · densidad · alto), C sale de `amortiguacion`
##     Con densidad 0,7 y alto 0,4 queda como antes (el centro a 0,08 u bajo la superficie).
##   · VAIVÉN: en agua quieta cabecea un poco (`vaiven` u, cada esquina con su fase), para que se lea que flota.
##   · ONDAS: sube y baja cuando pasa una onda (eco en CPU de AguaOndas3D, `reacciona_ondas`).
##   · SALPICADURA Y ESTELA: al caer al agua levanta una onda según la velocidad; al moverse deja una estela en V (AguaOndas3D.estela).
##
## La altura sale SIEMPRE de AguaSim3D (CPU), nunca de la textura de ondas de la GPU: el juego tiene que saber dónde está
## el agua aunque el dibujo cambie. El vaivén y el eco de las ondas solo mueven el objeto, no cambian el agua.
##
## La corriente (`AguaSim3D.corriente_en`) arrastra el objeto: una fuerza proporcional a la diferencia entre la corriente y
## su velocidad horizontal, tanto mayor cuanto más hundido. Se para contra la orilla porque es un RigidBody3D: necesita
## colisión en el suelo y en las paredes del nivel (la pone el nivel; en el laboratorio, lab_agua_3d.gd).
##
## Pruebas: herramientas/prueba_flotador.gd.

const ARRASTRE: float = 1.5        ## N por (u/s) de diferencia con la corriente, con todas las sondas hundidas
const ARRASTRE_AGUA: float = 2.0   ## N por (u/s) que frena el agua a lo que se mueve dentro de ella (entero si está hundido del todo)
const ARRASTRE_GIRO: float = 1.5   ## lo mismo para el giro (N·u por rad/s)
const PROF_MIN_SONDA: float = 0.05 ## una lámina más fina que esto es suelo mojado, no agua que sostenga
const SALPICA_VEL_MIN: float = 1.0 ## u/s hacia abajo para que caer al agua levante onda
const ESTELA_VEL_MIN: float = 0.6  ## u/s para dejar estela (la de AguaOndas3D)
const ESTELA_CADA_S: float = 0.3

## Medidas de la caja (x largo, y alto, z ancho). Las sondas van en sus 4 esquinas a media altura.
@export var tamano: Vector3 = Vector3(2.0, 0.4, 0.5)
@export var con_malla: bool = true
@export var color: Color = Color(0.55, 0.38, 0.22)
## Parte del alto bajo el agua en reposo (0-1). Más de 1 = se hunde.
const Materiales = preload("res://nucleo/materiales/catalogo.gd")
const EstadoMaterial = preload("res://nucleo/materiales/estado_material.gd")
var muestra := EstadoMaterial.new("madera")
var _densidad_seca: float
var _masa_seca: float
var _acabado: StandardMaterial3D
@export_range(0.1, 4.0, 0.05) var densidad: float = Materiales.DATOS.madera.densidad
## 0 = rebota mucho al caer, 1 = se asienta sin rebotar.
@export_range(0.05, 1.5, 0.05) var amortiguacion: float = 0.5
## Cabeceo propio en agua quieta (u arriba y abajo en cada esquina). 0 = quieto.
@export_range(0.0, 0.2, 0.005) var vaiven: float = 0.025
## Rapidez del cabeceo (rad/s).
@export_range(0.1, 5.0, 0.1) var vaiven_vel: float = 1.1
## Cuánto le mueven las ondas que pasan (1 = lo que sube el agua). 0 = no le afectan.
@export_range(0.0, 3.0, 0.1) var reacciona_ondas: float = 1.0
## Levanta onda al caer al agua y deja estela al moverse.
@export var salpica: bool = true

## La simulación del agua. Si no se pone, se usa la del Lanzador (Terreno3D.agua_sim).
var agua: AguaSim3D = null
var sondas: PackedVector3Array = PackedVector3Array()    ## en el espacio local
var hundidas: int = 0                                     ## cuántas sondas están en el agua ahora mismo
var columna_media: float = 0.0                            ## 0-1: cuánto del alto está bajo el agua (media de las sondas)
var _costra: CostraHielo3D = null                         ## la costra de hielo (Pipeline) mientras está preso
var _reloj_estela: float = 0.0
var _antes_hundidas: int = 0
## RF06 (plan de reactividad, 14/12): ENTRAR, ESTAR y SALIR del agua son hechos lógicos, separados de la salpicadura.
##   · `en_agua` pasa a true en cuanto una sonda toca agua, y a false solo tras T_SALIR_AGUA s seguidos sin ninguna: el cabeceo en el borde no cuenta
##     como salir y volver a entrar (histéresis).
##   · una entrada y una salida por cruce: `entro_agua` / `salio_agua`, con sus contadores. Flotar no repite la entrada.
##   · no dependen de `salpica`: quitar la onda y el sonido no cambia ni las señales ni el agua.
signal entro_agua
signal salio_agua
const T_SALIR_AGUA: float = 0.4
var en_agua: bool = false
var entradas: int = 0
var salidas: int = 0
var _seco_s: float = 0.0
var _acaba_de_entrar: bool = false
var _fase: float = 0.0


## Un flotador ya preparado: "tronco", "caja" o "piedra" (la piedra se hunde). Lo que no se reconoce sale tronco.
static func crear(tipo: String) -> Flotador3D:
	var f := Flotador3D.new()
	match tipo:
		"caja":
			f.tamano = Vector3(0.9, 0.9, 0.9)
			f.densidad = 0.45
			f.color = Color(0.72, 0.55, 0.32)
		"piedra":
			f.muestra = EstadoMaterial.new("piedra")
			f.tamano = Vector3(0.7, 0.6, 0.7)
			f.densidad = Materiales.DATOS.piedra.densidad
			f.color = Color(0.5, 0.5, 0.53)
			f.vaiven = 0.0
		_:
			pass
	f.name = tipo.capitalize()
	return f


func _ready() -> void:
	add_to_group("flotador")           # Lanzador3D.atrapar lo encuentra aquí cuando el agua se hiela con él dentro
	_masa_seca = mass
	_densidad_seca = densidad
	muestra.volumen = tamano.x * tamano.y * tamano.z
	angular_damp = 1.2
	linear_damp = 0.15
	_fase = float(get_instance_id() % 1000) * 0.037
	var col := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = tamano
	col.shape = forma
	add_child(col)
	if con_malla:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = tamano
		var mat := StandardMaterial3D.new()
		_acabado = mat
		mat.albedo_color = color
		b.material = mat
		m.mesh = b
		add_child(m)
	var hx: float = tamano.x * 0.5
	var hz: float = tamano.z * 0.5
	sondas = PackedVector3Array([Vector3(hx, 0, hz), Vector3(-hx, 0, hz), Vector3(hx, 0, -hz), Vector3(-hx, 0, -hz)])


func spell_reacts(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
	return is_node_ready() and not freeze and muestra.prever(hechizo if hechizo != null else rune_data) in ["moja","seca"]


func on_spell_hit(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	if not is_node_ready() or freeze:
		return
	if not muestra.ajustar_humedad(hechizo if hechizo != null else rune_data):
		return
	# Se conserva la calibración del cuerpo hueco y el volumen desplazado.
	var factor := muestra.masa() / maxf(Materiales.masa(muestra.id, muestra.volumen), 0.000001)
	densidad = _densidad_seca * factor
	mass = _masa_seca * factor
	sleeping = false
	if _acabado != null:
		_acabado.albedo_color = color.lerp(Color("2479bd"), muestra.humedad * 0.55)


func _agua_actual() -> AguaSim3D:
	return agua if agua != null else Terreno3D.agua_sim


## El agua se ha helado con el objeto dentro (11.13): queda PRESO, quieto, hasta que el hielo se suelta (tiempo o fuego).
func congelar() -> void:
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	freeze = true
	if _costra == null or not is_instance_valid(_costra):
		_costra = CostraHielo3D.new()
		add_child(_costra)             # recoge las mallas hermanas (la caja del tronco) y las cubre


## Muelle (K, N por u de columna) y freno (C, N por u/s) de cada sonda, sacados de la densidad y la amortiguación.
func muelle_y_freno() -> Vector2:
	var g: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)) * gravity_scale
	var n: float = float(maxi(sondas.size(), 1))
	var k: float = mass * g / (n * maxf(densidad, 0.05) * maxf(tamano.y, 0.05))
	var c: float = 2.0 * amortiguacion * sqrt(n * k * mass) / n
	return Vector2(k, c)


## Altura del agua que «siente» una sonda: la de la simulación, más el vaivén y el eco de las ondas que pasan.
func _superficie_sonda(a: AguaSim3D, p: Vector3, t: float) -> float:
	var y: float = a.superficie_en(p)
	if vaiven > 0.0:
		y += vaiven * sin(t * vaiven_vel + _fase + p.x * 0.9 + p.z * 0.6)
	if reacciona_ondas > 0.0:
		y += reacciona_ondas * AguaOndas3D.altura_eco(p)
	return y


func _physics_process(_dt: float) -> void:
	var a: AguaSim3D = _agua_actual()
	hundidas = 0
	columna_media = 0.0
	if a == null:
		return
	if freeze:
		if a.hielo_en(global_position) == -INF:
			freeze = false             # ya no hay hielo debajo: vuelve a flotar
			if _costra != null and is_instance_valid(_costra):
				_costra.derretir()
			_costra = null
		return
	var kc: Vector2 = muelle_y_freno()
	var t: float = Time.get_ticks_msec() / 1000.0
	var alto: float = tamano.y
	var v_corr := Vector2.ZERO
	for s in sondas:
		var p: Vector3 = to_global(s)
		if a.profundidad_en(p) < PROF_MIN_SONDA:
			continue
		var col_h: float = clampf(_superficie_sonda(a, p, t) - p.y + alto * 0.5, 0.0, alto)
		if col_h <= 0.0:
			continue
		hundidas += 1
		columna_media += col_h / alto
		var r: Vector3 = p - global_position
		var vy: float = (linear_velocity + angular_velocity.cross(r)).y
		# El agua empuja, no tira hacia abajo: si el freno pudiera más que el empuje, la fuerza se queda en 0.
		var empuje: float = maxf(0.0, kc.x * col_h - kc.y * vy)
		apply_force(Vector3.UP * empuje, r)
		v_corr += a.corriente_en(p)
	columna_media /= float(maxi(sondas.size(), 1))
	if hundidas > 0:
		v_corr /= float(hundidas)
		var dif := Vector2(v_corr.x - linear_velocity.x, v_corr.y - linear_velocity.z)
		var fuerza: Vector2 = dif * ARRASTRE * float(hundidas) / float(sondas.size())
		apply_central_force(Vector3(fuerza.x, 0.0, fuerza.y))
		# El agua frena todo lo que se mueve dentro (sobre todo a lo que se hunde: la piedra baja despacio).
		apply_central_force(Vector3(0.0, -linear_velocity.y, 0.0) * ARRASTRE_AGUA * columna_media)
		apply_torque(-angular_velocity * ARRASTRE_GIRO * columna_media)
	_cruce_agua(_dt)
	_salpicar_y_estela(a, _dt)
	_antes_hundidas = hundidas


## RF06: decide si este paso es una entrada o una salida del agua (ver arriba). Va antes de la presentación, que solo lo lee.
func _cruce_agua(dt: float) -> void:
	_acaba_de_entrar = false
	if hundidas > 0:
		_seco_s = 0.0
		if not en_agua:
			en_agua = true
			entradas += 1
			_acaba_de_entrar = true
			entro_agua.emit()
	elif en_agua:
		_seco_s += dt
		if _seco_s >= T_SALIR_AGUA:
			en_agua = false
			salidas += 1
			salio_agua.emit()


## Onda al caer al agua (según la velocidad) y estela al moverse. También la ráfaga de feedback de siempre.
func _salpicar_y_estela(a: AguaSim3D, dt: float) -> void:
	_reloj_estela -= dt
	if hundidas == 0:
		return
	var sup: float = a.superficie_en(global_position)
	var ondas: AguaOndas3D = AguaOndas3D.actual if is_instance_valid(AguaOndas3D.actual) else null
	var lado: float = maxf(tamano.x, tamano.z)
	if _acaba_de_entrar:
		var caida: float = -linear_velocity.y
		_sonar_entrada(caida)
		if salpica and ondas != null and caida > SALPICA_VEL_MIN:
			ondas.impulso(Vector3(global_position.x, sup, global_position.z), clampf(caida * 0.035, 0.04, 0.2), lado * 0.6 + 0.3)
	var vh: float = Vector2(linear_velocity.x, linear_velocity.z).length()
	if _acaba_de_entrar or (_reloj_estela <= 0.0 and vh > 0.25):
		if get_parent() is Node3D:
			preload("res://presentacion/feedback_objeto_3d.gd").rafaga(get_parent(), Vector3(global_position.x, sup + 0.015, global_position.z), "onda", Color(0.55, 0.75, 0.85), 2, maxf(tamano.x, 0.5))
		_reloj_estela = ESTELA_CADA_S
	# 3/12: estela en V mientras la corriente (o un empujón) lo lleva (AguaOndas3D.estela; la jugadora tiene prioridad sobre esto).
	if salpica and ondas != null and _antes_hundidas > 0 and vh > ESTELA_VEL_MIN:
		ondas.estela(get_instance_id(), Vector3(global_position.x, sup, global_position.z), linear_velocity, 0)


## 6/12 revisión SFX N10: la salpicadura de entrar en el agua, en el paso de seco a mojado y solo si cae con fuerza (`caida` u/s hacia abajo >
## SALPICA_VEL_MIN, el mismo listón que la onda): el balanceo y la estela no la disparan, ni un flotador que nace ya en el agua. Cuanto más
## grande, más grave. Devuelve si sonó (las pruebas).
func _sonar_entrada(caida: float) -> bool:
	if not salpica or caida <= SALPICA_VEL_MIN:
		return false
	var lado: float = maxf(tamano.x, tamano.z)
	Sfx.play(self, "flotador_entra", clampf(1.2 - 0.25 * lado, 0.8, 1.15))
	return true


## ¿Está flotando? (al menos 3 de las 4 sondas en el agua y no es de las que se hunden). Para decidir si se puede pisar como puente.
func flota() -> bool:
	return hundidas >= 3 and densidad < 1.0
