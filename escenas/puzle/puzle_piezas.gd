# Puzle3D, capa 6 de 6: creación de las piezas (_crear y lo que monta: terrazas, cortinas de agua, cuerpos, azar…).
extends "res://escenas/puzle/puzle_reglas.gd"

func _crear(pz: Pieza) -> void:
	if pz.tipo in NECESITAN_AGUA and not _hay_agua():
		_avisar_pieza(pz, "no hay simulación de agua: la escena necesita agua_fisica = true")
		return
	var cont: Node = _contenedor()
	if cont == null:
		_avisar_pieza(pz, "no hay dónde colgar la pieza (el mundo no tiene `_props`)")
		return
	var celdas: Array = []
	if pz.p.has("celdas"):
		celdas = pz.p["celdas"]
	elif pz.tipo == "cuenca" or pz.tipo == "manantial":
		celdas = [pz.celda]
	var a_mirar: Array = [] if pz.tipo == "vigia" else [pz.celda]       # el vigía no ocupa sitio: su x,y es solo una referencia
	a_mirar.append_array(celdas)
	for c in a_mirar:
		if not _casilla_valida(pz, c as Vector2i):
			return
	match pz.tipo:
		"brasas":
			_crear_brasas(pz, cont)
		"pasarela_raices":
			_crear_pasarela_raices(pz, cont)
		"adorno_go":
			_crear_adorno_go(pz, cont)
		"baba", "condensador", "liquidos":
			_crear_baba(pz, cont)
		"bancal":
			_crear_bancal(pz, cont)
		"logica":
			_crear_logica(pz, cont)
		"pulsador":
			_crear_pulsador(pz, cont)
		"compuerta":
			_crear_compuerta(pz, cont)
		"lengua":
			_crear_lengua(pz, cont)
		"nivel":
			_crear_nivel(pz, cont)
		"molino":
			_crear_molino(pz, cont)
		"barril":
			_crear_barril(pz, cont)
		"puente_tablas":
			_crear_puente_tablas(pz, cont)
		"viga_baja", "vado":
			_crear_viga_baja(pz, cont)
		"torno":
			_crear_torno(pz, cont)
		"ascensor":
			_crear_ascensor(pz, cont)
		"mazo_colgado":
			_crear_mazo_colgado(pz, cont)
		"tinaja_fragil":
			_crear_tinaja_fragil(pz, cont)
		"seta":
			_crear_seta(pz, cont)
		"zona_recolectables":
			_montar_recolectables_azar(pz, cont)
		"alga", "basalto", "musgo", "helecho_cueva", "seta_palida", "flor", "raiz", "lavanda", "bayas", "helecho", "flor_silvestre", "nenufar", "espadana", "tronco_resina", "ramas", "bejin", "brote_chispa", "cristal_escarcha", "rebusca":
			_crear_alga(pz, cont)
		"lava":
			_crear_lava(pz, cont)
		"muro":
			_crear_muro(pz, cont)
		"caldera", "barril_almacen":
			_crear_caldera(pz, cont)
		"bloque":
			_crear_bloque(pz, cont)
		"roca_empujable":
			_crear_roca_empujable(pz, cont)
		"vagoneta":
			_crear_vagoneta(pz, cont)
		"aguja":
			_crear_aguja(pz, cont)
		"brote":
			_crear_brote(pz, cont)
		"cable":
			_crear_cable(pz, cont)
		"nexo":
			_crear_nexo(pz, cont)
		"puerta":
			_crear_puerta(pz, cont)
		"jarron", "caja":
			_crear_jarron(pz, cont)
		"salida":
			_crear_salida(pz, cont)
		"entrada":
			_crear_entrada(pz, cont)
		"trampa_dragon":
			_crear_trampa_dragon(pz, cont)
		"trampa_flechas":
			_crear_trampa_flechas(pz, cont)
		"verraco":
			_crear_verraco(pz, cont)
		"coca":
			_crear_coca(pz, cont)
		"dragon_jefe":
			_crear_dragon_jefe(pz, cont)
		"emisor":
			_crear_emisor(pz, cont)
		"cuenca":
			_crear_cuenca(pz, celdas)
		"manantial":
			_crear_manantial(pz, cont, celdas)
		"tinaja":
			_crear_tinaja(pz)
		"totem":
			_crear_totem(pz)
		"brasero":
			_crear_brasero(pz, cont)
		"seto":
			_crear_seto(pz, cont)
		"contador":
			_crear_contador(pz, cont)
		"cuerda":
			_crear_cuerda(pz, cont)
		"vigia":
			_crear_vigia(pz, cont)
		"cerrojo":
			_crear_cerrojo(pz, cont)
		"atril":
			_crear_atril(pz, cont)
		"cofre":
			_crear_cofre(pz, cont)
		"cristal":
			_crear_cristal(pz, cont)
		"guardian":
			_crear_guardian(pz, cont)
		"limo":
			_crear_limo(pz)
		"goblin_coraza":
			_crear_goblin_coraza(pz)
		"goblin":
			_crear_goblin(pz)
		"hondero":
			_crear_hondero(pz)
		"goblin_escudo":
			_crear_goblin_escudo(pz)
		"golem":
			_crear_golem(pz)
		"gatopedro":
			_crear_gatopedro(pz)
		"sal":
			_crear_sal(pz, cont)
		"jaula":
			_crear_jaula(pz, cont)
		"chaman":
			_crear_chaman(pz)
		"druida":
			_crear_druida(pz)
		"asesino":
			_crear_asesino(pz)
		"loberno":
			_crear_loberno(pz)
		"elemental_jefe":
			_crear_elemental_jefe(pz)
		"mamoa":
			_crear_mamoa(pz, cont)
		"mouro":
			_crear_mouro(pz)
		"compana":
			_crear_compana(pz)
		"puente":
			_crear_puente(pz, cont)
		"veta":
			_crear_veta(pz, cont)
		"columna":
			_crear_columna(pz, cont)
		"estalagmita":
			_crear_estalagmita(pz, cont)
		"geoda":
			_crear_geoda(pz, cont)
		"estatuas":
			_crear_estatuas(pz, cont)
		"secuencia":
			_crear_secuencia(pz, cont)
		"mural":
			_crear_mural(pz, cont)
		"receptor":
			_crear_receptor(pz, cont)
		"prisma":
			_crear_prisma(pz, cont)
		"decorado":
			_crear_decorado(pz, cont)
		"rostro":
			_crear_rostro(pz, cont)
		"vena":
			_crear_vena(pz, cont)
		"tintero":
			_crear_tintero(pz, cont)
		"muestrario":
			_crear_muestrario(pz, cont)
		"colmena":
			_crear_colmena(pz, cont)
		"nube_veneno":
			_crear_nube_veneno(pz, cont)
		"respiradero":
			_crear_respiradero(pz, cont)
		"balsa":
			_crear_balsa(pz, cont)
		"pnj", "nota":
			_crear_pnj(pz, cont)
		"nido":
			_crear_nido(pz, cont)
		"arbol":
			_crear_arbol(pz, cont)
		"mecanismo":
			_crear_mecanismo(pz, cont)
		"colgante":
			_crear_colgante(pz, cont)
		"pared_hueca":
			_crear_pared_hueca(pz, cont)

func _crear_baba(pz: Pieza, cont: Node) -> void:
	var material = preload("res://objetos/material_puzle_3d.gd").new()
	material.name=pz.id
	material.preparar(pz.celda,nivel,pz.id,pz.tipo,pz.p)
	cont.add_child(material)
	pz.nodo=material

func _crear_bancal(pz: Pieza, cont: Node) -> void:
	var material: String = Terreno3D.estados.material_de(pz.celda)
	if material not in ["tierra", "arena"]:
		_avisar_pieza(pz, "un bancal necesita tierra o arena, hay «%s»" % material)
		return
	var bancal := BancalPuzle.new()
	bancal.name = pz.id
	bancal.celda = pz.celda
	bancal.flag = String(pz.p["flag"])
	bancal.con_tocon = String(pz.p.get("modelo", "")) == "tocon"
	bancal.con_surco = String(pz.p.get("modelo", "")) == "surco"
	bancal.dir_txt = String(pz.p.get("dir", "s"))
	if bancal.con_tocon or bancal.con_surco:
		var fx_b: Variant = (mundo as Object).get("_fx") if mundo is Object else null
		bancal.fx = fx_b as Vfx3D
	cont.add_child(bancal)
	pz.nodo = bancal

func _crear_logica(pz: Pieza, cont: Node) -> void:
	# 16/12: las entradas son UN grupo de condiciones unidas con «+» (la lógica dice cómo se combinan; «|» no vale aquí).
	var ex_l: Array = pz.exprs.get("entradas", [])
	if ex_l.size() != 1 or (ex_l[0] as Array).is_empty():
		_avisar_pieza(pz, "la lógica necesita entradas=<cond>+<cond>+… (sin «|»: cómo se combinan lo dice modo=)")
		return
	var lg := Logica3D.new()
	lg.name = pz.id
	lg.minimo = maxi(0, int(pz.p.get("minimo", 0)))
	lg.memoria = bool(pz.p.get("memoria", false))
	lg.flag = String(pz.p.get("flag", ""))
	lg.dura = maxf(float(pz.p.get("dura", lg.dura)), 0.1)
	lg.demora = maxf(float(pz.p.get("demora", 0.0)), 0.0)
	lg.preparar(self, pz.celda, String(pz.p.get("modo", "y")), ex_l[0] as Array)
	cont.add_child(lg)
	pz.nodo = lg

func _crear_pulsador(pz: Pieza, cont: Node) -> void:
	var b := Pulsador3D.new()
	b.name = pz.id
	b.modelo = String(pz.p.get("modelo", ""))
	b.peso_min = maxi(0, int(pz.p.get("peso", 0)))
	b.bandeja = pz.p.get("bandeja", []) as Array      # 22/12: báscula de varias casillas
	b.balanza = bool(pz.p.get("balanza", false))
	if b.balanza and b.bandeja.size() != 2:
		_avisar_pieza(pz, "la balanza necesita bandeja= de dos casillas")
		b.balanza = false
	b.solo_pisada = bool(pz.p.get("pisada", false))      # 8/12: la tierra encima no la pulsa (solo una pisada)
	b.pista = pz.p.get("pista", []) as Array
	b.ruido_casillas = float(pz.p.get("ruido", Pulsador3D.RUIDO_CAMPANA))
	b.vaso = String(pz.p.get("vaso", ""))      # 29/12: antes de entrar al árbol: se dibuja en `_ready`
	b.preparar(pz.celda, String(pz.p.get("modo", "magia")), float(pz.p.get("rearme", 0.0)))
	cont.add_child(b)
	pz.nodo = b

func _crear_compuerta(pz: Pieza, cont: Node) -> void:
	var modelo_c: String = String(pz.p.get("modelo", ""))
	var k: Compuerta3D = null
	if modelo_c == "tablas":
		k = TABLAZON.new() as Compuerta3D
		k.set("aguante", maxf(float(pz.p.get("aguante", 1.0)), 0.05))
		k.set("presion", float(pz.p.get("presion", 0.55)))
	elif modelo_c == "guillotina":
		k = GUILLOTINA.new() as Compuerta3D
	else:
		k = Compuerta3D.new()
	k.name = pz.id
	k.estrecha = bool(pz.p.get("estrecha", true))
	k.modelo = String(pz.p.get("modelo", ""))
	k.caudal = maxf(float(pz.p.get("caudal", 0.0)), 0.0)
	k.tarda = maxf(float(pz.p.get("tarda", 0.0)), 0.0)
	k.preparar(pz.celda, bool(pz.p.get("abierta", false)), String(pz.p.get("abre_con", "")), String(pz.p.get("cierra_con", "")), bool(pz.p["vertical"]) if pz.p.has("vertical") else null)
	cont.add_child(k)
	pz.nodo = k

func _crear_nivel(pz: Pieza, cont: Node) -> void:
	var d := NivelAgua3D.new()
	d.name = pz.id
	d.preparar(pz.celda, float(pz.p.get("objetivo", 0.45)), float(pz.p.get("banda", 0.0)), bool(pz.p.get("invertido", false)))
	cont.add_child(d)
	pz.nodo = d

func _crear_molino(pz: Pieza, cont: Node) -> void:
	var mo: Molino3D = CALDERA_RUEDA.new() if bool(pz.p.get("vacia", false)) else Molino3D.new()      # 25/12: `vapor=si vacia=si` = la caldera de la torre
	mo.name = pz.id
	mo.hechizo = bool(pz.p.get("hechizo", true))
	mo.atasco = bool(pz.p.get("atasco", false))       # 8/12: el eje de resina (lámina de fuego del bosque, 9)
	mo.vapor = bool(pz.p.get("vapor", false))         # 8/12: el molinillo de vapor (lámina de fuego del bosque, 10)
	mo.partes = bool(pz.p.get("partes", false))
	mo.cuenco_dir = ({"n": Vector2i(0, -1), "e": Vector2i(1, 0), "s": Vector2i(0, 1), "o": Vector2i(-1, 0)} as Dictionary).get(String(pz.p.get("cuenco", "")), Vector2i.ZERO)      # 8/12: lado del cuenco (playtest del 10)
	mo.preparar(pz.celda, float(pz.p.get("umbral", 0.3)), bool(pz.p.get("vertical", true)))
	cont.add_child(mo)
	pz.nodo = mo

func _crear_barril(pz: Pieza, cont: Node) -> void:
	var ba := Barril3D.new()
	ba.name = pz.id
	ba.preparar(pz.celda, String(pz.p.get("tam", "normal")) == "pequeno")
	ba.vuelve = ba.pequeno      # 22/12: si explota donde no debía, reaparece en su casilla
	# 22/12: el grande de un puzle también vuelve (12 s) aunque no se haya movido; el de una pelea, no.
	ba.id_pieza = pz.id
	ba.puzle = self
	ba.repone = not ba.pequeno and not _barril_de_pelea(pz)
	cont.add_child(ba)
	pz.nodo = ba

## 22/12/2026: el barril de una pelea no se repone (serían bombas sin fin). Son los `fis_barril_*` y los de una sala con vigía en su mismo bloque (los limos de la cueva, `cats12_b1`).
func _barril_de_pelea(pz: Pieza) -> bool:
	if pz.id.begins_with("fis_"):
		return true
	var bloque: String = pz.id.get_slice("_", 0)
	for otra in _orden:
		if (otra as Pieza).tipo == "vigia" and (otra as Pieza).id.get_slice("_", 0) == bloque:
			return true
	return false

func _crear_puente_tablas(pz: Pieza, cont: Node) -> void:
	var pt := PuenteTablas3D.new()
	pt.name = pz.id
	pt.preparar(pz.p.get("celdas", [pz.celda]), float(pz.p.get("margen", 0.0)))
	cont.add_child(pt)
	pz.nodo = pt

func _crear_viga_baja(pz: Pieza, cont: Node) -> void:
	var ob := ObstaculoBalsa3D.new()
	ob.name = pz.id
	ob.preparar(pz.celda, "viga" if pz.tipo == "viga_baja" else "vado", float(pz.p.get("limite", 0.0)), String(pz.p.get("eje", "x")) == "x")
	cont.add_child(ob)
	pz.nodo = ob

func _crear_torno(pz: Pieza, cont: Node) -> void:
	var tm := TornoMarchas3D.new()
	tm.name = pz.id
	tm.preparar(pz.celda, pz.p)
	cont.add_child(tm)
	pz.nodo = tm

func _crear_ascensor(pz: Pieza, cont: Node) -> void:
	var asc := PlataformaContrapeso3D.new()
	asc.name = pz.id
	asc.preparar(pz.celda, pz.p)
	cont.add_child(asc)
	pz.nodo = asc

func _crear_mazo_colgado(pz: Pieza, cont: Node) -> void:
	var mz := MazoColgado3D.new()
	mz.name = pz.id
	mz.arde = bool(pz.p.get("arde", true))
	mz.preparar(pz.celda)
	cont.add_child(mz)
	pz.nodo = mz

func _crear_tinaja_fragil(pz: Pieza, cont: Node) -> void:
	var ti := preload("res://objetos/tinaja_fragil_3d.gd").new()
	ti.name = pz.id
	ti.vierte = {"n": Vector2i.UP, "e": Vector2i.RIGHT, "s": Vector2i.DOWN, "o": Vector2i.LEFT}.get(String(pz.p.get("vierte", "")), Vector2i.ZERO)
	ti.volumen = float(pz.p.get("volumen", 2.0))
	ti.cuba = String(pz.p.get("modelo", "")) == "cuba" and ti.vierte != Vector2i.ZERO
	ti.preparar(pz.celda)
	cont.add_child(ti)
	pz.nodo = ti

func _crear_seta(pz: Pieza, cont: Node) -> void:
	var se := Recolectable3D.new()
	se.name = pz.id
	se.madura = bool(pz.p.get("madura", false))
	se.riego = float(pz.p.get("riego", 0.0))
	se.preparar(pz.celda, String(pz.p.get("variante", "")), float(pz.p.get("rebrota", 0.0)), mundo as Node)
	cont.add_child(se)
	pz.nodo = se

