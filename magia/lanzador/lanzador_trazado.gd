@abstract
# Lanzador3D, capa 7 de 10: trazado: trazar, solidez, barreras, golpes y burbuja.
extends "res://magia/lanzador/lanzador_construccion.gd"

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func _pos_mano() -> Vector3

## BARRIDO: del origen en línea recta hasta `alcance`. Corta en una casilla sólida (que sea alta para este nivel),
## en una barrera o en lo primero que reacciona y detiene. Lo que atraviesa se anota como golpe. Con rebotes la
## trayectoria se parte en tramos. Devuelve {tramos: [{desde, hasta, dir, golpes, rune?, elemento?}], fin}.
func trazar(origen: Vector3, dir: Vector3, alcance: float, nivel: int, rune: RuneData, atraviesa: bool,
		rebotes: int, atrae: bool, hechizo: Hechizo = null) -> Dictionary:
	var espacio: PhysicsDirectSpaceState3D = mundo.get_world_3d().direct_space_state
	var tramos: Array = []
	var pos: Vector3 = origen
	var d: Vector3 = Vector3(dir.x, 0.0, dir.z).normalized()
	var restante: float = alcance
	var ya: Dictionary = {}
	var cargado: bool = false
	var rune_act: RuneData = rune
	var reflejado: bool = false
	altura = nivel

	while restante > 0.05:
		# 1) La primera casilla sólida del camino.
		var dist_celda: float = restante
		var normal := Vector3.ZERO
		var paso: float = Terreno3D.casilla * 0.1
		var previa: Vector2i = celda_de(pos)
		var rec: float = paso
		var choca_celda: bool = false
		var celda_sola: bool = false                     # lo que corta es una casilla sólida (no una barrera)
		var celda_choque: Vector2i = Vector2i(-99999, -99999)   # 20/12/2026: cuál
		var refleja_vol: bool = false                    # lo que corta es un volumen con solidez y rebote, sin desplazamiento (R3)
		while rec <= restante:
			var q: Vector3 = pos + d * rec
			var cq: Vector2i = celda_de(q)
			if cq != previa:
				if (celda_solida(cq, nivel) or _corte_de_terraza(pos, cq)) and not _hueco_de_trazo(cq, q, d, nivel):
					celda_choque = cq
					dist_celda = maxf(rec - paso * 0.5, 0.0)
					normal = _cara_de_entrada(pos, d, previa, cq, nivel)
					choca_celda = true
					celda_sola = true
					break
				previa = cq
			if _barrera_en(q, nivel):
				dist_celda = rec
				normal = -d
				choca_celda = true
				refleja_vol = _solidez_refleja_en(q)
				break
			rec += paso

		# 2) Las zonas y objetos que el rayo atraviesa hasta ahí (y la casilla sólida que los contiene).
		var limite: float = minf(restante, dist_celda + Terreno3D.casilla * 1.42) if choca_celda else restante
		var golpes: Array = []
		var parada: float = dist_celda
		var alcance_golpes: float = dist_celda + (Terreno3D.casilla * 1.05 if celda_sola else 0.0)   # un objeto DENTRO de la casilla sólida
		var rebota_zona: bool = false
		var hits: Array = _rayo_areas(espacio, pos, d, limite)
		var cortado: bool = choca_celda
		for h in hits:
			var obj: Node = h["obj"]
			if ya.has(obj):
				continue
			if float(h["dist"]) > alcance_golpes:
				break
			# 20/12/2026 (revisión de colisiones fantasma): pasado el borde de la casilla sólida solo recibe el golpe lo que está DENTRO de ella. Antes el área de un objeto de la casilla
			# siguiente (un brasero pegado detrás de una pared) asomaba en ese tramo de 1,05 casillas y se encendía a través del muro.
			if HechizoVivo.CHOQUE_POR_FORMA and celda_sola and float(h["dist"]) > dist_celda + 0.01 and obj is Node3D and celda_de((obj as Node3D).global_position) != celda_choque:
				continue
			ya[obj] = true
			if obj.has_method("bloquea_proyectiles") and bool(obj.call("bloquea_proyectiles", self)):
				parada = float(h["dist"])
				normal = -d
				rebota_zona = (obj.has_method("refleja_a") and bool(obj.call("refleja_a", self))) or rebotes > 0
				cortado = true
				choca_celda = false
				break
			var nv: int = int(obj.call("nivel_altura")) if obj.has_method("nivel_altura") else 1
			if nv < nivel:
				continue                                # vuela por encima (levitación más alta que el objeto)
			var a_ras: bool = nv < 1 + nivel            # objeto a ras: reacciona pero no frena
			if Materia.sopla(Materia.de(hechizo if hechizo != null else rune_act)) and not cargado and obj.has_method("carried_element"):
				var llevado: RuneData = obj.call("carried_element")
				if llevado != null:
					rune_act = llevado
					cargado = true
			golpes.append({"obj": obj, "dist": float(h["dist"]), "punto": pos + d * float(h["dist"])})
			var reacciona: bool = reacciona_a(obj, rune_act, d, hechizo if not cargado else null)
			var cruza: bool = a_ras or (obj.has_method("spell_passes_through") and bool(obj.call("spell_passes_through"))) \
				or (obj.has_method("spell_flies_over") and bool(obj.call("spell_flies_over", rune_act, cargado)))
			if reacciona and not cruza and not atraviesa:
				parada = float(h["dist"])
				cortado = true
				choca_celda = false
				break

		var fin: Vector3 = pos + d * parada
		var tramo: Dictionary = {"desde": pos, "hasta": fin, "dir": d, "golpes": golpes, "rune": rune_act,
			"elemento": Objetos.elemento_de(rune_act), "hechizo": hechizo if not cargado else null}
		if choca_celda and celda_sola:
			tramo["celda_choque"] = celda_choque
		if cortado and (choca_celda or rebota_zona):
			tramo["normal"] = normal                      # 26/12: contra qué cara se paró (el haz con rebotes sale reflejado por ella)
		tramos.append(tramo)
		restante -= parada
		if cortado and (choca_celda or rebota_zona) and (rebotes > 0 or (refleja_vol and not reflejado)) and normal != Vector3.ZERO and restante > 0.3:
			d = d.bounce(normal.normalized())
			d.y = 0.0
			d = d.normalized()
			pos = fin + d * 0.05
			if rebotes > 0:
				rebotes -= 1
				if HechizoVivo.REBOTE_RENUEVA_ALCANCE:
					restante = alcance                    # 17/12/2026 (Pablo): al rebotar «es como si volviera a lanzarse»: recupera el alcance entero
			else:
				reflejado = true                      # un volumen que refleja devuelve cada trazo UNA vez
			continue
		pos = fin
		break

	return {"tramos": tramos, "fin": pos}

