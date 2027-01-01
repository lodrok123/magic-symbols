extends SceneTree
## Prueba del GOLPE de un hechizo a un enemigo (HC3, 18/10; docs/HECHIZO_CLASE.md §3): lo que `Combate3D` hace con cada elemento sale de los campos del `Hechizo`
## (daño, empuje, quema, moja, congela, aturde, ralentiza, interrumpe), no de tablas escritas a mano. Sin ventana: `--headless --fixed-fps 60`.
## `ANTES` es la tabla MEDIDA con el código previo a HC3 (el golpe por `on_spell_hit(rune, dir)`, que es el contrato y no cambia): tres montajes por elemento
## (goblin normal, goblin ya mojado, elemental). La prueba exige los mismos números después del cambio.
## 29/10 (DANO_Y_TINTA): la columna `dano` es ahora la de la fórmula (hechizo sin glifos = ligera, goblin DEF 2, débil al agua y resiste al fuego: p. ej. fuego 13,2 × 0,75 − 2 = 7,9; agua 9,6 × 1,5 − 2 = 12,4; rayo sobre mojado 55 × 1,5 − 2 = 80,5). El resto de columnas sigue siendo lo medido en HC3.
class MundoFalso extends Node3D:
	var _lado: int = 20
	var _helada: Dictionary = {}
	var _bloqueadas: Dictionary = {}
	var _mapa: PackedStringArray = []
	var _goblins: Array = []
	func _letra(c: Vector2i) -> String:
		return String(_mapa[c.y][c.x])

const ELEMENTOS: Dictionary = {"fuego": "fire", "agua": "water", "tierra": "earth", "hielo": "ice", "rayo": "lightning", "viento": "wind"}   # 20/10: sin «tiempo» (cinemática)
const MONTAJES: Array = ["normal", "mojado", "elemental"]
const CAMPOS: Array = ["dano", "mojado", "quemando", "congelado", "lento", "interrupcion", "stun", "empuje"]

var _fallos: int = 0
var _mundo: MundoFalso = null

func _ok(c: bool, m: String) -> void:
	if not c:
		_fallos += 1
		print("FALLO: ", m)

func _mapa() -> void:
	var filas: PackedStringArray = []
	for y in range(20):
		var f: String = ""
		for x in range(20):
			f += "#" if (x == 0 or y == 0 or x == 19 or y == 19) else "."
		filas.append(f)
	_mundo = MundoFalso.new()
	_mundo._mapa = filas
	root.add_child(_mundo)
	Lanzador3D.configurar(_mundo)
	for y in range(20):
		for x in range(20):
			if filas[y][x] == "#":
				_mundo._bloqueadas[Vector2i(x, y)] = true

func _nuevo(montaje: String) -> Combate3D:
	var j := Jugador3D.new()
	j.position = Vector3(18 * 2.3, 1.0, 18 * 2.3)
	var modelo := Pj3D.new()
	modelo.position = Vector3(10 * 2.3, 2.3 * 0.45, 10 * 2.3)
	_mundo.add_child(modelo)
	var g: Combate3D = Combate3D.equipar(modelo, _mundo, j, null)
	g.set_physics_process(false)
	g.altura = 0.85
	g.debil = "agua"                    # 6/11 (bloque A2): el goblin ya no nace débil al agua ni resistente al fuego; esta tabla se midió con ese goblin (el del Bosque), así que se le pone aquí
	g.resiste = "fuego"
	g.health = 1000.0                   # 29/10 (DANO_Y_TINTA): con 50 de vida el rayo sobre mojado (80,5) quedaba cortado por la vida; aquí se mide el daño, no la muerte
	g.vida_max = 1000.0
	if montaje == "mojado":
		g.mojado = 3.0
	elif montaje == "elemental":
		g.elemental = true
		# 12/11: lo que hoy hace del elemental «el que pesa» ya no es la bandera sino `masa` 3,3 (tarea P, 72385d83: sustituye a MULT_EMPUJE_ELEMENTAL 0,3), que pone
		# `_preparar_elemental` (aquí no se llama: cambiaría DEF y debilidades de la tabla). Y la corteza del ELEMENTAL V2 (f695e331) da DEF 0 y ×1,5 por la ESPALDA;
		# con la `mirada` por defecto (0,0,1) un golpe en +X cuenta como espalda. La tabla mide el golpe de FRENTE: se le pone mirando a quien golpea.
		g.masa = 3.3
		g.mirada = Vector3(-1, 0, 0)
	return g

