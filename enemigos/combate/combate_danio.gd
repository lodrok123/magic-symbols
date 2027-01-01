@abstract
# Combate3D, capa 3 de 9: dano y golpes: decidir y aplicar golpe, receive_damage, aturdir, numeros flotantes y texto.
extends "res://enemigos/combate/combate_estados.gd"

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func _agua_elemental() -> void
@abstract func _encoger() -> void
@abstract func push(direccion: Vector3, fuerza: float, suelo: bool = false, dano: float = -1.0, debil: bool = false) -> void
@abstract func _morir(ahogado: bool = false) -> void

## 28/10 · A2 (previsión): la DECISIÓN del golpe, sin aplicar nada (ni estado, ni señales, ni texto). Es la única fuente de verdad: `golpe` aplica lo que devuelve esto y
## `prever_golpe` (la previsión del indicador) lo enseña. Devuelve:
##   curado     true = elemental con agua: lo cura y lo agranda (`_agua_elemental`), no recibe nada más
##   mult       R: debilidad ×1,5 / resistencia ×0,75 / 1        base  B·E·G·X (+ la suma de la reacción) ANTES de R y de la defensa (el rayo sobre mojado X = ×1,5; 6/11: el hielo sobre mojado también ×1,5, antes sumaba 15)
##   bruto      D = base × R, antes de la defensa        dano  D_final = máx(SUELO_DEF · D, D − defensa) (`Dano.aplicar`: el ÚNICO punto del cálculo)       defensa   la de este enemigo
##   mojado, quemando, congelado   cómo quedan esos contadores    lento   -1 = no cambia      interrumpe   -1 = no cambia (el viento la fija; el elemental no)
##   vapor      fuego sobre mojado       arco   el rayo sobre mojado salta al más cercano
##   avisos     las reacciones de `Mundo3D.REACCIONES` que saltarían, EN ORDEN (electrocutado, prendido, apagado_agua, secado, mojado, congelado)
##   aturde     true si el golpe lo aturde (no al elemental)        veneno  true si le deja veneno
##   ELEMENTAL V2: `defensa` es la efectiva de ESTE golpe (corteza delantera, `_dir_decision`; ᚦ perforar), `espalda` true = le da por detrás (DEF 0 y ×ELEM_ESPALDA_MULT sobre `dano`),
##   `regado` true = hielo sobre el elemental recién regado: lo congela ELEM_REGADO_CONGELA s (y `golpe` gasta la ventana)
##   R3: `enraizado` s que quedan sujeto (naturaleza; el calor lo pone a 0 y `raices_quemadas` true); magma = quema + `lento` MAGMA_LENTO_S y, sobre congelado, `congelado` 0 con aviso «derretido» y sin «roto»
func decidir_golpe(hechizo: Hechizo) -> Dictionary:
	var el: String = hechizo.elemento
	var x: float = 1.0               # X: la reacción (rayo sobre mojado)
	var suma_x: float = 0.0          # lo que SUMA la reacción (hielo sobre mojado)
	var corteza: Dictionary = corteza_contra(_dir_decision, hechizo.perfora > 0)
	var r: Dictionary = {"curado": false, "mult": multiplicador(el), "base": hechizo.dano, "bruto": 0.0, "defensa": float(corteza["defensa"]), "dano": 0.0,
		"mojado": mojado, "quemando": quemando, "congelado": congelado, "lento": -1.0, "interrumpe": -1.0,
		"vapor": false, "arco": false, "avisos": [], "aturde": hechizo.aturde > 0.0 and not elemental, "veneno": hechizo.veneno > 0.0 and not elemental,
		"espalda": bool(corteza["espalda"]), "regado": false,
		"roto": false, "llamarada": null, "cegado": 0.0, "alcance_arco": ARCO_ALCANCE,
		"enraizado": enraizado, "raices_quemadas": false,
		"costra": costra, "sofocado": false, "lento_mojado": false}
	# 30/10 (H6): la reacción sale de las PROPIEDADES del hechizo (`Materia`), no de su nombre; el nombre solo queda para la tabla de debilidades (`multiplicador`).
	# Los seis elementos no se solapan (calienta / enfría / riega / conduce / sopla / golpea), así que el orden de las ramas no cambia nada.
	var m: Dictionary = Materia.de(hechizo)
	var riega: bool = Materia.riega(m)
	var conduce: bool = Materia.conduce(m)
	if elemental and riega:
		r["curado"] = true
		return r
	# B1 (6/11): congelado + tierra, viento o rayo = ROTO (daño ×X_ROTO, se acaba el hielo). Un congelado mojado también: el remate manda sobre el ×1,5 del mojado (no se apilan).
	var roto: bool = congelado > 0.0 and (conduce or Materia.sopla(m) or Materia.golpea(m))
	# 21/11 (triángulo de la demo): la COSTRA (fuego sobre ralentizado) también se rompe, pero solo con tierra (el golpe F, en `recibir_golpe_cuerpo`).
	if costra > 0.0 and Materia.golpea(m):
		roto = true
	var naturaleza: bool = el == "naturaleza"
	var derrite: bool = false          # R3: magma sobre congelado
	if naturaleza:
		# R3: ni moja ni apaga (ver ENRAIZADO_S). Las raíces no agarran a quien ARDE (se queman al nacer: nada) ni a quien es inmune (elemental: vegetal; gólem: piedra).
		if quemando <= 0.0 and not inmune_a("raices"):
			r["enraizado"] = maxf(enraizado, ENRAIZADO_S * (2.0 if mojado > 0.0 else 1.0))
	elif Materia.calienta(m):
		if mojado > 0.0:
			r["mojado"] = 0.0
			r["vapor"] = true
		else:
			r["quemando"] = maxf(hechizo.quema, ELEMENTAL_QUEMA) if elemental else hechizo.quema       # el elemental queda ardiendo un poco más: «ignite»
		if enraizado > 0.0:
			r["enraizado"] = 0.0                    # R3: el calor quema las raíces y lo libera
			r["raices_quemadas"] = true
		if el != "magma" and lento > 0.0 and costra <= 0.0:
			r["costra"] = COSTRA_S                  # 21/11: la tierra que lo frena se cuece (el magma no: ya trae su propio `lento` y se cocería a sí mismo)
		if el == "magma":
			r["lento"] = MAGMA_LENTO_S              # R3: la lava pesa y pega: además de arder, lo frena como la tierra
			if congelado > 0.0:
				r["congelado"] = 0.0                # y derrite el hielo SIN romperlo (no hay golpe: `roto` es de tierra, viento y rayo)
				derrite = true
	elif riega:
		r["mojado"] = hechizo.moja
		r["quemando"] = 0.0
		if quemando > 0.0:
			r["cegado"] = CEGADO_S                    # B2: apaga y el vapor lo ciega (el aviso va tras «apagado_agua»)
	elif conduce:
		if roto:
			x = Dano.X_ROTO
			r["arco"] = true                          # metralla: el hielo roto sale despedido, pero a menos distancia que el arco del mojado
			r["alcance_arco"] = METRALLA_ALCANCE
		elif mojado > 0.0:
			x = Dano.X_RAYO_MOJADO
			r["arco"] = true
	elif Materia.enfria(m):
		r["congelado"] = hechizo.congela_mojado if mojado > 0.0 else hechizo.congela
		if elemental and ELEMENTAL_V2 and _t_regado > 0.0:
			r["congelado"] = maxf(float(r["congelado"]), ELEM_REGADO_CONGELA)       # ELEMENTAL V2: el agua lo ha dejado empapado de savia y agua: el hielo lo congela de verdad
			r["regado"] = true
		if mojado > 0.0:
			x = Dano.X_HIELO_MOJADO           # 6/11 (bloque A1): ×1,5 y no +15, que con el daño nuevo duplicaba una ligera (DANO_Y_TINTA §5)
		r["quemando"] = 0.0
	elif Materia.sopla(m):
		if not elemental:                 # pesa demasiado: el viento no le corta el ataque
			r["interrumpe"] = hechizo.interrumpe
		if roto:
			x = Dano.X_ROTO
		elif quemando > 0.0:
			var vecino: Combate3D = _vecino_llamarada()      # B2: LLAMARADA, el viento sobre quien arde lleva el fuego al vecino de delante
			if vecino != null:
				r["llamarada"] = vecino
				r["quemando"] = maxf(quemando, LLAMARADA_QUEMA_MIN)
	elif Materia.golpea(m):
		r["lento"] = hechizo.ralentiza
		if mojado > 0.0 and hechizo.ralentiza > 0.0:
			r["lento"] = hechizo.ralentiza * LENTO_MOJADO_MULT      # 21/11 EMPAPADO: el agua amplifica a la tierra
			r["lento_mojado"] = true
		if quemando > 0.0:
			r["quemando"] = 0.0                     # 21/11 SOFOCADO: la tierra apaga (el aviso «apagado_agua» sale abajo, como con el agua) y aturde
			r["sofocado"] = true
			if not elemental:
				r["aturde"] = true
		if roto:
			x = Dano.X_ROTO
	if roto:
		r["roto"] = true
		r["congelado"] = 0.0
		r["costra"] = 0.0
	var avisos: Array = r["avisos"]
	if conduce:
		avisos.append(Mundo3D.R_ELECTROCUTADO)                # cada descarga que le llega es una reacción (no hay estado que dure)
	if roto:
		avisos.append(Mundo3D.R_ROTO)
	if r["llamarada"] != null:
		avisos.append(Mundo3D.R_LLAMARADA)
	var ardia: bool = quemando > 0.0
	if float(r["quemando"]) > 0.0 and not ardia:
		avisos.append(Mundo3D.R_PRENDIDO)
	elif ardia and float(r["quemando"]) <= 0.0:
		avisos.append(Mundo3D.R_APAGADO_AGUA)                 # el agua, el hielo y (21/11) la tierra que lo sofoca lo apagan; el viento no
		if float(r["cegado"]) > 0.0:
			avisos.append(Mundo3D.R_CEGADO)
	var estaba_mojado: bool = mojado > 0.0
	if estaba_mojado and float(r["mojado"]) <= 0.0:
		avisos.append(Mundo3D.R_SECADO)                       # el fuego sobre mojado = vapor: lo seca
	elif not estaba_mojado and float(r["mojado"]) > 0.0:
		avisos.append(Mundo3D.R_MOJADO)
	if float(r["congelado"]) > 0.0 and not (congelado > 0.0):
		avisos.append(Mundo3D.R_CONGELADO)
	if derrite:
		avisos.append(Mundo3D.R_DERRETIDO)                    # R3: el magma lo derrite; `_efectos` ya no lo verá congelado, así que no lo avisa dos veces
	if float(r["enraizado"]) > 0.0 and not (enraizado > 0.0):
		avisos.append(Mundo3D.R_ENRAIZADO)
	# 29/10 (DANO_Y_TINTA): D = (B·E · G · X + suma) × R y después la defensa: UN solo punto de cálculo (`Dano`). `hechizo.dano` ya es B·E (con el pigmento); G = `hechizo.potencia`.
	r["base"] = hechizo.dano * hechizo.potencia * x + suma_x
	r["bruto"] = Dano.bruto(hechizo.dano, hechizo.potencia, x, float(r["mult"]), suma_x)
	r["dano"] = Dano.aplicar(hechizo.dano, hechizo.potencia, x, float(r["mult"]), float(corteza["defensa"]), suma_x) * float(corteza["mult"])
	# 27/12 R3: el vapor (fuego sobre mojado, agua sobre quien arde) hiere, tras la defensa; no a los jefes (el gólem reescribe `dano` en su override).
	if Balance.AGUA_VALE and (bool(r["vapor"]) or (riega and quemando > 0.0)) and float(r["dano"]) > 0.0 and not elemental and _cv2 == null:
		r["dano"] = float(r["dano"]) + Balance.VAPOR_DANO
	# 27/12 R5: asesino oculto ×0,5 o sorprendido ×1,5; loberno vendido ×1,5. Solo aquí (golpe y previsión), no en los pulsos.
	if _sigilo != null:
		r["dano"] = float(r["dano"]) * _sigilo.mult_golpe()
	if _salto != null:
		r["dano"] = float(r["dano"]) * _salto.mult_golpe()
	if _jefe_elem != null and _jefe_elem.acierta_nucleo(hechizo, _dir_decision):
		if _jefe_elem.aspirando():
			r["corta_aliento"] = true
			r["dano"] = ElementalJefe.TOPE_CORTEZA
		else:
			r["dano"] = ceilf(vida_max * ElementalJefe.DANO_NUCLEO)
			r["mult"] = MULT_DEBIL
			r["nucleo"] = true
	elif _jefe_elem != null and el == "fuego" and float(r["bruto"]) > 0.0:
		r["dano"] = clampf(float(r["dano"]), 1.0, ElementalJefe.TOPE_CORTEZA)
	return r