## 26/12/2026: la cara de la casilla sólida `cq` por la que entra el trazo que venía de `previa`. El trazo avanza a pasos de un décimo de casilla y cerca de una esquina salta en diagonal: antes
## se tomaba siempre la cara X y el rebote salía hacia dentro de la pared. Ahora, la que cruza de verdad; en un rincón (las dos vecinas sólidas) vuelve por donde vino, como la flecha (`HechizoVivo._paso_mundo`).
func _cara_de_entrada(pos: Vector3, d: Vector3, previa: Vector2i, cq: Vector2i, nivel: int) -> Vector3:
	var por_x := Vector3(-signf(float(cq.x - previa.x)), 0.0, 0.0)
	var por_z := Vector3(0.0, 0.0, -signf(float(cq.y - previa.y)))
	if por_x == Vector3.ZERO or por_z == Vector3.ZERO:
		return por_x + por_z
	# A qué distancia cruza cada raya; entre una y otra pasa por la casilla vecina. Un brasero o una piedra en la vecina solo cuentan si el trazo toca su forma, no su casilla (`_hueco_de_trazo`).
	var borde: Vector3 = (centro_de(previa) + centro_de(cq)) * 0.5
	var t_x: float = (borde.x - pos.x) / d.x
	var t_z: float = (borde.z - pos.z) / d.z
	var c_x := Vector2i(cq.x, previa.y)
	var c_z := Vector2i(previa.x, cq.y)
	var solida_x: bool = celda_solida(c_x, nivel) and not _hueco_de_trazo(c_x, pos + d * (t_x + 0.01), d, nivel)
	var solida_z: bool = celda_solida(c_z, nivel) and not _hueco_de_trazo(c_z, pos + d * (t_z + 0.01), d, nivel)
	if solida_x and solida_z:
		return -d
	if solida_x or solida_z:
		return por_x if solida_x else por_z
	return por_x if t_x > t_z else por_z            # las dos vecinas libres: entra por la última raya que cruza

## 20/12/2026 (revisión de colisiones fantasma, `HechizoVivo.CHOQUE_POR_FORMA`): ¿cruza el trazo (haz, volumen que viaja) la casilla sólida `c` por un hueco? Sí si lo que la ocupa
## tiene forma conocida (decorado, árbol, piedra, muro de ruina, brasero), no cierra un paso de puzle y la recta desde `q` no toca esa forma antes de salir de la casilla.
## Es la misma regla que el proyectil (`HechizoVivo._seguir_tramo`): se choca con el modelo, no con la casilla.
func _hueco_de_trazo(c: Vector2i, q: Vector3, d: Vector3, nivel: int) -> bool:
	if not HechizoVivo.CHOQUE_POR_FORMA or nivel != 0 or Terreno3D.fuente == null:
		return false
	if not Terreno3D.bloqueada(c) or Terreno3D.altura_magia(c) >= 1 or Terreno3D.cubre_hielo(c) or not HechizoVivo.forma_conocida(c):
		return false
	if HechizoVivo.celda_cierra_paso(c):
		return false
	var entra: Vector2i = celda_de(q - d * 0.3)
	var s: float = 0.0
	while s < Terreno3D.casilla * 1.5:
		var pt: Vector3 = q + d * s
		if celda_de(pt) != c:
			return HechizoVivo.cruza_pared(c, entra, celda_de(pt), s)   # en la pared «#» solo se recorta una esquina
		if HechizoVivo.toca_forma(c, pt):
			return false
		s += 0.08
	return true