func _crear_alga(pz: Pieza, cont: Node) -> void:
	# Materiales de la Cueva (docs/MATERIALES_CUEVA.md): un Recolectable3D que solo existe mientras se cumple `coge_si`.
	# 11/11: y las plantas del bosque (REVISION_OBJETOS_SINTESIS §4): flor (de luna), raíz, lavanda, bayas, helecho y flor silvestre. Un elemento lanzado
	# antes transforma las que tienen tabla (flor y raíz: Objetos.PLANTAS), como la seta.
	var ma := Recolectable3D.new()
	ma.name = pz.id
	ma.coge_si = pz.exprs.get("coge_si", [])
	ma.puzle = self
	if pz.tipo == "rebusca":
		ma.bioma = String(pz.p.get("bioma", "bosque"))      # 10/12: de qué `loot_<bioma>_suelo` saca sus restos
	ma.preparar(pz.celda, "", float(pz.p.get("rebrota", 0.0)), mundo as Node, pz.tipo)
	cont.add_child(ma)
	pz.nodo = ma

func _crear_lava(pz: Pieza, cont: Node) -> void:
	var lv := Lava3D.new()
	lv.name = pz.id
	lv.preparar(pz.p.get("celdas", [pz.celda]), float(pz.p.get("vuelve", 0.0)))
	cont.add_child(lv)
	pz.nodo = lv

func _crear_muro(pz: Pieza, cont: Node) -> void:
	# modelo=roca_est_1 usa las variantes de Blender y recuerda sus golpes.
	var mu := MuroAgrietado3D.new()
	mu.name = pz.id
	mu.preparar(pz.celda, int(pz.p.get("golpes", 2)), mundo as Node)
	mu.modelo_id=String(pz.p.get("modelo","muro_agrietado"))
	if mu.modelo_id=="roca_est_1": mu.flag_dano=String(pz.p.get("flag",Rompible3D._limpio(nivel)+".roca."+Rompible3D._limpio(pz.id)))
	if bool(pz.p.get("termica", false)):
		mu.como_termica(float(pz.p.get("calor", MuroAgrietado3D.CALOR_DEFECTO)))      # F14: roca térmica (fuego la pone al rojo, el agua en caliente la parte)
	cont.add_child(mu)
	pz.nodo = mu

func _crear_caldera(pz: Pieza, cont: Node) -> void:
	var actor=preload("res://objetos/interaccion_blender_3d.gd").new()
	actor.name=pz.id
	actor.preparar(pz.celda,pz.tipo,String(pz.p.get("flag",Rompible3D._limpio(nivel)+"."+pz.tipo+"."+Rompible3D._limpio(pz.id))))
	actor.rotation.y=deg_to_rad(float(pz.p.get("giro",0)))
	if pz.tipo=="caldera": actor.niebla=bool(pz.p.get("niebla",false))
	cont.add_child(actor)
	pz.nodo=actor

func _crear_bloque(pz: Pieza, cont: Node) -> void:
	var bq := BloqueEmpujable3D.new()
	bq.name = pz.id
	bq.preparar(pz.celda, String(pz.p.get("material", "piedra")), mundo as Node)
	bq.conductor = bool(pz.p.get("conductor", false))
	bq.atado = bool(pz.p.get("atado", false))
	cont.add_child(bq)
	pz.nodo = bq

func _crear_roca_empujable(pz: Pieza, cont: Node) -> void:
	var rq := BloqueEmpujable3D.new()
	rq.name = pz.id
	rq.preparar(pz.celda, "roca", mundo as Node, String(pz.p.get("tam", "mediana")), String(pz.p.get("variante", "")), int(pz.p.get("forma", -1)))
	rq.atado = bool(pz.p.get("atado", false))
	rq.aspecto = String(pz.p.get("aspecto", ""))
	rq.atascado = bool(pz.p.get("atascado", false))
	rq.vuelve_plato = bool(pz.p.get("vuelve_plato", false))
	cont.add_child(rq)
	pz.nodo = rq

func _crear_vagoneta(pz: Pieza, cont: Node) -> void:
	# 24/11: la vagoneta en raíles (objetos/vagoneta_3d.gd). Sin `rieles` sería un bloque normal: se avisa.
	if not pz.p.has("rieles"):
		_avisar_pieza(pz, "la vagoneta necesita su vía: rieles=<casillas>")
		return
	var vg := Vagoneta3D.new()
	vg.name = pz.id
	vg.preparar_via(pz.celda, pz.p["rieles"] as Array, String(pz.p.get("sentido", "")), mundo as Node)
	cont.add_child(vg)
	pz.nodo = vg

func _crear_aguja(pz: Pieza, cont: Node) -> void:
	var ag := Aguja3D.new()
	ag.name = pz.id
	ag.preparar(pz.celda, String(pz.p.get("a", "n")), String(pz.p.get("b", "e")), String(pz.p.get("tronco", "")))
	cont.add_child(ag)
	pz.nodo = ag

func _crear_brote(pz: Pieza, cont: Node) -> void:
	var br := BroteRegable3D.new()
	br.name = pz.id
	br.nivel = nivel
	br.preparar(pz.celda, String(pz.p.get("planta", "bayas")), float(pz.p.get("crece", 0.0)), mundo as Node)
	cont.add_child(br)
	pz.nodo = br

func _crear_cable(pz: Pieza, cont: Node) -> void:
	var hasta: Array = pz.p.get("hasta", []) as Array
	if hasta.is_empty():
		_avisar_pieza(pz, "el cable necesita su otro contacto: hasta=<x,y>")
		return
	var cb := CableRayo3D.new()
	cb.name = pz.id
	cb.preparar(pz.celda, hasta[0] as Vector2i, bool(pz.p.get("cortado", false)))
	cont.add_child(cb)
	pz.nodo = cb

func _crear_nexo(pz: Pieza, cont: Node) -> void:
	var nx := NexoRayo3D.new()
	nx.name = pz.id
	nx.preparar(pz.celda)
	cont.add_child(nx)
	pz.nodo = nx

func _crear_puerta(pz: Pieza, cont: Node) -> void:
	var pu := PuertaPuzle.new()
	pu.name = pz.id
	pu.preparar(pz.celda, String(pz.p.get("modelo", "")), mundo as Node)
	pu.atasca = bool(pz.p.get("atasca", false))        # 8/12: con tierra en su casilla no acaba de cerrarse (lámina de tierra 4)
	if pz.p.has("giro"):
		pu.rotation.y = deg_to_rad(float(pz.p["giro"]))        # 28/10: girarla a mano (una reja entre dos casillas libres)
	cont.add_child(pu)
	var abierto_flag: String = String(pz.p.get("abierto", pz.p.get("flag", "")))        # `flag=` es otro nombre de `abierto=`
	if pz.p.has("llave"):
		pu.configurar_llave(String(pz.p["llave"]), bool(pz.p.get("gasta", false)), abierto_flag)
	elif pz.p.has("gasta"):
		_avisar_pieza(pz, "«gasta=» solo vale con «llave=<flag>»")
	elif abierto_flag != "":
		pu.recordar(abierto_flag)        # 16/12: puerta sin llave que recuerda que se abrió (ver PuertaPuzle.recordar)
	pz.nodo = pu

func _crear_jarron(pz: Pieza, cont: Node) -> void:
	# `celdas=` pone uno en cada casilla (el primero es la pieza; los demás se llaman <id>_2, <id>_3…). `modelo=caja` en un jarrón lo vuelve caja.
	var tipo_r: String = "caja" if pz.tipo == "jarron" and String(pz.p.get("modelo", "")) == "caja" else pz.tipo
	var otro: bool = bool(pz.p.get("alto" if pz.tipo == "jarron" else "pequena", false))
	var cs: Array = pz.p.get("celdas", [pz.celda])
	for i in range(cs.size()):
		var ro := Rompible3D.new()
		ro.name = pz.id if i == 0 else "%s_%d" % [pz.id, i + 1]
		if String(pz.p.get("modelo", "")).begins_with("anfora_"):
			ro.modelo_forzado = String(pz.p.get("modelo", ""))       # 8/11: las anforas de la lamina Ancient Artifact (rompibles como el jarron)
		# 6/12: `contenido=resina|agua|baba|humo` (JarronCargado): un jarrón cargado no suelta botín salvo que el mapa pida `botin=`.
		var contenido_p: String = String(pz.p.get("contenido", "")) if pz.tipo == "jarron" and tipo_r == "jarron" else ""
		var botin_p: String = String(pz.p.get("botin", Rompible3D.BOTIN_NADA if contenido_p != "" else Rompible3D.BOTIN_ORO))
		ro.contenido = contenido_p
		ro.preparar(cs[i] as Vector2i, tipo_r, botin_p, int(pz.p.get("cantidad", 0.0)), otro, nivel, mundo as Node)
		cont.add_child(ro)
		if i == 0:
			pz.nodo = ro
		pz.nodos.append(ro)

func _crear_salida(pz: Pieza, cont: Node) -> void:
	var destino: String = String(pz.p.get("a", ""))
	if destino == "" and pz.p.has("escena") and pz.p.has("entrada"):
		destino = "%s:%s" % [Niveles.nivel_de(String(pz.p["escena"])), String(pz.p["entrada"])]      # la otra forma: escena=<Nivel o escena> entrada=<nombre>
	if destino == "":
		_avisar_pieza(pz, "la salida necesita «a=<Nivel>:<entrada>» (o «escena=<Nivel>» y «entrada=<nombre>»)")
		return
	var sa := SalidaNivel3D.new()
	sa.name = pz.id
	sa.rotulo=String(pz.p.get("rotulo",""))
	sa.alcance = float(pz.p.get("alcance", SalidaNivel3D.ALCANCE_USAR))
	sa.preparar(pz.p.get("celdas", [pz.celda]), destino, String(pz.p.get("modo", SalidaNivel3D.MODO_PISAR)), bool(pz.p.get("marca", true)), mundo as Node)
	cont.add_child(sa)
	pz.nodo = sa

func _crear_entrada(pz: Pieza, cont: Node) -> void:
	var en := SalidaNivel3D.EntradaNivel3D.new()
	en.name = pz.id
	en.preparar(pz.celda, pz.id, String(pz.p.get("mira", "")))
	cont.add_child(en)
	pz.nodo = en

func _crear_trampa_dragon(pz: Pieza, cont: Node) -> void:
	var td := TrampaDragon3D.new()
	td.name = pz.id
	var ciclo_d: Array = pz.p.get("ciclo", [TrampaDragon3D.ENCENDIDA_DEFECTO, TrampaDragon3D.APAGADA_DEFECTO])
	td.preparar(pz.celda, String(pz.p.get("mira", "s")), String(pz.p.get("elemento", "fuego")), clampi(int(pz.p.get("alcance", TrampaDragon3D.ALCANCE_DEFECTO)), TrampaDragon3D.ALCANCE_MIN, TrampaDragon3D.ALCANCE_MAX), mundo as Node)
	td.preparar_ciclo(float(ciclo_d[0]), float(ciclo_d[1]), float(pz.p.get("desfase", 0.0)))
	td.apaga_con_agua = bool(pz.p.get("agua", true))
	td.cerca = float(pz.p.get("cerca", 0.0))
	cont.add_child(td)
	pz.nodo = td

func _crear_trampa_flechas(pz: Pieza, cont: Node) -> void:
	var tf := TrampaFlechas3D.new()
	tf.name = pz.id
	tf.preparar(pz.celda, String(pz.p.get("mira", "s")), String(pz.p.get("elemento", "fuego")), clampi(int(pz.p.get("alcance", TrampaFlechas3D.ALCANCE_DEFECTO)), 1, 8), mundo as Node)
	tf.preparar_ciclo(float(pz.p.get("cada", TrampaFlechas3D.CADA_DEFECTO)), float(pz.p.get("desfase", 0.0)), float(pz.p.get("vel", TrampaFlechas3D.VEL_DEFECTO)))
	tf.apaga_con_agua = bool(pz.p.get("agua", true))
	tf.cerca = float(pz.p.get("cerca", 0.0))
	if bool(pz.p.get("exenta", false)):
		tf.como_exenta()                  # tótem: de pie en una casilla de suelo, no metido en un muro
	cont.add_child(tf)
	pz.nodo = tf

func _crear_verraco(pz: Pieza, cont: Node) -> void:
	var vr := Verraco3D.new()
	vr.name = pz.id
	cont.add_child(vr)
	vr.preparar(pz.celda, String(pz.p.get("mira", "s")), float(pz.p.get("vida", Verraco3D.VIDA)), mundo as Node, String(pz.p.get("barda", "")))
	pz.nodo = vr

func _crear_coca(pz: Pieza, cont: Node) -> void:
	var cc := Coca3D.new()
	cc.name = pz.id
	cont.add_child(cc)
	var pozas_c: Array = pz.p.get("pozas", [pz.celda])
	var bajio_c: Array = pz.p.get("bajio", [pz.celda])
	cc.preparar(pozas_c, (bajio_c[0] if not bajio_c.is_empty() else pz.celda) as Vector2i, float(pz.p.get("vida", Coca3D.VIDA)), mundo as Node,
		pz.p.get("huecos", []) as Array, pz.p.get("inunda", []) as Array, pz.p.get("huecos3", []) as Array)
	if String(pz.p.get("modo", "")) == "sin_agua":
		cc.activar_sin_agua(pz.p.get("cano", []) as Array)      # 30/11: la variante «déjala sin agua» (CocaSinAgua)
	pz.nodo = cc

func _crear_dragon_jefe(pz: Pieza, cont: Node) -> void:
	var dj := DragonJefe3D.new()
	dj.name = pz.id
	dj.preparar_jefe(pz.celda, String(pz.p.get("mira", "s")), clampi(int(pz.p.get("alcance", DragonJefe3D.ALCANCE_DEFECTO)), 3, 8), float(pz.p.get("cerca", DragonJefe3D.CERCA_DEFECTO)),
		float(pz.p.get("vida", DragonJefe3D.VIDA)), String(pz.p.get("nombre", "")), String(pz.p.get("epiteto", "")), mundo as Node)
	cont.add_child(dj)
	pz.nodo = dj

func _crear_emisor(pz: Pieza, cont: Node) -> void:
	var em := EmisorRayo3D.new()
	em.name = pz.id
	cont.add_child(em)
	em.preparar(mundo, pz.celda)
	pz.nodo = em

func _crear_cuenca(pz: Pieza, celdas: Array) -> void:
	_abrir_celdas(celdas)
	if pz.p.has("fondo"):
		# 26/11: el fondo de la simulación sube `fondo` u (Terreno3D.fondos_elevados): abierta a una cuenca de fondo normal, se vacía entera en ella.
		for c in celdas:
			Terreno3D.fondos_elevados[c] = maxf(float(pz.p["fondo"]), 0.0)
			Terreno3D.agua_sim.refrescar_casilla(c as Vector2i)
	var nivel_llenado: float = float(pz.p.get("nivel", -1.0))
	if nivel_llenado >= 0.0:
		for c in celdas:
			Terreno3D.agua_sim.llenar_casilla(c as Vector2i, _fondo(c as Vector2i) + nivel_llenado)
	if pz.p.has("fijo"):
		var f: Variant = pz.p["fijo"]
		var prof: float = nivel_llenado if f is bool else float(f)
		if prof < 0.0:
			_avisar_pieza(pz, "«fijo=si» necesita «nivel=<u>»")
		else:
			for c in celdas:
				Terreno3D.agua_sim.fijar_nivel(c as Vector2i, _fondo(c as Vector2i) + prof)
	if bool(pz.p.get("bordes", false)):
		_poner_bordes(celdas)
	if bool(pz.p.get("estable", false)) and not celdas.is_empty():
		# 2/12: vaso estable (AguaSim3D.vaso_estable). Va al final: la región se calcula con las paredes y el fondo ya puestos (y se recalcula sola si cambian).
		Terreno3D.agua_sim.vaso_estable(celdas[0] as Vector2i, true, float(pz.p.get("tau", AguaSim3D.VASO_TAU)))

## `lleno_si` cumplida: el agua de la cuenca a `lleno` u de golpe y los puentes de tablas que flotan en ella, ya en su sitio.
func _llenar_al_montar(pz: Pieza) -> void:
	var celdas: Array = pz.p.get("celdas", [pz.celda])
	var lleno: float = float(pz.p.get("lleno", -1.0))
	if lleno < 0.0:
		_avisar_pieza(pz, "«lleno_si» necesita «lleno=<u>»")
		return
	if not _hay_agua():
		return
	for c in celdas:
		Terreno3D.agua_sim.llenar_casilla(c as Vector2i, _fondo(c as Vector2i) + lleno)
	for o in _orden:
		var t: Pieza = o as Pieza
		if t.tipo == "puente_tablas" and is_instance_valid(t.nodo) and celdas.has((t.p.get("celdas", [t.celda]) as Array)[0]):
			(t.nodo as PuenteTablas3D).asentar()