## ELEMENTAL V2 · CORTEZA DELANTERA. Qué DEF y qué multiplicador tiene este enemigo contra un golpe que VIAJA en `dir` (de quien golpea hacia él); `perfora` = el hechizo lleva ᚦ.
## Solo el elemental con ELEMENTAL_V2 cambia algo: de frente (el ángulo entre su `mirada` y la dirección HACIA quien golpea es < 90°) tiene su DEF; por la espalda DEF 0 y ×ELEM_ESPALDA_MULT; con
## ᚦ perforar ignora la DEF desde cualquier lado (por la espalda, además, el ×). Sin dirección fiable (cero, o él sin mirada) cuenta como de frente. Devuelve {defensa, mult, espalda}.
func corteza_contra(dir: Vector3, perfora: bool = false) -> Dictionary:
	var r: Dictionary = {"defensa": defensa, "mult": 1.0, "espalda": false}
	if not (elemental and ELEMENTAL_V2):
		return r
	var d := Vector3(dir.x, 0.0, dir.z)
	var f := Vector3(mirada.x, 0.0, mirada.z)
	if d.length() > 0.01 and f.length() > 0.01 and f.normalized().dot(-d.normalized()) <= 0.0:
		r["defensa"] = 0.0
		r["mult"] = ELEM_ESPALDA_MULT
		r["espalda"] = true
	elif perfora:
		r["defensa"] = 0.0
	return r