## ¿Hay una barrera VIVA (de las nuestras: corro, muro) en este punto, a un nivel que la salta o no?
## `excepto` (24/10): el linaje de un HechizoVivo que pregunta desde dentro (el proyectil, D-6): se salta las solideces de SU propio lanzamiento para no chocar con el muro que él mismo levanta.
## `trazar` no pasa nada: ve todas, como siempre.
func _barrera_en(p: Vector3, nivel: int, excepto: Object = null) -> bool:
	var propia: Vector2i = celda_de((jugador as Node3D).position) if jugador != null else Vector2i(-99999, -99999)
	for s in _solideces_v2:
		if is_instance_valid(s) and not (excepto != null and (s as SolidezV2).linaje == excepto) and (s as SolidezV2).bloquea_a(p, nivel, propia):
			return true
	return false

func muros_tacticos() -> Dictionary:
	var celdas: Dictionary = {}
	for muro: SolidezV2 in _solideces_v2:
		if is_instance_valid(muro) and not muro.is_queued_for_deletion() and muro.niveles > 0 and not muro.retraida():
			celdas.merge(muro.celdas)
	if jugador != null:
		celdas.erase(celda_de(jugador.position))
	return celdas

## 2/12/2026 (playtest de Pablo: se pegó al muro de agua y el veneno no se le quitó): ¿hay un muro de AGUA vivo en la casilla `c` o pegado a ella (sus 8 vecinas)?
## El muro es agua DE PIE: no moja el suelo de al lado hasta que cede, así que ni el estado `mojada` ni la simulación lo ven. Tocarlo cuenta como mojarse.
func muro_de_agua_junto_a(c: Vector2i) -> bool:
	for s in _solideces_v2:
		if not is_instance_valid(s) or (s as Node).is_queued_for_deletion() or (s as SolidezV2).elemento != "agua":
			continue
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				if (s as SolidezV2).celdas.has(c + Vector2i(dx, dz)):
					return true
	return false

func muro_entre(a: Vector3, b: Vector3) -> bool:
	var celdas: Dictionary = muros_tacticos()
	if celdas.is_empty():
		return false
	var d := Vector2(b.x - a.x, b.z - a.z)
	var pasos: int = maxi(1, ceili(d.length() / (Terreno3D.casilla * 0.25)))
	var inicio: Vector2i = celda_de(a)
	for i in range(1, pasos + 1):
		var c: Vector2i = celda_de(a.lerp(b, float(i) / pasos))
		if c != inicio and celdas.has(c):
			return true
	return false

## ¿El volumen con solidez que hay en este punto devuelve los proyectiles? (rebote sin desplazamiento, R3) `excepto`: ver `_barrera_en`.
func _solidez_refleja_en(p: Vector3, excepto: Object = null) -> bool:
	for s in _solideces_v2:
		if is_instance_valid(s) and not (excepto != null and (s as SolidezV2).linaje == excepto) and (s as SolidezV2).refleja and (s as SolidezV2).contiene(p):
			return true
	return false

## Normal de un muro de viento al tocarlo una flecha física. La primera solidez tiene prioridad.
func normal_rebote_flecha(p: Vector3) -> Vector3:
	for s in _solideces_v2:
		if is_instance_valid(s) and s.contiene(p):
			return s.normal_flecha if not s.retraida() else Vector3.ZERO
	return Vector3.ZERO

## 22/12/2026 (cuestas): un haz va recto: no sube a una terraza más alta que el suelo del que sale.
static func _corte_de_terraza(desde: Vector3, c: Vector2i) -> bool:
	return not Terreno3D.terrazas_suelo.is_empty() and int(Terreno3D.terrazas_suelo.get(c, 0)) > int(Terreno3D.terrazas_suelo.get(celda_de(desde), 0))

## Algo AJENO (la flecha de un goblin) está en `p`: si un volumen con solidez lo contiene, lo para y aguanta `dano`. Devuelve true si lo ha parado.
## B2 de PLAN_COMBATE (22/11): la barrera viva (SolidezV2) que hay en `p`, o null. Sin golpearla (eso lo decide la tabla de contacto, `Contacto`).
func solidez_en(p: Vector3) -> SolidezV2:
	for s in _solideces_v2:
		if is_instance_valid(s) and not (s as Node).is_queued_for_deletion() and (s as SolidezV2).contiene(p) and not (s as SolidezV2).retraida():
			return s as SolidezV2
	return null

func solidez_para(p: Vector3, dano: float) -> bool:
	for s in _solideces_v2:
		if is_instance_valid(s) and (s as SolidezV2).contiene(p):
			(s as SolidezV2).golpe(dano)
			return true
	return false

