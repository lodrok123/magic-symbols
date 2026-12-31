@abstract
# Reactivo3D · decisión: qué le haría un hechizo a la pieza (estado, tabla del material, papeles, respaldo), por partes, y el inspector.
extends "res://objetos/reactivo/reactivo_aspecto.gd"

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func esta_mojado() -> bool
@abstract func can_burn() -> bool
@abstract func _giraria(direccion: Vector3) -> bool

const TABLA_MANDA: PackedStringArray = ["seto", "tronco"]

const CHAMUSCA_K: float = 0.45             ## cuánto se ve quemado el tronco que chamusca un rayo (no llega a arder)

const DOSIS_CALOR_MOJADO: int = 2          ## calores seguidos que pide prender algo `mojable` MOJADO (el primero lo seca); seco prende al primero. El magma salta la dosis

## RF01 (plan de reactividad, 14/12): el INSPECTOR. Dice qué es esta pieza y por qué reacciona o no, sin tocarla:
##   tipo, tipo_conocido · serie (papeles del tipo) · retoques (los escritos en la pieza) · anadidos / quitados (efectivos frente a serie; incluye lo que
##   llega solo, como `se_consume` al ganar `+inflamable`) · desconocidos (retoques mal escritos, que se ignoran) · efectivos ·
##   material y material_origen: «catalogo» (MATERIAL_POR_TIPO) · «sin_material» (tipo conocido sin material: permitido, no tiene respaldo por material) ·
##   «tipo_desconocido» (el tipo no está en ninguna tabla: casi seguro una errata) · estado (lo que cambia la decisión ahora mismo).
## Con un hechizo añade `decision`: {reaccion, por}, donde `por` es quién decidió, en el orden de `reaccion_a`: «estado» (enredado, congelado, naturaleza,
## magma), «papeles», «material» (respaldo) o «nada». Es de solo lectura: llamarlo no cambia la pieza.
func inspeccion(rune_data: RuneData = null, hechizo: Hechizo = null) -> Dictionary:
	var serie := PackedStringArray()
	for p in (PAPELES_POR_TIPO.get(tipo, []) as Array):
		serie.append(String(p))
	serie.sort()
	var efectivos: PackedStringArray = papeles_efectivos()
	var anadidos := PackedStringArray()
	var quitados := PackedStringArray()
	for p in efectivos:
		if not serie.has(p):
			anadidos.append(p)
	for p in serie:
		if not efectivos.has(p):
			quitados.append(p)
	var desconocidos := PackedStringArray()
	for r in papeles:
		var ficha: String = r.strip_edges()
		var nombre: String = ficha.substr(1).strip_edges() if (ficha.begins_with("+") or ficha.begins_with("-")) else ficha
		if not PAPELES_VALIDOS.has(nombre):
			desconocidos.append(ficha)
	var conocido: bool = PAPELES_POR_TIPO.has(tipo) or MATERIAL_POR_TIPO.has(tipo)
	var mat: String = material()
	var res: Dictionary = {
		"tipo": tipo, "tipo_conocido": conocido, "serie": serie, "retoques": papeles.duplicate(), "anadidos": anadidos, "quitados": quitados,
		"desconocidos": desconocidos, "efectivos": efectivos, "material": mat,
		"material_origen": "catalogo" if mat != "" else ("sin_material" if conocido else "tipo_desconocido"),
		"estado": {"estado": String(EstadoObj.keys()[estado]).to_lower(), "mojado": esta_mojado(), "helada": helada, "agotado": agotado, "con_agua": _lleno_agua, "activo": activo},
	}
	var nombres_partes := PackedStringArray()                # RF04: las partes que cuentan AHORA (vacío = receptor único)
	for d in partes():
		nombres_partes.append(String((d as Dictionary).get("id", "")))
	res["partes"] = nombres_partes
	res["ultima_parte"] = ultima_parte
	if rune_data != null:
		var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
		var previa: Variant = _reaccion_previa(m)
		var reaccion: String = ""
		var por: String = "nada"
		if previa != null:
			reaccion = String(previa)
			por = "estado"
		else:
			reaccion = _reaccion_papeles(m)
			if reaccion != "":
				por = "papeles"
			else:
				reaccion = _respaldo_material(m)
				por = "material" if reaccion != "" else "nada"
		res["decision"] = {"elemento": String(m.get("elemento", "")), "reaccion": reaccion, "por": por}
	return res