func _crear_manantial(pz: Pieza, cont: Node, celdas: Array) -> void:
	if bool(pz.p.get("sin_piedra", false)):
		_ocultar_piedra_canal(celdas, cont)
	if pz.p.has("bloque"):
		if float(pz.p.get("terraza", 0.0)) > 0.0:
			_levantar_terraza(pz.p["bloque"] as Array, float(pz.p["terraza"]), cont, bool(pz.p.get("pilares", false)), float(pz.p.get("espuma", 0.0)))
		if bool(pz.p.get("pilares", false)):
			_forma_cortinas(pz.p["bloque"] as Array)
		else:
			_forma_ancha(pz.p["bloque"] as Array)
	if bool(pz.p.get("inicia", true)):
		_abrir_cauce(pz, [])

func _crear_tinaja(pz: Pieza) -> void:
	var t: Reactivo3D = _reactivo("surtidor", pz.celda)
	if t == null:
		_avisar_pieza(pz, "no hay tinaja de la maqueta en %s (letra «u»)" % pz.celda)
		return
	t.sin_arroyo()           # la maqueta no le da su arroyo propio: el cauce lo abre una regla (`abrir_cauce`)
	t.fijar_lado()
	if bool(pz.p.get("vuelca", false)):
		t.vuelca = true
		for cv in (pz.p.get("canal", []) as Array):
			var lv: Vector2i = _lado_hacia(pz.celda, cv as Vector2i)
			if lv != Vector2i.ZERO and not t.lados_vertido.has(lv):
				t.lados_vertido.append(lv)
	pz.nodo = t

func _crear_totem(pz: Pieza) -> void:
	var to: Reactivo3D = _reactivo("totem", pz.celda)
	if to == null:
		_avisar_pieza(pz, "no hay tótem de la maqueta en %s (letra «i»)" % pz.celda)
		return
	pz.nodo = to

func _crear_brasero(pz: Pieza, cont: Node) -> void:
	var br: Reactivo3D = _reactivo("brasero", pz.celda)
	if br == null:
		_avisar_pieza(pz, "no hay brasero de la maqueta en %s (letra «T»)" % pz.celda)
		return
	br.mult_luz = maxf(float(pz.p.get("luz", 1.0)), 0.1)
	br.enciende_por_hierba = bool(pz.p.get("por_hierba", false))
	br.solo_mecha = br.enciende_por_hierba and bool(pz.p.get("solo_mecha", false))      # 17/12: solo lo enciende la mecha, no una flecha de lleno
	if pz.p.has("sombra"):
		# 8/12 (lámina de fuego del bosque, 11 «el secreto de las sombras»): tres rocas empujables hacen de figuras (`figuras`); encendido, sus sombras
		# caen en el muro y, cuando encajan en los huecos tallados del `molde`, sale la flecha de sombra y se pone `flag` (objetos/sombra_pista_3d.gd).
		var sp := SombraPista3D.new()
		sp.name = pz.id + "_sombra"
		sp.preparar(pz.celda, String(pz.p["sombra"]), br, pz.p.get("figuras", []) as Array, pz.p.get("molde", []) as Array, String(pz.p.get("flag", "")))
		cont.add_child(sp)
	if pz.p.has("ruta"):
		br.configurar_vaiven([pz.celda] + (pz.p["ruta"] as Array), float(pz.p.get("vel", Reactivo3D.VAIVEN_VEL_DEFECTO)))     # 28/11: el farol que no para (va y viene por la ruta)
	if br.enciende_por_hierba:
		br.add_to_group(Reactivo3D.GRUPO_ARDE)
	if String(pz.p.get("modelo", "")) == "cueva":
		# 24/10 (tercera tanda): el brasero de la Cueva (`brasero_cueva`, 0,9 de alto) en vez del del Bosque (1,4). Solo cambia el modelo: sigue siendo el mismo Reactivo3D, con su luz, su
		# pulso de fuego y su caja de acierto; la llama y la luz bajan a la altura del cuenco nuevo.
		var raiz_b: Node3D = (mundo as Object).call("_pieza", "brasero_cueva") as Node3D if mundo is Object and (mundo as Object).has_method("_pieza") else null
		if raiz_b != null and raiz_b.get_child_count() > 0:
			var modelo_b: Node3D = raiz_b.get_child(0) as Node3D
			raiz_b.remove_child(modelo_b)
			raiz_b.free()
			br.cambiar_visual(modelo_b, [0.80, 0.55, 0.12, 0.95])
	elif String(pz.p.get("modelo", "")) in ["pie", "pared"]:
		# 3/12: brasero de pie o antorcha de PARED del pack Fantasy Environment (objetos/brasero_pack.gd). La de pared deja la casilla libre.
		BraseroPack.vestir(br, String(pz.p["modelo"]), mundo as Object, pz.celda)
	elif String(pz.p.get("modelo", "")) == "juego" and br.has_meta("modelo_pack"):
		_avisar_pieza(pz, "modelo=juego todavía no deshace el brasero del pack en un nivel de ruinas")
	elif String(pz.p.get("modelo", "")) == "olla":
		_vestir_olla(br)
	if bool(pz.p.get("encendido", false)):
		br.call_deferred("encender_llama")          # 26/11: nace ardiendo (la luz de una sala de puzle que no es de fuego: la balanza)
	pz.nodo = br

## 1/1/2027: el brasero `modelo=olla` es un cazo de campamento con la lumbre al pie; solo junto a uno encendido se cocina (objetos/olla_cocina_3d.gd).
func _vestir_olla(br: Reactivo3D) -> void:
	var raiz: Node3D = (load("res://arte/piezas/campamento_cazo.tscn") as PackedScene).instantiate() as Node3D
	var modelo: Node3D = raiz.get_node("modelo") as Node3D      # sin el «cuerpo» de la escena: la casilla ya es sólida por el brasero
	raiz.remove_child(modelo)
	raiz.free()
	br.mult_emision = 0.2                                        # como los del pack: que el cazo entero no salga naranja al arder
	# La llama nace sobre las piedras de la base y lame el culo del cazo, que cuelga del trípode. Sin las lenguas de suelo, que a esa altura quedarían en el aire.
	br.llama.connect(BraseroPack._al_cambiar_llama.bind(br))
	br.cambiar_visual(modelo, [0.38, 0.55, 0.18, 1.35])
	var olla: Node = preload("res://objetos/olla_cocina_3d.gd").new()
	olla.name = "OllaCocina"
	olla.call("preparar", br)
	br.add_child(olla)

func _crear_seto(pz: Pieza, cont: Node) -> void:
	var se: Reactivo3D = _reactivo("seto", pz.celda)
	if se == null:
		_avisar_pieza(pz, "no hay seto de la maqueta en %s (letra «z»)" % pz.celda)
		return
	se.mojable = bool(pz.p.get("mojable", false))
	if pz.p.has("rebrota"):
		# 7/12: las raíces que rebrotan. Todas las del mismo grupo comparten el MISMO Array (guardado en el contenedor de este nivel), no pasan la llama
		# y solo se consumen si prenden juntas (Reactivo3D._familia_prendio_junta).
		var clave_fam: String = "rebrote_" + String(pz.p["rebrota"])
		if not cont.has_meta(clave_fam):
			cont.set_meta(clave_fam, [])
		var familia: Array = cont.get_meta(clave_fam)
		familia.append(se)
		se.rebrote_familia = familia
		se.rebrote_ventana = maxf(float(pz.p.get("ventana", Reactivo3D.REBROTE_VENTANA)), 0.1)      # 10/12: `ventana=<s>` (defecto 1 s: los setos de siempre no cambian)
		se._fijar_papel(Reactivo3D.P_PROPAGA_LLAMA, false)
	se.consumido.connect(func(_c: Vector2i) -> void: pz.set_meta("consumido", true))
	pz.nodo = se

func _crear_contador(pz: Pieza, cont: Node) -> void:
	if not pz.p.has("de"):
		_avisar_pieza(pz, "el contador necesita «de=<casillas>» (lo que cuenta)")
		return
	var lista: Array = []
	for c in (pz.p["de"] as Array):
		var o: Node = _encendible_en(c as Vector2i)
		if o == null:
			_avisar_pieza(pz, "no hay nada que arda en %s (brasero, fogata, seto…)" % (c as Vector2i))
		else:
			lista.append(o)
	if lista.is_empty():
		return
	var ct := ContadorReactivos3D.new()
	ct.name = pz.id
	ct.modelo = String(pz.p.get("modelo", ""))         # 24/11: `modelo=totem` = el tótem del pack que enciende un símbolo por brasero
	ct.preparar(lista, int(pz.p.get("minimo", 0)), pz.celda)
	cont.add_child(ct)
	pz.nodo = ct
	if bool(pz.p.get("solido", false)):
		_cuerpo_jugadora(ct)
	# Respuesta positiva: subir sin completar = «vas bien»; completar = puzle resuelto. `previos` guarda la cuenta anterior (la señal solo trae la nueva).
	var previos: Array = [ct.encendidos]
	ct.cambio.connect(func(enc: int, _total: int) -> void:
		if enc > int(previos[0]) and enc < ct.minimo:
			Puzle3D._logro("paso_puzle", ct)
		previos[0] = enc)
	ct.todos.connect(func(si: bool) -> void:
		if si:
			Puzle3D._logro("puzle_resuelto", ct))

const CUERDA_MECHA: GDScript = preload("res://objetos/cuerda_mecha_3d.gd")

func _crear_cuerda(pz: Pieza, cont: Node) -> void:
	if pz.p.has("tendida"):
		if pz.p.has("sostiene"):
			_avisar_pieza(pz, "una cuerda tendida no sostiene nada: quita «sostiene» o «tendida»")
		var cm: Node3D = CUERDA_MECHA.new()
		cm.name = pz.id
		cm.call("preparar", pz.celda, pz.p["tendida"])
		cont.add_child(cm)
		pz.nodo = cm
		return
	var cu := Cuerda3D.new()
	cu.name = pz.id
	cu.preparar(pz.celda, null)
	cont.add_child(cu)
	pz.nodo = cu

func _crear_vigia(pz: Pieza, cont: Node) -> void:
	if not pz.p.has("de"):
		_avisar_pieza(pz, "el vigía necesita «de=<casillas>» (la casilla de partida de los enemigos que vigila)")
		return
	var vg := VigiaPuzle.new()
	vg.name = pz.id
	vg.relevo = String(pz.p.get("relevo", ""))     # 28/12: antes de `preparar`, que mira si su flag ya está puesta
	vg.mundo = mundo
	vg.preparar(pz.p["de"], String(pz.p.get("flag", "")))
	vg.puesto = bool(pz.p.get("puesto", false))
	vg.carga = bool(pz.p.get("carga", false))
	vg.sale = bool(pz.p.get("sale", true))         # 11/12 (MS-341): de serie salen a la vista; `sale=no` en emboscadas
	vg.debil = String(pz.p.get("debil", ""))
	vg.resiste = String(pz.p.get("resiste", ""))
	vg.aviso.connect(_avisar)
	vg.repuesto.connect(_cambiar_nodo)
	cont.add_child(vg)
	if vg.completo:
		vg.retirar_enemigos()              # sala ya limpia: no se repuebla al volver (de otro nivel o de una partida guardada)
	pz.nodo = vg

## G1: una pieza cuyo nodo era `viejo` pasa a ser `nuevo` (el enemigo repuesto), para que las reglas y las pruebas sigan encontrándolo por su id.
func _cambiar_nodo(viejo: Variant, nuevo: Node) -> void:
	for pz in _orden:
		if (pz as Pieza).nodo == viejo:
			(pz as Pieza).nodo = nuevo

func _crear_cerrojo(pz: Pieza, cont: Node) -> void:
	if not pz.p.has("celdas"):
		_avisar_pieza(pz, "el cerrojo necesita «celdas=<casillas>» (las puertas de la sala)")
		return
	var cj := CerrojoPuzle.new()
	cj.name = pz.id
	cont.add_child(cj)
	cj.preparar(pz.p["celdas"], pz.p.get("sala", []), String(pz.p.get("hasta", "")), mundo)
	pz.nodo = cj

func _crear_atril(pz: Pieza, cont: Node) -> void:
	# 5/12: atril de préstamo. Sin `pagina` ni `permite` no hace nada: se avisa.
	if not pz.p.has("pagina") and not pz.p.has("permite"):
		_avisar_pieza(pz, "el atril necesita «pagina=<sello>+<glifo>…» (presta una página) o «permite=<sello>,…» (restringe los sellos)")
		return
	var at := AtrilPrestamo3D.new()
	at.name = pz.id
	at.preparar(pz.celda, String(pz.p.get("pagina", "")), pz.p.get("permite", []), bool(pz.p.get("auto", false)), pz.p.get("sala", []), String(pz.p.get("hasta", "")), mundo)
	cont.add_child(at)
	pz.nodo = at

func _crear_cofre(pz: Pieza, cont: Node) -> void:
	var cf := CofrePuzle.new()
	cf.name = pz.id
	cont.add_child(cf)
	cf.calidad = String(pz.p.get("modelo", ""))      # `modelo=epico|legendario` es también su calidad (columna de luz y motas de su color)
	cf.preparar(pz.celda, pz.exprs.get("aparece_si", []), String(pz.p.get("abierto", "")), self, mundo,
		String(ESCENAS_COFRE_CUEVA.get(String(pz.p.get("modelo", "")), ESCENA_COFRE)), pz.exprs.get("abre_si", []), String(pz.p.get("glifo", "")))
	cf.da = pz.p.get("da", [])
	if pz.p.has("cera") and (float(pz.p.cera) <= 0.0 or cf.flag_abierto == ""):
		_avisar_pieza(pz, "La cera pide una dosis positiva y abierto=<flag>")
	else:
		cf.configurar_sello(pz.p)
	cf.sello = String(pz.p.get("sello", ""))
	cf.gasta = bool(pz.p.get("gasta", false))
	cf.fragil = bool(pz.p.get("fragil", false))
	if cf.fragil:
		cf.add_to_group("explosionable")
	cf.reto = String(pz.p.get("reto", ""))
	if pz.p.has("reto_en") and (pz.p["reto_en"] as Array).size() > 0:
		cf.reto_en = (pz.p["reto_en"] as Array)[0]
		if (pz.p["reto_en"] as Array).size() > 1:
			_avisar_pieza(pz, "reto_en=: solo vale UNA casilla (se usa la primera)")
	if cf.gasta and not pz.p.has("abre_si"):
		_avisar_pieza(pz, "«gasta=si» solo vale con «abre_si=tener.<objeto>» (no hay nada que gastar)")
	pz.nodo = cf

func _crear_cristal(pz: Pieza, cont: Node) -> void:
	var cr := CristalPulso3D.new()
	cr.name = pz.id
	cr.nivel = nivel
	cr.preparar(pz.celda, float(pz.p.get("cada", CristalPulso3D.CADA_DEFECTO)), int(pz.p.get("alcance", Pulso3D.ALCANCE_DEFECTO)), mundo as Node)
	cont.add_child(cr)
	pz.nodo = cr

func _crear_guardian(pz: Pieza, cont: Node) -> void:
	if not pz.p.has("en"):
		_avisar_pieza(pz, "el guardián necesita «en=<casillas>» (sus marcas: dónde levanta la barrera)")
		return
	var gu := GuardianBarrera3D.new()
	gu.name = pz.id
	gu.preparar(pz.celda, pz.p["en"], float(pz.p.get("cada", 0.0)), String(pz.p.get("elemento", "fuego")), float(pz.p.get("cerca", 0.0)), bool(pz.p.get("roto", false)), mundo as Node)
	cont.add_child(gu)
	pz.nodo = gu

func _crear_limo(pz: Pieza) -> void:
	# E1 (28/10): el limo se cuelga del MUNDO (como los Combate3D de los goblins), no del decorado: su cuerpo es hermano suyo y se mueve por el nivel.
	var cel_l: Vector2i = pz.celda
	var li: Limo3D = Limo3D.crear(mundo as Node3D, Terreno3D.centro_de(cel_l, Terreno3D.y_pies(cel_l)), String(pz.p.get("elemento", "")), bool(pz.p.get("grande", false)))
	li.name = pz.id
	pz.nodo = li
	if String(pz.p.get("coraza", "")) != "":
		CorazaElemento3D.equipar(li, String(pz.p.get("coraza", "")))      # B1 (22/11): limo de fuego con costra de brasa (`coraza=brasa`)

func _crear_goblin_coraza(pz: Pieza) -> void:
	# B1 de PLAN_COMBATE (22/11): un guerrero (el modelo del goblin con escudo, sin escudo) con una coraza de elemento sobre todo el cuerpo.
	var cel_k: Vector2i = pz.celda
	var lz_k: Lanzador3D = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D if is_inside_tree() else null
	var jug_k: Jugador3D = lz_k.jugador as Jugador3D if lz_k != null else null
	var gk: Combate3D = null
	if (mundo as Node3D).has_method("_personaje"):
		var mod_k: Pj3D = (mundo as Node3D).call("_personaje", ["goblin_warrior_chibi"], Terreno3D.centro_de(cel_k, Terreno3D.y_pies(cel_k)))
		if mod_k != null:
			var lista_k: Variant = (mundo as Node3D).get("_goblins")
			if lista_k is Array:
				(lista_k as Array).append(mod_k)
			gk = Combate3D.equipar(mod_k, mundo as Node3D, jug_k, lz_k)
	if gk == null:
		_avisar_pieza(pz, "el goblin con coraza no tiene modelo (goblin_warrior_chibi.glb)")
		return
	CorazaElemento3D.equipar(gk, String(pz.p.get("coraza", "barro")))
	gk.quieto = bool(pz.p.get("quieto", false))
	gk.name = pz.id
	pz.nodo = gk