## Lo mismo que `solidez_para` pero SOLO MIRANDO (no la golpea): para la línea de mira de los avisos de flecha (21/11), que dibuja hasta donde se parará.
func solidez_contiene(p: Vector3) -> bool:
	for s in _solideces_v2:
		if is_instance_valid(s) and (s as SolidezV2).contiene(p):
			return true
	return false

## Todo lo que el rayo cruza en las capas reactiva y de bloqueo, ordenado por distancia.
func _rayo_areas(espacio: PhysicsDirectSpaceState3D, pos: Vector3, d: Vector3, largo: float) -> Array:
	var res: Array = []
	var excluir: Array[RID] = []
	var fin: Vector3 = pos + d * largo
	for i in range(24):
		var q := PhysicsRayQueryParameters3D.create(pos, fin, CAPA_REACTIVO | CAPA_BLOQUEO)
		q.collide_with_areas = true
		q.collide_with_bodies = false
		q.hit_from_inside = true
		q.exclude = excluir
		var r: Dictionary = espacio.intersect_ray(q)
		if r.is_empty():
			break
		excluir.append(r["rid"])
		var obj: Object = r["collider"]
		if obj is Node:
			res.append({"obj": obj, "dist": pos.distance_to(r["position"] as Vector3)})
	res.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["dist"]) < float(b["dist"]))
	return res

## Aplica un hechizo a un objeto, por el contrato: empuje, viento que se lleva, spell_reacts, on_spell_hit.
## `hechizo` (HC4): el Hechizo que golpea. Si viene y el objeto es un enemigo (`Combate3D`), el golpe usa SUS campos (veneno, daño tocado en el lab…) y no los del RuneData; el contrato
## `on_spell_hit(rune, dir)` del resto de objetos no cambia.
func _golpear(obj: Node, rune: RuneData, dir: Vector3, punto: Vector3, nivel: int, atrae: bool, desde: Vector3, hechizo: Hechizo = null) -> bool:
	if obj == null or not is_instance_valid(obj) or rune == null:
		return false
	if hechizo != null:
		ultimo_gesto = Materia.gesto(hechizo)      # 21/12: sin Hechizo (el pulso de una zona) lo ha puesto ya `HechizoVivo._golpe_de_zona`
	# 12/10 (Pablo): lo activable se activa en SU punto (el cuenco de la antorcha, la boca de la tinaja…), no donde roza la caja.
	var activable: bool = obj.has_method("punto_activacion")
	if activable:
		punto = obj.call("punto_activacion")
	var empuje: Dictionary = empuje_de_golpe(obj, rune, dir, punto, atrae, desde, hechizo)
	if not empuje.is_empty():
		obj.set("_empuje_ligero", Combate3D.golpe_ligero(hechizo))      # 27/12 R2/R5: solo lo leen los enemigos
		obj.call("push", empuje["dir"], empuje["fuerza"])
		obj.set("_empuje_ligero", false)
	var sopla: bool = Materia.sopla(Materia.de(hechizo if hechizo != null else rune))
	if not obj.has_method("on_spell_hit"):
		if sopla and not empuje.is_empty():
			VfxToyJuego.aura_viento(obj, 0.85)
		return false
	var reacciona: bool = reacciona_a(obj, rune, dir, hechizo)
	if not reacciona and empuje.is_empty():
		_contacto_sin_efecto(obj)
	if sopla and (reacciona or not empuje.is_empty()):
		VfxToyJuego.aura_viento(obj, 0.85)
	if activable and reacciona and fx != null and is_instance_valid(fx):
		fx.chispazo(punto, Objetos.elemento_de(rune))        # la chispa nace en el punto de activación
	ultimo_impacto = punto
	ultimo_nivel = nivel
	# 14/10: qué objeto recibe el golpe (el registro de partida solo decía los lanzamientos, no a quién llegaban).
	PlayLog.event("golpe_objeto", {"objeto": _nombre_de_objeto(obj), "pieza": String(obj.name), "elemento": Objetos.elemento_de(rune), "reacciona": reacciona,
		"punto": [snappedf(punto.x, 0.1), snappedf(punto.y, 0.1), snappedf(punto.z, 0.1)]})
	if hechizo != null and _admite_hechizo(obj, "on_spell_hit"):
		obj.call("on_spell_hit", rune, dir, hechizo)
	else:
		obj.call("on_spell_hit", rune, dir)
	ultimo_impacto = Vector3.INF
	ultimo_nivel = 0
	ultimo_gesto = ""
	return reacciona

func _contacto_sin_efecto(obj: Node) -> void:
	if not Sensacion3D.ACTIVA or not obj.has_method("contacto_sin_efecto"):
		return
	var ms: int = Time.get_ticks_msec()
	if ms < int(obj.get_meta(&"sin_efecto_hasta_ms", 0)):
		return
	obj.set_meta(&"sin_efecto_hasta_ms", ms + VEDA_SIN_EFECTO_MS)
	obj.call("contacto_sin_efecto")