## RF01: lo mismo en texto, para la consola y los laboratorios.
func inspeccion_texto(rune_data: RuneData = null, hechizo: Hechizo = null) -> String:
	var d: Dictionary = inspeccion(rune_data, hechizo)
	var origen: String = {"catalogo": "del catálogo", "sin_material": "sin material (permitido)", "tipo_desconocido": "TIPO DESCONOCIDO: ¿errata?"}[String(d["material_origen"])]
	var l: Array = ["«%s»" % tipo,
		"  de serie: %s" % (", ".join(d["serie"]) if not (d["serie"] as PackedStringArray).is_empty() else "ninguno"),
		"  retoques: %s" % (", ".join(d["retoques"]) if not (d["retoques"] as PackedStringArray).is_empty() else "ninguno")]
	if not (d["anadidos"] as PackedStringArray).is_empty():
		l.append("  gana: %s" % ", ".join(d["anadidos"]))
	if not (d["quitados"] as PackedStringArray).is_empty():
		l.append("  pierde: %s" % ", ".join(d["quitados"]))
	if not (d["desconocidos"] as PackedStringArray).is_empty():
		l.append("  MAL ESCRITOS (ignorados): %s" % ", ".join(d["desconocidos"]))
	l.append("  material: %s · %s" % [d["material"] if String(d["material"]) != "" else "—", origen])
	if not (d["partes"] as PackedStringArray).is_empty():
		l.append("  partes: %s%s" % [", ".join(d["partes"]), (" · último impacto en «%s»" % d["ultima_parte"]) if String(d["ultima_parte"]) != "" else ""])
	var e: Dictionary = d["estado"]
	var ahora: Array = [String(e["estado"])]
	for k in ["mojado", "helada", "agotado", "con_agua", "activo"]:
		if bool(e[k]):
			ahora.append(String(k).replace("_", " "))
	l.append("  ahora: %s" % ", ".join(ahora))
	if d.has("decision"):
		var dec: Dictionary = d["decision"]
		l.append("  con %s: %s · decide: %s" % [dec["elemento"] if String(dec["elemento"]) != "" else "ese hechizo", dec["reaccion"] if String(dec["reaccion"]) != "" else "nada", dec["por"]])
	return "\n".join(l)

## 28/10 · A2 (previsión): QUÉ le haría este hechizo a esta pieza AHORA, sin tocarla: «prende», «apaga» (el agua o el frío a lo que arde, o a un fuego de mapa encendido), «moja» (el agua a la
## leña mojable), «aviva» (el viento lleva la llama de lo que arde), «enciende» (calor a un brasero o fogata apagados), «activa» (un tótem con su elemento), «brota» (el agua a un surtidor), «vaporiza» (calor a un recipiente lleno: `hace_vapor`) o
## «» (nada: o no le toca, o no puede, como prender lo que ya está mojado o ardiendo). `on_spell_hit` APLICA lo que dice esto; la previsión del indicador lo enseña.
func reaccion_a(rune_data: RuneData, hechizo: Hechizo = null) -> String:
	if rune_data == null:
		return ""
	# H6: decide por PROPIEDADES (Materia): las del Hechizo si viene, si no las del RuneData (sus números y, de respaldo, sus etiquetas)
	var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
	var previa: Variant = _reaccion_previa(m)
	if previa != null:
		return String(previa)
	var tabla: Variant = _tabla_manda(m)
	if tabla != null:
		return String(tabla)
	var r: String = _reaccion_papeles(m)
	# Secadero de Leonardo. Se conserva el número de trazos incluso después del cast point.
	if r == "seca" and has_meta("secadero") and hechizo != null and hechizo.elemento == "fuego" and int(hechizo.glifos.get("retardo",0)) >= 2:
		return "prende"
	return r if r != "" else _respaldo_material(m)

