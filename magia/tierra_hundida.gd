class_name TierraHundida
extends Node3D

## 19/12/2026 (Pablo, tanda `docs/conceptos/tierra_identidad`, lámina 0 aceptada): LA TIERRA SE HUNDE EN EL AGUA. La tierra pesa: tiende camino sobre el vacío, pero
## sobre el agua no deja paso (ni en agua poco honda). Cruzar el agua queda para el hielo. Esta pieza es el «no» VISIBLE: la tierra cae al agua, se hunde entre
## burbujas y deja una mancha turbia que se va, con su salpicadura, su sonido y el aviso del libro. La llaman todas las formas de la tierra:
##   · la piedra que levita, al caer sobre agua (`PiedraTierra._romper`);
##   · el muro / bloque de tierra, en cada casilla de agua de su huella (`HechizoVivo._materia_solido`);
##   · el tramo de losas (tierra + suelo + flecha), en la primera casilla de agua (`GlifoSuelo.paso_tramo`, caso `CASO_HUNDE`);
##   · las rocas que el haz de púas empuja al agua (`BloqueEmpujable3D.hundirse_en_agua`), que vuelven a su sitio como con la lava;
##   · la losa que te lleva, si entra en el agua (`LosaMontada._hundir`), y la columna agrietada que cae al agua (`MuroAgrietado3D._hundir_en_agua`).
## La excepción de las pozas de la Coca (`Lanzador3D.pozas_tapables`) no pasa por aquí: sigue igual hasta que Pablo decida (pregunta en «Decide Pablo»).
## No cambia el terreno. 20/12/2026 (F6, lámina 9 «La tierra no cruza el agua: la sube»): la tierra hundida DESPLAZA el agua: cada pieza echa `DESPLAZA_U3` u³ en la
## simulación (`AguaSim3D.anadir`) en su casilla, así que en un estanque cerrado el nivel SUBE y puede rebosar a un canal más alto. Todas las formas de tierra echan lo mismo
## (como en las placas, cada carga de tierra cuenta 1). Las rocas empujadas NO (vuelven a su sitio: darían agua sin fin): `desplaza = false`.

const AVISO: String = "La tierra se deshace en el agua: el agua pide hielo"
const AVISO_CADA_S: float = 1.5                 ## un muro de 3 casillas sobre el agua avisa una vez, no tres
const BAJA_U: float = 1.3                       ## cuánto baja la pieza bajo la superficie antes de desaparecer
const T_HUNDE: float = 0.9                      ## s que tarda en hundirse
const T_MANCHA: float = 2.6                     ## s que tarda en irse la mancha turbia
const COLOR_MANCHA := Color(0.42, 0.33, 0.22, 0.55)
const COLOR_GOTAS := Color(0.62, 0.55, 0.44, 0.9)   ## salpicadura con algo de barro: se ve que lo que cayó era tierra

static var hundidas: int = 0                    ## cuántas piezas de tierra se han hundido (las pruebas lo miran)
static var ultimo_aviso_ms: int = -100000
const DESPLAZA_U3: float = 3.0                  ## u³ de agua que desplaza cada pieza de tierra hundida (F6). Exagerado a propósito: el volumen real de una losa (≈1 u³) no se vería
static var desplazado: float = 0.0              ## u³ echados en total (pruebas)

var _visual: MeshInstance3D = null


## Hunde en la casilla `c` una pieza de tierra de `tam_u` de lado (`forma`: "losa" o "roca"). Devuelve el nodo (se borra solo). `lanz` puede ser null (solo dibujo).
## `desplaza` (F6): echa DESPLAZA_U3 de agua en la simulación (sube el nivel); false para lo que vuelve a su sitio (las rocas empujadas).
static func hundir(lanz: Lanzador3D, c: Vector2i, tam_u: float = 0.9, forma: String = "losa", avisar: bool = true, desplaza: bool = true) -> TierraHundida:
	hundidas += 1
	if desplaza and Terreno3D.en_mapa(c) and Terreno3D.agua_sim != null:
		Terreno3D.agua_sim.anadir(Terreno3D.centro_de(c, 0.0), DESPLAZA_U3, Terreno3D.casilla * 0.5)
		desplazado += DESPLAZA_U3
	var sup: float = Terreno3D.superficie_agua(c) if Terreno3D.en_mapa(c) else 0.0
	var en: Vector3 = Terreno3D.centro_de(c, sup)
	PlayLog.event("tierra_hundida", {"celda": [c.x, c.y], "forma": forma})
	if lanz != null and is_instance_valid(lanz) and avisar:
		var ahora: int = Time.get_ticks_msec()
		if ahora - ultimo_aviso_ms >= int(AVISO_CADA_S * 1000.0):
			ultimo_aviso_ms = ahora
			lanz.feedback_text = AVISO
			lanz.avisar(AVISO, Lanzador3D.COLOR_AVISO_NO)
	var mundo: Node = lanz.mundo if (lanz != null and is_instance_valid(lanz)) else null
	if mundo == null or not is_instance_valid(mundo) or not (mundo is Node3D):
		return null
	var t := TierraHundida.new()
	t.name = "TierraHundida"
	mundo.add_child(t)
	t.global_position = en
	t._montar(tam_u, forma)
	if forma == "losa":
		GlifoSueloVfx.anillo_losa(mundo, en, Terreno3D.casilla)      # sale como la de la sima…
		var m3: Node3D = mundo as Node3D
		t.get_tree().create_timer(GlifoSuelo.TRAMO_EMERGE_S + T_SOSTIENE).timeout.connect(func() -> void:
			if is_instance_valid(m3):
				VfxPuzle3D.salpicadura(m3, en + Vector3(0.0, 0.05, 0.0), 0.5, COLOR_GOTAS))   # …y el agua la deshace
		Sfx.play(t, "salpicadura")
		return t
	VfxPuzle3D.salpicadura(mundo as Node3D, en + Vector3(0.0, 0.05, 0.0), 0.8, COLOR_GOTAS)
	VfxPuzle3D.burbujas(mundo as Node3D, en - Vector3(0.0, 0.15, 0.0), 0.35, false)
	Sfx.play(t, "salpicadura")
	return t