## Un golpe por el contrato (`on_spell_hit`) y lo que dejó en el enemigo.
func _medir(fichero: String, montaje: String) -> Dictionary:
	var rune: RuneData = load("res://nucleo/%s_rune.tres" % fichero)
	var g: Combate3D = _nuevo(montaje)
	var v0: float = g.health
	g.on_spell_hit(rune, Vector3(1, 0, 0))
	var r: Dictionary = {"dano": snappedf(v0 - g.health, 0.01), "mojado": snappedf(g.mojado, 0.01), "quemando": snappedf(g.quemando, 0.01),
		"congelado": snappedf(g.congelado, 0.01), "lento": snappedf(g.lento, 0.01), "interrupcion": snappedf(g.interrupcion, 0.01),
		"stun": snappedf(g.stun_timer, 0.01), "empuje": snappedf(g._empuje.length(), 0.1)}
	g.queue_free()
	return r

func _initialize() -> void:
	await process_frame
	# 30/12: R3 (`AGUA_VALE`) viene encendida; esta tabla compara con la de antes de HC3, así que se apaga aquí (R3: `prueba_balance_combate`).
	var balance: GDScript = load("res://nucleo/balance_combate.gd")
	var agua_antes: bool = balance.AGUA_VALE
	balance.AGUA_VALE = false
	_mapa()
	var tabla: Dictionary = {}
	for el in ELEMENTOS:
		for m in MONTAJES:
			var clave: String = "%s/%s" % [el, m]
			var r: Dictionary = _medir(ELEMENTOS[el], m)
			tabla[clave] = r
			if OS.get_cmdline_user_args().has("--tabla"):
				print("\t\"%s\": %s," % [clave, str(r)])
	if not OS.get_cmdline_user_args().has("--tabla"):
		for clave in ANTES:
			var medido: Dictionary = tabla.get(clave, {})
			for campo in CAMPOS:
				var e: float = float((ANTES[clave] as Dictionary)[campo])
				var v: float = float(medido.get(campo, -999.0))
				_ok(absf(e - v) < 0.06, "%s: %s = %.2f, antes %.2f" % [clave, campo, v, e])
		_ok(tabla.size() == ANTES.size(), "faltan montajes en la tabla (%d de %d)" % [tabla.size(), ANTES.size()])
	balance.AGUA_VALE = agua_antes
	print("RESULTADO golpe: %d montajes · FALLOS: %d" % [tabla.size(), _fallos])
	quit(1 if _fallos > 0 else 0)