## HC3 (18/10): el golpe lee del `Hechizo` (daño, fuerza, quema, moja, congela, aturde, ralentiza, interrumpe), ya no de tablas escritas aquí. Lo que SE QUEDA aquí son las reglas
## de interacción que dependen del estado del ENEMIGO (vapor si está mojado y recibe fuego, el rayo ×1,5 y el arco si está mojado, el hielo más largo si está mojado,
## el elemental curado por el agua y que arde más): son del que recibe, no del hechizo. A2: esas reglas viven en `decidir_golpe`; esto las APLICA.
var _rumbo_trazo := Vector3.ZERO

func golpe(hechizo: Hechizo, direccion: Vector3) -> void:
	if Engine.has_meta("can_lab") and Engine.get_meta("can_lab").impact(self, hechizo, direccion): return
	if muerto or hechizo == null:
		return
	if _cv2 != null:
		_cv2.al_golpe(hechizo)                      # 6/11: el fuego disipa la niebla del canouro (este mismo golpe ya lo encuentra expuesto)
	if _sigilo != null:
		_sigilo.al_golpe(hechizo)                   # 1/12: el fuego revela al asesino; otro golpe, un momento
	var el: String = hechizo.elemento
	_dir_decision = direccion                             # ELEMENTAL V2: de dónde viene (corteza delantera)
	var dec: Dictionary = decidir_golpe(hechizo)
	_dir_decision = Vector3.ZERO
	var estaba_mojado: bool = mojado > 0.0
	if bool(dec["curado"]):
		_agua_elemental()                # lo cura y lo agranda UNA vez; ni mojado ni barrera de agua que lo proteja
		return
	# 27/12 R2/R5: golpe ligero que no corta la acción (firme tras un derribo, o loberno saltando). Si aturde o congela, corta como siempre.
	var firme: bool = golpe_ligero(hechizo) and not bool(dec["aturde"]) and not (float(dec["congelado"]) > 0.0 and congelado <= 0.0) \
		and (_salto_no_se_corta() or (Balance.DERRIBO_FIRME and _t_firme > 0.0))
	_golpe_firme = firme
	var base: float = float(dec["base"])
	var mult: float = float(dec["mult"])

	mojado = float(dec["mojado"])
	if mojado > 0.0 and hechizo.moja > 0.0:
		lavar_veneno()                         # 2/12/2026: el agua lava el veneno (también en el mismo golpe: el veneno nuevo, si lo trae, se aplica después)
	quemando = float(dec["quemando"])
	if arde_siempre and quemando <= 0.0:
		arde_siempre = false                      # 8/12: lo que lo apaga (agua, hielo, tierra) lo apaga para siempre
	congelado = float(dec["congelado"])
	if float(dec["costra"]) > 0.0 and costra <= 0.0:
		texto_grande("¡Costra!", COLOR_COSTRA)
	var era_costra := costra > 0.0
	costra = float(dec["costra"])
	if bool(dec["sofocado"]):
		texto_grande("¡Sofocado!", COLOR_SOFOCADO)
	if bool(dec["lento_mojado"]):
		texto("Empapado: muy lento", Color(0.55, 0.7, 0.85), 0.55)
	if float(dec["cegado"]) > 0.0:
		cegado = maxf(cegado, float(dec["cegado"]))
	if float(dec["enraizado"]) > enraizado:
		Sensacion3D.reaccion_grande(self, "", COLOR_ENRAIZADO, position)
	elif bool(dec["raices_quemadas"]):
		FeedbackReaccion3D.carbonizar(_raices_pies)
		_raices_pies = null
		FeedbackReaccion3D.rafaga(self, FeedbackReaccion3D.Rastro.ASCUAS)
	enraizado = float(dec["enraizado"])
	if float(dec["lento"]) >= 0.0:
		lento = float(dec["lento"])
	if float(dec["interrumpe"]) >= 0.0 and not firme:
		interrupcion = float(dec["interrumpe"])
		_carga = 0.0
	if bool(dec["vapor"]):
		FeedbackReaccion3D.vapor_caliente(self, altura)
		Sensacion3D.reaccion_grande(self, "", Color.WHITE, position)
		if Terreno3D.estados != null and is_inside_tree():
			Terreno3D.estados.mantener(Terreno3D.celda_de(position), EstadosSuelo3D.VAPOR)      # 21/11: la nube que deja en su casilla corta la vista (`_ve`)
	if bool(dec["roto"]):
		_mostrar_rotura(era_costra)
	var vecino_llama: Variant = dec.get("llamarada", null)
	if vecino_llama != null and is_instance_valid(vecino_llama):
		# El salto visual de fuego se reserva para el futuro glifo Propagar. El viento conserva el contagio.
		Sensacion3D.reaccion_grande(self, "", COLOR_LLAMARADA, position)
		(vecino_llama as Combate3D).prender_por_contacto(float(dec["quemando"]))      # la misma quemadura que lleva (refrescada a LLAMARADA_QUEMA_MIN como mínimo)
	if bool(dec["arco"]):
		Sensacion3D.reaccion_grande(self, "", COLORES["rayo"], position)
		_arco_cercano(base * 0.5, float(dec["alcance_arco"]), golpe_ligero(hechizo))
	elif el == "hielo" and (estaba_mojado or bool(dec["regado"])) and congelado > 0.0:
		texto_grande("¡Congelado!", COLORES.get("hielo", Color(0.6, 0.9, 1.0)))
	if bool(dec["regado"]):
		_t_regado = 0.0                                   # ELEMENTAL V2: la ventana del agua se gasta al congelarlo
	if bool(dec["espalda"]):
		texto("¡Por la espalda!", Color(1.0, 0.8, 0.45), 0.55)
	for aviso in dec["avisos"]:
		_reaccionar(String(aviso))       # A4: una vez por golpe, nunca por fotograma

	var dano: float = float(dec["dano"])
	if elemental and el == "fuego" and _potenciado:
		_encoger()                             # el fuego le quita lo que le dio el agua
	if dec.get("corta_aliento", false):
		_jefe_elem.interrumpir_aliento()
	elif dec.get("nucleo", false):
		_jefe_elem.herir_nucleo()
		texto_grande("¡Núcleo!", COLOR_LLAMARADA)
		Sensacion3D.ping_debil(self)
	elif _jefe_elem != null and el == "fuego":
		if _jefe_elem.estado == ElementalJefe.Modo.BEBIENDO and hechizo.proyectil and int(hechizo.glifos.get("flecha", 0)) > 0:
			_jefe_elem.cortar_bebida()
		elif _jefe_elem._cd_texto <= 0.0:
			_jefe_elem._cd_texto = 1.5
			texto("¡Quema las raíces!" if not _jefe_elem.de_rodillas() else "Corteza", Color(0.91, 0.76, 0.46), 0.35)
		Sensacion3D.golpe_sordo(self)
	elif mult > 1.0:
		FeedbackReaccion3D.impacto(self, FeedbackReaccion3D.Impacto.DEBIL, altura)
		Sensacion3D.ping_debil(self)                  # tarea D: el ping (y el flash de pantalla de un fotograma, con veda)
	elif mult < 1.0 and base > 0.0:
		FeedbackReaccion3D.resistir(self, altura, direccion)
		Sensacion3D.golpe_sordo(self)                 # tarea D: el golpe grave y apagado de lo que resiste

	if bool(dec["veneno"]):           # el veneno no hace nada a un elemental (no tiene carne); se queda el más largo / fuerte
		envenenado = maxf(envenenado, hechizo.veneno)
		_dps_veneno = maxf(_dps_veneno, hechizo.veneno_dps)
	var d := Vector3(direccion.x, 0.0, direccion.z)
	_empuje_ligero = firme                                  # 27/12 R2/R5: lo mueve, no lo tumba
	if d.length() > 0.01 and hechizo.fuerza_golpe > 0.0:      # el empuje del viento (y la atracción) lo da Lanzador3D por push(): su fuerza_golpe es 0
		push(d, hechizo.fuerza_golpe, dano > 0.0, dano, mult > 1.0)
	elif bool(dec["roto"]) and d.length() > 0.01 and el != "viento":
		push(d, ROTO_EMPUJE, true)                # B1: cae aunque el golpe no empuje (el viento ya empujó por `Lanzador3D._golpear`)
	_empuje_ligero = false
	if bool(dec["aturde"]):
		_aturdir(maxf(hechizo.aturde, SOFOCADO_ATURDE_S if bool(dec["sofocado"]) else 0.0))
		_aturdido_por_rayo = el == "rayo"
	if dano > 0.0:
		_num_golpe = true
		_num_elemento = el
		_num_debil = mult > 1.0
		var rumbo_previo := _rumbo_trazo
		_rumbo_trazo = direccion if hechizo.proyectil and (hechizo.rebotes > 0 or hechizo.busca > 0.0) and el in preload("res://presentacion/vfx/impactos_demo_b.gd").ELEMENTOS else Vector3.ZERO
		receive_damage(dano)
		_rumbo_trazo = rumbo_previo
		if dec.get("nucleo", false) and not muerto:
			_jefe_elem._ocultar_nucleo()
		_num_golpe = false
		var hs: float = Sensacion3D.hitstop_de(dano, mult > 1.0)
		_hitstop_compartido(hs)
		if not muerto:
			if not firme:
				interrupcion = maxf(interrupcion, INTERRUPCION_GOLPE)
			_iniciar_hitstop(hs)
	iniciar_destello(el, mult > 1.0)
	if not muerto:
		_reaccion_visual(el)
	_golpe_firme = false
	if _sigilo != null:
		_sigilo.fin_golpe()                                 # 27/12 R5
	_impacto_visual(el, mult > 1.0, d)
	PlayLog.event("golpe_goblin", {"elemento": el, "dano": snappedf(dano, 0.1), "vida": snappedf(health, 0.1),
		"mult": mult, "enemigo": nombre, "glifos": PlayLog.glifos_de(hechizo), "toque": hechizo.toque})