func _crear_goblin(pz: Pieza) -> void:
	# 8/12 (lámina de agua 18 «la trampa de vapor»): un goblin guerrero PLANO como pieza (los de letra `W` no se pueden marcar), con `ardiendo=si`: nace ardiendo y no se consume (`Combate3D.arde_siempre`)
	# hasta que algo lo apague. Misma construcción que el goblin con coraza, sin coraza.
	var cel_g2: Vector2i = pz.celda
	var lz_g2: Lanzador3D = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D if is_inside_tree() else null
	var jug_g2: Jugador3D = lz_g2.jugador as Jugador3D if lz_g2 != null else null
	var gg: Combate3D = null
	if (mundo as Node3D).has_method("_personaje"):
		var ids_g2: Array = ["goblin_archer_chibi", "goblin_warrior_chibi"] if bool(pz.p.get("arquero", false)) else ["goblin_warrior_chibi"]      # 27/12: `arquero=si`
		var mod_g2: Pj3D = (mundo as Node3D).call("_personaje", ids_g2, Terreno3D.centro_de(cel_g2, Terreno3D.y_pies(cel_g2)))
		if mod_g2 != null:
			var lista_g2: Variant = (mundo as Node3D).get("_goblins")
			if lista_g2 is Array:
				(lista_g2 as Array).append(mod_g2)
			gg = Combate3D.equipar(mod_g2, mundo as Node3D, jug_g2, lz_g2)
	if gg == null:
		_avisar_pieza(pz, "el goblin no tiene modelo (goblin_warrior_chibi.glb)")
		return
	gg.quieto = bool(pz.p.get("quieto", false))
	if bool(pz.p.get("ardiendo", false)):
		gg.arde_siempre = true
		gg.quemando = Combate3D.ARDE_SIEMPRE_MIN_S
	# 30/12: el goblin de PIEZA es de puzle: sin escudo salvo que su línea lo pida (`escudo=madera|metal`).
	var escudo_g2: String = String(pz.p.get("escudo", "no"))
	if escudo_g2 != "no":
		Escudo3D.equipar(gg, true, escudo_g2)
	gg.name = pz.id
	pz.nodo = gg

## `; pieza <id> hondero x y puestos=x,y+x,y…` · 28/12: el goblin hondero. Como el `goblin`, con su IA encima (enemigos/hondero_ia.gd).
func _crear_hondero(pz: Pieza) -> void:
	var cel_h: Vector2i = pz.celda
	var lz_h: Lanzador3D = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D if is_inside_tree() else null
	var jug_h: Jugador3D = lz_h.jugador as Jugador3D if lz_h != null else null
	var gh: Combate3D = null
	if (mundo as Node3D).has_method("_personaje"):
		var mod_h: Pj3D = (mundo as Node3D).call("_personaje", ["goblin_hondero"], Terreno3D.centro_de(cel_h, Terreno3D.y_pies(cel_h)))
		if mod_h != null:
			var lista_h: Variant = (mundo as Node3D).get("_goblins")
			if lista_h is Array:
				(lista_h as Array).append(mod_h)
			gh = Combate3D.equipar(mod_h, mundo as Node3D, jug_h, lz_h)
	if gh == null:
		_avisar_pieza(pz, "el hondero no tiene modelo (goblin_hondero.glb)")
		return
	gh.quieto = bool(pz.p.get("quieto", false))
	(load("res://enemigos/hondero_ia.gd") as GDScript).call("poner", gh, pz.p.get("puestos", [pz.celda]))
	gh.name = pz.id
	pz.nodo = gh

func _crear_goblin_escudo(pz: Pieza) -> void:
	# 21/11: guerrero + Escudo3D, colgado del MUNDO como el gólem (Puzle3D crea sus piezas después de que el Jugador3D equipe los goblins de letra).
	var cel_e: Vector2i = pz.celda
	# 22/11 (A1 de PLAN_COMBATE): sin jugador ni lanzador el goblin no veía a nadie (`Combate3D._ve` con jugador null) y nunca atacaba. Se buscan como el gólem (`Golem3D._buscar_jugador`).
	var lz_e: Lanzador3D = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D if is_inside_tree() else null
	var jug_e: Jugador3D = lz_e.jugador as Jugador3D if lz_e != null else null
	var ge: Combate3D = Escudo3D.invocar_goblin_escudo(mundo as Node3D, Terreno3D.centro_de(cel_e, Terreno3D.y_pies(cel_e)), jug_e, lz_e, String(pz.p.get("material", Escudo3D.MATERIAL_MADERA)))
	if ge == null:
		_avisar_pieza(pz, "el goblin con escudo no tiene modelo (goblin_warrior_chibi.glb)")
		return
	ge.quieto = bool(pz.p.get("quieto", false))
	# 27/12: con `set` para no depender de la versión de Escudo3D (sala PtTapadera).
	if bool(pz.p.get("caliente", false)) and ge.escudo != null:
		ge.escudo.set("mantener_caliente", true)
	ge.name = pz.id
	pz.nodo = ge

func _crear_golem(pz: Pieza) -> void:
	# E3 (28/10): como el limo, el gólem se cuelga del MUNDO (su modelo Pj3D es hermano suyo). Si falta el modelo, avisa y no sale.
	var cel_g: Vector2i = pz.celda
	var go: Golem3D = Golem3D.invocar_golem(mundo as Node3D, Terreno3D.centro_de(cel_g, Terreno3D.y_pies(cel_g)))
	if go == null:
		_avisar_pieza(pz, "el gólem no tiene modelo (golem_piedra_rig.glb)")
		return
	go.quieto = bool(pz.p.get("quieto", false))
	go.name = pz.id
	pz.nodo = go

## `; pieza <id> gatopedro x y [hambre=] [somnolencia=] [agua=] [onirica=] [miedo=] [dormido=si] [nombre=] [paseo=]`
##   hambre, somnolencia, agua, onirica, miedo: 0-100, con los que empieza (sin ponerlos, los de `GatipedroFichas`)
##   dormido=si   empieza ya en Dormido (sin `somnolencia=`, con 90)
##   nombre=      cómo se le nombra en el registro de la partida
##   paseo=       casillas que pasea a cada lado de su casa (si en el camino hay sal que ya conoce, la rodea); sin ponerlo, el paseo corto de todos
func _crear_gatopedro(pz: Pieza) -> void:
	# 24/11 (Pablo: gatopedros en la cueva): el de Terra Fina, colgado del MUNDO como el gólem. Necesita jugadora y lanzador para verla y huir;
	# se buscan como el goblin con escudo. Sin el modelo `lince` avisa y no sale.
	var cel_gp: Vector2i = pz.celda
	var lz_gp: Lanzador3D = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D if is_inside_tree() else null
	var jug_gp: Jugador3D = lz_gp.jugador as Jugador3D if lz_gp != null else null
	var gp: Gatopedro3D = Gatopedro3D.invocar(mundo as Node3D, jug_gp, lz_gp, Terreno3D.centro_de(cel_gp, Terreno3D.y_pies(cel_gp))) if mundo is Node3D and mundo.has_method("_personaje") else null
	if gp == null:
		_avisar_pieza(pz, "el gatopedro no se ha podido crear (falta el modelo «lince» o el mundo no monta personajes)")
		return
	gp.name = pz.id
	gp.fijar_inicio(pz.p)
	pz.nodo = gp

## `; pieza <id> sal x y [forma=cuenco|ranura] [dir=n|e|s|o]`
func _crear_sal(pz: Pieza, cont: Node) -> void:
	var s := SalNivel.new()
	s.name = pz.id
	s.celda = pz.celda
	s.forma = String(pz.p.get("forma", "cuenco"))
	s.dir_txt = String(pz.p.get("dir", "n"))
	s.position = Terreno3D.centro_de(pz.celda, Terreno3D.y_pies(pz.celda))
	cont.add_child(s)
	pz.nodo = s

## `; pieza <id> jaula x y [dir=n|e|s|o]` (dir = lado abierto)
func _crear_jaula(pz: Pieza, cont: Node) -> void:
	var j := JaulaGato3D.new()
	j.name = pz.id
	j.celda = pz.celda
	j.dir_txt = String(pz.p.get("dir", "s"))
	j.position = Terreno3D.centro_de(pz.celda, Terreno3D.y_pies(pz.celda))
	cont.add_child(j)
	pz.nodo = j

func _crear_chaman(pz: Pieza) -> void:
	# E2 (28/10): el chamán goblin, colgado del MUNDO como el gólem. Escuda a los goblins que tenga cerca y tira bolas de veneno desde lejos.
	var cel_c: Vector2i = pz.celda
	var ch: Chaman3D = Chaman3D.invocar_chaman(mundo as Node3D, Terreno3D.centro_de(cel_c, Terreno3D.y_pies(cel_c)))
	if ch == null:
		_avisar_pieza(pz, "el chamán no tiene modelo (goblin_chaman_rig.glb)")
		return
	ch.quieto = bool(pz.p.get("quieto", false))
	ch.name = pz.id
	pz.nodo = ch

func _crear_druida(pz: Pieza) -> void:
	# 27/12/2026: el druida goblin, el del veneno (enemigos/druida_3d.gd). Como el chamán: colgado del MUNDO; es un Combate3D, el vigía lo cuenta (sus setas no).
	var cel_d: Vector2i = pz.celda
	var dr: Druida3D = Druida3D.invocar_druida(mundo as Node3D, Terreno3D.centro_de(cel_d, Terreno3D.y_pies(cel_d)))
	if dr == null:
		_avisar_pieza(pz, "el druida no tiene modelo (goblin_chaman_rig.glb)")
		return
	dr.quieto = bool(pz.p.get("quieto", false))
	dr.name = pz.id
	pz.nodo = dr

func _crear_asesino(pz: Pieza) -> void:
	# 1/12 (Pablo: el goblin asesino en el generador): `Combate3D.invocar_asesino`, colgado del MUNDO como el goblin con escudo (necesita jugadora y lanzador para verla y atacar).
	# Es un Combate3D: el vigía lo cuenta. Sin su modelo sale un goblin guerrero (lo decide invocar_asesino).
	var cel_as: Vector2i = pz.celda
	var lz_as: Lanzador3D = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D if is_inside_tree() else null
	var jug_as: Jugador3D = lz_as.jugador as Jugador3D if lz_as != null else null
	var asn: Combate3D = Combate3D.invocar_asesino(mundo as Node3D, jug_as, lz_as, Terreno3D.centro_de(cel_as, Terreno3D.y_pies(cel_as))) if mundo is Node3D and mundo.has_method("_personaje") else null
	if asn == null:
		_avisar_pieza(pz, "el goblin asesino no se ha podido crear (faltan sus modelos «goblin_asesino» y «goblin_warrior_chibi» o el mundo no monta personajes)")
		return
	asn.quieto = bool(pz.p.get("quieto", false))
	asn.name = pz.id
	pz.nodo = asn

func _crear_loberno(pz: Pieza) -> void:
	# 5/12 (Pablo: un enemigo agresivo que cierre distancia): `Combate3D.invocar_loberno`, colgado del MUNDO como el asesino. Salta (se agazapa 0,55 s con aviso rojo, vuela 0,35 s, 16 de daño, vendido 1,2 s).
	# Es un Combate3D: el vigía lo cuenta y el reintento (G1) lo repone. Sin su modelo (emberheart.glb) avisa y no sale.
	var cel_lb: Vector2i = pz.celda
	var lz_lb: Lanzador3D = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D if is_inside_tree() else null
	var jug_lb: Jugador3D = lz_lb.jugador as Jugador3D if lz_lb != null else null
	var lb: Combate3D = Combate3D.invocar_loberno(mundo as Node3D, jug_lb, lz_lb, Terreno3D.centro_de(cel_lb, Terreno3D.y_pies(cel_lb))) if mundo is Node3D and mundo.has_method("_personaje") else null
	if lb == null:
		_avisar_pieza(pz, "el loberno no se ha podido crear (falta el modelo «loberno» o el mundo no monta personajes)")
		return
	lb.quieto = bool(pz.p.get("quieto", false))
	lb.name = pz.id
	pz.nodo = lb

func _crear_elemental_jefe(pz: Pieza) -> void:
	# 1/12 (Pablo, jefe al salir de Cueva_Terrafina): `Combate3D.invocar_elemental_jefe`, colgado del MUNDO como el asesino. Rótulo con `epiteto` y `nombre` (los «_» son espacios;
	# de serie «Guardián de la frontera» / «Gigantón»), tres fases y charcas del mapa. Es un Combate3D: el vigía lo cuenta.
	var cel_ej: Vector2i = pz.celda
	var lz_ej: Lanzador3D = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D if is_inside_tree() else null
	var jug_ej: Jugador3D = lz_ej.jugador as Jugador3D if lz_ej != null else null
	var ej: Combate3D = Combate3D.invocar_elemental_jefe(mundo as Node3D, jug_ej, lz_ej, Terreno3D.centro_de(cel_ej, Terreno3D.y_pies(cel_ej)), String(pz.p.get("epiteto", "")), String(pz.p.get("nombre", ""))) if mundo is Node3D and mundo.has_method("_personaje") else null
	if ej == null:
		_avisar_pieza(pz, "el elemental jefe no se ha podido crear (falta el modelo «elemental_bosque» o el mundo no monta personajes)")
		return
	ej.quieto = bool(pz.p.get("quieto", false))
	ej.name = pz.id
	pz.nodo = ej
	if bool(pz.p.get("secuencia", false)) and ej._jefe_elem != null:
		# 1/12 (Pablo): presentación de jefe. Va DESPUÉS de `quieto` (la secuencia lo deja quieto y lo suelta al abrir). La flag «presentación vista» es por nivel y pieza.
		var op_seq: Dictionary = {"cierra": pz.p.get("cierra", []), "aparicion": String(pz.p.get("aparicion", "suelo")), "clave": SecuenciaJefe.nombre_flag("%s_%s" % [nivel, pz.id])}
		if pz.p.has("fila"):
			op_seq["fila"] = int(pz.p["fila"])
		if pz.p.has("radio"):
			op_seq["radio"] = float(pz.p["radio"])
		ej._jefe_elem.configurar_secuencia(op_seq)

func _crear_mamoa(pz: Pieza, cont: Node) -> void:
	# E4: el brocal del que vuelve el mouro. Sin su modelo avisa pero funciona igual (la lógica de tapada/abierta no depende del dibujo). Cuelga del decorado, como las demás piezas fijas.
	if not ResourceLoader.exists(Mamoa3D.BROCAL):
		_avisar_pieza(pz, "la mámoa no tiene modelo (brocal_pozo.glb)")
	var mm: Mamoa3D = Mamoa3D.crear(mundo as Node3D, pz.celda, bool(pz.p.get("agrietada", false)), bool(pz.p.get("tapada", false)), cont)
	mm.name = pz.id
	pz.nodo = mm

func _crear_mouro(pz: Pieza) -> void:
	# E4: como el chamán, colgado del MUNDO. La mámoa se le asigna en `_enlazar` (ya están todas las piezas: puede estar declarada después).
	var cel_m: Vector2i = pz.celda
	var mo: MouroEspectro3D = MouroEspectro3D.crear(mundo as Node3D, Terreno3D.centro_de(cel_m, Terreno3D.y_pies(cel_m)))
	if mo == null:
		_avisar_pieza(pz, "el mouro no tiene modelo (fantasma_elfo_rig.glb)")
		return
	mo.quieto = bool(pz.p.get("quieto", false))
	mo.name = pz.id
	pz.nodo = mo

func _crear_compana(pz: Pieza) -> void:
	# E5: la procesión (un nodo del MUNDO) con sus ánimas. Sale de la casilla de la pieza; el camino (si lo hay) se valida casilla a casilla y la pieza se antepone si no es su primera casilla.
	var camino_c: Array = []
	camino_c.append(pz.celda)
	for cc in (pz.p.get("camino", []) as Array):
		if cc != pz.celda:
			if not _casilla_valida(pz, cc as Vector2i):
				return
			camino_c.append(cc)
	var sc: SantaCompana3D = SantaCompana3D.crear(mundo as Node3D, camino_c if camino_c.size() > 1 else [], int(pz.p.get("animas", SantaCompana3D.N_ANIMAS_DEFECTO)), pz.celda)
	if sc == null:
		_avisar_pieza(pz, "la Santa Compaña no tiene modelo (santa_compana_rig.glb)")
		return
	sc.name = pz.id
	pz.nodo = sc