## Medida con el código ANTERIOR a HC3 (18/10). 6/11 (bloque A1, a propósito): las filas hielo/normal, hielo/mojado, rayo/normal y rayo/mojado cambian el `dano` (hielo 10,8 − 2 = 8,8 · sobre mojado 10,8 × 1,5 − 2 = 14,2 · rayo 12 − 2 = 10 · sobre mojado 12 × 1,5 − 2 = 16); antes 18, 33, 53 y 80,5.
## 12/11: A1 se dejó hielo/elemental y rayo/elemental (de frente, como el goblin normal: 8,8 y 10; antes 18 y 53). Y el `empuje` de tierra es el de la tarea P (72385d83):
## 220 × 2 × ESCALA_EMPUJE × k_dano(11,8) = 15,81 × 0,9655 = 15,3 (antes 15,8, sin k_dano); el elemental, ÷ masa 3,3 = 4,6 (antes 4,7).
const ANTES: Dictionary = {
	"fuego/normal": { "dano": 7.9, "mojado": 0.0, "quemando": 3.0, "congelado": 0.0, "lento": 0.0, "interrupcion": 0.6, "stun": 0.0, "empuje": 5.6 },
	"fuego/mojado": { "dano": 7.9, "mojado": 0.0, "quemando": 0.0, "congelado": 0.0, "lento": 0.0, "interrupcion": 0.6, "stun": 0.0, "empuje": 5.6 },
	"fuego/elemental": { "dano": 7.9, "mojado": 0.0, "quemando": 5.0, "congelado": 0.0, "lento": 0.0, "interrupcion": 0.6, "stun": 0.0, "empuje": 1.7 },
	"agua/normal": { "dano": 12.4, "mojado": 6.0, "quemando": 0.0, "congelado": 0.0, "lento": 0.0, "interrupcion": 0.6, "stun": 0.0, "empuje": 5.6 },
	"agua/mojado": { "dano": 12.4, "mojado": 6.0, "quemando": 0.0, "congelado": 0.0, "lento": 0.0, "interrupcion": 0.6, "stun": 0.0, "empuje": 5.6 },
	"agua/elemental": { "dano": 0.0, "mojado": 0.0, "quemando": 0.0, "congelado": 0.0, "lento": 0.0, "interrupcion": 0.0, "stun": 0.0, "empuje": 0.0 },
	"tierra/normal": { "dano": 11.8, "mojado": 0.0, "quemando": 0.0, "congelado": 0.0, "lento": 3.0, "interrupcion": 0.6, "stun": 0.0, "empuje": 15.3 },
	# 27/12/2026: `lento` 3 → 6 (EMPAPADO, Pablo 21/11, diario 550: tierra sobre mojado dura el doble, `LENTO_MOJADO_MULT`).
	"tierra/mojado": { "dano": 11.8, "mojado": 3.0, "quemando": 0.0, "congelado": 0.0, "lento": 6.0, "interrupcion": 0.6, "stun": 0.0, "empuje": 15.3 },
	"tierra/elemental": { "dano": 11.8, "mojado": 0.0, "quemando": 0.0, "congelado": 0.0, "lento": 3.0, "interrupcion": 0.6, "stun": 0.0, "empuje": 4.6 },
	"hielo/normal": { "dano": 8.8, "mojado": 0.0, "quemando": 0.0, "congelado": 1.5, "lento": 0.0, "interrupcion": 0.6, "stun": 0.0, "empuje": 5.6 },
	"hielo/mojado": { "dano": 14.2, "mojado": 3.0, "quemando": 0.0, "congelado": 2.5, "lento": 0.0, "interrupcion": 0.6, "stun": 0.0, "empuje": 5.6 },
	"hielo/elemental": { "dano": 8.8, "mojado": 0.0, "quemando": 0.0, "congelado": 1.5, "lento": 0.0, "interrupcion": 0.6, "stun": 0.0, "empuje": 1.7 },
	"rayo/normal": { "dano": 10.0, "mojado": 0.0, "quemando": 0.0, "congelado": 0.0, "lento": 0.0, "interrupcion": 0.6, "stun": 1.2, "empuje": 5.6 },
	"rayo/mojado": { "dano": 16.0, "mojado": 3.0, "quemando": 0.0, "congelado": 0.0, "lento": 0.0, "interrupcion": 0.6, "stun": 1.2, "empuje": 5.6 },
	"rayo/elemental": { "dano": 10.0, "mojado": 0.0, "quemando": 0.0, "congelado": 0.0, "lento": 0.0, "interrupcion": 0.6, "stun": 0.0, "empuje": 1.7 },
	"viento/normal": { "dano": 7.6, "mojado": 0.0, "quemando": 0.0, "congelado": 0.0, "lento": 0.0, "interrupcion": 0.7, "stun": 0.0, "empuje": 0.0 },
	"viento/mojado": { "dano": 7.6, "mojado": 3.0, "quemando": 0.0, "congelado": 0.0, "lento": 0.0, "interrupcion": 0.7, "stun": 0.0, "empuje": 0.0 },
	"viento/elemental": { "dano": 7.6, "mojado": 0.0, "quemando": 0.0, "congelado": 0.0, "lento": 0.0, "interrupcion": 0.6, "stun": 0.0, "empuje": 0.0 },
}