## 19/12/2026 · veredicto de Pablo tras jugar F1 («Haría que se generara la misma plataforma pero que se desvaneciera»): las LOSAS (tramo, muro, piedra) ya no se hunden: sale
## la MISMA losa que sobre la sima (`TierraToy.MALLA_PLATAFORMA`, su material, su altura y su emersión) y, sin llegar a pisarse, se DESVANECE. Las rocas empujadas siguen hundiéndose.
const T_SOSTIENE: float = 0.35                  ## s que se ve entera antes de empezar a desvanecerse
const T_DESVANECE: float = 0.9                  ## s que tarda en desvanecerse


func _montar_losa() -> void:
	var cas: float = Terreno3D.casilla
	var alto: float = Lanzador3D.ALTO_LOSA_SUELO
	var malla: Mesh = TierraToy.malla_roca(TierraToy.MALLA_PLATAFORMA)
	_visual = MeshInstance3D.new()
	_visual.name = "Losa"
	_visual.mesh = malla
	_visual.material_override = TierraToy.material_plataforma()
	_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if malla != null:
		_visual.transform = TierraToy.asentar(malla, Basis.IDENTITY, cas, alto, cas, Vector3(0.0, -alto, 0.0))
	add_child(_visual)
	var y_fin: float = _visual.position.y + alto
	var tw: Tween = create_tween()
	tw.tween_property(_visual, "position:y", y_fin, GlifoSuelo.TRAMO_EMERGE_S).set_ease(Tween.EASE_OUT)
	tw.tween_interval(T_SOSTIENE)
	tw.tween_property(_visual, "transparency", 1.0, T_DESVANECE).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_visual, "position:y", y_fin - alto * 0.6, T_DESVANECE).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)


func _montar(tam_u: float, forma: String) -> void:
	if forma == "losa":
		_montar_losa()
		return
	_visual = MeshInstance3D.new()
	_visual.name = "Pieza"
	var m: Mesh = TierraToy.malla_roca(TierraToy.MALLA_BOLA if forma == "roca" else TierraToy.MALLA_LOSA)
	_visual.mesh = m
	_visual.material_override = TierraToy.material_roca()
	var a: AABB = m.get_aabb() if m != null else AABB(Vector3.ZERO, Vector3.ONE)
	var esc: float = tam_u / maxf(maxf(a.size.x, maxf(a.size.y, a.size.z)), 0.001)
	if m != null:
		_visual.transform = TierraToy.centrar(m, Basis.from_scale(Vector3.ONE * esc), Vector3(0.0, tam_u * 0.25, 0.0))
	add_child(_visual)
	var mancha := MeshInstance3D.new()
	mancha.name = "Mancha"
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * Terreno3D.casilla * 0.9
	mancha.mesh = q
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = COLOR_MANCHA
	mancha.material_override = mat
	mancha.position.y = 0.03
	add_child(mancha)
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(_visual, "position:y", _visual.position.y - BAJA_U, T_HUNDE).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(_visual, "rotation:z", 0.35, T_HUNDE)
	tw.tween_property(mancha, "scale", Vector3.ONE * 1.6, T_MANCHA)
	tw.tween_property(mat, "albedo_color:a", 0.0, T_MANCHA).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(queue_free)
	var tw2: Tween = create_tween()
	tw2.tween_interval(T_HUNDE)
	tw2.tween_callback(func(): if is_instance_valid(_visual): _visual.visible = false)