static func gesto_del_golpe(hechizo: Hechizo) -> String:
	return Materia.gesto(hechizo) if hechizo != null else ultimo_gesto

static func _admite_hechizo(obj: Node, metodo: String) -> bool:
	var sc: Script = obj.get_script() as Script
	if sc == null:
		return false
	var clave: String = "%d/%s" % [sc.get_instance_id(), metodo]
	if _admite_hechizo_cache.has(clave):
		return bool(_admite_hechizo_cache[clave])
	var admite: bool = false
	for m in obj.get_method_list():
		if String(m["name"]) == metodo:
			admite = (m["args"] as Array).size() >= 3
			break
	_admite_hechizo_cache[clave] = admite
	return admite

## H6: ¿cambia algo de verdad este hechizo en `obj`? (`spell_reacts`; sin el método, sí). Le pasa el `Hechizo` solo si el objeto declara el tercer argumento. Es la misma consulta
## para `_golpear`, el trazado de la bola, el haz y la previsión (`PrevisionHechizo`), así que no pueden discrepar.
static func reacciona_a(obj: Node, rune: RuneData, dir: Vector3, hechizo: Hechizo = null) -> bool:
	if not obj.has_method("spell_reacts"):
		return true
	if hechizo != null and _admite_hechizo(obj, "spell_reacts"):
		return bool(obj.call("spell_reacts", rune, dir, hechizo))
	return bool(obj.call("spell_reacts", rune, dir))

## 28/10 · A2 (previsión): el empuje que `_golpear` da a `obj` ANTES de su `on_spell_hit` (el viento empuja, la atracción tira), sin darlo: {dir, fuerza} o {} si no empuja. Es la decisión
## que `_golpear` ejecuta con `push`, extraída para que la previsión del indicador (`PrevisionHechizo`) y el golpe real no puedan divergir.
static func empuje_de_golpe(obj: Node, rune: RuneData, dir: Vector3, punto: Vector3, atrae: bool, desde: Vector3, hechizo: Hechizo = null) -> Dictionary:
	var es_viento: bool = Materia.sopla(Materia.de(hechizo if hechizo != null else rune))       # H6: un aire (gas que empuja), no «lleva la etiqueta viento»
	if not ((es_viento or atrae) and obj.has_method("push")):
		return {}
	if atrae:
		var hacia: Vector3 = desde - (obj as Node3D).global_position
		hacia.y = 0.0
		if hacia.length() > 0.01:
			return {"dir": hacia.normalized(), "fuerza": FUERZA_EMPUJE * (1.0 if es_viento else 0.7)}
		return {}
	var emp: Vector3 = dir
	if emp.length() < 0.01:
		emp = (obj as Node3D).global_position - punto
		emp.y = 0.0
		emp = emp.normalized()
	return {"dir": emp, "fuerza": FUERZA_EMPUJE}

## Nombre legible de un objeto golpeado para el registro: su `tipo` si lo tiene (Reactivo3D), si no su clase o su nombre.
func _nombre_de_objeto(obj: Node) -> String:
	var t: Variant = obj.get("tipo")
	if t != null and String(t) != "":
		return String(t)
	var sc: Variant = obj.get_script()
	if sc is Script and String((sc as Script).get_global_name()) != "":
		return String((sc as Script).get_global_name())
	return String(obj.name) if String(obj.name) != "" else obj.get_class()


## =====================================================================================================
##  Burbuja de la barrera (Fase 12)
## =====================================================================================================
## 13/11 (T9): aquí estaba el camino «Campo» (`_una_ola` → `_crear_campo`: muros, corros, ondas, columnas, tierra quieta…), que el juego ya no usaba desde R3 (17/10): lo que se queda lo hacen `HechizoVivo`,
## `SolidezV2` y `ZonaV2`. Solo sobrevive la burbuja (`Burbuja`), como mecanismo sin glifo que la lance.

## Cuánto vive la burbuja: la barrera quieta dura el doble de lo normal, y como poco `VIDA_MIN_BARRERA`.
func vida_burbuja(calidad: float = 1.0) -> float:
	return maxf(Sigils.BASE_LIFETIME * Sigils.quality_factor(calidad) * MULT_VIDA_BARRERA, VIDA_MIN_BARRERA)

## Levanta la burbuja de `elemento` sobre la jugadora: UNA esfera de RADIO_BURBUJA centrada en ella (+ ALTO_BURBUJA) que le sigue. No bloquea los hechizos de la propia jugadora (salen de dentro sin chocar).
## La nueva sustituye a la vieja (`_proteger_con`). Hoy no la lanza ningún glifo: la usan `prueba_barrera` y `prueba_canouro_v2` para medir el mecanismo.
func levantar_burbuja(rune: RuneData, elemento: String, calidad: float = 1.0) -> Burbuja:
	var b := Burbuja.new()
	b.lanz = self
	b.rune = rune
	b.elemento = elemento
	b.vida = vida_burbuja(calidad)
	b.name = "Burbuja_" + elemento
	b.punto = (jugador as Node3D).position + Vector3(0.0, ALTO_BURBUJA, 0.0)
	b.sigue = jugador as Node3D
	mundo.add_child(b)
	SonidoPersistencia3D.registrar(b, elemento, null, Callable(b, "centro"))
	_visual_burbuja(elemento, b)
	_proteger_con(b)
	manifestaciones_vivas += 1
	b.tree_exited.connect(Lanzador3D._burbuja_terminada.bind(weakref(self)))
	return b