## R2: lo que MANDA sobre los papeles. null = no decide nada, que siga la tabla de papeles; "" = decidido: no pasa nada.
##  · enredado: solo el calor (fuego, magma) lo libera · congelado: solo el calor lo descongela. Nada más lo toca mientras dura.
##  · naturaleza sobre lo activable o sacudible: lo ENREDA. Va antes que los papeles porque la naturaleza lleva humedad y, sin esto, el tótem de agua se activaría con ella.
##  · magma sobre algo inflamable sano: prende aunque esté mojado (calor fuerte: salta la dosis). `on_spell_hit` quita la humedad antes.
func _reaccion_previa(m: Dictionary) -> Variant:
	var calor: bool = Materia.calienta(m)
	if _enredado_s > 0.0:
		return "libera" if calor else ""
	if _congelado_s > 0.0:
		return "derrite" if calor else ""
	var elem: String = String(m.get("elemento", ""))
	if elem == "naturaleza" and (tiene_papel(P_ACTIVABLE) or tiene_papel(P_SACUDIBLE)):
		if activo or estado == EstadoObj.CONSUMIDO:
			return ""
		return "enreda" if _material_dice(m) == "enreda" else null
	if elem == "magma" and tiene_papel(P_INFLAMABLE) and estado == EstadoObj.SANO and not helada:
		return "prende"
	return null

## 21/12/2026 · R2, decisión de Pablo del 17/12: en el seto y el tronco SANOS manda la tabla de su material, no los papeles. null = la tabla no cambia nada aquí y
## siguen los papeles (prender, secar, la leña `mojable` de los puzles, que ya hacía lo mismo). Lo que arde también sigue en los papeles: coincide con la tabla.
##   seto: agua → crece (se moja y reverdece) · hielo → congela · viento → agita · rayo → nada      tronco: agua → moja · hielo → escarcha · tierra → astilla · rayo → chamusca
func _tabla_manda(m: Dictionary) -> Variant:
	if not TABLA_MANDA.has(tipo) or estado != EstadoObj.SANO or helada or not tiene_papel(P_INFLAMABLE) or not QUIMICA.vale("tabla_manda"):
		return null
	if _escarcha_s > 0.0 and Materia.calienta(m):
		return "derrite"
	var r: String = _material_dice(m)
	match r:
		"crece", "moja":
			return null if tiene_papel(P_MOJABLE) else r
		"astilla":
			return "" if astillado else r
		"congela", "escarcha", "agita", "chamusca":
			return r
		"":
			return "" if Materia.conduce(m) else null
	return null

## Lo que `Materia.reaccion` dice de este objeto para `m`, con su estado actual.
func _material_dice(m: Dictionary) -> String:
	return Materia.reaccion(m, material(), {"mojado": esta_mojado(), "ardiendo": estado == EstadoObj.ARDIENDO, "helado": helada})

## R2: respaldo por MATERIAL cuando los papeles no dicen nada: el hielo sobre metal o tela deja ESCARCHA, y el magma sobre metal lo pone al rojo (`calienta`).
## Solo se aceptan esos dos resultados de `Materia.reaccion`: el resto de su tabla ya lo deciden los papeles (y aquí duplicarlo cambiaría juegos ya probados).
func _respaldo_material(m: Dictionary) -> String:
	var mat: String = material()
	if mat == "":
		return ""
	var r: String = _material_dice(m)
	if mat == "metal" and Materia.enfria(m) and r == "":
		return "escarcha"           # la tabla de metal no tiene fila de frío (prueba_materia_propiedades la fija en ""): la escarcha se decide aquí
	if r == "rigida" and mat == "tela":
		return "escarcha"
	if r == "calienta" and mat == "metal" and String(m.get("elemento", "")) == "magma" and tiene_papel(P_ACTIVABLE) and _caliente_s <= 0.0:
		return "calienta"
	return ""

