extends RefCounted

## 21/12/2026 · CHOQUES (docs/PROPUESTA_FISICA_2026-12-21.md, tanda 1; Pablo: «Haz la tanda 1»). Lo que va lanzado le pasa el golpe a lo que toca, según su peso.
## Aquí están los interruptores, los números y las cuentas; cada pieza llama desde donde ya se movía:
##   GENTE       un enemigo empujado choca con otro: se reparten el empuje por masa y los dos se hacen daño (`Combate3D._paso_empuje`). Antes lo atravesaba.
##   ROCAS       un enemigo lanzado contra una roca la mueve una casilla si lleva fuerza de sobra para su peso (`Combate3D._chocar_pared`).
##   EXPLOSION   un barril que explota aparta las rocas de su lado (`Barril3D._explotar`).
##   LANZABLES   lo que se lanza con G choca con los muros y las puertas y cae delante (`Lanzables.lanzar`, `Lanzable3D`). Antes los atravesaba.
##   ROCA_AGUA   una roca empujada (andando, de un golpe o por una explosión) al agua se hunde como con las púas (`BloqueEmpujable3D.empujar`). Antes no cedía.
## 22/12/2026 (Pablo: «prepara el sistema de físicas para ser usado en el juego, no solo en laboratorios»):
##   RODAR       un barril golpeado rueda hasta que choca; encendido, explota al chocar (`objetos/rodar_3d.gd`).
##   JABALI      el jabalí entra en la física: su embestida aparta a los enemigos, hace rodar barriles y mueve rocas; una explosión le rompe la barda o le hiere (`Verraco3D`).
##   PESO_COMUN  un barril, un enemigo y el jabalí pesan en placas, contrapesos y cuerdas (`nucleo/peso_3d.gd`).
##   ROMPE       una roca empujada contra un jarrón o una caja lo rompe y pasa (`BloqueEmpujable3D.empujar`).
##   CUESTAS     lo que está en una rampa sin nada que lo sujete se va cuesta abajo (`mundo/cuestas_3d.gd`; solo en mapas con `; rampa` o `; desnivel`).
##   CAIDAS      caer de un nivel a otro (22/12, Pablo: «admitir caídas por desnivel y un sistema de físicas a varios niveles»). A un enemigo lanzado ya no lo para el borde
##               de una terraza: cae y se hace daño (`Combate3D`). Una roca o un barril que caen aplastan lo que hay debajo; el barril encendido explota abajo. La jugadora
##               salta un nivel sin daño, como siempre; desde dos o más le duele, sin llegar a matarla. Rocas y barriles, solo en mapas con `; desnivel`, `; rampa` o `; caidas`.
## Todo es cálculo propio, sin motor físico: el mismo golpe da siempre el mismo resultado.
## Se usa con `preload` (sin class_name, para no depender de la caché de clases).

static var GENTE: bool = true
static var ROCAS: bool = true
static var EXPLOSION: bool = true
static var LANZABLES: bool = true
static var ROCA_AGUA: bool = true
static var RODAR: bool = true
static var JABALI: bool = true
static var PESO_COMUN: bool = true
static var ROMPE: bool = true
static var CUESTAS: bool = true
static var CAIDAS: bool = true

## --- Enemigo contra enemigo ---
static var REBOTE: float = 0.3               ## 0 = siguen juntos tras el choque, 1 = bolas de billar
static var DANO_MAX: float = 8.0             ## a cada uno, con la escala de `Combate3D.V_PARED_REF` (contra una pared son 15)
static var V_DANO: float = 2.5               ## u/s de choque desde las que duele (la misma que contra una pared)
const V_TOCA: float = 0.5                    ## u/s de choque por debajo de las que no pasa nada (los que van juntos en el mismo empujón no chocan entre ellos)
const T_ATURDE: float = 0.4                  ## s que se quedan aturdidos los dos
const T_ENTRE_DANOS: float = 0.35            ## s: un mismo cuerpo no vuelve a hacerse daño chocando antes de esto

## --- Caídas entre niveles ---
const G_CAIDA: float = 22.0                  ## u/s², la de la jugadora
const H_CAIDA: float = 0.6                   ## u: menos que esto es un escalón, no una caída (el puente o un bordillo)
static var DANO_CAIDA: float = 10.0          ## a un enemigo, por nivel (de 50 de vida; contra una pared son hasta 15)
static var DANO_CAIDA_ELLA: float = 8.0      ## a la jugadora, por cada nivel a partir del segundo (de 100)
static var DANO_APLASTA: float = 8.0         ## por unidad de peso de lo que cae y por nivel
const T_ATURDE_CAIDA: float = 0.9
const RADIO_APLASTA: float = 1.15            ## u desde el centro de lo que cae
const EMPUJE_APLASTA: float = 6.0