## =====================================================================================================
##  MATERIA V2 (R2): el estado del elemento decide qué ES el volumen
## =====================================================================================================
##
## Aquí no hay ni un `if elemento == …`: el camino es  geometría (celdas × niveles)  →  `RuneData.estado`  →  un método por estado
## (MATERIA_V2)  →  las cifras (persiste, empuje, pisable, deja) salen del RuneData. Lo que NO se resuelve por dato queda anotado en el diario.
## Las propiedades (`viaja`, `solidez`, `copias`, `rebotes`, `crece`) las aplica el CICLO DE VIDA de abajo (R3): este bloque solo sabe qué
## hace cada estado con UNA tanda de casillas.

# =============================== CICLO DE VIDA V2 (R3) ===============================

## SONIDO POR FASE (MEJORAS_POTENCIA §1): «<elemento>_carga» al empezar el conjuro, «<elemento>_disparo» al salir y «<nombre derivado>_impacto» al
## materializarse. Si el nombre no está en `Sfx.CATALOGO`, cae en el sonido del elemento de siempre (elem_*): así suena hoy y mejora solo cuando el Pipeline dé de alta
## los nuevos. Cada fase pide su sonido UNA vez (queda anotado en `sonidos_fase` para las pruebas). `Sfx` es del Pipeline: aquí solo se llama.
func _sonar_fase_v2(fase: String, elemento: String, derivado: String = "", en: Vector3 = Vector3.ZERO, emisor: Node3D = null) -> void:
	var nombre: String = "%s_%s" % [derivado if fase == "impacto" and derivado != "" else elemento, fase]
	var real: String = nombre if Sfx.CATALOGO.has(nombre) else elemento
	# 2/11 (tarea R): si hay un impacto grabado PARA EL ELEMENTO («fuego_impacto», lentikula Basic/Druid cuando se bajen), suena ese antes que el derivado (x_mano_impacto…). Sin entradas, nada cambia.
	if fase == "impacto" and Sfx.CATALOGO.has("%s_impacto" % elemento):
		real = "%s_impacto" % elemento
	# 6/12 (revisión SFX, R01): si este impacto acierta una debilidad (marcada en el mismo fotograma por `Sensacion3D.ping_debil`), el MISMO impacto suena reforzado; sin ping aparte.
	var db_extra: float = Sensacion3D.db_impacto_debil() if fase == "impacto" else 0.0
	sonidos_fase.append({"fase": fase, "pedido": nombre, "suena": real, "elemento": elemento, "db_extra": db_extra})
	if Sfx.CATALOGO.has(real):
		Sensacion3D.play_en_reforzado(emisor if is_instance_valid(emisor) else self, real, en if fase == "impacto" else _pos_mano(), 0.85 if fase == "carga" and real == elemento else 0.0, db_extra)

## PlayLog `receta_v2`: lo que se ha lanzado, en números (dimensiones, propiedades, estado, coste), para equilibrar sin adivinar.
func _registrar_receta_v2(hechizo: Hechizo, datos: Dictionary, manifestaciones: int) -> void:
	var sx: Vector3 = hechizo.semiejes
	PlayLog.event("receta_v2", {"pagina": int(datos["indice"]) + 1, "elemento": hechizo.elemento, "estado": hechizo.estado_materia,
		"x": snappedf(sx.x, 0.01), "y": snappedf(sx.y, 0.01), "z": snappedf(sx.z, 0.01),
		"niveles": hechizo.niveles, "propiedades": hechizo.propiedades_usadas(), "nombre": hechizo.forma,
		"coste_relativo": snappedf(hechizo.coste, 0.01), "coste_tinta": snappedf(hechizo.coste_tinta, 0.1),
		"casillas": manifestaciones, "calidad": snappedf(hechizo.calidad, 0.01), "ignorados": Array(hechizo.ignorados)})

## Marca el suelo de una casilla: es EL impacto del hechizo en ella (PruebaTest2._al_impactar, ESTADOS_SUELO.md). Las
## formas de Vfx3D.lanzar_forma son solo visuales y no emiten `impacto`, así que una casilla se marca aquí, una vez.
func marcar_celda(elemento: String, c: Vector2i) -> void:
	if elemento == "rayo":
		electrificar_celda(c)       # C2 (3/11): `deja = "electrificado"`; no pasa por la maqueta ni por `aplicar_accion` (el golpe a los objetos ya lo dio la descarga)
		return
	if mundo != null and en_mapa(c) and mundo.has_method("_al_impactar"):
		if _agua_o_hielo_en_altura(elemento, c):
			return
		var punto: Vector3 = centro_de(c, y_pies(c))
		mundo.call("_al_impactar", elemento, punto)
		al_impactar(elemento, punto)     # el hielo de un muro o corro tambien caduca a los 20 s (L3)