## El aviso R_ROTO lo emite cada vía de daño una sola vez.
func _mostrar_rotura(era_costra: bool) -> void:
	var tipo := FeedbackReaccion3D.Impacto.COSTRA if era_costra else FeedbackReaccion3D.Impacto.HIELO
	FeedbackReaccion3D.impacto(self, tipo, altura)
	Sensacion3D.reaccion_grande(self, "", COLOR_ROTO, position + Vector3.UP * altura)

## B2: el vecino más cercano que prendería una LLAMARADA del viento de `_dir_decision` (cono de ±LLAMARADA_SEMIANGULO°, a ≤ LLAMARADA_ALCANCE u), o null. Decisión pura:
## no prende nada (lo hace `golpe`), así que la previsión puede preguntarla. Salta a quien ya arde o no puede prender (mojado, congelado): no aportaría nada.
func _vecino_llamarada() -> Combate3D:
	var d := Vector3(_dir_decision.x, 0.0, _dir_decision.z)
	if d.length() < 0.01 or not is_inside_tree():
		return null
	d = d.normalized()
	var cos_min: float = cos(deg_to_rad(LLAMARADA_SEMIANGULO))
	var mejor: Combate3D = null
	var dmin: float = LLAMARADA_ALCANCE + 0.0001
	for n in get_tree().get_nodes_in_group("combate3d"):
		if n == self or not is_instance_valid(n) or not (n is Combate3D):
			continue
		var c: Combate3D = n as Combate3D
		if c.muerto or c.esta_ardiendo() or not c.puede_prender():
			continue
		var v: Vector3 = c.position - position
		v.y = 0.0
		var dist: float = v.length()
		if dist < 0.01 or dist >= dmin or v.normalized().dot(d) < cos_min:
			continue
		dmin = dist
		mejor = c
	return mejor