func _crear_puente(pz: Pieza, cont: Node) -> void:
	# 28/10 (Gruta Batida): las losas rúnicas de PuenteReactivo3D sobre el agua de `celdas`, plegadas hasta `tender` (una regla o la cuerda que lo sostiene).
	# Cada losa que sube vuelve su casilla un puente «b» que se pisa.
	var celdas_p: Array = pz.p.get("celdas", [pz.celda])
	var centros_p: Array = []
	for c in celdas_p:
		centros_p.append(Terreno3D.centro_de(c as Vector2i, Terreno3D.alto_agua))
	var fx_p: Variant = (mundo as Object).get("_fx") if mundo is Object else null
	var al_lista: Callable = func(c: Vector2i) -> void:
		Terreno3D.poner_letra(c, "b")
		Terreno3D.liberar_celda(c)
	if bool(pz.p.get("arde", false)):
		# 8/12 (lámina de agua 5 «el puente en llamas»): un puente de madera que YA arde y quema al que lo cruza hasta que un golpe de agua lo apaga (objetos/puente_arde_3d.gd).
		# Se pisa desde el principio (las casillas son puente «b» ya), así que aquí se conecta `losa_lista` y se llama a `arrancar`.
		var pa := PuenteArde3D.new()
		pa.name = pz.id
		pa.reaviva = float(pz.p.get("reaviva", 0.0))
		cont.add_child(pa)
		pa.preparar(celdas_p, centros_p, Terreno3D.alto_agua + 0.12, Terreno3D.alto_agua, fx_p as Vfx3D)
		pa.losa_lista.connect(al_lista)
		pa.arrancar()
		pz.nodo = pa
	elif String(pz.p.get("estilo", "losas")) == "levadizo":
		if not _vano_recto(celdas_p):
			_avisar_pieza(pz, "el puente levadizo necesita dos o más celdas consecutivas en línea recta, desde la bisagra")
			return
		var pl := preload("res://objetos/puente_levadizo_3d.gd").new()
		pl.name = pz.id
		pl.preparar(celdas_p)
		pl.losa_lista.connect(al_lista)
		cont.add_child(pl)
		pz.nodo = pl
	elif String(pz.p.get("estilo", "losas")) == "barro":
		# 8/12 (lámina de fuego del bosque, 12 «el paso de barro»): tierra lo moldea, fuego lo cuece y entonces se pisa (objetos/puente_barro_3d.gd).
		var pb := PuenteBarro3D.new()
		pb.name = pz.id
		cont.add_child(pb)
		pb.preparar(celdas_p, centros_p, Terreno3D.alto_agua + 0.12, Terreno3D.alto_agua)
		pb.losa_lista.connect(al_lista)
		pz.nodo = pb
	elif String(pz.p.get("estilo", "losas")) in ["raices", "zarcillos"]:
		# 23/11: el puente de raíces / de zarcillos (misma interfaz que las losas). Crece desde la primera casilla de `celdas`.
		var pq := PuenteRaices3D.new()
		pq.name = pz.id
		pq.zarcillos = String(pz.p.get("estilo", "")) == "zarcillos"
		cont.add_child(pq)
		pq.preparar(celdas_p, centros_p, Terreno3D.alto_agua + 0.12, Terreno3D.alto_agua, fx_p as Vfx3D, Vfx3D.COLOR.get("naturaleza", Color(0.45, 0.8, 0.3)), String(pz.p.get("dir", "")))
		pq.losa_lista.connect(al_lista)
		if pq.zarcillos:
			# El ANCLAJE va en la casilla que sigue al último tramo (en su sentido). Solo decorado, y solo si es suelo andable: con pared (o agua, o fuera del mapa) no se pone y se avisa.
			var dd: Vector3 = pq.direccion_final()
			var c_fin: Vector2i = (celdas_p.back() as Vector2i) + Vector2i(int(roundf(dd.x)), int(roundf(dd.z)))
			var letra_fin: String = Terreno3D.letra_de(c_fin)
			if letra_fin in ["#", "~", ""] or Terreno3D.bloqueada(c_fin):
				_avisar_pieza(pz, "zarcillos: la casilla de llegada %s no es suelo libre («%s»): el puente queda sin anclaje" % [str(c_fin), letra_fin])
			else:
				pq.montar_anclaje(Terreno3D.centro_de(c_fin, Terreno3D.y_pies(c_fin)))
		pz.nodo = pq
	else:
		var pr := PuenteReactivo3D.new()
		pr.name = pz.id
		cont.add_child(pr)
		pr.preparar(celdas_p, centros_p, Terreno3D.alto_agua + 0.12, Terreno3D.alto_agua, fx_p as Vfx3D, Vfx3D.COLOR.get("fuego", Color(1.0, 0.6, 0.2)))
		pr.losa_lista.connect(al_lista)
		pz.nodo = pr

func _crear_veta(pz: Pieza, cont: Node) -> void:
	var ve := VetaPulso3D.new()
	ve.name = pz.id
	# 27/10: un hueco que también está en `celdas` es veta normal y conduce sin bloque: el puzle del enlace queda resuelto solo.
	for c in pz.p.get("enlaces", []):
		if (pz.p.get("celdas", [pz.celda]) as Array).has(c):
			_avisar_pieza(pz, "la casilla %s está en «celdas» y en «enlaces»: conduciría sin bloque de tierra" % str(c))
	ve.preparar(pz.p.get("celdas", [pz.celda]), pz.p.get("enlaces", []), float(pz.p.get("aturde", 0.0)), bool(pz.p.get("mineral", false)), nivel)
	cont.add_child(ve)
	pz.nodo = ve

func _crear_columna(pz: Pieza, cont: Node) -> void:
	var co: MuroAgrietado3D = ColumnaJefe3D.new() if bool(pz.p.get("jefe", false)) else MuroAgrietado3D.new()      # 2/12 (Pablo, MS-206): `jefe=si` = la columna del puzle del jefe elemental (la tumba su puñetazo)
	co.name = pz.id
	co.como_columna(String(pz.p.get("cae", "s")))
	if bool(pz.p.get("sima", false)):
		co.como_puente_sima(String(pz.p.get("flag", "")))     # 19/12 (tierra_identidad, lámina 4): cae de puente sobre una zanja de sima; la tumban la tierra y el pulso
	elif pz.p.has("puente"):
		var lava_p: Lava3D = nodo(String(pz.p["puente"])) as Lava3D
		if lava_p == null:
			_avisar_pieza(pz, "la columna-puente necesita «puente=<id de una lava>» definida ANTES en el archivo (no hay lava «%s»)" % String(pz.p["puente"]))
			return
		co.como_puente(lava_p, float(pz.p.get("largo", 2.0)), String(pz.p.get("flag", "")))
	elif pz.p.has("flag"):
		co.flag = String(pz.p["flag"])
	co.preparar(pz.celda, int(pz.p.get("golpes", 2)), mundo as Node)
	cont.add_child(co)
	pz.nodo = co

func _crear_estalagmita(pz: Pieza, cont: Node) -> void:
	var eg := EstalagmitaPulso3D.new()
	eg.name = pz.id
	eg.preparar(pz.celda, String(pz.p.get("cae", "")), String(pz.p.get("flag", "")), mundo as Node)
	cont.add_child(eg)
	pz.nodo = eg

func _crear_geoda(pz: Pieza, cont: Node) -> void:
	var ge := GeodaPulso3D.new()
	ge.name = pz.id
	ge.preparar(pz.celda, String(pz.p.get("flag", "")), float(pz.p.get("escala", 1.0)), mundo as Node, float(pz.p.get("cerca", 0.0)))
	cont.add_child(ge)
	pz.nodo = ge

func _crear_estatuas(pz: Pieza, cont: Node) -> void:
	if not pz.p.has("celdas") or not pz.p.has("secuencia") or (pz.p["celdas"] as Array).size() != (pz.p["secuencia"] as Array).size():
		_avisar_pieza(pz, "las estatuas necesitan «celdas=<casillas>» y «secuencia=<elementos>» con el mismo número de cada (una estatua por casilla)")
		return
	var es := EstatuasPulso3D.new()
	es.name = pz.id
	es.preparar(pz.p["celdas"], pz.p["secuencia"], String(pz.p.get("flag", "")), mundo as Node)
	cont.add_child(es)
	pz.nodo = es

func _crear_secuencia(pz: Pieza, cont: Node) -> void:
	# 20/11 (F15): los braseros que hay que encender EN ORDEN (`de=` = sus casillas, en ese orden). Un fallo los apaga todos; al acabar pone la flag y emite `completa` (objetos/secuencia_braseros_3d.gd).
	if not pz.p.has("de"):
		_avisar_pieza(pz, "la secuencia necesita «de=<casillas de los braseros, en el orden en que se encienden>»")
		return
	var lista_sq: Array = []
	for c_sq in (pz.p["de"] as Array):
		var o_sq: Node = _encendible_en(c_sq as Vector2i)
		if o_sq == null or String(o_sq.get("tipo")) != "brasero":
			_avisar_pieza(pz, "no hay un brasero en %s (la secuencia pide braseros: letra «T»)" % (c_sq as Vector2i))
			return
		lista_sq.append(o_sq)
	if bool(pz.p.get("muescas", false)):
		# 3/12 (activadores legibles): el orden A LA VISTA: cada brasero lleva en el pie tantas muescas como su turno (1, 2, 3;
		# arte/meshy/activadores/piezas/brasero_muescas_N). Sin el GLB, el brasero se queda como estaba.
		for i_sq in range(mini(lista_sq.size(), 3)):
			var pie_sq: Node3D = Pulsador3D.activador("brasero_muescas_%d" % (i_sq + 1))
			if pie_sq != null:
				var envol_sq := Node3D.new()
				envol_sq.add_child(pie_sq)
				Pulsador3D.encajar(pie_sq, 0.95)
				(lista_sq[i_sq] as Reactivo3D).cambiar_visual(envol_sq, [1.02, 0.6, 0.15, 1.15])
	var sq := SecuenciaBraseros3D.new()
	sq.name = pz.id
	sq.preparar(lista_sq, pz.p["de"], String(pz.p.get("flag", "")))
	sq.position = Terreno3D.centro_de(pz.celda, Terreno3D.y_pies(pz.celda))
	cont.add_child(sq)
	pz.nodo = sq

func _crear_mural(pz: Pieza, cont: Node) -> void:
	# 20/11 (F15): una losa en el suelo tapada de barro; el agua (casilla mojada) la limpia y deja ver el plano numerado de `de=` (objetos/mural_puzle_3d.gd).
	var mur := MuralPuzle3D.new()
	mur.name = pz.id
	mur.preparar(pz.celda, pz.p.get("de", []), String(pz.p.get("flag", "")))
	cont.add_child(mur)
	pz.nodo = mur

func _crear_receptor(pz: Pieza, cont: Node) -> void:
	var rc := ReceptorPulso3D.new()
	rc.name = pz.id
	rc.preparar(pz.celda, String(pz.p.get("elemento", "")), String(pz.p.get("flag", "")), float(pz.p.get("rearme", 0.0)), mundo as Node)
	cont.add_child(rc)
	pz.nodo = rc

func _crear_prisma(pz: Pieza, cont: Node) -> void:
	var pr := PrismaPulso3D.new()
	pr.name = pz.id
	pr.preparar(pz.celda, String(pz.p.get("dir", PrismaPulso3D.DIR_DEFECTO)), mundo as Node)
	cont.add_child(pr)
	pz.nodo = pr

func _crear_decorado(pz: Pieza, cont: Node) -> void:
	# 24/10 (tercera tanda): una pieza de adorno sin mecánica (la geoda de C3, las estalagmitas de C4…): solo el modelo, en su casilla, a ras de suelo. No bloquea.
	var modelo_dec: String = String(pz.p["modelo"]) if pz.p.has("modelo") else ""
	var clasicos: PackedStringArray = String((CLAVES["decorado"] as Dictionary)["modelo"]).substr(9).split("|")
	var dec: Node3D = null
	var pos_dec: Vector3 = Terreno3D.centro_de(pz.celda, Terreno3D.y_pies(pz.celda) - 0.02) \
			+ Vector3(float(pz.p.get("dx", 0.0)), float(pz.p.get("dy", 0.0)), float(pz.p.get("dz", 0.0))) * Terreno3D.casilla      # 28/12: `dy` en negativo la HUNDE (nunca se deforma)
	if modelo_dec != "" and not (modelo_dec in clasicos) and _pieza_arte_existe(modelo_dec):
		# 7/11: una pieza de arte/piezas fuera de la lista cerrada (las prov_*): la ESCENA tal cual (ya a su medida y con su colision), no la copia normalizada de la maqueta.
		dec = _colocar_pieza_arte(modelo_dec, cont, pz.id, pos_dec, float(pz.p.get("giro", 0.0)), Vector3.ONE * float(pz.p.get("escala", 1.0)))
	else:
		dec = _colocar_pieza(modelo_dec, cont, pz.id, pos_dec, float(pz.p.get("giro", 0.0)), Vector3.ONE * float(pz.p.get("escala", 1.0)))
	if dec == null:
		_avisar_pieza(pz, "decorado necesita «modelo=<pieza>» y que la pieza exista")
		return
	if bool(pz.p.get("bajo", false)):
		# 12/12: `bajo=si` = un MURETE: su casilla no se cruza a pie, pero los hechizos le pasan por encima (`Terreno3D.bajas`).
		Terreno3D.bloquear_celda(pz.celda)
		Terreno3D.bajas[pz.celda] = true
	elif bool(pz.p.get("rendija", false)):
		# 29/12 (Pablo: «un hueco de disparo que no quepa la jugadora»): `rendija=si` = una ASPILLERA. El modelo va dos veces, a `dx` y a `-dx`, y deja una rendija más estrecha
		# que ella (0,5 u): choca con las dos jambas y los hechizos pasan. Con un seto en la misma casilla, manda el seto hasta que arde.
		var otra: Node3D = _colocar_pieza_arte(modelo_dec, cont, pz.id + "_b", pos_dec - Vector3(2.0 * float(pz.p.get("dx", 0.0)) * Terreno3D.casilla, 0.0, 0.0), float(pz.p.get("giro", 0.0)) + 180.0, Vector3.ONE * float(pz.p.get("escala", 1.0)))
		var abrir: Callable = func(c: Vector2i) -> void:
			for jamba in [dec, otra]:
				if is_instance_valid(jamba):
					Terreno3D.bloquear_celda(c, jamba)
			Terreno3D.bajas[c] = true
		var tapa: Reactivo3D = _reactivo("seto", pz.celda)
		if tapa == null:
			abrir.call(pz.celda)
		else:
			tapa.consumido.connect(abrir)          # después de que la maqueta libere la casilla (se conectó antes)
	elif bool(pz.p.get("pretil", false)):
		# 22/12: `pretil=si` = lo contrario: para a quien camina y a los hechizos, pero un jarrón lanzado le pasa por encima (`Terreno3D.pretiles`).
		Terreno3D.bloquear_celda(pz.celda, dec)
		Terreno3D.pretiles[pz.celda] = Pieza3D._caja(dec, Transform3D.IDENTITY).size.y
	if bool(pz.p.get("solido", false)):
		_cuerpo_jugadora(dec)
	pz.nodo = dec

func _crear_rostro(pz: Pieza, cont: Node) -> void:
	# 10/12: el rostro dormido de Giamonios con su chorro y su pila (objetos/rostro_giamonios_3d.gd). Solo vale `lado=n`.
	var ro := RostroGiamonios3D.new()
	ro.name = pz.id
	ro.preparar(pz.celda, String(pz.p.get("lado", "n")), float(pz.p.get("escala", 1.0)), bool(pz.p.get("agua", true)), float(pz.p.get("dx", 0.0)))
	cont.add_child(ro)
	pz.nodo = ro

func _crear_vena(pz: Pieza, cont: Node) -> void:
	# 10/12: el canal de savia de la sala de la vena recta (objetos/vena_savia_3d.gd).
	var ve := VenaSavia3D.new()
	ve.name = pz.id
	ve.preparar(pz.celda, int(float(pz.p.get("largo", 4.0))), String(pz.p.get("dir", "e")), bool(pz.p.get("llena", false)))
	cont.add_child(ve)
	pz.nodo = ve

func _crear_tintero(pz: Pieza, cont: Node) -> void:
	# 10/12: el tintero de savia (objetos/tintero_savia_3d.gd). La vena se enlaza en `_enlazar`.
	var tn := TinteroSavia3D.new()
	tn.name = pz.id
	tn.preparar(pz.celda, String(pz.p.get("glifo", "")), String(pz.p.get("abierto", "")), mundo)
	cont.add_child(tn)
	pz.nodo = tn