## Cuántos niveles son `h` unidades de caída (1 desde media altura de un nivel).
static func niveles(h: float) -> int:
	return maxi(0, int(floor(h / Terreno3D.ALTO_NIVEL + 0.5)))


## Algo de peso `peso` ha caído `h` en `punto`: lo que había debajo lo paga y se aparta hacia `dir`. Devuelve a cuántos ha dado. `quien` no se cuenta a sí mismo.
static func aplastar(quien: Node3D, punto: Vector3, peso: int, h: float, dir: Vector3) -> int:
	var n: int = niveles(h)
	if not CAIDAS or n < 1 or not quien.is_inside_tree():
		return 0
	var dados: int = 0
	var dano: float = DANO_APLASTA * float(peso * n)
	for e in quien.get_tree().get_nodes_in_group("combate3d"):
		var c := e as Combate3D
		if c == null or c == quien or not is_instance_valid(c) or c.muerto or not _debajo(c.global_position, punto):
			continue
		c.stun_timer = maxf(c.stun_timer, T_ATURDE_CAIDA)
		var hacia: Vector3 = dir if dir.length() > 0.01 else Vector3(0, 0, 1)
		if c.escudo_cubre(hacia):                       # viene de arriba: el escudo que lleva delante no lo cubre
			c.push(hacia, EMPUJE_APLASTA, true)
			c.receive_damage(dano)
		else:
			c.recibir_golpe_cuerpo(hacia, dano, EMPUJE_APLASTA)
		dados += 1
	for o in quien.get_tree().get_nodes_in_group("rompible"):
		var ro := o as Rompible3D
		if ro != null and o != quien and is_instance_valid(ro) and not ro.roto_ya and not ro.en_brazos and _debajo(ro.global_position, punto):
			ro.golpear(punto)
	var lz: Node = quien.get_tree().get_first_node_in_group("spellcaster")
	var j: Node3D = lz.get("jugador") as Node3D if lz != null else null
	if j != null and j != quien and _debajo(j.global_position, punto):
		j.call("recibir_dano", dano, punto)
		dados += 1
	return dados


static func _debajo(p: Vector3, punto: Vector3) -> bool:
	return absf(p.y - punto.y) < 0.9 and Vector2(p.x - punto.x, p.z - punto.z).length() <= RADIO_APLASTA


## El golpe contra el suelo de abajo: sonido, polvo y, si pesa, temblor.
static func suena_caida(quien: Node3D, peso: int) -> void:
	Sensacion3D.golpe_sordo(quien)
	if quien.get_parent() is Node3D:
		VfxPuzle3D.polvo(quien.get_parent() as Node3D, quien.global_position + Vector3(0.0, 0.1, 0.0), 0.35 + 0.15 * float(peso))


## --- Contra las rocas ---
## u/s × masa que hace falta para mover una roca, por su `peso_valor`. Lo que no está (3 = bloque de piedra) no lo mueve un cuerpo.
const FUERZA_ROCA: Dictionary = {1: 6.0, 2: 18.0}
const VEL_ROCA_GOLPE: float = 3.2            ## u/s a la que sale la roca de un golpe (empujada andando va a 1,0)
const PESO_EXPLOSION: int = 2                ## lo más pesado que aparta un barril grande
const PESO_EXPLOSION_PEQUENO: int = 1        ## …y uno pequeño

## --- Lo lanzado con G ---
const ALTO_OBJETO: float = 1.7               ## u: un barril, una roca o una mata se sobrevuelan si el arco va más alto que esto
const ALTO_CIERRE: float = 4.0               ## u: una puerta, una reja o un muro que cierra el paso no se sobrevuela


static func todos(v: bool) -> void:
	GENTE = v
	ROCAS = v
	EXPLOSION = v
	LANZABLES = v
	ROCA_AGUA = v
	RODAR = v
	JABALI = v
	PESO_COMUN = v
	ROMPE = v
	CUESTAS = v
	CAIDAS = v