## C2 (3/11, decisión de Pablo): un hechizo de rayo deja `electrificada` (la caducidad es la del reloj oficial, `EstadosSuelo3D.DURA`: 2 s) SOLO en una casilla MOJADA o de AGUA; el rayo sobre suelo
## seco no deja nada. Un rayo sobre una casilla ya electrificada la renueva. Devuelve si la dejó.
func electrificar_celda(c: Vector2i) -> bool:
	if not en_mapa(c) or not (Terreno3D.estados.tiene(c, EstadosSuelo3D.MOJADA) or Terreno3D.es_agua(c)):
		return false
	Terreno3D.estados.mantener(c, EstadosSuelo3D.ELECTRIFICADA)
	return true

## H4 (DISENO_FUTURO §0b): agua, hielo y charcos SOLO existen a nivel 0. Una casilla con tierra o con una columna
## encima (altura >= 1) no recibe ese estado del suelo: el hechizo golpea el bloque, no el suelo de debajo.
func _agua_o_hielo_en_altura(elemento: String, c: Vector2i) -> bool:
	if (elemento == "agua" or elemento == "hielo") and altura_en(c) >= 1:
		PlayLog.event("estado_en_altura_rechazado", {"elemento": elemento, "celda": [c.x, c.y], "nivel": altura_en(c)})
		return true
	return false

## Todo impacto de Vfx3D pasa por aqui ANTES de llegar al suelo de PruebaTest2 (Jugador3D.montar la conecta en lugar
## de PruebaTest2._al_impactar): filtra H4 y despues deja que el mundo y `al_impactar` hagan lo de siempre.
func impacto_filtrado(elemento: String, punto: Vector3, factor := 1.0) -> void:
	if not _agua_o_hielo_en_altura(elemento, celda_de(punto)):
		if mundo != null and mundo.has_method("_al_impactar"):
			mundo.call("_al_impactar", elemento, punto)
	al_impactar(elemento, punto, factor)

## El dibujo de la burbuja: la CÚPULA de Vfx3D sobre la jugadora, que le sigue y dura lo que la burbuja.
func _visual_burbuja(elemento: String, b: Burbuja) -> void:
	if fx == null or not Vfx3D.ELEMENTOS.has(elemento):
		return
	var origen: Vector3 = (jugador as Node3D).position
	var centro: Vector3 = b.punto
	var pie_o := Vector3(origen.x, y_pies(celda_de(origen)), origen.z)
	var pie_c := Vector3(centro.x, y_pies(celda_de(centro)), centro.z)
	var antes: Array = fx.get_children()
	# Burbuja: el radio REAL (RADIO_BURBUJA, el de la colisión). Vfx3D multiplica `radio` por su `escala`, de ahí la división.
	# Mientras el Pipeline no tenga la forma "burbuja" se pide la "cupula" de siempre; cuando exista se usa sola (FORMAS).
	var esc_b: float = maxf(float(fx.get("escala")), 0.01)
	var forma_b: String = "burbuja" if Vfx3D.FORMAS.has("burbuja") else "cupula"
	fx.lanzar_forma(forma_b, elemento, pie_o, pie_c, {"radio": RADIO_BURBUJA / esc_b, "dura": b.vida,
		"rompe": elemento == "tierra" or elemento == "hielo"})
	for h in fx.get_children():
		if antes.has(h) or not (h is Node3D) or h is Light3D:
			continue
		# La raíz de la cúpula nace en el centro pedido y lleva mallas (esfera de shader o, en tierra, piedras).
		var d_xz := Vector2((h as Node3D).position.x - pie_c.x, (h as Node3D).position.z - pie_c.z)
		if d_xz.length() < 0.05 and not (h as Node).find_children("*", "MeshInstance3D", true, false).is_empty():
			b.visual = h as Node3D
			b.visual_rel = (h as Node3D).position - (jugador as Node3D).position
			break

## La burbuja protege: una a la vez (la nueva sustituye a la vieja, que se va sin reventar) y el jugador se la apunta para parar golpes.
## 16/10: ya no hay escudo de vida ni «×1,5 por barrera repetida» (8.5): la burbuja para UN impacto y revienta; repetirla es una nueva.
func _proteger_con(burbuja: Burbuja) -> void:
	if _barrera_activa != null and is_instance_valid(_barrera_activa) and _barrera_activa != burbuja:
		_barrera_activa.queue_free()
	_barrera_activa = burbuja