func _crear_muestrario(pz: Pieza, cont: Node) -> void:
	# 27/11: sala muestrario de un pack (objetos/muestrario_piezas_3d.gd): cada pieza en su fila, a escala del juego, con su id en un rótulo que mira a la cámara. No bloquea nada (salvo lo que ya bloquee la propia pieza).
	var cas_mu: float = Terreno3D.casilla
	var plan_mu: Dictionary = MUESTRARIO.plan(String(pz.p.get("pack", "ss")), String(pz.p.get("grupo", "")), float(pz.p.get("ancho", 12.0)) * cas_mu)
	var raiz_mu := Node3D.new()
	raiz_mu.name = pz.id
	cont.add_child(raiz_mu)
	var esq_mu: Vector3 = Terreno3D.centro_de(pz.celda, Terreno3D.y_pies(pz.celda) - 0.02) - Vector3(cas_mu * 0.5, 0.0, cas_mu * 0.5)
	for it_mu in (plan_mu["piezas"] as Array):
		var d_mu: Dictionary = it_mu
		_colocar_pieza_arte(String(d_mu["id"]), raiz_mu, "m_" + String(d_mu["id"]), esq_mu + Vector3(float(d_mu["x"]), 0.0, float(d_mu["z"])), 0.0, Vector3.ONE)
		_rotulo_muestrario(raiz_mu, String(d_mu["id"]), esq_mu + Vector3(float(d_mu["rx"]), 0.12, float(d_mu["rz"])), false)
	for cab_mu in (plan_mu["cabeceras"] as Array):
		_rotulo_muestrario(raiz_mu, String((cab_mu as Dictionary)["texto"]), esq_mu + Vector3(float((cab_mu as Dictionary)["x"]), 0.12, float((cab_mu as Dictionary)["z"])), true)
	if float(plan_mu["fondo"]) > float(pz.p.get("alto", 8.0)) * cas_mu:
		_avisar_pieza(pz, "el muestrario no cabe: pide %.1f casillas de alto y la pieza dice alto=%s" % [float(plan_mu["fondo"]) / cas_mu, str(pz.p.get("alto", 8.0))])
	# `luz` (por defecto sí en la cueva: `lc` y `kit`; las ruinas se ven a la luz del día): una rejilla de luces blancas sin sombra, cada 5 casillas, para poder JUZGAR las piezas (la cueva del juego está casi a oscuras).
	if bool(pz.p.get("luz", String(pz.p.get("pack", "ss")) != "ss")):
		var paso_l: float = 5.0 * cas_mu
		var n_x: int = maxi(1, int(ceil(float(pz.p.get("ancho", 12.0)) * cas_mu / paso_l)))
		var n_y: int = maxi(1, int(ceil(float(pz.p.get("alto", 8.0)) * cas_mu / paso_l)))
		for ly in range(n_y):
			for lx in range(n_x):
				var luz_mu := OmniLight3D.new()
				luz_mu.light_color = Color(1.0, 0.96, 0.88)
				luz_mu.light_energy = 1.7
				luz_mu.omni_range = paso_l * 1.1
				luz_mu.light_specular = 0.0
				luz_mu.shadow_enabled = false
				luz_mu.position = esq_mu + Vector3((float(lx) + 0.5) * paso_l, 4.0, (float(ly) + 0.5) * paso_l)
				raiz_mu.add_child(luz_mu)
	pz.nodo = raiz_mu

func _crear_colmena(pz: Pieza, cont: Node) -> void:
	var cm := Colmena3D.new()
	cm.name = pz.id
	cm.con_arbol = String(pz.p.get("arbol", "si")) != "no"      # 13/12: cuelga de un árbol propio (el golpe de tierra en el tronco la tira)
	cm.vacia_inicial = bool(pz.p.get("vacia", false))
	cm.preparar(pz.celda, nivel)
	cont.add_child(cm)
	pz.nodo = cm
	if bool(pz.p.get("solido", false)) and not cm.con_arbol:
		_cuerpo_jugadora(cm)      # 14/12: la colmena suelta en su banco (el cortín): la jugadora choca con el banco, que se queda aunque el panal caiga o arda

func _crear_nube_veneno(pz: Pieza, cont: Node) -> void:
	# F4: una nube de veneno (vida en s, 0 = permanente; radio en casillas). Cuelga del contenedor de piezas y se registra sola en EstadoZona3D.
	var nb: NubeVeneno3D = NubeVeneno3D.crear(cont, Terreno3D.centro_de(pz.celda, Terreno3D.y_pies(pz.celda)), float(pz.p.get("vida", 6.0)), float(pz.p.get("radio", 1.0)))
	nb.name = pz.id
	pz.nodo = nb

func _crear_respiradero(pz: Pieza, cont: Node) -> void:
	# 18/11: la seta venenosa (antes reja; alias `seta_veneno`) que exhala una nube de veneno cada `cada` s y la extiende en `crece` s (objetos/respiradero_3d.gd). Cuelga del contenedor de piezas; las nubes que suelta, también.
	var rp := Respiradero3D.new()
	rp.name = pz.id
	rp.preparar(pz.celda, float(pz.p.get("cada", Respiradero3D.CADA_DEFECTO)), float(pz.p.get("vida", Respiradero3D.VIDA_DEFECTO)), float(pz.p.get("radio", Respiradero3D.RADIO_DEFECTO)),
		String(pz.p.get("dir", "")), float(pz.p.get("desfase", 0.0)), mundo as Node)
	rp.apaga_con_agua = bool(pz.p.get("agua", true))
	rp.crece = maxf(float(pz.p.get("crece", Respiradero3D.CRECE_DEFECTO)), 0.0)
	rp.quema_s = maxf(float(pz.p.get("quema", Respiradero3D.QUEMA_DEFECTO)), 0.0)
	rp.arde_s = maxf(float(pz.p.get("arde", Respiradero3D.ARDE_DEFECTO)), 0.1)
	cont.add_child(rp)
	pz.nodo = rp

func _crear_balsa(pz: Pieza, cont: Node) -> void:
	# 18/11: plataforma que flota cuando el agua de su casilla llega a `calado` y deriva por la `ruta` hasta el muelle (objetos/balsa_3d.gd). El cofre que lleva se le pone en `_enlazar`.
	var ba2 := Balsa3D.new()
	ba2.name = pz.id
	var ruta_b: Array = [pz.celda]
	ruta_b.append_array(pz.p.get("ruta", []))
	ba2.preparar(ruta_b, float(pz.p.get("calado", Balsa3D.CALADO_DEFECTO)), float(pz.p.get("vel", Balsa3D.VEL_DEFECTO)))
	ba2.admite_carga = bool(pz.p.get("carga", false))
	ba2.roca_tam = String(pz.p.get("roca", ""))        # 15/12 (escora): lleva una roca que la tierra hace rodar a la casilla vecina
	ba2.mundo_ref = mundo as Node
	cont.add_child(ba2)
	pz.nodo = ba2

func _crear_pnj(pz: Pieza, cont: Node) -> void:
	var hb := Habla3D.new()       # 19/12: persona que habla / papel que se lee (objetos/habla_3d.gd)
	hb.name = pz.id
	hb.preparar(pz.tipo, pz.celda, pz.p)
	cont.add_child(hb)
	pz.nodo = hb

func _crear_nido(pz: Pieza, cont: Node) -> void:
	var nd2 := Nido3D.new()
	nd2.name = pz.id
	nd2.preparar(pz.celda)
	cont.add_child(nd2)
	pz.nodo = nd2

func _crear_arbol(pz: Pieza, cont: Node) -> void:
	# F1: un árbol que se SACUDE con el golpe F (papel `sacudible` de Reactivo3D). Modelo de la maqueta (`_pieza`) o, sin él, un tronco y una copa de primitivas.
	var vis_a: Node3D = null
	var id_a: String = String(pz.p.get("modelo", "arbol_redondo"))
	if mundo is Object and (mundo as Object).has_method("_pieza"):
		vis_a = (mundo as Object).call("_pieza", id_a) as Node3D
	if vis_a == null:
		vis_a = _arbol_primitivo()
	# RF09 (14/12): `talable=si` = tres golpes de tierra lo derriban y deja tocón y tronco (objetos/arbol_talable_3d.gd). Sin la clave, el árbol de siempre.
	var ar: Reactivo3D = null
	if bool(pz.p.get("talable", false)):
		var at := ArbolTalable3D.new()
		at.nivel = nivel
		at.rebrota_s = float(pz.p.get("rebrota", ArbolTalable3D.REBROTA_S))
		if mundo != null and (mundo as Object).has_method("_al_tender_losa"):
			at.al_flotar = func(c_f: Vector2i) -> void: (mundo as Object).call("_al_tender_losa", c_f)
		if mundo is Object and (mundo as Object).has_method("_pieza"):
			at.modelos = func(id_m: String) -> Node3D: return (mundo as Object).call("_pieza", id_m) as Node3D
		if mundo is Object and (mundo as Object).has_method("_nuevo_reactivo"):
			at.fabrica_tronco = func(c_t: Vector2i, p_t: Vector3, m_t: Node3D) -> Reactivo3D:
				return (mundo as Object).call("_nuevo_reactivo", "tronco", c_t, p_t, m_t, "") as Reactivo3D
		ar = at
	else:
		ar = Reactivo3D.new()
	ar.name = pz.id
	ar.add_child(vis_a)
	var fx_a: Variant = (mundo as Object).get("_fx") if mundo is Object else null
	ar.preparar("arbol", pz.celda, "", fx_a as Vfx3D, vis_a)
	ar.position = Terreno3D.centro_de(pz.celda, Terreno3D.y_pies(pz.celda))
	cont.add_child(ar)
	Terreno3D.bloquear_celda(pz.celda)
	pz.nodo = ar

func _crear_mecanismo(pz: Pieza, cont: Node) -> void:
	# 2/12: los mecanismos de las ruinas (objetos/trampa_mecanica_ruinas.gd) como pieza: atasco por peso, golpe que rompe y la prensa que pisa.
	var mc: Node3D = MECANISMO_RUINAS.new()
	mc.name = pz.id
	mc.call("preparar", String(pz.p.get("tipo", "pinchos")), pz.celda, null, {"dir": String(pz.p.get("dir", "e")), "cada": float(pz.p.get("cada", 2.4)),
		"desfase": float(pz.p.get("desfase", 0.0)), "largo": int(pz.p.get("largo", 2)), "dura": float(pz.p.get("dura", 0.65))})
	cont.add_child(mc)
	pz.nodo = mc

func _crear_colgante(pz: Pieza, cont: Node) -> void:
	# 7/12 (decisión de Pablo): pesos colgando con cuerdas por el aire (objetos/peso_colgante_3d.gd). La reja que levanta se enlaza en `_enlazar`.
	var pc := PesoColgante3D.new()
	pc.name = pz.id
	pc.preparar(pz.celda, pz.p)
	cont.add_child(pc)
	pz.nodo = pc

func _crear_pared_hueca(pz: Pieza, cont: Node) -> void:
	var ph := ParedHuecaPulso3D.new()
	ph.name = pz.id
	ph.preparar(pz.celda, String(pz.p.get("flag", "")), mundo as Node, String(pz.p.get("mira", "")))
	cont.add_child(ph)
	pz.nodo = ph

## 1/12 · RECOLECTABLES AL AZAR: sortea el reparto de la pieza `zona_recolectables` (azar de verdad en cada carga; `RecolectablesAzar.semilla_forzada` >= 0 lo fija) y monta cada elegido con el
## camino de siempre (`_crear` de una pieza de planta), SIN registrarlo entre las piezas del mapa (`rec_azar_N` no es enlazable ni estable entre cargas). `pz.nodo` es un marcador vacío.
func _montar_recolectables_azar(pz: Pieza, cont: Node) -> void:
	var sitios: Array = []
	for c in (pz.p.get("sitios", [pz.celda]) as Array):
		var v: Vector2i = c
		if Terreno3D.hay_mundo() and (not Terreno3D.en_mapa(v) or Terreno3D.letra_de(v) == "#" or Terreno3D.letra_de(v) == " "):
			_avisar_pieza(pz, "el sitio %s no es suelo" % v)
			continue
		sitios.append(v)
	var bioma: String = String(pz.p.get("bioma", "bosque"))
	var maximo: int = int(pz.p.get("max", float(sitios.size())))
	var minimo: int = int(pz.p.get("min", float(maximo)))
	var rebrota: float = float(pz.p.get("rebrota", float(RecAzar.REBROTA)))
	var reparto: Array = RecAzar.sortear(sitios, bioma, minimo, maximo, RecAzar.nuevo_dado(pz.id))
	var marcador := Node3D.new()
	marcador.name = pz.id
	cont.add_child(marcador)
	pz.nodo = marcador
	for r in reparto:
		_azar_n += 1
		var rp := Pieza.new()
		rp.id = "%s%d" % [RecAzar.PREFIJO_ID, _azar_n]
		rp.tipo = String((r as Dictionary)["tipo"])
		rp.celda = (r as Dictionary)["celda"]
		rp.p = {"rebrota": rebrota}
		if rp.tipo == RecAzar.REBUSCA:
			rp.p["bioma"] = bioma                    # 10/12: la rebusca tira entre los restos del suelo de SU bioma
		if String((r as Dictionary)["variante"]) != "":
			rp.p["variante"] = String((r as Dictionary)["variante"])
		_crear(rp)
		if rp.nodo != null:
			_azar.append({"celda": rp.celda, "tipo": rp.tipo, "nodo": rp.nodo, "zona": pz.id})
			RecAzar.ultimo_reparto.append({"celda": rp.celda, "tipo": rp.tipo, "variante": RecAzar.variante_de(rp.tipo), "zona": pz.id})

## Lo repartido por `zona_recolectables` en esta carga: [{celda, tipo, nodo}].
func reparto_azar() -> Array:
	return _azar.duplicate()

## Lo que arde (o puede arder) en una casilla y tiene `is_lit`: un brasero, una fogata, un seto, una cuerda… `null` si no hay nada.
func _encendible_en(c: Vector2i) -> Node:
	for grupo in [Reactivo3D.GRUPO_REACTIVO, Reactivo3D.GRUPO_ARDE]:
		for n in get_tree().get_nodes_in_group(String(grupo)):
			if is_instance_valid(n) and n.get("celda") == c and n.get("is_lit") != null:
				return n
	return null

func _vano_recto(celdas: Array) -> bool:
	if celdas.size() < 2:
		return false
	var paso: Vector2i = celdas[1] - celdas[0]
	if absi(paso.x) + absi(paso.y) != 1:
		return false
	for i in range(2, celdas.size()):
		if celdas[i] - celdas[i - 1] != paso:
			return false
	return true

func _reactivo(tipo: String, c: Vector2i) -> Reactivo3D:
	for r in get_tree().get_nodes_in_group(Reactivo3D.GRUPO_REACTIVO):
		if is_instance_valid(r) and String(r.get("tipo")) == tipo and r.get("celda") == c:
			return r
	return null

## Profundidad 0 de una casilla de agua: el fondo del cajón de un canal de ruinas, o el lecho de un cauce «c».
func _fondo(c: Vector2i) -> float:
	if Terreno3D.es_canal_ruinas(c):
		return Terreno3D.fondo_canal_en(c)
	return Terreno3D.alto_agua - Terreno3D.LECHO_AGUA + float(Terreno3D.fondos_elevados.get(c, 0.0))

func _ocultar_piedra_canal(celdas: Array, cont: Node) -> void:
	var lotes: Variant = (mundo as Object).get("_lotes") if mundo is Object else null
	var lado_bloque: float = float((mundo as Object).get("BLOQUE_LOTE")) if mundo is Object and (mundo as Object).get("BLOQUE_LOTE") != null else Terreno3D.casilla * 7.0
	if not (lotes is Dictionary):
		return
	for c in celdas:
		piedras_ocultas[c] = true
	for id in ["canal_recto", "canal_codo"]:
		if not (lotes as Dictionary).has(id):
			continue
		for n in cont.get_children():
			var nombre: String = String(n.name)
			if not (n is MultiMeshInstance3D) or not nombre.begins_with("lote_%s_" % id):
				continue
			var k: PackedStringArray = nombre.trim_prefix("lote_%s_" % id).trim_suffix("_sombra").split("_")
			if k.size() != 2:
				continue
			# Las copias del trozo, en el orden en que `_construir_lotes` las puso (el mismo que el de las instancias del MultiMesh).
			var copias: Array = []
			for t in ((lotes as Dictionary)[id] as Array):
				var o: Vector3 = (t as Transform3D).origin
				if floori(o.x / lado_bloque) == int(k[0]) and floori(o.z / lado_bloque) == int(k[1]):
					copias.append(t)
			var mm: MultiMesh = (n as MultiMeshInstance3D).multimesh
			for i in range(mini(copias.size(), mm.instance_count)):
				var o2: Vector3 = (copias[i] as Transform3D).origin
				if celdas.has(Terreno3D.celda_de(o2)):
					mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), o2))