func _aturdir(segundos: float) -> void:
	_aturdido_por_rayo = false
	if stun_timer <= 0.0:
		_reaccionar(Mundo3D.R_ATURDIDO)                    # solo al empezar: volver a aturdir a uno ya aturdido no es un cambio
	stun_timer = segundos
	_carga = 0.0

## Fase 3 del pulso (C4): el frente de un pulso que corre por una veta con `aturde` deja sin sentido a quien la pisa (lo llama `Pulso3D._aturdir_en`). Sin daño.
func aturdir_pulso(segundos: float) -> void:
	if muerto:
		return
	_aturdir(segundos)

func _arco_cercano(dano: float, alcance: float = ARCO_ALCANCE, ligero: bool = false) -> void:
	var mejor: Combate3D = null
	var dmin: float = alcance
	for n in get_tree().get_nodes_in_group("combate3d"):
		if n == self or not is_instance_valid(n) or (n as Combate3D).muerto:
			continue
		var dd: float = position.distance_to((n as Node3D).position)
		if dd < dmin:
			dmin = dd
			mejor = n as Combate3D
	if mejor != null:
		FeedbackReaccion3D.salto(self, mejor, false)
		mejor._golpe_firme = ligero and (mejor._salto_no_se_corta() or (Balance.DERRIBO_FIRME and mejor._t_firme > 0.0))      # 27/12 R2/R5
		mejor.receive_damage(dano)
		mejor._golpe_firme = false