## ¿Hay una barrera viva que pueda parar este golpe? La llama Jugador3D.recibir_dano.
## 8/10 · LA BARRERA DEVUELVE SU ELEMENTO: cuando para el golpe de un enemigo, le aplica a ESE enemigo el elemento de la barrera
## de forma estándar (el mismo efecto que un hechizo de ese elemento: fuego quema, agua moja o cura al elemental, tierra
## ralentiza, hielo congela...) pero SIN daño directo: el daño del golpe ya lo ha absorbido ella. `desde` es la posición del
## atacante (la que pasa Combate3D a recibir_dano), con la que se localiza al enemigo.
func atacante_en(desde: Vector3) -> Combate3D:
	var mejor: Combate3D = null
	var dmin: float = 1.2
	for g in get_tree().get_nodes_in_group("combate3d"):
		if not is_instance_valid(g) or (g as Combate3D).muerto:
			continue
		var d: float = Vector2((g as Node3D).position.x - desde.x, (g as Node3D).position.z - desde.z).length()
		if d < dmin:
			dmin = d
			mejor = g as Combate3D
	return mejor

func aplicar_elemento(enemigo: Combate3D, elemento: String) -> void:
	if enemigo == null or not is_instance_valid(enemigo) or enemigo.muerto or elemento == "":
		return
	for k in rune_database.keys():
		var r: RuneData = rune_database[k]
		if Objetos.elemento_de(r) == elemento:
			var sin_dano: Hechizo = Hechizo.construir(r, {})        # el elemento solo, sin daño: aplica su estado y su empuje
			sin_dano.dano = 0.0
			var dir: Vector3 = enemigo.position - jugador.position
			dir.y = 0.0
			enemigo.golpe(sin_dano, dir.normalized() if dir.length() > 0.01 else Vector3.ZERO)
			PlayLog.event("barrera_aplica_elemento", {"elemento": elemento, "a": enemigo.nombre})
			return

func absorber_golpe(cantidad: float, desde: Vector3) -> bool:
	if _barrera_activa == null or not is_instance_valid(_barrera_activa):
		_barrera_activa = null
		return false
	var absorbido: bool = _barrera_activa.absorber(cantidad, desde)
	if absorbido:
		Sfx.play_en(self, "burbuja_rota", _pos_mano())     # la protección mágica revienta; la madera queda para el escudo físico
	return absorbido

## ¿Hay una burbuja VIVA que contenga este punto? Para lo ajeno que vuela (la flecha de un goblin) y quiere saber si ya la tocó.
func burbuja_contiene(p: Vector3) -> bool:
	return _barrera_activa != null and is_instance_valid(_barrera_activa) and _barrera_activa.contiene(p)

## 5/12 (guardia): la GUARDIA de la jugadora (jugador/guardia.gd) si está LEVANTADA; null si no hay o está baja. No es una `Burbuja`: se consulta aparte.
func guardia_alzada() -> Guardia:
	if jugador == null or not is_instance_valid(jugador):
		return null
	var g: Variant = jugador.get("guardia")
	return g as Guardia if (g is Guardia and (g as Guardia).levantada) else null

## ¿Hay una guardia levantada que contenga este punto? Lo preguntan lo ajeno que vuela (flechas, bolas) igual que `burbuja_contiene`.
func guardia_contiene(p: Vector3) -> bool:
	var g: Guardia = guardia_alzada()
	return g != null and g.contiene(p)

## Algo AJENO con `elemento` ("" = golpe o flecha normal) toca la burbuja en `punto`: la burbuja revienta con él. Devuelve true si
## había una burbuja que lo ha parado. `atacante` (opcional) recibe el elemento de la burbuja, como en el golpe cuerpo a cuerpo (8/10).
func burbuja_recibe(elemento: String, punto: Vector3, atacante: Combate3D = null) -> bool:
	if _barrera_activa == null or not is_instance_valid(_barrera_activa):
		_barrera_activa = null
		return false
	var reventada: bool = _barrera_activa.reventar(elemento, punto, atacante)
	if reventada:
		Sfx.play_en(self, "burbuja_rota", punto)     # 25/11: estallido amortiguado B aprobado, separado de madera
	return reventada

## Lo que le pasa al mundo cuando una burbuja de `barrera` revienta con `recibido` en `punto` (tabla REACCIONES_BURBUJA). Estática: se
## mide sin lanzador. Devuelve el nombre de la reacción: «vapor», «charco», «absorbe» (la tierra) o «» (ninguna).
static func reaccion_burbuja(barrera: String, recibido: String, punto: Vector3) -> String:
	var r: Array = (REACCIONES_BURBUJA.get(barrera, {}) as Dictionary).get(recibido, [])
	if r.is_empty():
		return "absorbe" if barrera == "tierra" else ""
	var nombre: String = String(r[0])
	if nombre == "vapor" and Mundo3D.actual != null:
		Mundo3D.actual.avisar_impacto(punto, "vapor", RADIO_BURBUJA)       # la maqueta pinta la bocanada (ver _al_impacto_mundo)
	var accion := AccionElemental.nueva(String(r[1]), punto)
	accion.toca_suelo = false      # solo agua de la simulación: la maqueta no pinta nada en el suelo ahí, y el estado no debe saber más que la imagen
	Mundo3D.aplicar_accion(accion)     # evapora el agua del punto / echa el charco
	return nombre
