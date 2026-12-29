extends SceneTree
## Verifica las doce mezclas acordadas con la API real de síntesis y mochila.
## Los tres resultados aún pendientes no se gastan al intentar lanzarlos.

const MEZCLAS: Dictionary = {
	"bulbo_luz": {"esporas_luminosas": 1, "resina": 1},
	"bomba_resina": {"resina": 1, "carbon": 1},
	"bola_helada": {"seta_helada": 1, "seda": 1},
	"fruto_chispa": {"flor_chispa": 1, "alga_cargada": 1},
	"bomba_humo": {"esporas": 2},
	"tarro_baba": {"baba_limo": 2},
	"cebo_miel": {"panal": 1, "baya": 1},
	"odre_rocio": {"raiz_hinchada": 1, "musgo_cueva": 1},
	"piedra_repique": {"mineral_veta": 1, "corteza": 1},
	"ovillo_raices": {"raiz_hinchada": 1, "seda": 1},
	"saquito_vendaval": {"esporas": 2, "pluma": 1},
	"semilla_imantada": {"raiz_magnetica": 1, "cristal_cargado": 1},
}
## 27/12/2026: estas cinco ya no se descubren por tener los ingredientes: las enseña un cofre raro (su flag en `se_conoce`).
const DE_COFRE: Dictionary = {
	"bulbo_luz": "cueva_terrafina.cats10.cofre",
	"bomba_resina": "bosque01prototipo01.cats10.lugar.premio",
	"bomba_humo": "bosque01prototipo01.cats9.cofre",
	"tarro_baba": "gondprision.gt_cocinas.cofre",
	"cebo_miel": "bosqueproto02.cat2.lugar.cofre",
}
const NUEVAS: Array[String] = ["odre_rocio", "piedra_repique", "ovillo_raices", "saquito_vendaval", "semilla_imantada"]
var _fallos: int = 0


func _ok(texto: String, bien: bool) -> void:
	print(("OK    " if bien else "FALLO ") + texto)
	if not bien:
		_fallos += 1


func _initialize() -> void:
	await process_frame
	_ok("tablas sin errores", BD.errores().is_empty())
	for lugar in ["hoguera", "alquimista"]:
		for clave in MEZCLAS:
			var id: String = String(clave)
			var mezcla: Dictionary = MEZCLAS[id]
			Estado.nuevo()
			Flags.nuevo()
			Partida.recetas_conocidas = []
			var e: Estado = Estado.i()
			e.capacidad = 24
			e.oro = 17
			_ok(id + ": no se descubre sin ingredientes", not Sintesis.es_conocida(id))
			for ingrediente in mezcla:
				e.agregar(String(ingrediente), int(mezcla[ingrediente]))
			e.agregar("baya", 1) # Testigo ajeno a la mezcla: no debe consumirse.
			var antes: Dictionary = e.items.duplicate()
			if DE_COFRE.has(id):
				_ok(id + ": con los ingredientes y sin abrir su cofre no se descubre", not Sintesis.conocidas(lugar).has(id))
				Flags.i().poner(String(DE_COFRE[id]))
			_ok(id + ": se descubre en " + lugar, Sintesis.conocidas(lugar).has(id))
			_ok(id + ": mezcla propuesta válida", bool(Sintesis.puede(id, mezcla, lugar)["ok"]))
			_ok(id + ": sugerencia válida", bool(Sintesis.puede(id, Sintesis.sugerir(id), lugar)["ok"]))
			_ok(id + ": fabrica una unidad", Sintesis.hacer(id, mezcla, lugar) and e.cuenta(id) == 1)
			var consumo_correcto: bool = true
			for ingrediente in antes:
				if e.cuenta(String(ingrediente)) != int(antes[ingrediente]) - int(mezcla.get(ingrediente, 0)):
					consumo_correcto = false
			_ok(id + ": consume solo lo elegido y conserva el oro", consumo_correcto and e.oro == 17)
			_ok(id + ": no entra en consumibles Q/R", Objetos.es_lanzable(id) and not Objetos.CONSUMIBLES.has(id))
			_ok(id + ": lo descubierto se conserva", Sintesis.es_conocida(id))
			if NUEVAS.has(id):
				var ancla: String = Sintesis.ancla(id)
				_ok(id + ": una sola base no basta", not bool(Sintesis.puede(id, {ancla: 1}, lugar)["ok"]))
			if id in ["piedra_repique","ovillo_raices","semilla_imantada"]:
				var mundo := Node3D.new()
				var p: Lanzable3D = Lanzables.lanzar(mundo, null, null, id, Vector3.ZERO, Vector3.ONE)
				_ok(id + ": lanzamiento pendiente sin gastar el objeto", p == null and e.cuenta(id) == 1 and Lanzables.motivo_no(id) == "Lanzamiento pendiente de implementar")
				mundo.free()
			else:
				_ok(id + ": conserva su lanzamiento disponible", Lanzables.motivo_no(id).is_empty())
	# Las etiquetas pueden sustituir acompañamientos, pero no el ingrediente base.
	for id in NUEVAS:
		Estado.nuevo()
		var e: Estado = Estado.i()
		e.capacidad = 200
		var eleccion: Dictionary = {}
		for obj in Objetos.DATOS:
			if Objetos.potencia(String(obj)) > 0 and Objetos.calidad(String(obj)) == "comun" and String(obj) != Sintesis.ancla(id):
				e.items[obj] = 20
				eleccion[obj] = 20
		_ok(id + ": ninguna sustitución elimina el ancla", Sintesis.puede(id, eleccion)["motivo"] == "ancla")
	Estado.nuevo()
	Partida.recetas_conocidas = []
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)