## 27/12 R5: loberno agazapado o en el aire con el interruptor puesto.
func _salto_no_se_corta() -> bool:
	return Balance.LOBERNO_VENDIDO and _salto != null and _salto.en_salto()

## 27/12 R1: ¿la llama de un hechizo tiene tope contra este? No los jefes: el elemental (Xigantón) y el Canouro.
func llama_con_tope() -> bool:
	return not elemental and _cv2 == null and not (pj != null and pj.id == "canouro")

## 27/12 R1: por cuánto multiplica `receive_damage` lo que le pasa la llama (para recortar el último pulso).
func factor_llama() -> float:
	return 1.0

## 27/12 R2: ¿los pulsos de la llama le llegan como daño continuo? (el gatipedro no: los cuenta como impactos)
func llama_continua() -> bool:
	return true

func receive_damage(cantidad: float, _desde_nivel: int = 0) -> void:
	var continuo: bool = _dano_continuo          # 5/12: lo pone el tic de quemadura/veneno/pulso de zona (las subclases sobrescriben receive_damage con 2 parámetros: no se añade un tercero)
	if health <= 0.0:
		return
	if _cv2 != null:
		cantidad *= _cv2.mult_dano()                # 6/11: canouro con niebla ×0,5 · expuesto (sin niebla) ×1,5
	if escudo_natural != null and is_instance_valid(escudo_natural) and escudo_natural.activo():
		cantidad = escudo_natural.absorber(cantidad, _num_elemento)     # E2: el escudo de naturaleza se come el daño (el fuego lo quema)
		if cantidad <= 0.0:
			return
	Estadisticas.dano_hecho(minf(cantidad, health))     # A3: el daño que de verdad quita (no pasa de la vida que quedaba)
	if _num_golpe and not continuo and is_instance_valid(pj) and pj.id in Pj3D.SUMICIOS:
		var dir := position - jugador.position if is_instance_valid(jugador) else Vector3.RIGHT
		var punto := contacto_haz if contacto_haz != Vector3.INF else global_position + Vector3.UP * 0.48
		_trazo_impacto(self, punto, dir if _rumbo_trazo.is_zero_approx() else _rumbo_trazo, _num_elemento, minf(cantidad, health) / maxf(vida_max, 1.0))
	health -= cantidad
	_barra_t = TIEMPO_BARRA
	if not _num_golpe:
		iniciar_destello(_num_elemento, false, true)     # daño continuo: tinte del elemento; los golpes ponen el suyo después (golpe, recibir_golpe_cuerpo)
	_barra_destello = DESTELLO_BARRA
	_perdida_espera = RETARDO_PERDIDA
	_numero(cantidad)
	if health > 0.0 and not elemental:      # el elemental no tiene clip `hit`. 17/10: también aturdido (antes se saltaba y el rayo no se notaba)
		if not continuo and not _golpe_firme:       # 27/12 R2/R5: el golpe ligero en firme no corta, como un tic
			anim_orden = "hit"
			interrupcion = maxf(interrupcion, INTERRUPCION_DANO)
		else:
			# 5/12: un tic de quemadura/veneno/pulso no corta la carga ni el aviso ni el ataque (INTERRUPCION_CONTINUO = 0); el clip `hit` solo si no está atacando
			interrupcion = maxf(interrupcion, INTERRUPCION_CONTINUO)
			if _ataque <= 0.0 and _carga <= 0.0 and not _golpe_pendiente and not _aviso_carga:
				anim_orden = "hit"
	if health <= 0.0:
		_morir()