## 24/10 (tercera tanda): pone una pieza del decorado (la que da `PruebaTest2._pieza`: ya a su MEDIDA, con la base en y = 0 y centrada en x/z) en `pos`, girada `giro` grados y con la escala
## `escala` (por eje: se ajusta a un alto, un ancho o un fondo). null si no hay maqueta o falta la pieza.
func _colocar_pieza(id: String, cont: Node, nombre: String, pos: Vector3, giro: float, escala: Vector3) -> Node3D:
	if not (mundo is Object) or not (mundo as Object).has_method("_pieza"):
		return null
	var n: Node3D = (mundo as Object).call("_pieza", id) as Node3D
	if n == null:
		return null
	n.name = nombre
	n.position = pos
	n.rotation.y = deg_to_rad(giro)
	n.scale = escala
	cont.add_child(n)
	if id in ["pilar_cascada", "pilar_cascada_ancho", "musgo_colgante"]:
		_apagar_verde(n)
	return n

## 27/11: el rótulo con el id de una pieza del muestrario (Label3D que mira a la cámara, siempre visible; `grande` = el título de una categoría).
func _rotulo_muestrario(padre: Node3D, texto: String, pos: Vector3, grande: bool) -> void:
	var l := Label3D.new()
	l.text = texto
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.shaded = false
	l.font_size = 40 if grande else 24
	l.outline_size = 10
	l.pixel_size = 0.0075 if not grande else 0.0095
	l.modulate = Color(1.0, 0.82, 0.45) if grande else Color(1.0, 1.0, 1.0)
	l.outline_modulate = Color(0.0, 0.0, 0.0, 1.0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if grande else HORIZONTAL_ALIGNMENT_CENTER
	l.position = pos
	padre.add_child(l)

## 7/11: instancia `arte/piezas/<id>.tscn` tal cual (su escala y su `cuerpo` ya vienen horneados) en `pos`. Si la maqueta tiene el circulo de transparencia (`transparencia_jugador`),
## sus materiales pasan por `Ocluso3D.convertir` como los del decorado en lotes (`PruebaTest2._plantilla`); las copias son propias de esta pieza.
func _colocar_pieza_arte(id: String, cont: Node, nombre: String, pos: Vector3, giro: float, escala: Vector3) -> Node3D:
	var ps: PackedScene = load(_ruta_pieza_arte(id)) as PackedScene
	if ps == null:
		return null
	var n: Node3D = ps.instantiate() as Node3D
	if n == null:
		return null
	n.name = nombre
	n.position = pos
	n.rotation.y = deg_to_rad(giro)
	n.scale = escala
	cont.add_child(n)
	if mundo is Object and str((mundo as Object).get("estilo")) == "pantano":      # 8/11: el tinte de Paleta3D.PIEZAS (la copa del manglar) tambien en los decorados del pantano
		var tinte_p: Color = Paleta3D.tinte_de_pieza(id)
		if tinte_p != Color.WHITE:
			Paleta3D.tintar(n, tinte_p)
	if mundo is Object and bool((mundo as Object).get("transparencia_jugador")):
		for h in n.find_children("*", "MeshInstance3D", true, false):
			var mi: MeshInstance3D = h as MeshInstance3D
			if mi.mesh == null or mi.material_override != null:      # con material_override (la empalizada) la copia no se ve, y al quitar la pieza el motor da «Parameter "material" is null»
				continue
			for s in range(mi.mesh.get_surface_count()):
				var m: Material = mi.get_active_material(s)
				if m != null:
					mi.set_surface_override_material(s, Ocluso3D.convertir(m.duplicate() as Material))
	if bool(n.get_meta("bloquea", false)):
		_bloquear_huella(n)
	return n

func _cuerpo_jugadora(n: Node3D) -> void:
	var padre: Node3D = n.get_parent() as Node3D
	var gt: Transform3D = padre.global_transform if padre != null and padre.is_inside_tree() else Transform3D.IDENTITY
	var suelo: float = Terreno3D.y_pies(Terreno3D.celda_de(gt * n.position))
	var tris := PackedVector3Array()
	var tope: float = -INF
	for v in ColisionPieza._triangulos(n, Transform3D.IDENTITY):
		var w: Vector3 = gt * v
		tris.append(Vector3(w.x, w.y - suelo, w.z))
		tope = maxf(tope, w.y - suelo)
	if tope <= ColisionPieza.ALTO_MIN_SOLIDO + ColisionPieza.ALTO_TOLERANCIA:
		return
	var planta: Dictionary = ColisionPieza._planta(ColisionPieza._recortar(tris, BASE_SOLIDO, ColisionPieza.BANDA_MAX))
	var alcance: float = Terreno3D.MARGEN_HUELLA
	var paso: float = ColisionPieza.CELDA
	for trozo in ColisionPieza._componentes(planta):
		if (trozo as Array).size() * paso * paso < ColisionPieza.AREA_MIN:
			continue                                     # una ramita suelta no es un muro
		for k in (trozo as Array):
			var kc: Vector2i = k
			if (kc.x + kc.y) % 2 != 0 and (trozo as Array).size() > 8:
				continue                                 # una de cada dos (en damero): el margen del cuerpo (0,3) tapa de sobra el hueco de 0,14
			var q := Vector2((kc.x + 0.5) * paso, (kc.y + 0.5) * paso)
			# cada punto se apunta en todas las casillas desde las que el cuerpo puede tocarlo (`choca_jamba` solo mira la casilla del punto que se pregunta)
			var c0: Vector2i = Terreno3D.celda_de(Vector3(q.x - alcance, 0.0, q.y - alcance))
			var c1: Vector2i = Terreno3D.celda_de(Vector3(q.x + alcance, 0.0, q.y + alcance))
			for cy in range(c0.y, c1.y + 1):
				for cx in range(c0.x, c1.x + 1):
					var cc := Vector2i(cx, cy)
					if not Terreno3D.jambas.has(cc):
						Terreno3D.jambas[cc] = []
					(Terreno3D.jambas[cc] as Array).append(Vector3(q.x, q.y, 0.0))

## Las casillas que toca la colision de la pieza (la caja XZ de sus cascos convexos, con >= 0,3 u de solape en cada eje) quedan bloqueadas para quien camina: la solidez de los mapas de letras es por casillas
## (FuenteCasillas), no por la colision fisica, que solo ven los hechizos.
func _bloquear_huella(n: Node3D) -> void:
	# 24/11: una pieza con `huella_por_forma` (los arcos del pack Lost Cave: una forma convexa por PATA) bloquea forma a forma; con la caja de
	# todas juntas se cerraba también el paso de debajo del arco.
	var por_forma: bool = bool(n.get_meta("huella_por_forma", false))
	var ini := Vector2(INF, INF)
	var fin := Vector2(-INF, -INF)
	for h in n.find_children("*", "CollisionShape3D", true, false):
		var cs: CollisionShape3D = h as CollisionShape3D
		if cs.shape is ConvexPolygonShape3D:
			if por_forma:
				ini = Vector2(INF, INF)
				fin = Vector2(-INF, -INF)
			for p in (cs.shape as ConvexPolygonShape3D).points:
				var w: Vector3 = cs.global_transform * p
				ini = Vector2(minf(ini.x, w.x), minf(ini.y, w.z))
				fin = Vector2(maxf(fin.x, w.x), maxf(fin.y, w.z))
			if por_forma:
				_bloquear_caja(n, ini, fin)
	if por_forma or ini.x == INF:
		return
	_bloquear_caja(n, ini, fin)

## Cierra las casillas que la caja XZ [ini, fin] (m) solapa al menos 0,3 m en cada eje.
func _bloquear_caja(n: Node3D, ini: Vector2, fin: Vector2) -> void:
	var a: Vector2i = Terreno3D.celda_de(Vector3(ini.x, 0.0, ini.y))
	var b: Vector2i = Terreno3D.celda_de(Vector3(fin.x, 0.0, fin.y))
	var cas: float = Terreno3D.casilla
	for cy in range(a.y, b.y + 1):
		for cx in range(a.x, b.x + 1):
			var solape_x: float = minf(fin.x, float(cx + 1) * cas) - maxf(ini.x, float(cx) * cas)
			var solape_y: float = minf(fin.y, float(cy + 1) * cas) - maxf(ini.y, float(cy) * cas)
			if solape_x >= 0.3 and solape_y >= 0.3:
				Terreno3D.bloquear_celda(Vector2i(cx, cy), n)      # 12/11: la jugadora choca con los cascos de la pieza, no con la casilla entera
	return

func _apagar_verde(n: Node3D) -> void:
	for h in n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = h as MeshInstance3D
		if mi.mesh == null:
			continue
		for s in range(mi.mesh.get_surface_count()):
			var m: Material = mi.get_active_material(s)
			if m is StandardMaterial3D:
				var copia: StandardMaterial3D = (m as StandardMaterial3D).duplicate() as StandardMaterial3D
				copia.albedo_color = copia.albedo_color * TINTE_MUSGO
				mi.set_surface_override_material(s, copia)

func _params_agua_cortina(m: ShaderMaterial, y_labio: float, z_labio: float) -> void:
	m.set_shader_parameter("alfa_base", ALFA_BASE_CUEVA)
	m.set_shader_parameter("alfa_veta", ALFA_VETA_CUEVA)
	m.set_shader_parameter("y_labio", y_labio)
	m.set_shader_parameter("z_labio", z_labio)

## 24/10: sube el fondo del canal de las casillas del `bloque` `alto` u sobre el suelo y pone debajo un bloque de roca de cueva (la pared del foso, la misma piedra mojada que los costados de
## las charcas): una TERRAZA con el agua encima. Así la cascada cae `alto` u más al pozo y se ve desde la cámara (con un solo escalón de suelo a pozo, 1 u, la cortina medía una franja).
## Las casillas se bloquean (no se pisan: el fondo del canal queda a la altura de un nivel) y la simulación relee su suelo. Se hace UNA vez por bloque (hay un manantial por carril).
func _levantar_terraza(bloque: Array, alto: float, cont: Node, pilares: bool = false, nivel_pozo: float = 0.0) -> void:
	var nombre: String = "terraza_%d_%d" % [(bloque[0] as Vector2i).x, (bloque[0] as Vector2i).y]
	if cont.has_node(nombre):
		return
	var x0: int = 9999
	var y0: int = 9999
	var x1: int = -9999
	var y1: int = -9999
	for c in bloque:
		x0 = mini(x0, (c as Vector2i).x)
		y0 = mini(y0, (c as Vector2i).y)
		x1 = maxi(x1, (c as Vector2i).x)
		y1 = maxi(y1, (c as Vector2i).y)
		Terreno3D.elevacion_canal[c] = alto
		Terreno3D.bloquear_celda(c as Vector2i)
		if Terreno3D.agua_sim != null:
			Terreno3D.agua_sim.refrescar_casilla(c as Vector2i)
	var s: float = Terreno3D.casilla
	var esq: Vector3 = Terreno3D.centro_de(Vector2i(x0, y0), 0.0) - Vector3(s * 0.5, 0.0, s * 0.5)
	var ancho: float = float(x1 - x0 + 1) * s
	var fondo: float = float(y1 - y0 + 1) * s - 0.03          # 3 cm menos al sur: la cortina cae por delante de la cara de roca, no dentro
	var y_base: float = Terreno3D.alto_suelo - 0.1
	var y_tope: float = Terreno3D.alto_suelo + alto + Terreno3D.FONDO_CANAL - 0.02     # un pelo bajo el fondo del canal: la lámina de agua se apoya en la roca
	var caja := BoxMesh.new()
	caja.size = Vector3(ancho, y_tope - y_base, fondo)
	var bloque_roca := MeshInstance3D.new()
	bloque_roca.name = nombre
	bloque_roca.mesh = caja
	bloque_roca.position = esq + Vector3(ancho * 0.5, (y_base + y_tope) * 0.5, fondo * 0.5)
	var mat: StandardMaterial3D = null
	if mundo is Object and (mundo as Object).has_method("_mat_triplanar"):
		mat = (mundo as Object).call("_mat_triplanar", "res://arte/suelo_meshy/pared_foso_cueva.png", Color(0.3, 0.33, 0.4)) as StandardMaterial3D
	if mat != null:
		mat.uv1_scale = Vector3(1.0, 2.0, 1.0) / (s * 2.0)          # la textura es 2:1: se estira en vertical para que las piedras no salgan alargadas (como el costado de las charcas)
		mat.albedo_color = mat.albedo_color * 2.6                    # y se aclara: con la luz de la cueva se perdía en negro
	else:
		mat = StandardMaterial3D.new()
		mat.albedo_color = Color(0.3, 0.33, 0.4)
	bloque_roca.material_override = mat
	cont.add_child(bloque_roca)
	# Segunda pasada (24/10, Pablo: «varias cortinas entre pilares de roca, espuma blanca fuerte al pie, sin el bloque azul plano de arriba»). Con `pilares`, cada tercio de casilla cuyo número de
	# columna es múltiplo de 4 es un PILAR (ver `_forma_cortinas`: la simulación lo cierra) y las columnas entre dos pilares son una CORTINA de una casilla. Arriba ya no hay una tapa azul opaca: cada
	# cortina trae una lámina fina de agua (casi transparente donde no hay veta, así se ve la roca del canal) con vetas que corren hacia el labio.
	# La «pastilla» clara sobre la espuma (3.ª pasada): es el borde de la superficie inclinada de la caída que el renderizador de agua deja pasar (descarta solo lo que cae ≥ 0,45) cuando la
	# cortina es tan alta; en esta terraza se descarta todo lo que tenga algo de caída (> 0: la «pastilla» es una superficie casi plana, apenas inclinada, que `caida` valora poco), y solo en esta instancia del renderizador (los ríos y cascadas del Bosque conservan el 0,45).
	for n in (mundo as Node).find_children("*", "MeshInstance3D", true, false):
		if n.get_script() != null and String((n.get_script() as Script).resource_path).ends_with("agua_render_3d.gd"):
			n.call("ajustar", "caida_descarte", 0.0)
			n.call("ajustar_cortina", "labio_fuerza", 0.0)      # 5.ª pasada: sin el aclarado del labio, la cortina sigue a la lámina de la cornisa sin franja clara
			n.call("ajustar_cortina", "alfa_base", ALFA_BASE_CUEVA)      # 7.ª: más opaca (se veía la junta entre la roca de la terraza y la pared del pozo a través del agua); la lámina de la cornisa usa la misma
			n.call("ajustar_cortina", "alfa_veta", ALFA_VETA_CUEVA)
			n.call("ajustar_cortina", "fundido_alto", ALTO_DELANTAL)
			n.call("ajustar_cortina", "fundido_y", y_tope + 0.03)   # 6.ª: y sin borde superior: la cortina aparece en el 6 % de arriba (≈ 0,12 u) mientras el delantal de la lámina se apaga: un cruce, no una suma
	var tercio: float = s / 3.0
	var n_col: int = (x1 - x0 + 1) * 3
	var lip_z: float = esq.z + fondo + 0.03
	var y_agua_pozo: float = Terreno3D.fondo_cauce() + nivel_pozo + 0.02
	var sh_film := Shader.new()
	sh_film.code = CODIGO_TAPA_TERRAZA
	var sh_espuma := Shader.new()
	sh_espuma.code = CODIGO_ESPUMA_PIE
	var mat_roca: Material = mat
	var cortinas: Array = []                        # [x_ini, ancho] de cada cortina, en x de mundo
	if pilares:
		var k: int = 0
		while k < n_col:
			if k % 4 == 0:
				# Pilares: las piezas de la tercera tanda (hoja F1; antes eran cajas). `pilar_cascada` en el centro (se escala a una columna de agua, 0,77 u) y `pilar_cascada_ancho` en los flancos
				# (1,15 u: la mitad pegada a la cortina, el resto asoma hacia la pared del canal o hacia la sala). Cada una con un giro y una escala algo distintos para que no se repitan.
				var flanco_o: bool = k == 0
				var flanco_e: bool = k == n_col - 1
				var id_p: String = "pilar_cascada_ancho" if (flanco_o or flanco_e) else "pilar_cascada"
				var ancho_p: float = 1.15 if (flanco_o or flanco_e) else tercio * 1.08
				var nat_x: float = 1.749 if (flanco_o or flanco_e) else 1.049        # medidas del modelo ya a su MEDIDA (diag de 24/10)
				var nat_z: float = 2.051 if (flanco_o or flanco_e) else 1.343
				var largo_p: float = 1.65
				var cx: float = esq.x + (float(k) + 0.5) * tercio
				if flanco_o:
					cx = esq.x + tercio - ancho_p * 0.5
				elif flanco_e:
					cx = esq.x + ancho - tercio + ancho_p * 0.5
				var vari: float = float((k * 37) % 7 - 3) * 0.012
				var pilar: Node3D = _colocar_pieza(id_p, cont, "%s_pilar_%d" % [nombre, k / 4],
					Vector3(cx, y_base, lip_z + 0.09 - largo_p * 0.5), float((k * 53) % 9 - 4), Vector3(ancho_p / nat_x, 1.0 + vari, largo_p / nat_z))
				if pilar == null:
					# Sin la pieza (otra biblioteca, pruebas sin maqueta): la caja de siempre.
					var cajap := MeshInstance3D.new()
					cajap.name = "%s_pilar_%d" % [nombre, k / 4]
					var cp := BoxMesh.new()
					var alto_pilar: float = (y_tope - y_base) + PILAR_SOBRE_TERRAZA
					cp.size = Vector3(tercio, alto_pilar, largo_p)
					cajap.mesh = cp
					cajap.material_override = mat_roca
					cajap.position = Vector3(esq.x + (float(k) + 0.5) * tercio, y_base + alto_pilar * 0.5, lip_z + 0.09 - largo_p * 0.5)
					cont.add_child(cajap)
				else:
					# El musgo que cuelga por delante de la cabeza del pilar (`musgo_colgante`), sin tapar el agua: queda en la cara frontal del pilar, por encima de la cortina.
					_colocar_pieza("musgo_colgante", cont, "%s_musgo_%d" % [nombre, k / 4], Vector3(cx, y_base + 3.1 - 0.80, lip_z + 0.10), float((k * 29) % 11 - 5),
						Vector3(minf(ancho_p, 0.95) / 0.7526, 1.0, 0.45))
					# Las rocas que asoman del agua al pie de cada pilar (`rocas_salpicadura`): en el pozo, a ~1 u de la caída, fuera del grueso de la espuma.
					_colocar_pieza("rocas_salpicadura", cont, "%s_rocas_%d" % [nombre, k / 4], Vector3(cx + float((k * 13) % 5 - 2) * 0.08, y_agua_pozo - 0.30, lip_z + 1.0 + float(k % 3) * 0.12),
						float((k * 71) % 360), Vector3.ONE * (0.9 + float((k * 17) % 5) * 0.06))
				k += 1
			else:
				var k0: int = k
				while k < n_col and k % 4 != 0:
					k += 1
				cortinas.append([esq.x + float(k0) * tercio, float(k - k0) * tercio])
	else:
		cortinas.append([esq.x, ancho])
	var i_c: int = 0
	for ct in cortinas:
		var x_ini: float = ct[0]
		var an: float = ct[1]
		var xc: float = x_ini + an * 0.5
		var film := MeshInstance3D.new()
		film.name = "%s_agua_%d" % [nombre, i_c]
		var pl := PlaneMesh.new()
		# 4.ª pasada (Pablo: «¿qué es la línea negra entre la cascada?»): la lámina acababa en el borde de la roca (lip_z − 0,06) y la cortina vertical empieza en lip_z: entre las dos asomaba la
		# roca oscura del canto de la cornisa. La lámina llega ahora hasta pasado el plano de la cortina (+0,04) y las dos se solapan.
		var largo_film: float = (lip_z + 0.055) - esq.z           # hasta donde cuelga el delantal (lip_z + 0,055): sin hueco ni solape
		pl.size = Vector2(an, largo_film)
		film.mesh = pl
		film.position = Vector3(xc, y_tope + 0.03, esq.z + largo_film * 0.5)
		var m_film := ShaderMaterial.new()
		m_film.shader = sh_film
		for mm in [m_film]:
			_params_agua_cortina(mm as ShaderMaterial, y_tope + 0.03, lip_z + 0.055)
		film.material_override = m_film
		film.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cont.add_child(film)
		# Un delantal vertical de la misma agua (0,16 u) que cae por el canto de la roca justo bajo el labio: tapa la grieta oscura del canto, que se veía como un hilo negro en la unión.
		var delantal := MeshInstance3D.new()
		delantal.name = "%s_delantal_%d" % [nombre, i_c]
		var qd := QuadMesh.new()
		qd.size = Vector2(an, ALTO_DELANTAL)
		delantal.mesh = qd
		delantal.position = Vector3(xc, y_tope + 0.03 - ALTO_DELANTAL * 0.5, lip_z + 0.055)
		var m_delantal := ShaderMaterial.new()
		m_delantal.shader = sh_film
		_params_agua_cortina(m_delantal, y_tope + 0.03, lip_z + 0.055)
		m_delantal.set_shader_parameter("delantal", 1.0)
		delantal.material_override = m_delantal
		delantal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cont.add_child(delantal)
		# La ESPUMA al pie: una franja blanca opaca y burbujeante pegada a la cortina, con aros que se abren por el pozo, y un surtidor de salpicaduras.
		var esp := MeshInstance3D.new()
		esp.name = "%s_espuma_%d" % [nombre, i_c]
		var pe := PlaneMesh.new()
		pe.size = Vector2(an + 0.5, ESPUMA_LARGO + ESPUMA_ATRAS)
		esp.mesh = pe
		esp.position = Vector3(xc, y_agua_pozo + ESPUMA_SOBRE, lip_z + ESPUMA_LARGO * 0.5 - ESPUMA_ATRAS * 0.5)
		var m_esp := ShaderMaterial.new()
		m_esp.shader = sh_espuma
		m_esp.render_priority = 2
		esp.material_override = m_esp
		esp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cont.add_child(esp)
		var chorro := CPUParticles3D.new()
		chorro.name = "%s_salpicaduras_%d" % [nombre, i_c]
		chorro.position = Vector3(xc, y_agua_pozo + 0.05, lip_z + 0.15)
		chorro.amount = 36
		chorro.lifetime = 0.9
		chorro.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		chorro.emission_box_extents = Vector3(an * 0.45, 0.04, 0.12)
		chorro.direction = Vector3(0.0, 1.0, 0.7)
		chorro.spread = 32.0
		chorro.initial_velocity_min = 1.8
		chorro.initial_velocity_max = 3.4
		chorro.gravity = Vector3(0.0, -9.0, 0.0)
		chorro.scale_amount_min = 0.5
		chorro.scale_amount_max = 1.5
		var esf := SphereMesh.new()
		esf.radius = 0.07
		esf.height = 0.14
		esf.radial_segments = 8
		esf.rings = 4
		var m_gota := StandardMaterial3D.new()
		m_gota.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m_gota.albedo_color = Color(0.92, 0.98, 1.0)
		esf.material = m_gota
		chorro.mesh = esf
		chorro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cont.add_child(chorro)
		# El borde de la cornisa por donde rebosa el agua (`labio_cascada`, una casilla de largo): una losa baja pegada al canto, con su cara de arriba justo por debajo de la lámina de agua
		# (que pasa por encima) y su frente a ras del plano de la cortina: no tapa el agua, solo le da una piedra gastada debajo.
		_colocar_pieza("labio_cascada", cont, "%s_labio_%d" % [nombre, i_c], Vector3(xc, y_tope + 0.012 - 0.34, lip_z - 0.02 - 0.28), float(i_c) * 180.0,
			Vector3(an / 2.3, 0.34, 0.56 / 2.194))
		i_c += 1
	# Los helechos (`helechos_cueva`) en los bordes del pozo: uno en el borde este (junto al suelo de la sala) y otro en el sur, sobre el suelo, y nunca dentro del agua.
	var y_suelo: float = Terreno3D.alto_suelo - 0.02
	_colocar_pieza("helechos_cueva", cont, "%s_helecho_0" % nombre, Vector3(esq.x + ancho + 0.28, y_suelo, lip_z + 0.9), 20.0, Vector3.ONE * 1.1)
	_colocar_pieza("helechos_cueva", cont, "%s_helecho_1" % nombre, Vector3(esq.x + ancho * 0.3, y_suelo, lip_z + 2.0 * s + 0.35), 200.0, Vector3.ONE * 0.9)

## Segunda pasada (24/10): como `_forma_ancha` pero con PILARES. En el ancho del `bloque` (3 trocitos por casilla) quedan cerrados los trocitos cuya columna es múltiplo de 4 (columna 0 = el
## primer tercio de la primera casilla): con 3 casillas son 9 columnas, pilares en 0, 4 y 8 y dos cortinas de una casilla (columnas 1-3 y 5-7). La profundidad (norte-sur) queda toda abierta.
func _forma_cortinas(bloque: Array) -> void:
	var sim: AguaSim3D = Terreno3D.agua_sim
	if sim == null or bloque.is_empty():
		return
	var x0: int = 9999
	for c in bloque:
		x0 = mini(x0, (c as Vector2i).x)
	for c in bloque:
		var abiertos: Array = []
		for sx in range(3):
			if (((c as Vector2i).x - x0) * 3 + sx) % 4 != 0:
				for sy in range(3):
					abiertos.append(Vector2i(sx, sy))
		sim.abrir_trocitos(c as Vector2i, abiertos, false)

## 24/10: un canal de ruinas es ESTRECHO para la simulación (un carril central de un tercio de casilla: el cajón de la pieza), y una cortina de un tercio de casilla no se ve
## desde la cámara. Aquí las casillas del `bloque` forman UNA lámina ancha: cada una abre sus 9 trocitos salvo por el lado donde linda con suelo pisable (ahí queda cerrado el tercio del
## borde: el agua no se sale a la sala). Se abre a su vecina del bloque, al muro de detrás (norte: ahí nace) y a una cuenca `c` (sur: la caída).
func _forma_ancha(bloque: Array) -> void:
	var sim: AguaSim3D = Terreno3D.agua_sim
	if sim == null:
		return
	for c in bloque:
		var abre: Dictionary = {}
		for d in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0)]:
			var n: Vector2i = (c as Vector2i) + (d as Vector2i)
			var letra: String = Terreno3D.letra_de(n)
			abre[d] = bloque.has(n) or (d == Vector2i(0, -1) and letra == "#") or (d == Vector2i(0, 1) and letra == "c")
		var lados: Array = []
		for d in abre:
			if abre[d]:
				lados.append(d)
		for dx in [-1, 1]:
			for dy in [-1, 1]:
				if abre[Vector2i(dx, 0)] and abre[Vector2i(0, dy)]:
					lados.append(Vector2i(dx, dy))
		sim.abrir_solo(c as Vector2i, lados, false)