func _reaccion_papeles(m: Dictionary) -> String:
	var calor: bool = Materia.calienta(m)
	var rayo: bool = Materia.conduce(m)
	var frio: bool = Materia.enfria(m)
	var agua: bool = Materia.riega(m)
	var humedo: bool = Materia.moja(m) or frio
	if tiene_papel(P_INFLAMABLE):
		if tiene_papel(P_HELABLE) and frio and estado == EstadoObj.SANO and not helada:
			return "hiela"                                  # F1: la telaraña sana + hielo → se hiela (antes el frío no le hacía nada si no ardía)
		if calor and esta_mojado() and estado == EstadoObj.SANO and not helada and _dosis_calor + 1 < DOSIS_CALOR_MOJADO:
			return "seca"                                   # R2: mojado, el primer calor solo lo seca (dosis); el siguiente ya prende
		if calor or rayo:
			return "prende" if can_burn() else ""
		if humedo and estado == EstadoObj.ARDIENDO and tiene_papel(P_APAGA):
			return "apaga"
		if frio and tiene_papel(P_CONGELABLE) and estado == EstadoObj.SANO and not helada:
			return "congela"                                # R2: puerta o torre goblin sanas + hielo
		if tiene_papel(P_MOJABLE) and agua and estado == EstadoObj.SANO:
			return "moja"
		if Materia.sopla(m) and estado == EstadoObj.ARDIENDO and tiene_papel(P_PROPAGA_LLAMA):
			return "aviva"
		return ""
	if tiene_papel(P_FUENTE_FUEGO):
		if calor and not is_lit:
			return "enciende"
		if humedo and is_lit and tiene_papel(P_APAGA):
			return "apaga"
		return ""
	if frio and tiene_papel(P_CONGELABLE) and not activo:
		return "congela"                                    # R2: tótem o árbol (lo que no arde) + hielo
	if tiene_papel(P_ACTIVABLE):
		return "activa" if (not activo and not _trabado() and _le_toca(m)) else ""
	if tiene_papel(P_HACE_VAPOR) and calor and _lleno_agua:
		return "vaporiza"                                   # recipiente CON agua + calor; vacío no hace nada (se nota que hay que llenarlo)
	if tiene_papel(P_RECIBE_AGUA):
		return "brota" if agua else ""
	if tiene_papel(P_CONDUCE):
		if agua:
			return "moja"                                   # R2: mojado conduce T_CONDUCE s (volver a mojarlo los renueva)
		if calor and _conduce_s > 0.0:
			return "seca"
	return ""

## R2: ¿algo le impide activarse o sacudirse? (congelado, enredado, al rojo o con escarcha). Los que se mueven por empuje también deben mirarlo.
func _trabado() -> bool:
	return _congelado_s > 0.0 or _enredado_s > 0.0 or _caliente_s > 0.0 or _escarcha_s > 0.0

func esta_congelado() -> bool:
	return _congelado_s > 0.0

func esta_enredado() -> bool:
	return _enredado_s > 0.0

func conduce_ahora() -> bool:
	return _conduciendo

## RF04: las partes de esta pieza: las de su tipo si tiene el papel `por_partes`; si no, ninguna (receptor único, como siempre).
func partes() -> Array:
	return (PARTES_POR_TIPO.get(tipo, []) as Array) if tiene_papel(P_POR_PARTES) else []

## RF04: la reacción de `reaccion_a` pasada por la parte tocada. Sin partes devuelve lo mismo. Con partes: un segundo aviso del mismo impacto se descarta (""),
## y el punto del impacto (`Lanzador3D.ultimo_impacto`, con `radio_impacto` si es un área) elige UNA parte, la de más prioridad, que puede cambiar la reacción.
func _reaccion_por_parte(rune_data: RuneData, hechizo: Hechizo = null) -> String:
	var r: String = reaccion_a(rune_data, hechizo)
	var defs: Array = partes()
	if defs.is_empty():
		return r
	if not PartesReactivo.consumir(self, PartesReactivo.clave_de(hechizo)):
		impactos_descartados += 1
		return ""
	ultima_parte = ""
	var p: Vector3 = Lanzador3D.ultimo_impacto
	if not p.is_finite():
		return r                                        # impacto sin punto conocido (una regla del mapa, un contagio): lo de siempre
	ultima_parte = PartesReactivo.resolver(defs, to_local(p) if is_inside_tree() else p - position, radio_impacto)
	if ultima_parte == "":
		return r
	impactos_por_parte[ultima_parte] = int(impactos_por_parte.get(ultima_parte, 0)) + 1
	return PartesReactivo.reaccion_en(defs, ultima_parte, r)