## Gamefeel (28/10): el número de daño. Golpe: con «pop», del color de su elemento y más grande (con «!») si es su debilidad. Continuo: se suma al anterior si llega dentro de
## VENTANA_SUMA_MS (la quemadura de 3 s sale como un número que va subiendo, no como seis).
func _numero(cantidad: float) -> void:
	var p: Vector3 = position + Vector3(0, altura + ALTO_BARRA_EXTRA, 0)
	if _num_golpe:
		var col: Color = Color(1, 0.95, 0.85)
		if _num_elemento != "" and COLORES.has(_num_elemento):
			col = (COLORES[_num_elemento] as Color).lerp(Color.WHITE, 0.3)
		flotante(mundo, p, str(int(round(cantidad))) + ("!" if _num_debil else ""), col, 1.45 if _num_debil else 1.0)
		return
	var ahora: int = Time.get_ticks_msec()
	if _num_continuo != null and is_instance_valid(_num_continuo) and ahora - _t_suma_ms < VENTANA_SUMA_MS:
		_suma_continua += cantidad
		_num_continuo.queue_free()
	else:
		_suma_continua = cantidad
	_t_suma_ms = ahora
	var col_c: Color = Color(0.85, 0.85, 0.85)
	if _num_elemento == "fuego":
		col_c = COLORES["fuego"]
	elif _num_elemento == "veneno":
		col_c = Color(0.55, 0.9, 0.35)
	_num_continuo = flotante(mundo, p, str(int(round(_suma_continua))), col_c, 0.8)
	_num_elemento = ""