## 26/11 (`cuenca bordes=si`): la cuenca es un RECIPIENTE de verdad. Sus fronteras hacia las casillas vecinas que no son de la cuenca y no llevan agua (tierra, suelo firme, muros)
## se bloquean con `AguaSim3D.pared_entre`: antes un hueco 1×1 rebosaba en cuanto su nivel pasaba el suelo de al lado y un canal se desbordaba por los lados. Siguen abiertas las
## vecinas que son cauce (`c`, canal), un `~`, una cuenca ya abierta (y por tanto las compuertas, que van sobre c) o que ya tienen agua.
func _poner_bordes(celdas: Array) -> void:
	var sim: AguaSim3D = Terreno3D.agua_sim
	for c in celdas:
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = (c as Vector2i) + (d as Vector2i)
			if celdas.has(n):
				continue
			var con_agua: bool = Terreno3D.hay_mundo() and Terreno3D.en_mapa(n) and (Terreno3D.es_cauce_seco(n) or Terreno3D.letra_de(n) == "~")
			if Terreno3D.cauces_abiertos.has(n) or sim.profundidad_casilla(n) > 0.0:
				con_agua = true
			if not con_agua:
				sim.pared_entre(c as Vector2i, d as Vector2i, true)

# ---- 25/12/2026: las tres salas nuevas de Gondemunde ----
const CALDERA_RUEDA: GDScript = preload("res://objetos/caldera_rueda_3d.gd")
const BRASAS_SUELO: GDScript = preload("res://objetos/brasas_suelo_3d.gd")
const PASARELA_RAICES: GDScript = preload("res://objetos/pasarela_raices_3d.gd")
const LENGUA: GDScript = preload("res://objetos/lengua_cerrojo_3d.gd")
const TABLAZON: GDScript = preload("res://objetos/tablazon_3d.gd")
const GUILLOTINA: GDScript = preload("res://objetos/guillotina_3d.gd")

## 25/12: el cerrojo de una reja. La barra apunta hacia la pieza `reja` (obligatoria).
func _crear_lengua(pz: Pieza, cont: Node) -> void:
	var reja: Pieza = _piezas.get(String(pz.p.get("reja", "")), null)
	if reja == null or not (reja.tipo == "puerta" or reja.tipo == "compuerta"):
		_avisar_pieza(pz, "la lengua necesita reja=<id de una puerta o compuerta>")
		return
	var le: Area3D = LENGUA.new()
	le.name = pz.id
	le.call("preparar", pz.celda, pz.p, reja.celda)
	cont.add_child(le)
	pz.nodo = le

func _crear_brasas(pz: Pieza, cont: Node) -> void:
	var br: Node3D = BRASAS_SUELO.new()
	br.name = pz.id
	br.call("preparar", pz.p.get("celdas", [pz.celda]))
	cont.add_child(br)
	pz.nodo = br

func _crear_pasarela_raices(pz: Pieza, cont: Node) -> void:
	var pr: Node3D = PASARELA_RAICES.new()
	pr.name = pz.id
	pr.call("preparar", pz.p.get("celdas", [pz.celda]), pz.p.get("raices", []), String(pz.p.get("flag", "")))
	cont.add_child(pr)
	pz.nodo = pr

## Atrezo de `arte/gondemunde` (sin escalar; no bloquea). Sin el modelo, una caja del mismo tamaño.
const _CAJAS_GO: Dictionary = {"go_perol": Vector3(1.0, 0.8, 1.0), "go_colgador_peroles": Vector3(1.6, 1.4, 0.35), "go_cajon_lena": Vector3(1.15, 0.58, 0.8), "go_horno_roto": Vector3(1.6, 1.8, 1.0)}

func _crear_adorno_go(pz: Pieza, cont: Node) -> void:
	var nombre: String = String(pz.p.get("modelo", "go_perol"))
	if nombre == "escalones":
		_crear_escalones(pz, cont)
		return
	var ruta: String = "res://arte/%s/%s.glb" % ["gondemunde" if nombre.begins_with("go_") else "bosque03", nombre]
	var nodo_a: Node3D = (load(ruta) as PackedScene).instantiate() as Node3D if ResourceLoader.exists(ruta) else null
	if nodo_a == null:
		nodo_a = Node3D.new()
		var caja := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = _CAJAS_GO.get(nombre, Vector3(0.3, 1.6, 0.3))
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.42, 0.28, 0.18)
		bm.material = mat
		caja.mesh = bm
		caja.position = Vector3(0.0, bm.size.y * 0.5, 0.0)
		nodo_a.add_child(caja)
	nodo_a.name = pz.id
	nodo_a.position = Terreno3D.centro_de(pz.celda, Terreno3D.y_pies(pz.celda)) + Vector3(float(pz.p.get("dx", 0.0)), 0.0, float(pz.p.get("dz", 0.0)))
	nodo_a.rotation_degrees.y = float(pz.p.get("giro", 0.0))
	if bool(pz.p.get("luz", false)):            # 25/12: el farol que deja ver un mecanismo de noche (sin sombra: barata)
		var foco := OmniLight3D.new()
		foco.light_color = Color(1.0, 0.72, 0.42)
		foco.light_energy = 3.4
		foco.omni_range = 9.0
		foco.omni_attenuation = 1.1
		foco.shadow_enabled = false
		foco.position = Vector3(0.0, 1.9, 0.0)
		nodo_a.add_child(foco)
		var poste := StaticBody3D.new()          # el poste no se atraviesa; la casilla queda libre para las bolas
		poste.collision_layer = Lanzador3D.CAPA_SOLIDO
		poste.collision_mask = 0
		var forma := CollisionShape3D.new()
		var cil := CylinderShape3D.new()
		cil.radius = 0.16
		cil.height = 1.6
		forma.shape = cil
		forma.position.y = 0.8
		poste.add_child(forma)
		nodo_a.add_child(poste)
	cont.add_child(nodo_a)
	pz.nodo = nodo_a

## La boca de una escalera entre plantas (la lleva `escaleras_planta.gd`): cuatro peldaños de 1,6 × 0,06 × 0,4 u, cada uno más oscuro, y dos zancas. No bloquea.
func _crear_escalones(pz: Pieza, cont: Node) -> void:
	var ruta_e: String = "res://arte/gondemunde/go_escalones.glb"       # 25/12: la boca de escalera de cantería (antes, cajas)
	if ResourceLoader.exists(ruta_e):
		var ne: Node3D = (load(ruta_e) as PackedScene).instantiate() as Node3D
		ne.name = pz.id
		ne.position = Terreno3D.centro_de(pz.celda, Terreno3D.y_pies(pz.celda))
		ne.rotation_degrees.y = float(pz.p.get("giro", 0.0))
		cont.add_child(ne)
		pz.nodo = ne
		return
	var raiz := Node3D.new()
	raiz.name = pz.id
	for k in range(4):
		var t := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.6, 0.06, 0.4)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.46, 0.43, 0.38).darkened(0.22 * float(k))
		bm.material = mat
		t.mesh = bm
		t.position = Vector3(0.0, 0.035, 0.75 - 0.5 * float(k))
		raiz.add_child(t)
	for x in [-0.9, 0.9]:
		var z := MeshInstance3D.new()
		var bz := BoxMesh.new()
		bz.size = Vector3(0.18, 0.3, 2.0)
		var mz := StandardMaterial3D.new()
		mz.albedo_color = Color(0.33, 0.33, 0.31)
		bz.material = mz
		z.mesh = bz
		z.position = Vector3(x, 0.15, 0.0)
		raiz.add_child(z)
	raiz.position = Terreno3D.centro_de(pz.celda, Terreno3D.y_pies(pz.celda))
	cont.add_child(raiz)
	pz.nodo = raiz