## H6: lo que la tabla por MATERIAL (`Materia.reaccion`) haría con `m` (= `Materia.de(…)`) en el estado de esta pieza. NADA lo llama aún salvo la prueba: la decisión real sigue en `reaccion_a`.
func reaccion_material(m: Dictionary) -> String:
	return Materia.reaccion(m, material(), {"mojado": esta_mojado(), "ardiendo": estado == EstadoObj.ARDIENDO, "helado": helada})

## ¿Cambiaría algo este hechizo aquí? Si no, lo atraviesa.
func spell_reacts(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
	if rune_data == null:
		return false
	var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
	if _es_tinaja and vuelca and Materia.golpea(m):
		return not usado and not _llenando and _giraria(_direccion)             # la tierra la gira mientras aún no vierte, si el golpe va hacia otro lado con cauce
	var previa: Variant = _reaccion_previa(m)           # R2: enredado, congelado, naturaleza, magma (lo mismo que decide `reaccion_a`)
	if previa != null:
		return String(previa) != ""
	var tabla: Variant = _tabla_manda(m)
	if tabla != null:
		return not String(tabla) in ["", "agita"]       # el viento mece el seto y sigue: `on_spell_hit` lo sacude, pero no lo para
	if _spell_reacts_papeles(m):
		return true
	return _respaldo_material(m) != ""

func _spell_reacts_papeles(m: Dictionary) -> bool:
	var calor: bool = Materia.calienta(m)
	var rayo: bool = Materia.conduce(m)
	var frio: bool = Materia.enfria(m)
	var agua: bool = Materia.riega(m)
	var humedo: bool = Materia.moja(m) or frio
	if tiene_papel(P_INFLAMABLE):
		if tiene_papel(P_HELABLE) and frio and estado == EstadoObj.SANO and not helada:
			return true
		if frio and tiene_papel(P_CONGELABLE) and estado == EstadoObj.SANO and not helada:
			return true
		if calor or rayo:
			return estado == EstadoObj.SANO and not helada
		if tiene_papel(P_MOJABLE) and agua and estado == EstadoObj.SANO:
			return not esta_mojado()
		var apaga: bool = humedo and tiene_papel(P_APAGA)
		var lleva: bool = Materia.sopla(m) and tiene_papel(P_PROPAGA_LLAMA)
		return (apaga or lleva) and estado == EstadoObj.ARDIENDO
	if tiene_papel(P_FUENTE_FUEGO):
		if calor:
			return not is_lit
		return humedo and is_lit and tiene_papel(P_APAGA)
	if frio and tiene_papel(P_CONGELABLE) and not activo:
		return true
	if tiene_papel(P_ACTIVABLE):
		return not activo and not _trabado() and _le_toca(m)
	if tiene_papel(P_HACE_VAPOR) and calor and _lleno_agua:
		return true
	if tiene_papel(P_RECIBE_AGUA):
		return agua
	if tiene_papel(P_CONDUCE):
		return agua or (calor and _conduce_s > 0.0)
	return false

## Lo que el viento puede llevarse: una llama si arde.
func carried_element() -> RuneData:
	return _runa_fuego() if is_lit else null

## Niveles de alto que ocupa (0 = a ras): lo que choca con un proyectil normal tiene 1.
func nivel_altura() -> int:
	return 0 if (tipo == "fogata" or tipo == "puente" or tipo == "placa") else 1

static func _runa_fuego() -> RuneData:
	var r := RuneData.new()
	r.display_name = "Fuego"
	var t: Array[String] = ["fuego", "calor"]
	r.tags = t
	return r

## ¿Es de lo que pide el tótem? `m` = `Materia.de(…)` del hechizo: calor (fuego), humedad sin frío (agua) o corriente (rayo).
func _le_toca(m: Dictionary) -> bool:
	match elemento:
		"fuego":
			return Materia.calienta(m)
		"agua":
			return Materia.riega(m)
	return Materia.conduce(m)


## --- F1 (PLAN_BASE_DATOS §3.2): reaccionar da algo ---
