extends RefCounted

## Se registran al cargar la BD para que mochila, cofre y partidas reconozcan los mismos IDs.
const BASES := [
	"pocion","pocion_grande","pocion_mayor","infusion_brezo","balsamo_protector",
	"antidoto","frescor","abrigo","savia_aislante","elixir_filtro","elixir_templado",
	"bulbo_luz","bomba_humo","tarro_baba","cebo_miel","odre_rocio","saquito_vendaval",
	"bomba_resina","bola_helada","fruto_chispa","orbe_agua","orbe_tierra","orbe_viento",
	"orbe_magma","orbe_naturaleza"
]
const SUFIJOS := ["", "_ii", "_iii"]
const FACTORES := [1.0, 1.25, 1.5]
const RADIOS := {"luz":3, "humo":2, "baba":1, "cebo":6}

static func grado(neto: Vector4i) -> int:
	var puntos := neto.x + neto.y + neto.z + neto.w
	return 2 if puntos >= 40 else (1 if puntos >= 24 else 0)

static func registrar(tabla: Dictionary) -> void:
	for id in BASES:
		for nivel in [1,2]:
			var fila: Dictionary = tabla[id].duplicate(true)
			var ef: Dictionary = fila.efecto
			var factor: float = FACTORES[nivel]
			fila.id = id + SUFIJOS[nivel]
			fila.nombre += " II" if nivel == 1 else " III"
			ef.base = id
			ef.factor = factor
			for campo in ["cura","tasa","regen","dano","dura"]:
				if ef.has(campo):
					ef[campo] = float(ef[campo]) * factor
			if ef.has("lanza"):
				ef.radio = int(RADIOS.get(ef.lanza,0)) + nivel
			fila.desc = resumen(ef)
			fila.usos = []
			tabla[fila.id] = fila

static func resumen(ef: Dictionary) -> String:
	var partes := PackedStringArray()
	if ef.has("lanza"):
		partes.append(String(ef.lanza).capitalize())
		partes.append("Radio %d casillas" % int(ef.get("radio",RADIOS.get(ef.lanza,0))))
		if not RADIOS.has(ef.lanza):
			partes.append("Potencia y duración ×%s" % str(ef.get("factor",1)))
	if ef.has("inmune"):
		partes.append("Protege de " + String(ef.inmune))
	if ef.has("cura_estado"):
		partes.append("Quita " + String(ef.cura_estado))
	if ef.get("base") == "balsamo_protector":
		partes.append("Absorbe un golpe")
	for campo in ["cura","tasa","regen","dano","dura"]:
		if ef.has(campo):
			partes.append(str(ef[campo]) + {"cura":" de vida","tasa":" de vida/s","regen":" de vida/s","dano":" de daño","dura":" s"}[campo])
	return " · ".join(partes)