## Gamefeel: la jugadora también se congela un instante cuando su golpe conecta (una fracción del hitstop del enemigo).
func _hitstop_compartido(hs: float) -> void:
	if Sensacion3D.ACTIVA and jugador != null and is_instance_valid(jugador) and jugador.has_method("hitstop"):
		jugador.hitstop(hs * Sensacion3D.HITSTOP_COMPARTIDO)

func texto(txt: String, color: Color, extra_alto: float = 0.0) -> void:
	Combate3D.flotante(mundo, position + Vector3(0, altura + ALTO_BARRA_EXTRA + extra_alto, 0), txt, color)

## Gamefeel lote 2: el polvo de la caída del vuelo del empujón (no si se hundió: ahí salpica el agua).
func _polvo_caida() -> void:
	if not se_hundio:
		Sensacion3D.polvo(mundo, _pos_mundo(), Sensacion3D.POLVO_CAIDA)

## Gamefeel lote 2: una REACCIÓN GRANDE (vapor, descarga, congelado sobre mojado, hundido…): rótulo grande, hitstop del mundo, temblor y su sonido
## (`Sensacion3D.reaccion_grande`). Con la sensación apagada, el texto pequeño de siempre.
func texto_grande(txt: String, color: Color, extra_alto: float = 0.0) -> void:
	var p: Vector3 = position + Vector3(0, altura + ALTO_BARRA_EXTRA + extra_alto + 0.15, 0)
	if not Sensacion3D.reaccion_grande(self, txt, color, p):
		texto(txt, color, extra_alto)

## Número o aviso que sube y se desvanece. Estático: lo usan también Jugador3D y Lanzador3D. Gamefeel (28/10): nace grande y encoge con rebote («pop») hasta `escala`;
## devuelve el Label3D (para sumarle daño continuo) o null.
static func flotante(en: Node, pos: Vector3, txt: String, color: Color, escala: float = 1.0) -> Label3D:
	if en == null or not en.is_inside_tree():
		return null
	var l := Label3D.new()
	l.text = txt
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = false
	l.pixel_size = 0.0045
	l.font_size = 44
	l.outline_size = 10
	l.modulate = color
	l.outline_modulate = Color(0, 0, 0, 0.9)
	l.position = pos + Vector3(randf_range(-0.15, 0.15), 0, 0)
	en.add_child(l)
	var tw: Tween = l.create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", pos.y + 0.7, 0.9)
	tw.tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.35)
	l.scale = Vector3.ONE * escala * 1.7
	tw.tween_property(l, "scale", Vector3.ONE * escala, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(l.queue_free)
	return l


## =====================================================================================================
##  Fotograma: efectos, IA, movimiento y animación
## =====================================================================================================

static func _trazo_impacto(blanco: Node3D, punto: Vector3, dir: Vector3, tipo: String, fraccion: float) -> void:
	if fraccion <= 0.0 or not blanco.is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	var cam := blanco.get_viewport().get_camera_3d()
	if cam == null or not cam.is_position_in_frustum(punto):
		return
	var ahora := Engine.get_physics_frames()
	if ahora < int(blanco.get_meta("siguiente_trazo", 0)):
		return
	blanco.set_meta("siguiente_trazo", ahora + maxi(1, roundi(Engine.physics_ticks_per_second * 0.10)))
	ImpactoSumicio.new().iniciar(blanco, punto, dir, tipo, fraccion, Sensacion3D.ACTIVA)