## ¿En qué fracción (0..1) de `paso` toca un cuerpo que sale de `desde` a otro en `otro`, con `suma` = los dos radios? INF si no lo toca o si se aleja de él.
## Barrido, no solo el final del paso: un golpe F mueve a un goblin 0,6 u por fotograma, casi lo que miden dos cuerpos juntos.
static func toque(desde: Vector3, paso: Vector3, otro: Vector3, suma: float) -> float:
	var o := Vector2(desde.x - otro.x, desde.z - otro.z)
	var d := Vector2(paso.x, paso.z)
	var a: float = d.length_squared()
	var b: float = o.dot(d)
	if a < 0.0000001 or b >= 0.0:
		return INF                                       # quieto, o ya se aleja
	var c: float = o.length_squared() - suma * suma
	if c <= 0.0:
		return 0.0                                       # ya se tocaban
	var disc: float = b * b - a * c
	if disc < 0.0:
		return INF
	var t: float = (-b - sqrt(disc)) / a
	return t if t <= 1.0 else INF


## Cómo queda la velocidad de cada uno en la dirección del choque: {pierde: u/s que pierde el que llega, gana: u/s que gana el otro}. `v` = velocidad con que se acercan.
static func reparto(v: float, masa: float, masa_otro: float) -> Dictionary:
	var m1: float = maxf(masa, 0.05)
	var m2: float = maxf(masa_otro, 0.05)
	var j: float = (1.0 + REBOTE) * v * m1 * m2 / (m1 + m2)
	return {"pierde": j / m1, "gana": j / m2}


## ¿Mueve un cuerpo de masa `masa` a `v` u/s una roca de peso `peso`?
static func mueve_roca(v: float, masa: float, peso: int) -> bool:
	return FUERZA_ROCA.has(peso) and v * masa >= float(FUERZA_ROCA[peso])


## Dónde choca lo lanzado que vuela de `desde` a `meta` en su arco (alto `arco`): {u: fracción del vuelo, punto, celda: la última casilla libre} o {} si llega.
## Un muro `#` para siempre; con la forma de su decorado conocida, solo si el arco la toca (la misma regla que los hechizos: `HechizoVivo.toca_forma`).
## Lo que cierra un paso (puerta, reja, muro agrietado) para salvo que sea justo la casilla a la que se apunta. Lo bajo se sobrevuela.
static func muro_en_vuelo(desde: Vector3, meta: Vector3, arco: float) -> Dictionary:
	var plano: float = Vector2(meta.x - desde.x, meta.z - desde.z).length()
	if plano < 0.01:
		return {}
	var c_meta: Vector2i = Terreno3D.celda_de(meta)
	var libre: Vector2i = Terreno3D.celda_de(desde)
	var c_ini: Vector2i = libre
	var n: int = int(ceil(plano / 0.1))
	for i in range(1, n + 1):
		var u: float = float(i) / float(n)
		var p: Vector3 = desde.lerp(meta, u)
		p.y += 4.0 * arco * u * (1.0 - u)
		var c: Vector2i = Terreno3D.celda_de(p)
		if c != c_ini and _para(c, p, c == c_meta):
			return {"u": u, "punto": p, "celda": libre}
		if Terreno3D.en_mapa(c) and Terreno3D.letra_de(c) != "#" and not _cierra(c):
			libre = c
	# Se coló por un hueco del decorado y cae dentro de la masa: allí no hay suelo. Cae en la última casilla libre.
	if c_meta != c_ini and (not Terreno3D.en_mapa(c_meta) or Terreno3D.letra_de(c_meta) == "#"):
		return {"u": 1.0, "punto": meta, "celda": libre}
	return {}


static func _cierra(c: Vector2i) -> bool:
	return Terreno3D.bloqueada(c) and HechizoVivo.celda_cierra_paso(c)


static func _para(c: Vector2i, p: Vector3, es_meta: bool) -> bool:
	if not Terreno3D.en_mapa(c):
		return true
	if Terreno3D.letra_de(c) == "#":
		return not HechizoVivo.forma_conocida(c) or HechizoVivo.toca_forma(c, p)
	if es_meta or not Terreno3D.bloqueada(c) or Terreno3D.letra_de(c) == "~" or not HechizoVivo.celda_cierra_paso(c):
		return false
	return p.y - Terreno3D.y_pies(c) < alto_de(c)


## Alto (u sobre su suelo) de lo que cierra la casilla `c`: el de una puerta o un muro si es de los altos; si no, el de un objeto.
static func alto_de(c: Vector2i) -> float:
	for f in Terreno3D.fuente._formas_de(c):
		var n: Object = ((f as Dictionary)["ref"] as WeakRef).get_ref()
		if n is MuroAgrietado3D or (n != null and n.has_method("abrir")):
			return ALTO_CIERRE
	return ALTO_OBJETO
