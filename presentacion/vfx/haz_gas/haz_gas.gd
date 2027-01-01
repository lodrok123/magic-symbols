class_name HazGas
extends Node3D

## PORT FIEL A GODOT 4.7 de la demo de gas de three.js «Force Field VFX» — https://github.com/lejrimostfa/force-field-vfx-threejs
## (MIT, Copyright (c) 2026 lejrimostfa; aviso completo en presentacion/vfx/haz_gas/LICENSE_force_field_vfx.txt). PRUEBA AISLADA del lab: no toca el juego.
## Este nodo es src/main.js + src/render/stage.js + figures.js + hud.js + config.js: monta la escena de la demo (suelo y acantilado de roca iluminados SOLO por los
## campos de luz del gas, escudo, siluetas, lámpara azul), el bucle (un paso de 1/60 s por fotograma), la cámara (la de la demo, su órbita automática, o la del juego),
## los ocho mandos en pantalla y las teclas. La simulación es HazGasSolver (compute), el volumen HazGasRaymarch (CompositorEffect).
##
## Coordenadas: las del DOMINIO son las de la demo (1 unidad = 1 m de la demo, caja x -12..12, y 0..12, z -6..6). El nodo puede ir escalado y girado en el mundo
## (vista «juego»: la boquilla en la mano de la jugadora del lab); todo lo que dibuja recibe mundo_a_dominio.
## Lo abre el LabVfxComparativa3D con Mayús+F12 (esfera → muro → nada). Teclas dentro: ver AYUDA.

const AYUDA: String = "arrastrar: orbitar · rueda: zoom · ESPACIO chorro sí/no · C cámara (demo / órbita automática / juego) · U/J largo · I/K alto · O/L ancho · E escala (haz básico / máximo) · B obstáculo (esfera / caja / nada) · N/M su tamaño · V/F su distancia · Z elemento siguiente (fuego → agua → rayo → viento; hielo, magma y tierra salen con el gas de fuego) · AvPág/RePág reacción del choque · Tab identidad sí/no · 1-4 calidad · R dibujo TOON / realista · Y paleta (pablo / demo) · T filtro temporal · P pausa · G (rayo) un solo destello · Mayús+F12 salir"
const DT: float = HazGasSolver.DT
## config.js TUNABLES: [nombre en params, etiqueta, máximo]
const MANDOS: Array = [["wind", "Viento", 30.0], ["push", "Empuje tras el choque", 30.0], ["turbulence", "Turbulencia", 150.0], ["confine", "Remolinos", 80.0],
	["subgrid", "Desgarro fino", 20.0], ["viscosity", "Viscosidad", 0.3], ["thickness", "Espesor del humo", 4.0], ["sootYield", "Humo del fuego", 4.0]]
## Muro del lab como obstáculo (caja): misma cara delantera que la piel de la esfera de la demo (x = -0,1), 1 m de grueso, 4,8 de alto, 4,4 de ancho.
const MURO_C: Vector3 = Vector3(-0.6, 2.4, 0.0)
const MURO_H: Vector3 = Vector3(0.5, 2.4, 2.2)
const VISTAS: PackedStringArray = ["demo", "orbita", "juego", "lateral"]          ## «lateral»: el dominio a escala de juego (como «juego») visto de lado con la cámara propia
const ESCALA_JUEGO: float = 0.35              ## vista «juego» con la configuración EXACTA de la demo: metros del lab por unidad de la demo

## Dominio y obstáculo de ESTA instancia (los de la demo, o los que deriva derivar_haz en el modo procedural).
var mundo_lo: Vector3 = HazGasSolver.WORLD_MIN
var mundo_tam: Vector3 = HazGasSolver.WORLD_SIZE
var muro_c: Vector3 = MURO_C
var muro_h: Vector3 = MURO_H
var escala_masa: float = 1.0                ## M (ver gas_comun.glslinc ESC_M): 1 = la demo
## 26/12 (REACTIVIDAD ACOTADA): cuánto reacciona el choque, de 0 a 1 (gas_comun.glslinc REAC). 1 = la reacción de siempre (el lab y la demo). En el juego la pone
## HazGasJuego (reaccion_de: objeto golpeado × intensidad del hechizo). Es un uniforme: se puede cambiar con el gas vivo, sin rehacer nada. `cfg["reaccion"]` lo fija al nacer.
var reaccion: float = 1.0
## 26/12 (tamaño del objeto): alcance en METROS de la masa del choque alrededor del punto de contacto (gas_comun.glslinc REAC_OBJ); 0 = sin límite (un muro,
## el lab, la demo). En el juego lo pone HazGasJuego (radio del objeto golpeado + un margen). Uniforme: se puede cambiar con el gas vivo. `cfg["alcance"]` lo fija al nacer.
var alcance_objeto: float = 0.0
## 28/12: 1 = lo que para el haz es un ESCUDO y la llama no pasa de su cara (gas_comun.glslinc TAPA). `cfg["tapa"]` lo fija al nacer.
var tapa: float = 0.0
var escala_k: float = 1.0                   ## k (ESCALA_BASE..ESCALA_MAX, ver escala_de; gas_comun.glslinc ESC_K): 1 = la demo y el tamaño de antes del 12/11
var metros_por_unidad: float = ESCALA_JUEGO ## en las vistas de juego: metros del lab por unidad del dominio
var res_dominio: Vector3i = Vector3i.ZERO   ## rejilla de gas propia (ZERO = la de la calidad)
var haz_cfg: Dictionary = {}                ## entrada del modo procedural (vacío = la demo tal cual); ver derivar_haz
var haz_der: Dictionary = {}                ## lo que se deriva de haz_cfg
var _target_base: Vector3 = Vector3(-1.2, 2.0, 0.0)
## EN EL JUEGO (HazGasJuego): sin escena de la demo, sin HUD, sin cámara propia ni teclas; el obstáculo es el CAMPO de sólidos reales (obstaculo «campo»,
## primitivas en coordenadas del dominio: `prims_dom`, 12 floats cada una, ver solido.glsl) y el nodo se coloca con `colocar`.
var modo_juego: bool = false
## 21/12/2026: true = en el juego también se carga la jugadora de la demo (escondida) como antes. false = no se carga (ver `_jugadora_atacante`).
const ATACANTE_EN_JUEGO: bool = false
var prims_dom: PackedFloat32Array = PackedFloat32Array()

## params.js makeParams (valores de la demo)
## 26/12/2026 (Pablo, con los mandos del lab: «estos parámetros para fuego se sienten como un lanzallamas», que es la referencia del haz de fuego): los ocho
## mandos del FUEGO pasan a ser los suyos. Antes (la demo): wind 8 · push 5 · turbulence 55 · confine 24 · subgrid 8 · viscosity 0,03 · thickness 0,75 ·
## sootYield 1,3. Más viento y empuje (el chorro manda), menos turbulencia y más remolinos y viscosidad (masa más compacta), menos humo.
## Agua, viento y rayo ponen los suyos encima (PARAMS_ELEMENTO): no cambian.
var params: Dictionary = {
	"beamOn": 1.0, "beamSpeed": 34.0, "beamR0": 0.3, "beamR1": 0.8,
	"nozzle": Vector3(9.4, 1.5, 0.0), "target": Vector3(-1.2, 2.0, 0.0),
	"shieldC": Vector3(-2.2, 2.0, 0.0), "shieldR": 2.1, "wrap": 42.0,
	"burnRate": 2.2, "heat": 0.85, "sootYield": 0.8, "expansion": 1.5, "cool": 1.1, "sootFade": 0.45, "dustFade": 0.35,
	"buoyancy": 2.8, "weight": 0.0, "drag": 0.7, "wind": 18.9, "push": 7.8, "confine": 46.4, "subgrid": 7.8, "viscosity": 0.084, "turbulence": 43.5,
	"thickness": 0.8, "relief": 0.7, "edge": 0.35, "smokeAlbedo": 0.3, "flameBody": 5.0, "emitGain": 6.5, "fireOnSmoke": 2.2, "farOnSmoke": 1.6,
	"fireOnRock": 7.0, "lampOnSmoke": 720.0, "lampOnRock": 3.2, "keyPos": Vector3(-12.5, 1.8, 1.5),
	"saturacion": 1.3, "vineta": 1.0,
	"paleta": 1.0,              ## 1 = «pablo» (rojos y naranjas, nunca amarillo ni blanco: tecla K), 0 = la de la demo tal cual
}
## MODO AGUA (10/11/2026, item 5 de docs/TECNICAS_REPO_GAS_OTROS_ELEMENTOS_2026-11-10.md): el MISMO solver y la misma cadena con OTRO juego de parámetros (no hay fork).
## gas.x pasa a ser la cantidad de agua (ver AGUA en shaders/gas_comun.glslinc): sin combustión (burnRate, expansión y hollín a 0), sin flotación por calor (buoyancy 0) y
## con PESO sobre el agua (weight), así que el chorro cae, se aplasta contra la cara del sólido (la piel quita lo que entra y el wrap la pega) y se reparte en una LÁMINA
## que se escurre por la pared y se abre en el suelo. «heat» es aquí la ganancia de la alimentación en el choque y «cool», lo que el agua se va (evaporación).
## Menos turbulencia y más viscosidad que el fuego: el agua no hace lenguas, hace una lámina con hilos. Solo cambian estas claves; lo demás (chorro, dominio, SDF) es el del fuego.
## 26/12/2026 PROPUESTA «manguera a presión» (ACEPTADA por Pablo el 26/12; si el fuego es un lanzallamas, el agua es una manguera de bomberos): chorro más
## tenso (wind 6 → 12), el golpe abre más (push 5 → 8), el agua cae antes (weight 30 → 45) y se va antes (cool 0,35 → 1,1: ya no queda una lámina grande de pie
## ni un fantasma al soltar), y la superficie se rompe algo más (viscosity 0,15 → 0,08, turbulence 6 → 10). Los de antes: PARAMS_AGUA_ANTES.
const PARAMS_AGUA: Dictionary = {"burnRate": 0.0, "heat": 1.0, "sootYield": 0.0, "expansion": 0.0, "cool": 1.1, "buoyancy": 0.0, "weight": 45.0, "drag": 0.7,
	"wind": 12.0, "push": 8.0, "confine": 4.0, "subgrid": 1.5, "viscosity": 0.08, "turbulence": 10.0}
const PARAMS_AGUA_ANTES: Dictionary = {"burnRate": 0.0, "heat": 1.0, "sootYield": 0.0, "expansion": 0.0, "cool": 0.35, "buoyancy": 0.0, "weight": 30.0, "drag": 0.7,
	"wind": 6.0, "push": 5.0, "confine": 4.0, "subgrid": 1.5, "viscosity": 0.15, "turbulence": 6.0}
## El dibujo toon del agua (raymarch_toon_agua.glsl): la misma superficie (umbral 0,3, blandura 0,22) con los tres tonos, las cáusticas y el fresnel del AguaToy.
## 25/11/2026: contraste 1,0 → 1,35 y profundidad 0,6 → 0,9 (el centro del chorro más claro, como el fuego)
var toon_agua: Dictionary = {"umbral": 0.3, "blandura": 0.22, "contraste": 1.35, "opac_max": 0.88, "k_T": 1.0, "opac_min": 0.55, "amplitud": 0.35, "escala": 0.45,
	"causticas": 0.35, "fresnel": 0.35, "escala_rampa": 1.2, "flujo": 0.9, "profundidad": 0.9}
const AguaPaletaGas = preload("res://presentacion/vfx/toy/agua_paleta.gd")
const GOTAS_CADA: int = 7                   ## el agua dibuja 1 de cada 7 chispas como gota (11/11, antes 3: «demasiadas gotas finas»)
const GOTAS_GROSOR: float = 1.7             ## y más gordas (antes 1)
const RAYO_CHISPAS_CADA: int = 5           ## 11/11 (choque): el rayo dibuja 1 de cada 3 chispas como CHISPA ELÉCTRICA (viven 0,12-0,45 s: ~100 a la vez)
## MODO VIENTO (11/11): una RÁFAGA SOSTENIDA DE AIRE, no un fluido (Pablo, al ver la primera versión: «parece vapor»). x = pulsos de ráfaga que viajan con el aire,
## y / w = etiquetas de línea de corriente que el gas transporta, z = POLVO levantado a ras de suelo. Sin calor ni peso. «sootYield» es aquí el REMOLINO (u/s en el
## borde del chorro: las líneas giran un poco); «cool» = lo que tardan en irse los trazos; turbulencia y confinamiento moderados (las líneas se doblan, no se deshacen).
## 26/12/2026 PROPUESTA «vendaval» (ACEPTADA por Pablo el 26/12): líneas más largas y ordenadas que corren más (turbulence 22 → 13, confine 26 → 16,
## remolino sootYield 2,5 → 1,5, beamSpeed 30 → 38) y el golpe abre más en abanico (push 5 → 8). En gas_comun.glslinc y gas_fuentes.glsl: menos vueltas de hélice
## (1,6 → 1,1) y pulsos más largos (0,085 → 0,06). Los de antes: PARAMS_VIENTO_ANTES. «wind» 30 no se toca (Pablo, 14/11).
const PARAMS_VIENTO: Dictionary = {"burnRate": 0.0, "heat": 0.0, "sootYield": 1.5, "expansion": 0.0, "cool": 1.6, "buoyancy": 0.0, "weight": 0.0, "drag": 0.5,
	"wind": 30.0, "push": 8.0, "confine": 16.0, "subgrid": 0.0, "viscosity": 0.03, "turbulence": 13.0, "dustFade": 1.4, "beamSpeed": 38.0, "wrap": 42.0}
const PARAMS_VIENTO_ANTES: Dictionary = {"burnRate": 0.0, "heat": 0.0, "sootYield": 2.5, "expansion": 0.0, "cool": 1.6, "buoyancy": 0.0, "weight": 0.0, "drag": 0.5,
	"wind": 30.0, "push": 5.0, "confine": 26.0, "subgrid": 0.0, "viscosity": 0.03, "turbulence": 22.0, "dustFade": 1.4, "beamSpeed": 30.0, "wrap": 42.0}      # dustFade 0,6 → 1,4 (11/11, 3070): el polvo nuevo del suelo se va antes. 14/11 (Pablo): «deja variables viento en 30» → wind 7 → 30 (el tope de la barra)
## 11/11, mixto (Pablo: «deja el impacto como ahora pero el haz como sin el refuerzo»): con toon_viento.cintas, el gas del refuerzo (482) pone esto encima.
const PARAMS_VIENTO_CINTAS: Dictionary = {"confine": 14.0, "turbulence": 12.0}
## MODO RAYO (11/11): x = IONIZACIÓN (aire cargado: dónde puede haber arcos). Núcleo fino, mancha en el choque y carga que repta por la piel del sólido (wrap alto);
## se apaga en décimas («cool» 6). El aire casi no se mueve (chorro lento, sin viento): lo que corre es el trazo, que lo dibuja raymarch_toon_rayo.glsl.
const PARAMS_RAYO: Dictionary = {"burnRate": 0.0, "heat": 1.0, "sootYield": 0.0, "expansion": 0.0, "cool": 6.0, "buoyancy": 0.5, "weight": 0.0, "drag": 1.5,
	"wind": 1.5, "push": 2.0, "confine": 50.0, "subgrid": 14.0, "viscosity": 0.0, "turbulence": 90.0, "dustFade": 0.35, "beamSpeed": 12.0, "wrap": 95.0}
const PARAMS_ELEMENTO: Dictionary = {"agua": PARAMS_AGUA, "viento": PARAMS_VIENTO, "rayo": PARAMS_RAYO}
const CODIGO_ELEMENTO: Dictionary = {"fuego": 0.0, "agua": 1.0, "viento": 2.0, "rayo": 3.0}       ## key_pos.w del UBO (gas_comun.glslinc)
const DIBUJO_ELEMENTO: Dictionary = {"agua": "raymarch_toon_agua", "viento": "raymarch_toon_viento", "rayo": "raymarch_toon_rayo"}
## Dibujo del viento (raymarch_toon_viento.glsl): solo TRAZOS (líneas de corriente): umbral de la ráfaga, grosor del trazo (en unidades de etiqueta), opacidad,
## velo (la funda tenue alrededor del trazo) y la franja de polvo.
## 11/11 (referencia en vídeo de Pablo): «mano» = brillo blanco en la mano, «anillos» = lazos del vórtice que giran alrededor del contacto (solo con choque),
## «disuelve» = s en que los trazos se rompen en jirones y se van al soltar.
## 11/11, mixto: «cintas» = el CUERPO del haz del refuerzo (482: 5 cintas analíticas, gas con PARAMS_VIENTO_CINTAS; grosor/opacidad «_cintas»); apagado (de serie) = el
## de la 481. «mano_grande» = el brillo grande del refuerzo (de serie, el pequeño de la 481). «grosor_lazo» = grosor de los lazos del choque (los del refuerzo).
## Cambiar «cintas» rehace el gas: poner_elemento("viento") después.
## 14/11 (Pablo: «quita los jirones gruesos»): «anillos» 1 → 0. Los lazos gruesos del vórtice del choque ya no se dibujan (el código sigue en el shader: con 1 vuelven).
var toon_viento: Dictionary = {"umbral": 0.22, "grosor": 0.058, "opacidad": 0.92, "velo": 0.2, "polvo": 0.55, "mano": 1.0, "anillos": 0.0, "disuelve": 0.55,
	"cintas": false, "mano_grande": false, "grosor_lazo": 0.15, "grosor_cintas": 0.15, "opacidad_cintas": 0.95}
var _corte_t0: float = -1.0                  ## tiempo de simulación en que se soltó el chorro (-1 = encendido): la disolución del viento
## Dibujo del rayo (raymarch_toon_rayo.glsl): grosor y zigzag del trazo (u), halo, arcos, redibujos por segundo, brillo.
## 26/12/2026 PROPUESTA «arco voltaico» (ACEPTADA por Pablo el 26/12): manda el rayo principal (grosor 0,06 → 0,085, zigzag 0,34 → 0,44, brillo 1,25 → 1,4),
## se redibuja algo más despacio (saltos 14 → 11: se lee cada trazo) y hay menos arcos finos alrededor (umbral_arco 0,3 → 0,5) y menos chispas
## (RAYO_CHISPAS_CADA 3 → 5): a máxima potencia era una bola de pelusa que tapaba el rayo. Solo dibujo; el gas (PARAMS_RAYO) no cambia. Lo de antes: TOON_RAYO_ANTES.
var toon_rayo: Dictionary = {"grosor": 0.085, "zigzag": 0.44, "halo": 0.5, "arcos": 1.0, "k_T": 1.0, "saltos": 11.0, "grosor_arco": 0.035, "periodo": 5.0,
	"umbral_arco": 0.5, "brillo": 1.4, "ramas": 1.0, "opacidad": 1.0}
const TOON_RAYO_ANTES: Dictionary = {"grosor": 0.06, "zigzag": 0.34, "halo": 0.5, "arcos": 1.0, "k_T": 1.0, "saltos": 14.0, "grosor_arco": 0.035, "periodo": 5.0,
	"umbral_arco": 0.3, "brillo": 1.25, "ramas": 1.0, "opacidad": 1.0}
const RayoPaletaGas = preload("res://presentacion/vfx/toy/rayo_paleta.gd")
## 11/11 (Pablo: «podemos utilizar su color para que se separe visualmente del fuego: azul vs amarillo»): en el haz de gas el trazo del rayo va en AZUL
## (núcleo blanco azulado y cuerpo con el HALO_BORDE de RayoPaleta), no en el amarillo de RayoPaleta.CUERPO. Los RayoToy no se tocan aquí.
## 11/11 (3070): UN SOLO DESTELLO para los hechizos de rayo muy cortos (≤ HazGasJuego.DESTELLO_MAX_S): el trazo se dibuja UNA vez (sin redibujos) y se apaga en
## `rayo_destello` s (+ 0,12 s de caída); los arcos y el halo del aire cargado se quedan lo que dure la ionización. 0 = el trazo de siempre (14 redibujos por segundo).
## Lab: G con el gas de rayo puesto.
var rayo_destello: float = 0.0
var _destello_t0: float = 0.0
## 11/11 (3070): CUERPOS a los que saltan las ramas del rayo (hasta 2; en coordenadas del dominio: xyz centro, w radio). Los pone HazGasJuego con lo que golpea la
## lógica (choques «enemigo» / «objeto») y, en el lab, la esfera. Sin cuerpos, las ramas son las de siempre (al azar alrededor del trazo).
var rayo_cuerpos: Array[Vector4] = []
## 27/12/2026: fuerza del GOLPE DIBUJADO sobre los cuerpos que el fuego y el viento atraviesan sin cortarse (0 = sin él, el dibujo de antes).
var golpe_dibujado: float = 1.0
const GOLPE_RADIO_MAX: float = 0.42         ## radio (m) con el que se dibuja como mucho la llamarada: en un enemigo grande se pega a su cara, no lo tapa entero
const RAYO_GAS_NUCLEO: Color = Color(0.93, 0.98, 1.0)
const RAYO_GAS_CUERPO: Color = Color(0.5, 0.82, 1.0)
const VIENTO_SOMBRA: Color = Color(0.68, 0.87, 0.77)        ## VientoToy.SOMBRA / CLARO / HOJA y los tonos POLVO de HumoRegla (copiados: este script no carga los toys)
const VIENTO_CLARO: Color = Color(0.90, 0.99, 0.94)
const VIENTO_LINEA: Color = Color(0.97, 1.0, 0.98)
const VIENTO_HOJA: Color = Color(0.62, 0.88, 0.5)
const POLVO_CLARO: Color = Color(0.82, 0.70, 0.52)
const POLVO_SOMBRA: Color = Color(0.56, 0.43, 0.28)
const ELEMENTOS: PackedStringArray = ["fuego", "agua", "viento", "rayo"]
## 26/12/2026 (Pablo: «revisaría el gas para que tenga más identidad del elemento sin modificar su comportamiento»): IDENTIDAD en el DIBUJO toon de cada elemento
## (docs/HAZ_GAS_IDENTIDAD_2026-12-26.md). La simulación no cambia: mismo gas, misma velocidad, mismos sólidos; solo cómo se pinta. `false` = el dibujo de antes.
const AJUSTE_IDENTIDAD: String = "magic_symbols/vfx_haz_gas_identidad"


static func identidad_on() -> bool:
	return bool(ProjectSettings.get_setting(AJUSTE_IDENTIDAD, true))


var elemento: String = "fuego"              ## «fuego» (la demo), «agua», «viento» o «rayo» (PARAMS_ELEMENTO + su dibujo). Se pone antes de entrar en el árbol o con poner_elemento.
var _toon_tex_viento: Array = []
var _toon_tex_rayo: Array = []
var _mat_hojas: ShaderMaterial = null
var _mat_chispas_rayo: ShaderMaterial = null
var _params_fuego: Dictionary = {}
var _toon_tex_agua: Array = []
var _mat_gotas: ShaderMaterial = null

var calidad: String = "low"
var obstaculo: String = "esfera"            ## «esfera» (el escudo de la demo), «muro» (caja) o «nada»
var vista: String = "demo"
var pausa: bool = false
var temporal: bool = true
var mostrar_hud: bool = true
## Vista «juego»: la cámara, la mano y la dirección de la jugadora del lab (los pone el lab).
var camara_juego: Camera3D = null
var mano_juego: Vector3 = Vector3(0, 0.7, -0.5)
var dir_juego: Vector3 = Vector3(0, 0, -1)
var jugadora_juego: Node3D = null

## MODO TOON (prototipo A de Pablo, 9/11): la simulación es la misma; cambia SOLO EL DIBUJO por el lenguaje del fuego aprobado del juego (fuego_lelu + la rampa
## de la bola de FuegoToy, raymarch_toon.glsl), visto en el entorno NORMAL del lab. false = el dibujo realista de la demo. Tecla R. Por defecto, toon.
signal dibujo_cambiado(es_toon: bool)
var toon: bool = true
## Mandos del dibujo toon (los de fuego_lelu.gdshaderinc donde existen: umbral 0,3, blandura 0,22, contraste 1,1, chisporroteo 0,6; tope 0,62 = HAZ_TOPE_CALOR).
## 25/11/2026 (revisión del haz con Laser01): contraste 1,1 → 1,5 y escala_rampa 1,0 → 1,25: bordes más rojos y NÚCLEO más claro (hasta el tope 0,62: naranja, nunca amarillo)
var toon_params: Dictionary = {"umbral": 0.3, "blandura": 0.22, "contraste": 1.5, "tope": 0.62, "k_T": 1.0, "k_c": 0.5, "amplitud": 0.45, "escala": 0.45,
	"umbral_humo": 0.9, "opacidad_humo": 0.8, "escala_rampa": 1.25, "sube": 0.9, "chisporroteo": 0.6, "profundidad": 0.6}
const TEX_LELU: String = "res://assets/vfx/lelu_noise/"
var _toon_tex: Array = []                   ## [lenguas, ruido_a, ruido_fino, rampa de la bola]: las MISMAS texturas que FuegoToy._mat_fuego
var _esfera: MeshInstance3D = null
var _mat_muro_roca: ShaderMaterial = null
var _mat_lab: StandardMaterial3D = null
var _mat_chispas_real: ShaderMaterial = null
var _mat_chispas_toon: ShaderMaterial = null

var solver: HazGasSolver = null
var efecto: HazGasRaymarch = null
var frame: int = 0
## 25/11/2026 (revisión del haz con Laser01 de Effekseer: el chorro aparecía ENTERO de golpe): al nacer (y al volver a encenderse) el dibujo toon de fuego y agua
## solo llega hasta un límite que va de la boquilla al final del chorro en T_SALIDA s: el haz SALE de la mano. La simulación no cambia.
const T_SALIDA: float = 0.15
var _salida_t0: float = -2.0                  ## -2: aún no se ha dibujado (la salida empieza en el primer dibujo: el gas se precalienta antes)
var _salida_t: float = 0.0                    ## s de juego desde que salió
var gpu_ms: Dictionary = {}
var gpu_viewport_ms: float = 0.0

var _compositor: Compositor = null
var _cam: Camera3D = null
var _env: Environment = null
var _suelo: MeshInstance3D = null
var _acantilado: MeshInstance3D = null
var _muro: MeshInstance3D = null
var _defensor: Node3D = null
var _atacante: Node3D = null
var _chispas_mi: MultiMeshInstance3D = null
var _mat_roca: Array[ShaderMaterial] = []
var _mat_chispas: ShaderMaterial = null
var _tex_luz: Texture3DRD = null
var _tex_lejos: Texture3DRD = null
var _tex_clave: Texture3DRD = null
var _tex_chispas: Texture2DRD = null
var _acum: float = 0.0
var _hud: CanvasLayer = null
var _linea: Label = null
var _ayuda: Label = null
var _sliders: Dictionary = {}
var _orbita: Vector3 = Vector3.ZERO        ## yaw, pitch, distancia (mando de ratón, como OrbitControls)
var _arrastrando: bool = false
var _t_medida: float = 0.0
var _n_medida: int = 0
var _acum_gpu: Dictionary = {}


func _ready() -> void:
	_montar_escena()
	_montar_hud()
	if modo_juego:
		_hud.visible = false
		mostrar_hud = false
	_cam = Camera3D.new()
	_cam.name = "CamaraDemo"
	_cam.fov = 32.0
	_cam.near = 0.1
	_cam.far = 200.0
	add_child(_cam)
	var o: Vector3 = Vector3(2.5, 6, 23) - Vector3(1.4, 2.4, 0)
	_orbita = Vector3(atan2(o.x, o.z), asin(o.y / o.length()), o.length())
	efecto = HazGasRaymarch.new()
	_compositor = Compositor.new()
	_compositor.compositor_effects = [efecto]
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	FuegoToy._rampas()
	_toon_tex = [_tex("T_FirePanningCyl45.png"), _tex("T_PerlinNoise_Tiled.png"), _tex("T_Noise1_tiled.png"), FuegoToy._rampa_de_bola()]
	_toon_tex_agua = [_tex("T_Noise_W5i.png"), _tex("T_Noise_Wo14.png"), _tex("T_Noise_Wf4.png"), _paleta("agua")]
	_toon_tex_viento = [_tex("T_VFX_WindNoise1.png"), _tex("T_PerlinNoise_Tiled.png"), _tex("T_Noise_W5i.png"), _paleta("viento")]
	_toon_tex_rayo = [_tex("T_PerlinNoise_Tiled.png"), _tex("T_Noise1_tiled.png"), _tex("T_Noise_W5i.png"), _paleta("rayo")]
	_params_fuego = params.duplicate()
	if elemento != "fuego":
		_aplicar_elemento()
	configurar_haz(haz_cfg)              # crea la simulación, la geometría y la vista (vacío = la demo tal cual)


## 22/12/2026 (tirón de ~200 ms al crear cada haz): los ruidos y las paletas se leían y descomprimían de nuevo en CADA haz porque nadie los retenía.
## Ahora se cargan una vez y se comparten (son solo texturas: ninguna se modifica y no cuelgan de ningún nodo, así que no retienen escenas). `false` = como antes (las medidas).
static var recursos_compartidos: bool = true
static var _recursos: Dictionary = {}


static func _tex(nombre: String) -> Texture2D:
	return _recurso("t_" + nombre, func() -> Texture2D: return load(TEX_LELU + nombre) as Texture2D)


## Las paletas de 8 x 1 de los toon de agua, viento y rayo (los mismos colores de siempre).
static func _paleta(elem: String) -> Texture2D:
	return _recurso("p_" + elem, func() -> Texture2D:
		match elem:
			"agua":
				return paleta_agua()
			"viento":
				return paleta_de([VIENTO_SOMBRA, VIENTO_CLARO, VIENTO_LINEA, POLVO_CLARO, POLVO_SOMBRA])
		return paleta_de([RAYO_GAS_NUCLEO, RAYO_GAS_CUERPO, RayoPaletaGas.HALO_BORDE, RayoPaletaGas.HALO, RayoPaletaGas.HALO_HONDO]))


static func _recurso(clave: String, crear: Callable) -> Texture2D:
	if not recursos_compartidos:
		return crear.call() as Texture2D
	if not _recursos.has(clave):
		_recursos[clave] = crear.call()
	return _recursos[clave] as Texture2D


## Carga ya, durante la carga del nivel, lo que cada haz comparte (el primero tampoco paga la lectura de los ruidos). Idempotente.
static func precargar() -> void:
	for n in ["T_FirePanningCyl45.png", "T_PerlinNoise_Tiled.png", "T_Noise1_tiled.png", "T_Noise_W5i.png", "T_Noise_Wo14.png", "T_Noise_Wf4.png", "T_VFX_WindNoise1.png"]:
		_tex(n)
	for e in ["agua", "viento", "rayo"]:
		_paleta(e)


func _exit_tree() -> void:
	for gi in find_children("*", "GeometryInstance3D", true, false):
		(gi as GeometryInstance3D).material_override = null      # 28/11: sin esto, al liberar el gas (cada haz de fuego o agua que acaba) salían 4 errores «Parameter "material" is null»: una pieza seguía apuntando a un material ya liberado
	for c in [_cam, camara_juego]:
		if c != null and is_instance_valid(c) and c.compositor == _compositor:
			c.compositor = null
	_liberar_solver()


## (Re)crea la simulación con una calidad de config.js QUALITY (low / med / high / ultra). Vacía el gas.
func crear_solver(q: String, jacobi: int = 0) -> bool:
	_liberar_solver()
	calidad = q if HazGasSolver.CALIDADES.has(q) else "low"
	solver = HazGasSolver.new(calidad, jacobi, res_dominio, mundo_lo, mundo_tam)
	RenderingServer.call_on_render_thread(solver.crear)
	if not solver.valido:
		push_warning("HazGas: sin RenderingDevice no hay gas (las pruebas de GPU necesitan ventana)")
		return false
	efecto.solver = solver
	_tex_luz = Texture3DRD.new()
	_tex_luz.texture_rd_rid = solver.luz[0]
	_tex_lejos = Texture3DRD.new()
	_tex_lejos.texture_rd_rid = solver.luz_lejos[0]
	_tex_clave = Texture3DRD.new()
	_tex_clave.texture_rd_rid = solver.clave
	_tex_chispas = Texture2DRD.new()
	_tex_chispas.texture_rd_rid = solver.chispas
	for m in _mat_roca:
		m.set_shader_parameter("luz", _tex_luz)
		m.set_shader_parameter("luz_lejos", _tex_lejos)
		m.set_shader_parameter("clave", _tex_clave)
	_mat_chispas_real.set_shader_parameter("estado", _tex_chispas)
	_mat_chispas_toon.set_shader_parameter("estado", _tex_chispas)
	_mat_gotas.set_shader_parameter("estado", _tex_chispas)
	_mat_hojas.set_shader_parameter("estado", _tex_chispas)
	_mat_chispas_rayo.set_shader_parameter("estado", _tex_chispas)
	frame = 0
	_acum_gpu.clear()
	return true


func _liberar_solver() -> void:
	if efecto != null:
		efecto.solver = null
	for m in _mat_roca:
		for n in ["luz", "luz_lejos", "clave"]:
			m.set_shader_parameter(n, null)
	for mc in [_mat_chispas_real, _mat_chispas_toon, _mat_gotas, _mat_hojas, _mat_chispas_rayo]:
		if mc != null:
			mc.set_shader_parameter("estado", null)
	_tex_luz = null
	_tex_lejos = null
	_tex_clave = null
	_tex_chispas = null
	if solver != null:
		var s: HazGasSolver = solver
		RenderingServer.call_on_render_thread(s.liberar)
	solver = null


func listo() -> bool:
	return solver != null and solver.valido


# ------------------------------------------------------------------------------------------------------------------------------------------------ PROCEDURAL

## Haz de referencia del lab (FuegoToy.REF_HAZ, la figura «haz» de F7): largo 3 m, radio 0,15, eje a 0,5 m; esfera de 0,8 m a 2/3 del largo (el F12 del lab).
const HAZ_REF: Dictionary = {"largo": 3.0, "ancho": 0.15, "alto": 0.5, "obstaculo": "esfera", "tam": 0.8, "dist": 2.0}
const L_CHORRO: float = 10.6          ## unidades que mide SIEMPRE el chorro (boquilla → objetivo en la demo): la unidad de longitud del modo procedural
const H_DEMO: float = 0.1875          ## celda de gas de la demo en calidad low (24 / 128)
const RES_MAX: Vector3i = Vector3i(320, 192, 192)

## TAMAÑO DE LOS HACES (12/11, Pablo: «reduce el tamaño en general en todos los haces... aproximadamente un 50 %, así tenemos espacio para que en valores
## máximos esté como está ahora mismo cada haz»). EL MANDO: k = la escala TRANSVERSAL del dibujo de un haz (fuego, agua, viento, rayo; con gas o con su toy).
## Sale de la POTENCIA de la receta (Hechizo.n_glifos: los glifos sin contar el elemento, la misma cuenta que la tinta): ESCALA_BASE con una sola ᛁ y
## ESCALA_MAX con Hechizo.MAX_GLIFOS (6), lineal entre medias (+0,1 por glifo con los valores de serie). k = 1 es el tamaño de antes del 12/11.
## Escala con k: el grosor del chorro (radio de FuegoToy.describir y del gas), la masa del choque (M: piel, envoltura, alimentación, lazos del vórtice del viento,
## arcos y zigzag del rayo, márgenes del dominio), la dispersión de chispas, gotas y mechones (velocidad y gravedad × k: misma duración, recorrido × k) y las
## salpicaduras / hojas del choque de los toys (`escala_haz`). NO cambia: el LARGO del haz (alcance) ni nada de la lógica (daño, choques, colisiones).
const ESCALA_BASE: float = 0.5        ## k de un haz básico (una ᛁ)
const ESCALA_MAX: float = 1.0         ## k con MAX_GLIFOS glifos (1 = el tamaño de antes)
const ESCALA_GLIFOS_MIN: int = 1      ## glifos de la receta con los que k = ESCALA_BASE (un haz necesita al menos su ᛁ)
## Con k < 1 la celda del gas se encoge con k^CELDA_EXP (no con k): el chorro conserva ~3 celdas de radio (antes 4); la rejilla es más corta a lo ancho y a lo alto pero,
## con la celda más fina, tiene más celdas a lo largo: en total, de -40 % a +1 % de celdas (prueba_haz_tamano). 1 = la resolución relativa de antes (más celdas);
## 0 = la celda de antes (la mitad de celdas, pero el chorro básico se queda en ~2 celdas de radio y su núcleo en 0,8: el toon lo rompe a trozos).
const CELDA_EXP: float = 0.5
## El RAYO dibuja su trazo analítico (grosor y zigzag × M en raymarch_toon_rayo.glsl): el gas solo lleva el halo de aire cargado y no necesita la celda fina.
const CELDA_EXP_ELEMENTO: Dictionary = {"rayo": 0.0}


## La escala transversal k del dibujo de un haz (ver ESCALA_BASE). Solo dibujo.
static func escala_de(h: Hechizo) -> float:
	if h == null:
		return ESCALA_MAX
	var t: float = clampf(float(h.n_glifos - ESCALA_GLIFOS_MIN) / float(maxi(Hechizo.MAX_GLIFOS - ESCALA_GLIFOS_MIN, 1)), 0.0, 1.0)
	return lerpf(ESCALA_BASE, ESCALA_MAX, t)


## MODO PROCEDURAL (9/11, Pablo: «que cambios en la longitud, en el ancho, etc. sigan haciendo que se respete la estructura»). De los datos del haz del juego
## {largo (m, = 2 · semieje_x), ancho (m, radio = semieje_z), alto (m, eje = semieje_y), obstaculo ("esfera" | "caja" | "nada"), tam (m: radio de la esfera o
## semialtura de la caja, que tiene las proporciones del muro de prueba del lab 1 x 2,4 x 0,3), dist (m de la mano a la cara del obstáculo)} saca TODO lo demás:
##   · s = largo / L_CHORRO m por unidad: el chorro mide siempre lo mismo en unidades, así que la velocidad del chorro, el viento, el empuje, la flotación, el
##     enfriamiento, el arrastre y los tiempos de la demo NO cambian (la estructura a lo largo del chorro es la misma por construcción);
##   · w = (ancho / 0,15) / (largo / 3): el grosor relativo al largo → beamR0 = 0,3 w, beamR1 = 0,8 w;
##   · el obstáculo en unidades (tam / s, dist / s) y M = max(R1 / 0,8, tamaño del obstáculo / el de la demo) = la escala TRANSVERSAL de la masa: con ella se escalan
##     la piel y el tirón (wrap) del escudo, el radio y las ráfagas de la alimentación (y su punto, a 0,35 M de la piel), el bamboleo del eje y del objetivo, los
##     periodos de la turbulencia y del desgarro fino, las lenguas del toon y los márgenes del dominio;
##   · el DOMINIO: 2,6 detrás de la boquilla, 7,7 M más allá del obstáculo (o 10,8 M más allá del final del chorro sin obstáculo), 7,9 M por encima, 3,9 M a los lados;
##   · la CELDA: h = 0,1875 · clamp(min(M, R1 / 0,8), 0,5, 2): el radio del chorro tiene siempre ~4 celdas y la masa la misma resolución que en la demo. La
##     rejilla se ajusta (múltiplo de 8) y, si pasa de RES_MAX, la celda crece (se avisa en «celda_crecida»).
## Devuelve un diccionario con todo (también lo usa la prueba sin GPU).
static func derivar_haz(cfg: Dictionary) -> Dictionary:
	var c: Dictionary = HAZ_REF.duplicate()
	c.merge(cfg, true)
	var largo: float = maxf(float(c["largo"]), 0.2)
	var s: float = largo / L_CHORRO
	var w: float = (float(c["ancho"]) / 0.15) / (largo / 3.0)
	var r0: float = 0.3 * w
	var r1: float = 0.8 * w
	var nz_y: float = maxf(float(c["alto"]) / s, r1 * 0.6)
	var tipo: String = c["obstaculo"]
	var d_u: float = float(c["dist"]) / s
	var tam_u: float = float(c["tam"]) / s
	var noz: Vector3 = Vector3(0.0, nz_y, 0.0)
	var centro: Vector3 = Vector3.ZERO
	var semi: Vector3 = Vector3.ZERO        ## caja: semiejes (x a lo largo del chorro)
	var radio: float = 0.0
	var obst_tam_rel: float = 0.0
	var objetivo: Vector3
	var lejos_x: float                       ## x del final del obstáculo (o del chorro) aguas abajo
	var arriba: float                        ## y más alta del obstáculo (o del eje)
	var lado: float                          ## semiancho del obstáculo en z
	if tipo == "esfera" and d_u < L_CHORRO * 1.2:
		radio = tam_u
		centro = Vector3(-(d_u + radio), nz_y * (2.0 / 1.5), 0.0)            # como la demo: el centro un poco por encima del eje (2 frente a 1,5)
		objetivo = Vector3(-(d_u + minf(1.1, radio * 0.5)), centro.y, 0.0)   # la demo apunta 1,1 dentro de la piel
		obst_tam_rel = radio / 2.1
		lejos_x = centro.x - radio
		arriba = centro.y + radio
		lado = radio
	elif tipo == "caja" and d_u < L_CHORRO * 1.2:
		var k: float = tam_u / 1.2
		semi = Vector3(0.15, 1.2, 0.5) * k
		centro = Vector3(-(d_u + semi.x), semi.y, 0.0)
		objetivo = Vector3(-(d_u + minf(1.1, semi.x)), minf(nz_y + 0.3, semi.y * 1.8), 0.0)
		obst_tam_rel = maxf(semi.y, semi.z) / 2.4
		lejos_x = centro.x - semi.x
		arriba = semi.y * 2.0
		lado = semi.z
	elif tipo == "campo" and d_u < L_CHORRO * 1.2:
		# EN EL JUEGO: el sólido real (las casillas, la barrera...) lo pone el campo de sólidos; aquí solo su tamaño típico (tam = media casilla) y la altura de su
		# cara de arriba (alto_solido, m sobre el suelo) para el dominio y la escala de la masa. La cara está a `dist` (el tope de la lógica).
		var alto_u: float = maxf(float(c.get("alto_solido", c["tam"] * 2.0)) / s, nz_y)
		centro = Vector3(-(d_u + tam_u), alto_u * 0.5, 0.0)
		objetivo = Vector3(-(d_u + minf(1.1, tam_u * 0.5)), nz_y, 0.0)
		obst_tam_rel = tam_u / 2.1
		lejos_x = centro.x - tam_u
		arriba = alto_u
		lado = tam_u
	else:
		tipo = "nada"
		objetivo = Vector3(-L_CHORRO, nz_y + (0.0 if c.get("juego", false) else 0.5), 0.0)
		lejos_x = objetivo.x
		arriba = nz_y
		lado = 0.0
	# 12/11 (tamaño de los haces): `escala` = k (escala_de). El radio ya llega × k en `ancho`; el tamaño del obstáculo también se toma × k, así M = k · la de antes
	# (la masa del choque envuelve y llega la mitad con k = 0,5). La celda se encoge con k^CELDA_EXP.
	var k: float = clampf(float(c.get("escala", 1.0)), 0.1, 2.0)
	var m: float = clampf(maxf(r1 / 0.8, obst_tam_rel * k), 0.4 * minf(k, 1.0), 3.0)
	var agua: bool = bool(c.get("agua", false))
	var elem: String = String(c.get("elemento", "agua" if agua else "fuego"))
	var margen_x: float = (6.0 if agua else (10.8 if tipo == "nada" else 7.7)) * m
	if elem == "viento":
		margen_x = 8.0 * m                      # el aire sigue más allá del sólido (rizos a sotavento)
	elif elem == "rayo":
		margen_x = 3.5 * m                      # la carga no viaja: solo la piel del sólido
	var x_lo: float = minf(lejos_x, objetivo.x) - margen_x
	var x_hi: float = 2.6
	var y_hi: float = maxf(maxf(arriba + 7.9 * m, nz_y + 6.0 * m), nz_y + (10.5 * m if tipo == "nada" else 0.0))
	if agua:
		# MODO AGUA: no sube humo, el agua cae; solo hace falta sitio para la salpicadura por encima del chorro y de la cara del sólido
		y_hi = maxf(arriba + 2.5 * m, nz_y + 3.5 * m)
	var z_semi: float = maxf(6.0 * m, lado + 3.9 * m)
	if elem == "viento":                        # MODO VIENTO: no sube nada; sitio para los rizos por encima y a los lados
		y_hi = maxf(arriba + 3.0 * m, nz_y + 4.0 * m)
	elif elem == "rayo":                        # MODO RAYO: caja ceñida al trazo y a la piel del sólido
		y_hi = maxf(arriba + 2.0 * m, nz_y + 2.8 * m)
		z_semi = maxf(3.2 * m, lado + 2.4 * m)
	var h: float = H_DEMO * clampf(minf(m, r1 / 0.8) / k, 0.5, 2.0) * pow(k, float(CELDA_EXP_ELEMENTO.get(elem, CELDA_EXP)))
	var tam: Vector3 = Vector3(x_hi - x_lo, y_hi, 2.0 * z_semi)
	var crecida: bool = false
	var res: Vector3i = Vector3i(ceili(tam.x / h / 8.0) * 8, ceili(tam.y / h / 8.0) * 8, ceili(tam.z / h / 8.0) * 8)
	var f: float = maxf(maxf(float(res.x) / RES_MAX.x, float(res.y) / RES_MAX.y), float(res.z) / RES_MAX.z)
	if f > 1.0:
		h *= f
		crecida = true
		res = Vector3i(ceili(tam.x / h / 8.0) * 8, ceili(tam.y / h / 8.0) * 8, ceili(tam.z / h / 8.0) * 8)
	res = res.max(Vector3i(16, 16, 16))
	var tam_real: Vector3 = Vector3(res) * h
	var lo: Vector3 = Vector3(x_hi - tam_real.x, 0.0, -tam_real.z * 0.5)
	return {"cfg": c, "s": s, "w": w, "M": m, "beamR0": r0, "beamR1": r1, "nozzle": noz, "target": objetivo, "obstaculo": tipo,
		"centro": centro, "radio": radio, "semi": semi, "res": res, "h": h, "lo": lo, "tam": tam_real, "celda_crecida": crecida,
		"keyPos": Vector3(lo.x - 0.5, 1.8 * m, 1.5 * m), "d_u": d_u, "k": k}


## Configuración procedural de un Hechizo REAL de haz: FuegoToy.describir (la misma regla que el juego) da el largo (x = semilargo), el eje (y) y el radio (z).
static func cfg_de_hechizo(h: Hechizo, obstaculo_: String = "esfera", tam: float = 0.8, dist_rel: float = 2.0 / 3.0) -> Dictionary:
	var d: Dictionary = FuegoToy.describir(h)
	var largo: float = float(d["x"]) * 2.0
	return {"largo": largo, "ancho": float(d["z"]), "alto": float(d["y"]), "obstaculo": obstaculo_, "tam": tam, "dist": largo * dist_rel, "escala": float(d.get("escala", 1.0))}


## Pone el modo procedural con esta entrada y rehace la simulación (y la geometría y la vista). cfg vacío = la demo tal cual.
func configurar_haz(cfg: Dictionary) -> void:
	haz_cfg = cfg.duplicate()
	reaccion = clampf(float(haz_cfg.get("reaccion", 1.0)), 0.0, 1.0)
	alcance_objeto = maxf(float(haz_cfg.get("alcance", 0.0)), 0.0)
	tapa = clampf(float(haz_cfg.get("tapa", 0.0)), 0.0, 1.0)
	if not haz_cfg.is_empty():
		haz_cfg["agua"] = es_agua()          # el dominio del agua es más bajo (cae en vez de subir): derivar_haz
		haz_cfg["elemento"] = elemento       # viento y rayo: su propio dominio
	if haz_cfg.is_empty():
		haz_der = {}
		mundo_lo = HazGasSolver.WORLD_MIN
		mundo_tam = HazGasSolver.WORLD_SIZE
		res_dominio = Vector3i.ZERO
		escala_masa = 1.0
		escala_k = 1.0
		metros_por_unidad = ESCALA_JUEGO
		muro_c = MURO_C
		muro_h = MURO_H
		params["nozzle"] = Vector3(9.4, 1.5, 0.0)
		_target_base = Vector3(-1.2, 2.0, 0.0)
		params["target"] = _target_base
		params["shieldC"] = Vector3(-2.2, 2.0, 0.0)
		params["shieldR"] = 2.1
		params["beamR0"] = 0.3
		params["beamR1"] = 0.8
		params["keyPos"] = Vector3(-12.5, 1.8, 1.5)
	else:
		var d: Dictionary = derivar_haz(haz_cfg)
		haz_der = d
		mundo_lo = d["lo"]
		mundo_tam = d["tam"]
		res_dominio = d["res"]
		escala_masa = d["M"]
		escala_k = d["k"]
		metros_por_unidad = d["s"]
		obstaculo = {"esfera": "esfera", "caja": "muro", "campo": "campo"}.get(String(d["obstaculo"]), "nada")
		if obstaculo == "muro":
			muro_c = d["centro"]
			muro_h = d["semi"]
		if obstaculo == "esfera":
			params["shieldC"] = d["centro"]
			params["shieldR"] = d["radio"]
		params["nozzle"] = d["nozzle"]
		_target_base = d["target"]
		params["target"] = _target_base
		params["beamR0"] = d["beamR0"]
		params["beamR1"] = d["beamR1"]
		params["keyPos"] = d["keyPos"]
	if is_inside_tree():
		_aplicar_geometria()
		crear_solver(calidad)
		if modo_juego:
			rehacer_solido()
		else:
			poner_vista(vista)


## EN EL JUEGO: coloca el dominio en el mundo: la boquilla en `mano`, el chorro a lo largo de `dir` (en el plano) y el suelo del dominio en `suelo`.
func colocar(mano: Vector3, dir: Vector3, suelo: float) -> void:
	var sm: float = metros_por_unidad
	var x: Vector3 = -Vector3(dir.x, 0.0, dir.z).normalized()
	var b: Basis = Basis(x * sm, Vector3.UP * sm, x.cross(Vector3.UP) * sm)
	global_transform = Transform3D(b, Vector3(mano.x, suelo, mano.z) - b * ((params["nozzle"] as Vector3) * Vector3(1, 0, 1)))


## Sube las primitivas (prims_dom) al campo de sólidos. Hace falta el UBO con el dominio: se sube antes.
func rehacer_solido() -> void:
	if not listo():
		return
	RenderingServer.call_on_render_thread(solver.solo_parametros.bind(parametros_gpu(frame * DT)))
	RenderingServer.call_on_render_thread(solver.rehacer_solido.bind(prims_dom))


## Rehace las mallas del obstáculo, el defensor y el acantilado con el dominio y el obstáculo de ahora.
func _aplicar_geometria() -> void:
	if _muro == null:
		return
	(_muro.mesh as BoxMesh).size = muro_h * 2.0
	_muro.position = muro_c
	_muro.visible = obstaculo == "muro"
	var sm: SphereMesh = _esfera.mesh as SphereMesh
	sm.radius = float(params["shieldR"])
	sm.height = float(params["shieldR"]) * 2.0
	_esfera.position = params["shieldC"]
	_acantilado.position = Vector3(0, 20, mundo_lo.z)
	_defensor.position = Vector3((params["shieldC"] as Vector3).x - 0.2, 0, 0) if obstaculo != "muro" else Vector3(muro_c.x - muro_h.x - 0.9, 0, 0)
	_aplicar_dibujo()


## Cambia un valor de la entrada procedural (×f) y rehace. Lo usan las teclas U/J, I/K, O/L, N/M, V/F.
func cambiar_haz(clave: String, f: float) -> void:
	var c: Dictionary = HAZ_REF.duplicate() if haz_cfg.is_empty() else haz_cfg.duplicate()
	c[clave] = clampf(float(c[clave]) * f, 0.05, 30.0)
	configurar_haz(c)


## 12/11 (tamaño de los haces): pone la escala k (ESCALA_BASE = haz básico, ESCALA_MAX = máximo, el de antes) y rehace. El ancho de la entrada se toma como el del
## haz con la escala que tenía (el de HAZ_REF es el de k = 1) y se pasa a la nueva, igual que hace FuegoToy.describir con un hechizo. Tecla E.
func poner_escala(k: float) -> void:
	var c: Dictionary = HAZ_REF.duplicate() if haz_cfg.is_empty() else haz_cfg.duplicate()
	var k0: float = float(c.get("escala", 1.0))
	c["ancho"] = float(c["ancho"]) / maxf(k0, 0.01) * k
	c["escala"] = k
	configurar_haz(c)


func _texto_haz() -> String:
	if haz_der.is_empty():
		return "configuración EXACTA de la demo (U/J I/K O/L para pasar al modo procedural)"
	var c: Dictionary = haz_der["cfg"]
	var r: Vector3i = haz_der["res"]
	return ("" if elemento == "fuego" else elemento.to_upper() + " · ") + "HAZ largo %.2f m (U/J) · alto %.2f (I/K) · ancho %.2f (O/L) · escala %.2f (E: básico / máximo) · obstáculo %s (B) tam %.2f (N/M) a %.2f m (V/F)  →  %.3f m/u · M %.2f · R %.2f→%.2f u · rejilla %dx%dx%d, celda %.3f u%s" % [
		float(c["largo"]), float(c["alto"]), float(c["ancho"]), float(haz_der.get("k", 1.0)), String(haz_der["obstaculo"]), float(c["tam"]), float(c["dist"]), float(haz_der["s"]),
		float(haz_der["M"]), float(haz_der["beamR0"]), float(haz_der["beamR1"]), r.x, r.y, r.z, float(haz_der["h"]), " (CELDA CRECIDA: tope de rejilla)" if haz_der["celda_crecida"] else ""]


## «esfera»: el escudo de la demo (invisible: lo dibuja el gas). «muro»: la caja del lab. Vacía el gas (si no, queda gas dentro del nuevo sólido).
func poner_obstaculo(tipo: String) -> void:
	obstaculo = tipo
	if _muro != null:
		_muro.visible = tipo == "muro"
	if _esfera != null:
		_aplicar_dibujo()
	if _defensor != null:
		_defensor.position = Vector3((params["shieldC"] as Vector3).x - 0.2, 0, 0) if tipo != "muro" else Vector3(muro_c.x - muro_h.x - 0.9, 0, 0)
	if listo():
		crear_solver(calidad)


func poner_vista(v: String) -> void:
	vista = v if v in VISTAS else "demo"
	var de_juego: bool = vista in ["juego", "lateral"] and camara_juego != null and is_instance_valid(camara_juego)
	if de_juego:
		# La boquilla delante de la jugadora, el chorro a lo largo de su dirección y el suelo del dominio en su suelo. ESCALA_JUEGO deja el chorro
		# (boquilla → piel del escudo, 9,5 m en la demo) en ~3,3 m, el largo del haz del juego; la boquilla queda a 0,5 m del suelo (la mano está a 0,7).
		var s: float = metros_por_unidad
		var x: Vector3 = -dir_juego.normalized()
		var b: Basis = Basis(x * s, Vector3.UP * s, x.cross(Vector3.UP) * s)
		var en_suelo: Vector3 = Vector3(mano_juego.x, 0.0, mano_juego.z)
		global_transform = Transform3D(b, en_suelo - b * ((params["nozzle"] as Vector3) * Vector3(1, 0, 1)))
		if vista == "juego":
			camara_juego.compositor = _compositor
			camara_juego.make_current()
			_cam.compositor = null
		else:
			camara_juego.compositor = null
			_cam.compositor = _compositor
			_cam.make_current()
			camara_en_lateral()
	else:
		global_transform = Transform3D.IDENTITY
		if camara_juego != null and is_instance_valid(camara_juego) and camara_juego.compositor == _compositor:
			camara_juego.compositor = null
		_cam.compositor = _compositor
		_cam.fov = 32.0
		_cam.make_current()
	if jugadora_juego != null and is_instance_valid(jugadora_juego):
		jugadora_juego.visible = de_juego
	_aplicar_dibujo()
	if vista != "lateral":
		_colocar_camara()


## Vista «lateral»: de lado al chorro y algo alta, a escala de juego (como las capturas laterales del haz del juego: herramientas/captura_haz_masa.gd).
func camara_en_lateral() -> void:
	_cam.fov = 40.0
	if not haz_der.is_empty():
		# modo procedural: de lado al tramo boquilla → masa, a una distancia que lo abarca entero (el encuadre escala con el hechizo)
		var noz: Vector3 = haz_der["nozzle"]
		var fin: Vector3 = haz_der["target"]
		var m: float = float(haz_der["M"])
		var centro: Vector3 = (noz + fin) * 0.5 + Vector3(-1.5 * m, 1.2 * m, 0.0)
		var d: float = (noz.x - fin.x) * 0.85 + 9.0 * m
		_cam.global_transform = global_transform * Transform3D(Basis(), centro + Vector3(0.0, 0.3 * d, d))
		_cam.look_at(global_transform * centro, Vector3.UP)
		return
	_cam.global_transform = global_transform * Transform3D(Basis(), Vector3(2.0, 6.5, 19.0))
	_cam.look_at(global_transform * Vector3(1.5, 2.2, 0.0), Vector3.UP)


## R: dibujo toon (lenguaje de FuegoToy, entorno normal del lab) o realista (el de la demo, escenario negro). La simulación no se toca.
func poner_toon(si: bool) -> void:
	toon = si or elemento != "fuego"      # agua, viento y rayo solo tienen el dibujo toon (el realista es el de la demo de fuego)
	_aplicar_dibujo()
	dibujo_cambiado.emit(toon)


## Qué se ve de la escena de la demo según el dibujo y la vista. Toon: nada del escenario negro (ni roca, ni acantilado, ni siluetas): el suelo y el sol son los del
## lab, la esfera y el muro llevan el gris del muro de prueba del lab y las chispas el color de las del FuegoToy.
func _aplicar_dibujo() -> void:
	if _suelo == null:
		return
	var de_juego: bool = vista in ["juego", "lateral"] and camara_juego != null
	_suelo.visible = not toon
	_acantilado.visible = not toon and not de_juego
	_atacante.visible = not toon and not de_juego
	_defensor.visible = not toon
	_esfera.visible = toon and obstaculo == "esfera"
	_muro.material_override = _mat_lab if toon else _mat_muro_roca
	_chispas_mi.material_override = _mat_gotas if es_agua() else (_mat_chispas_toon if toon else _mat_chispas_real)       # agua: las chispas son GOTAS
	if elemento == "viento":
		_chispas_mi.material_override = _mat_hojas                 # viento: HOJAS que el aire arrastra
	elif elemento == "rayo":
		_chispas_mi.material_override = _mat_chispas_rayo
	_mat_chispas = _chispas_mi.material_override as ShaderMaterial
	if modo_juego:                                   # en el juego solo se ve el gas y sus chispas: el resto de la escena de la demo no existe
		for n in [_suelo, _acantilado, _atacante, _defensor, _esfera, _muro]:
			(n as Node3D).visible = false


## x del dominio hasta la que se dibuja el chorro ahora (SALIDA): de la boquilla al objetivo en T_SALIDA s, con frenada; luego, todo (-1e9). Solo fuego y agua.
func limite_salida() -> float:
	if not (elemento == "fuego" or es_agua()):
		return -1.0e9
	if _salida_t0 < -1.0:
		_salida_t0 = 0.0
		_salida_t = 0.0
	else:
		_salida_t += get_process_delta_time()       # tiempo de JUEGO (ni el de la simulación, que va por subpasos y se precalienta, ni el reloj real)
	var u: float = clampf(_salida_t / T_SALIDA, 0.0, 1.0)
	if u >= 1.0:
		return -1.0e9
	var nz: float = (params["nozzle"] as Vector3).x
	var tg: float = (_target_base as Vector3).x
	return nz - (nz - tg) * 1.15 * (1.0 - pow(1.0 - u, 2.0))


func chorro(encendido: bool) -> void:
	if encendido and float(params.get("beamOn", 0.0)) < 0.5:
		_salida_t0 = 0.0      # 25/11: vuelve a SALIR de la mano
		_salida_t = 0.0
	params["beamOn"] = 1.0 if encendido else 0.0


## RAYO, un solo destello (11/11): el trazo se dibuja una vez desde AHORA y se apaga en `dur` s (dur 0 = vuelve al trazo de siempre). En el lab apaga también
## el chorro a los `dur` s; en el juego lo apaga HazGasJuego con la vida del hechizo.
func destello(dur: float = 0.1) -> void:
	rayo_destello = maxf(dur, 0.0)
	_destello_t0 = frame * DT
	if dur > 0.0:
		chorro(true)


func es_agua() -> bool:
	return elemento == "agua"


## Cambia de elemento en vivo (lab: Z con el gas puesto). Rehace la simulación (el agua no puede heredar el fuego de la rejilla).
func poner_elemento(e: String) -> void:
	elemento = e if e in ELEMENTOS else "fuego"
	if not is_inside_tree():
		return
	_aplicar_elemento()
	if not haz_cfg.is_empty():
		configurar_haz(haz_cfg)
	elif listo():
		crear_solver(calidad)
	_aplicar_dibujo()


## Los parámetros de la simulación del elemento: los del fuego (los de la demo, tal cual) o los mismos con PARAMS_AGUA encima. El agua se dibuja siempre en toon.
func _aplicar_elemento() -> void:
	for e in PARAMS_ELEMENTO:
		for k in PARAMS_ELEMENTO[e]:
			params[k] = _params_fuego.get(k, params[k])
	var pe: Dictionary = PARAMS_ELEMENTO.get(elemento, {})
	for k in pe:
		params[k] = pe[k]
	if elemento == "viento" and bool(toon_viento.get("cintas", false)):
		for k in PARAMS_VIENTO_CINTAS:
			params[k] = PARAMS_VIENTO_CINTAS[k]
	if elemento != "fuego":
		toon = true
	if not modo_juego:                    # en el lab, las barras enseñan los valores del elemento (en el juego no hay HUD: no se tocan, así no redondean nada)
		for k in _sliders:
			(_sliders[k] as HSlider).value = float(params[k])


## La paleta del agua (AguaPaleta, la del agua del mundo) en una textura de 8 x 1 (sRGB) para raymarch_toon_agua.glsl: 0 HONDO, 1 SOMERO, 2 ESPUMA, 3 CAUSTICAS, 4 LECHO, 5 FRESNEL.
static func paleta_agua() -> ImageTexture:
	return paleta_de([AguaPaletaGas.HONDO, AguaPaletaGas.SOMERO, AguaPaletaGas.ESPUMA, AguaPaletaGas.CAUSTICAS, AguaPaletaGas.LECHO, AguaPaletaGas.FRESNEL, AguaPaletaGas.FRESNEL, AguaPaletaGas.FRESNEL])


## Una paleta de hasta 8 colores (sRGB) en una textura de 8 x 1 para los raymarch toon de agua, viento y rayo.
static func paleta_de(cols: Array) -> ImageTexture:
	var img: Image = Image.create(8, 1, false, Image.FORMAT_RGBA8)
	for i in 8:
		img.set_pixel(i, 0, cols[mini(i, cols.size() - 1)])
	return ImageTexture.create_from_image(img)


func entorno() -> Environment:
	if _env == null:
		_env = Environment.new()
		_env.background_mode = Environment.BG_COLOR
		_env.background_color = Color(0, 0, 0)
		_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		_env.ambient_light_color = Color(0, 0, 0)
		_env.ambient_light_energy = 0.0
		_env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
		# renderer.toneMapping = ACESFilmicToneMapping con exposición 0,85. El ACESFilmic de three hace color · exposición / 0,6 y el ajuste de Hill; el ACES de
		# Godot hace el MISMO ajuste con color · 1,8 · exposición y divide por el blanco mapeado. 1,8 · 0,787 = 0,85 / 0,6 y blanco 16 (el ajuste ya está en su asíntota).
		_env.tonemap_mode = Environment.TONE_MAPPER_ACES
		_env.tonemap_exposure = 0.85 / 0.6 / 1.8
		_env.tonemap_white = 16.0
		# bloom(min(hdr, 9), 0.32, 0.55, 1.1) de main.js: en Godot, el glow (umbral 1,1, aditivo, niveles medios y anchos)
		_env.glow_enabled = true
		_env.glow_hdr_threshold = 1.1
		_env.glow_hdr_luminance_cap = 9.0
		_env.glow_intensity = 0.32
		_env.glow_strength = 1.0
		_env.glow_bloom = 0.0
		_env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
		for i in 7:
			_env.set_glow_level(i, [0.0, 0.0, 1.0, 1.0, 1.0, 1.0, 0.6][i])
	return _env


# ------------------------------------------------------------------------------------------------------------------------------------------------ bucle

func _process(delta: float) -> void:
	if not listo():
		return
	# Un paso de simulación por cada 1/60 s, sea cual sea la pantalla (main.js loop: now - lastStep >= DT * 900 ms).
	_acum += delta
	if not pausa and _acum >= DT * 0.9:
		_acum = 0.0
		var t: float = frame * DT
		var tg: Vector3 = params["target"]
		tg.y = _target_base.y + sin(t * 0.7) * 0.5 * escala_masa
		tg.z = _target_base.z + sin(t * 0.43) * 0.7 * escala_masa
		params["target"] = tg
		if float(params["beamOn"]) > 0.5:
			_corte_t0 = -1.0
		elif _corte_t0 < 0.0:
			_corte_t0 = t
		var datos: PackedFloat32Array = parametros_gpu(t)
		RenderingServer.call_on_render_thread(solver.paso.bind(datos, true, not toon))     # el toon no usa la luz por volúmenes
		frame += 1
	if vista == "orbita":
		_mover_camara(frame * DT)
	elif vista == "juego" and camara_juego != null and is_instance_valid(camara_juego):
		if not camara_juego.current:
			camara_juego.make_current()
	var m2d: Transform3D = global_transform.affine_inverse()
	efecto.mundo_a_dominio = m2d
	var cam_act: Camera3D = get_viewport().get_camera_3d()
	if cam_act != null:
		efecto.proyeccion = cam_act.get_camera_projection()
		efecto.camara = cam_act.global_transform
	efecto.temporal = temporal
	efecto.identidad = 1.0 if identidad_on() else 0.0
	efecto.toon = toon
	efecto.agua = es_agua()
	efecto.dibujo = String(DIBUJO_ELEMENTO.get(elemento, ""))
	efecto.tex_1 = solver.flujo if elemento == "rayo" else RID()
	if toon:
		var tp: Dictionary = toon_params
		if es_agua():
			var ta: Dictionary = toon_agua
			efecto.toon_param = PackedFloat32Array([ta["umbral"], ta["blandura"], ta["contraste"], ta["opac_max"], ta["k_T"], ta["opac_min"], ta["amplitud"], float(ta["escala"]) / escala_masa,
				ta["causticas"], ta["fresnel"], ta["escala_rampa"], frame * DT, ta["flujo"], AguaPaletaGas.BANDAS, ta["profundidad"], mundo_tam.x / float(solver.res.x)])
		elif elemento == "viento":
			var tv: Dictionary = toon_viento
			var ci: bool = bool(tv.get("cintas", false))
			efecto.toon_param = PackedFloat32Array([tv["umbral"], tv["grosor_cintas"] if ci else tv["grosor"], 0.0, tv["opacidad_cintas"] if ci else tv["opacidad"],
				tv["grosor_lazo"], tv["velo"], 1.0 if ci else 0.0, 1.0 if bool(tv.get("mano_grande", false)) else 0.0,
				tv["disuelve"], tv["polvo"], 0.0, frame * DT, -1.0 if _corte_t0 < 0.0 else frame * DT - _corte_t0, tv["mano"], tv["anillos"],
				mundo_tam.x / float(solver.res.x)])
		elif elemento == "rayo":
			var tr: Dictionary = toon_rayo
			efecto.toon_param = PackedFloat32Array([tr["grosor"], tr["zigzag"], tr["halo"], tr["arcos"], tr["k_T"], tr["saltos"], tr["grosor_arco"], tr["periodo"],
				tr["umbral_arco"], tr["brillo"], tr["ramas"], frame * DT, tr["opacidad"], _destello_t0, rayo_destello, mundo_tam.x / float(solver.res.x)])
		else:
			efecto.toon_param = PackedFloat32Array([tp["umbral"], tp["blandura"], tp["contraste"], tp["tope"], tp["k_T"], tp["k_c"], tp["amplitud"], float(tp["escala"]) / escala_masa,
				tp["umbral_humo"], tp["opacidad_humo"], tp["escala_rampa"], frame * DT, tp["sube"], tp["chisporroteo"], tp["profundidad"], mundo_tam.x / float(solver.res.x)])
		var rids: Array[RID] = []
		for tx in ({"agua": _toon_tex_agua, "viento": _toon_tex_viento, "rayo": _toon_tex_rayo}.get(elemento, _toon_tex) as Array):
			var r: RID = RenderingServer.texture_get_rd_texture((tx as Texture2D).get_rid()) if tx != null else RID()
			if r.is_valid():
				rids.append(r)
		efecto.toon_tex = rids
		efecto.limite_x = limite_salida()
	efecto.aspecto = PackedFloat32Array([params["thickness"], params["relief"], params["edge"], params["smokeAlbedo"], params["flameBody"], params["emitGain"],
		params["fireOnSmoke"], params["farOnSmoke"], params["lampOnSmoke"], 1.0 if toon else params["saturacion"], 0.0 if toon else params["vineta"]])
	# 27/12/2026 (GOLPE DIBUJADO, Pablo): el fuego no se corta en un enemigo; su dibujo toon (que tampoco usa look0 / look1) recibe los cuerpos que cruza y
	# pinta una llamarada que se abre a su alrededor. Solo en el juego y solo dibujo: el gas y la lógica no cambian.
	var golpe_fuego: bool = toon and elemento == "fuego" and modo_juego and golpe_dibujado > 0.0 and not rayo_cuerpos.is_empty()
	efecto.golpe = golpe_dibujado if (golpe_fuego or elemento == "viento") else 0.0
	if elemento == "rayo" or elemento == "viento" or golpe_fuego:
		# 11/11 (3070): el dibujo del rayo no usa look0 / look1 (los del realista): ahí van los dos CUERPOS a los que saltan las ramas (w = radio; 0 = no hay)
		# 13/11 (Pablo: «los jirones se aglutinan delante, deberían envolver el elemento»): el VIENTO también los lee: sus lazos del choque ENVUELVEN el primer
		# cuerpo (la esfera del lab; en el juego, el enemigo u objeto que golpea la lógica). Sin cuerpo (un muro), los lazos se pegan a la cara y se abren por ella.
		if not modo_juego:
			rayo_cuerpos.clear()
			if obstaculo == "esfera":
				var sc: Vector3 = params["shieldC"]
				rayo_cuerpos.append(Vector4(sc.x, sc.y, sc.z, float(params["shieldR"])))
			if elemento == "rayo" and rayo_destello > 0.0 and frame * DT - _destello_t0 > rayo_destello and float(params["beamOn"]) > 0.5:
				chorro(false)
		var asp: PackedFloat32Array = efecto.aspecto
		for i in 2:
			var cb: Vector4 = rayo_cuerpos[i] if i < rayo_cuerpos.size() else Vector4.ZERO
			if golpe_fuego and cb.w > GOLPE_RADIO_MAX / metros_por_unidad and haz_der.has("nozzle"):
				# enemigo grande: la llamarada no lo tapa entero; se queda del tamaño tope y se pega a la cara que mira al chorro
				var tope_r: float = GOLPE_RADIO_MAX / metros_por_unidad
				var dir_h: Vector3 = ((haz_der["target"] as Vector3) - (haz_der["nozzle"] as Vector3)).normalized()
				var c3: Vector3 = Vector3(cb.x, cb.y, cb.z) - dir_h * (cb.w - tope_r)
				cb = Vector4(c3.x, c3.y, c3.z, tope_r)
			asp[i * 4] = cb.x
			asp[i * 4 + 1] = cb.y
			asp[i * 4 + 2] = cb.z
			asp[i * 4 + 3] = cb.w
		efecto.aspecto = asp
	var m2d_p: Projection = Projection(m2d)
	for m in _mat_roca:
		m.set_shader_parameter("mundo_a_dominio", m2d_p)
		m.set_shader_parameter("mundo_lo", mundo_lo)
		m.set_shader_parameter("mundo_tam", mundo_tam)
		m.set_shader_parameter("fire_on_rock", params["fireOnRock"])
		m.set_shader_parameter("lamp_on_rock", params["lampOnRock"])
		m.set_shader_parameter("key_pos", params["keyPos"])
	for mc in [_mat_chispas_real, _mat_chispas_toon, _mat_gotas, _mat_hojas, _mat_chispas_rayo]:
		mc.set_shader_parameter("dominio_a_mundo", Projection(global_transform))
	_mat_chispas.set_shader_parameter("paleta", params["paleta"])
	_medir(delta)


## El bloque Parametros de gas_comun.glslinc (17 vec4).
func parametros_gpu(t: float) -> PackedFloat32Array:
	var p: Dictionary = params
	var noz: Vector3 = p["nozzle"]
	var tg: Vector3 = p["target"]
	var tipo: float = {"esfera": 0.0, "muro": 1.0, "campo": 3.0}.get(obstaculo, 2.0)
	if modo_juego and not prims_dom.is_empty():
		tipo = 3.0                  # en el juego el mundo real cuenta SIEMPRE (árboles y escalones junto a un haz que acaba al aire), haya tope o no
	var c: Vector3 = muro_c if obstaculo == "muro" else p["shieldC"]
	var h: Vector3 = muro_h
	var cont: Vector3 = contacto()
	var kp: Vector3 = p["keyPos"]
	return PackedFloat32Array([
		noz.x, noz.y, noz.z, p["beamOn"],
		tg.x, tg.y, tg.z, p["beamSpeed"],
		c.x, c.y, c.z, tipo,
		h.x, h.y, h.z, p["shieldR"],
		1.0, 0.0, 0.0, float(p["wrap"]) * escala_masa,
		0.0, 1.0, 0.0, t,
		0.0, 0.0, 1.0, DT,
		cont.x, cont.y, cont.z, p["beamR0"],
		p["beamR1"], p["burnRate"], 0.0 if es_agua() and obstaculo == "nada" else p["heat"], p["sootYield"],     # agua al aire: sin mancha de choque
		p["expansion"], p["cool"], p["sootFade"], p["dustFade"],
		p["buoyancy"], p["weight"], p["drag"], p["wind"],
		p["push"], p["confine"], p["subgrid"], p["viscosity"],
		p["turbulence"], p["paleta"], 1.0 if _acantilado == null or _acantilado.visible else 0.0, escala_masa,
		kp.x, kp.y, kp.z, float(CODIGO_ELEMENTO.get(elemento, 0.0)),
		mundo_lo.x, mundo_lo.y, mundo_lo.z, 0.0 if obstaculo == "nada" else 1.0,          # CHOQUE (gas_comun.glslinc): el haz acaba contra algo
		mundo_tam.x, mundo_tam.y, mundo_tam.z, 1.0 if elemento == "viento" and bool(toon_viento.get("cintas", false)) else 0.0,      # VIENTO_CINTAS (gas_comun.glslinc)
		# 29/12 (unión de ramas): las dos usaban k5.z. TAPA se queda en z y el alcance del objeto (REAC_OBJ) pasa a w, igual que en gas_comun.glslinc.
		escala_k, clampf(reaccion, 0.0, 1.0), clampf(tapa, 0.0, 1.0), maxf(alcance_objeto, 0.0) / maxf(metros_por_unidad, 0.001)])                                           # ESC_K (12/11, tamaño de los haces)


## Distancia con signo al obstáculo y su normal (la misma que obst_sd de gas_comun.glslinc). [sd, n]
func sd_obstaculo(w: Vector3) -> Array:
	if obstaculo == "esfera":
		var d: Vector3 = w - (params["shieldC"] as Vector3)
		var l: float = d.length()
		return [l - float(params["shieldR"]), d / maxf(l, 0.001)]
	if obstaculo == "campo" or (modo_juego and not prims_dom.is_empty()):
		return sd_prims(prims_dom, w)
	if obstaculo != "muro":
		return [1000.0, Vector3.UP]
	var q: Vector3 = w - muro_c
	var hq: Vector3 = q.abs() - muro_h
	var afuera: float = hq.max(Vector3.ZERO).length()
	var dentro: float = minf(maxf(hq.x, maxf(hq.y, hq.z)), 0.0)
	var n: Vector3
	if afuera > 0.0:
		n = q.sign() * hq.max(Vector3.ZERO) / afuera
	elif hq.x > hq.y and hq.x > hq.z:
		n = Vector3(signf(q.x), 0, 0)
	elif hq.y > hq.z:
		n = Vector3(0, signf(q.y), 0)
	else:
		n = Vector3(0, 0, signf(q.z))
	return [afuera + dentro, n]


## La misma distancia que solido.glsl, en la CPU (pruebas y punto de contacto): [sd, n] del mínimo sobre las primitivas.
static func sd_prims(pr: PackedFloat32Array, w: Vector3) -> Array:
	var mejor: float = 1000.0
	var nm: Vector3 = Vector3.UP
	for i in range(0, pr.size() - 11, 12):
		var a: Vector3 = Vector3(pr[i], pr[i + 1], pr[i + 2])
		var b: Vector3 = Vector3(pr[i + 4], pr[i + 5], pr[i + 6])
		var sd: float
		var n: Vector3
		if pr[i + 3] < 0.5:
			var ex: Vector3 = Vector3(pr[i + 8], 0.0, pr[i + 9])
			var ez: Vector3 = Vector3(pr[i + 10], 0.0, pr[i + 11])
			var d: Vector3 = w - a
			var l: Vector3 = Vector3(d.dot(ex), d.y, d.dot(ez))
			var hq: Vector3 = l.abs() - b
			var afuera: float = hq.max(Vector3.ZERO).length()
			sd = afuera + minf(maxf(hq.x, maxf(hq.y, hq.z)), 0.0)
			var gl: Vector3
			if afuera > 0.0:
				gl = l.sign() * hq.max(Vector3.ZERO) / afuera
			elif hq.x > hq.y and hq.x > hq.z:
				gl = Vector3(signf(l.x), 0, 0)
			elif hq.y > hq.z:
				gl = Vector3(0, signf(l.y), 0)
			else:
				gl = Vector3(0, 0, signf(l.z))
			n = ex * gl.x + Vector3(0, gl.y, 0) + ez * gl.z
		else:
			var pa: Vector3 = w - a
			var ba: Vector3 = b - a
			var hh: float = clampf(pa.dot(ba) / maxf(ba.dot(ba), 1e-6), 0.0, 1.0)
			var v: Vector3 = pa - ba * hh
			n = v.normalized() if v.length() > 1e-4 else Vector3.UP
			sd = v.length() - pr[i + 7]
		if sd < mejor:
			mejor = sd
			nm = n
	return [mejor, nm]


## sources.js: contact = shieldC + normalize(nozzle - shieldC) * (R + 0,35). Con SDF: el punto de la piel más cercano a la boquilla, a 0,35 m hacia fuera.
func contacto() -> Vector3:
	var noz: Vector3 = params["nozzle"]
	if obstaculo == "nada":
		return params["target"]
	if obstaculo == "campo" and not haz_der.is_empty():
		return Vector3(-(float(haz_der["d_u"]) - 0.35 * escala_masa), noz.y, 0.0)          # 0,35 M delante de la cara que dice la lógica
	var r: Array = sd_obstaculo(noz)
	return noz - (r[1] as Vector3) * (float(r[0]) - 0.35 * escala_masa)


func _medir(delta: float) -> void:
	_t_medida += delta
	_n_medida += 1
	var tg: Dictionary = solver.tiempos_gpu()
	for k in tg:
		_acum_gpu[k] = float(_acum_gpu.get(k, 0.0)) + float(tg[k])
	_acum_gpu["_n"] = int(_acum_gpu.get("_n", 0)) + (1 if not tg.is_empty() else 0)
	var vp: float = RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	_acum_gpu["_vp"] = float(_acum_gpu.get("_vp", 0.0)) + vp
	if _t_medida >= 0.5:
		var n: int = maxi(int(_acum_gpu.get("_n", 0)), 1)
		gpu_ms = {}
		for k in _acum_gpu:
			if not String(k).begins_with("_"):
				gpu_ms[k] = float(_acum_gpu[k]) / n
		gpu_viewport_ms = float(_acum_gpu["_vp"]) / _n_medida
		var fps: float = _n_medida / _t_medida
		_t_medida = 0.0
		_n_medida = 0
		_acum_gpu.clear()
		if _linea != null:
			var r: Vector3i = solver.res
			_linea.text = "%s %dx%dx%d  %.1fM celdas  %d fps  gpu %.1f ms (sim %.1f · luz %.1f · chispas %.2f · volumen %.1f · fotograma entero %.1f)  %s · paleta %s%s%s\n" % [
				calidad, r.x, r.y, r.z, solver.celdas / 1.0e6, roundi(fps), float(gpu_ms.get("total", 0.0)),
				float(gpu_ms.get("gas", 0.0)) + float(gpu_ms.get("velocidad", 0.0)), float(gpu_ms.get("luz", 0.0)), float(gpu_ms.get("chispas", 0.0)),
				float(gpu_ms.get("volumen", 0.0)), gpu_viewport_ms, obstaculo, "pablo" if float(params["paleta"]) > 0.5 else "demo", " · CHORRO APAGADO" if float(params["beamOn"]) < 0.5 else "", " · PAUSA" if pausa else ""] + _texto_haz() \
					+ " · reacción del choque %.2f (AvPág/RePág)" % reaccion + " · identidad %s (Tab)" % ("sí" if identidad_on() else "no")


# ------------------------------------------------------------------------------------------------------------------------------------------------ cámara

## main.js moveCamera: vuelta lenta alrededor del escenario, baja y a tres cuartos.
func _mover_camara(t: float) -> void:
	var a: float = 0.1 + sin(t * 0.13) * 0.32
	_cam.global_transform = global_transform * Transform3D(Basis(), Vector3(1.4 + sin(a) * 23.0, 4.6 + sin(t * 0.21) * 1.4, cos(a) * 23.0))
	_cam.look_at(global_transform * Vector3(1.4, 2.4, 0.0), Vector3.UP)


func _colocar_camara() -> void:
	if vista == "juego" or _cam == null:
		return
	var foco: Vector3 = Vector3(1.4, 2.4, 0.0)
	var o: Vector3 = Vector3(sin(_orbita.x) * cos(_orbita.y), sin(_orbita.y), cos(_orbita.x) * cos(_orbita.y)) * _orbita.z
	_cam.global_transform = global_transform * Transform3D(Basis(), foco + o)
	_cam.look_at(global_transform * foco, Vector3.UP)


## Cámara fija dada en coordenadas del DOMINIO (para las capturas).
func camara_en(desde: Vector3, mira: Vector3, fov: float = 32.0) -> void:
	vista = "demo"
	_cam.fov = fov
	_cam.global_transform = global_transform * Transform3D(Basis(), desde)
	_cam.look_at(global_transform * mira, Vector3.UP)


func _input(ev: InputEvent) -> void:
	if modo_juego:
		return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		var k: InputEventKey = ev as InputEventKey
		if k.keycode == KEY_F12:
			return                       # Mayús+F12 lo maneja el lab (cambia de obstáculo o sale)
		var usada: bool = true
		if k.keycode == KEY_G and elemento == "rayo":
			destello(0.1)                    # 11/11: rayo de un solo destello (hechizo de 0,1 s); ESPACIO vuelve al chorro de siempre
			get_viewport().set_input_as_handled()
			return
		match k.keycode:
			KEY_SPACE:
				rayo_destello = 0.0
				chorro(float(params["beamOn"]) < 0.5)    # main.js beamToggled
			KEY_C:
				poner_vista(VISTAS[(VISTAS.find(vista) + 1) % VISTAS.size()] if camara_juego != null else ("orbita" if vista == "demo" else "demo"))
			KEY_U:
				cambiar_haz("largo", 1.2)
			KEY_J:
				cambiar_haz("largo", 1.0 / 1.2)
			KEY_I:
				cambiar_haz("alto", 1.2)
			KEY_K:
				cambiar_haz("alto", 1.0 / 1.2)
			KEY_O:
				cambiar_haz("ancho", 1.2)
			KEY_L:
				cambiar_haz("ancho", 1.0 / 1.2)
			KEY_E:
				poner_escala(ESCALA_MAX if escala_k < (ESCALA_BASE + ESCALA_MAX) * 0.5 else ESCALA_BASE)      # 12/11: haz básico ↔ máximo
			KEY_N:
				cambiar_haz("tam", 1.0 / 1.2)
			KEY_M:
				cambiar_haz("tam", 1.2)
			KEY_V:
				cambiar_haz("dist", 1.0 / 1.2)
			KEY_F:
				cambiar_haz("dist", 1.2)
			KEY_B:
				if haz_cfg.is_empty():
					poner_obstaculo("muro" if obstaculo == "esfera" else "esfera")
				else:
					var c: Dictionary = haz_cfg.duplicate()
					c["obstaculo"] = {"esfera": "caja", "caja": "nada"}.get(String(c.get("obstaculo", "esfera")), "esfera")
					configurar_haz(c)
			KEY_1:
				crear_solver("low")
			KEY_2:
				crear_solver("med")
			KEY_3:
				crear_solver("high")
			KEY_4:
				crear_solver("ultra")
			# 26/12: la reacción del choque, en vivo. Iba en Z / X y le quitaba al lab su Z (cambiar de elemento) y su X (limpiar): con el gas puesto no se
			# podía salir del fuego (Pablo: «¿cómo paso de fuego?»). Ahora AvPág baja y RePág sube; Z y X vuelven a ser del lab.
			KEY_PAGEDOWN:
				reaccion = clampf(snappedf(reaccion - 0.15, 0.05), 0.0, 1.0)
			KEY_PAGEUP:
				reaccion = clampf(snappedf(reaccion + 0.15, 0.05), 0.0, 1.0)
			KEY_TAB:
				ProjectSettings.set_setting(AJUSTE_IDENTIDAD, not identidad_on())     # 26/12: identidad del elemento sí / no (antes y después; no se guarda)
			KEY_T:
				temporal = not temporal
			KEY_R:
				poner_toon(not toon)
			KEY_Y:
				params["paleta"] = 0.0 if float(params["paleta"]) > 0.5 else 1.0
			KEY_P:
				pausa = not pausa
			KEY_H:
				mostrar_hud = not mostrar_hud
				_hud.visible = mostrar_hud
			_:
				usada = false
		if usada:
			get_viewport().set_input_as_handled()


func _unhandled_input(ev: InputEvent) -> void:
	if modo_juego:
		return
	if vista == "juego":
		return
	if ev is InputEventMouseButton:
		var mb: InputEventMouseButton = ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_arrastrando = mb.pressed
			if mb.pressed and vista == "orbita":
				vista = "demo"                 # la vuelta automática para en cuanto se coge la cámara (main.js cameraGrabbed)
		elif mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_orbita.z = clampf(_orbita.z * (0.92 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.08), 7.0, 45.0)
			_colocar_camara()
	elif ev is InputEventMouseMotion and _arrastrando:
		var mm: InputEventMouseMotion = ev as InputEventMouseMotion
		_orbita.x -= mm.relative.x * 0.006
		_orbita.y = clampf(_orbita.y + mm.relative.y * 0.006, 0.02, PI * 0.49)        # maxPolarAngle 0,49 π: siempre por encima del suelo
		_colocar_camara()


# ------------------------------------------------------------------------------------------------------------------------------------------------ escena

func _montar_escena() -> void:
	# 22/12/2026: en el juego el suelo, el acantilado y el muro de la demo están siempre escondidos (`_aplicar_dibujo`): conservan su malla y su material, pero no se
	# lee la roca de 1024 px, que nadie retenía y se volvía a descomprimir en cada haz.
	var roca: Texture2D = null if modo_juego else load("res://presentacion/vfx/haz_gas/roca_1024.png") as Texture2D
	var sh: Shader = load("res://presentacion/vfx/haz_gas/haz_gas_roca.gdshader") as Shader
	# stage.js: suelo de 90 x 90 y acantilado de 90 x 40 en z = -6
	_suelo = MeshInstance3D.new()
	_suelo.name = "SueloGas"
	var pm: PlaneMesh = PlaneMesh.new()
	pm.size = Vector2(90, 90)
	_suelo.mesh = pm
	_suelo.material_override = _roca(sh, roca, 0, 2.2)
	add_child(_suelo)
	_acantilado = MeshInstance3D.new()
	_acantilado.name = "Acantilado"
	var pa: PlaneMesh = PlaneMesh.new()
	pa.size = Vector2(90, 40)
	pa.orientation = PlaneMesh.FACE_Z
	_acantilado.mesh = pa
	_acantilado.position = Vector3(0, 20, mundo_lo.z)
	_acantilado.material_override = _roca(sh, roca, 1, 4.0)
	add_child(_acantilado)
	_muro = MeshInstance3D.new()
	_muro.name = "MuroGas"
	var bm: BoxMesh = BoxMesh.new()
	bm.size = muro_h * 2.0
	_muro.mesh = bm
	_muro.position = muro_c
	_mat_muro_roca = _roca(sh, roca, 2, 3.0)
	_muro.material_override = _mat_muro_roca
	_muro.visible = false
	add_child(_muro)
	# Modo toon: la esfera y el muro con el gris del muro de prueba del lab (lab_vfx_comparativa_3d.gd _muro_haz), iluminados por el sol del lab.
	_mat_lab = StandardMaterial3D.new()
	_mat_lab.albedo_color = Color(0.5, 0.5, 0.52)
	_mat_lab.roughness = 0.95
	_esfera = MeshInstance3D.new()
	_esfera.name = "EsferaGas"
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = float(params["shieldR"])
	sm.height = float(params["shieldR"]) * 2.0
	_esfera.mesh = sm
	_esfera.position = params["shieldC"]
	_esfera.material_override = _mat_lab
	_esfera.visible = false
	add_child(_esfera)
	# figures.js
	var mat_fig: ShaderMaterial = ShaderMaterial.new()
	mat_fig.shader = load("res://presentacion/vfx/haz_gas/haz_gas_figura.gdshader") as Shader
	_defensor = Node3D.new() if modo_juego else _figura(1.0, mat_fig)      # 22/12/2026: en el juego está escondido: un nodo vacío, como `Atacante`
	_defensor.name = "Defensor"
	_defensor.position = Vector3((params["shieldC"] as Vector3).x - 0.2, 0, 0)
	add_child(_defensor)
	_atacante = _jugadora_atacante(mat_fig)
	# sparks.js: 1000 quads instanciados
	_mat_chispas_real = ShaderMaterial.new()
	_mat_chispas_real.shader = load("res://presentacion/vfx/haz_gas/haz_gas_chispas.gdshader") as Shader
	_mat_chispas_toon = ShaderMaterial.new()
	_mat_chispas_toon.shader = load("res://presentacion/vfx/haz_gas/haz_gas_chispas_toon.gdshader") as Shader
	_mat_gotas = ShaderMaterial.new()
	_mat_gotas.shader = load("res://presentacion/vfx/haz_gas/haz_gas_gotas_toon.gdshader") as Shader
	_mat_gotas.set_shader_parameter("tono_b", AguaPaletaGas.SOMERO)
	_mat_gotas.set_shader_parameter("tono_c", AguaPaletaGas.ESPUMA)
	# viento: hojas (1 de cada 8, más gordas); rayo: chispas amarillas con cabeza blanca (1 de cada 2). El mismo shader de trazos que las gotas.
	_mat_hojas = _mat_gotas.duplicate() as ShaderMaterial
	_mat_hojas.set_shader_parameter("tono_b", VIENTO_HOJA)
	_mat_hojas.set_shader_parameter("tono_c", VIENTO_CLARO)
	_mat_hojas.set_shader_parameter("cada", 24)                 # refuerzo del viento (11/11): menos hojas (antes 8) y más grandes
	_mat_hojas.set_shader_parameter("grosor", 4.5)
	_mat_hojas.set_shader_parameter("mechones", true)            # 11/11 (choque y viento): y MECHONES de aire blancos (2 de cada 8; chispas.glsl)
	_mat_hojas.set_shader_parameter("tono_mechon", VIENTO_LINEA)
	# 11/11 (choque con identidad, Pablo: «chispas para el rayo»): el rayo tiene su propio dibujo de CHISPAS ELÉCTRICAS (zigzag, rama, parpadeo) en los azules
	# del rayo de gas: núcleo blanco azulado, cuerpo HALO_BORDE, borde HALO.
	_mat_chispas_rayo = ShaderMaterial.new()
	_mat_chispas_rayo.shader = load("res://presentacion/vfx/haz_gas/haz_gas_chispas_rayo.gdshader") as Shader
	_mat_chispas_rayo.set_shader_parameter("nucleo", RAYO_GAS_NUCLEO)
	_mat_chispas_rayo.set_shader_parameter("cuerpo", RayoPaletaGas.HALO_BORDE)
	_mat_chispas_rayo.set_shader_parameter("borde", RayoPaletaGas.HALO)
	_mat_chispas_rayo.set_shader_parameter("cada", RAYO_CHISPAS_CADA)
	# 11/11 (3070, pendiente del 468: «demasiadas gotas finas»): el agua dibuja 1 de cada GOTAS_CADA (antes 3) y más gordas (GOTAS_GROSOR, antes 1).
	# Se pone DESPUÉS de duplicar: las hojas no cambian. 11/11 (choque): las gotas son LÁGRIMAS y al tocar el suelo SALPICAN (anillo); `agua` en el shader.
	_mat_gotas.set_shader_parameter("cada", GOTAS_CADA)
	_mat_gotas.set_shader_parameter("grosor", GOTAS_GROSOR)
	_mat_gotas.set_shader_parameter("agua", true)
	_mat_chispas = _mat_chispas_real
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	mm.instance_count = HazGasSolver.N_CHISPAS
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
	mm.custom_aabb = AABB(Vector3(-200, -200, -200), Vector3(400, 400, 400))
	_chispas_mi = MultiMeshInstance3D.new()
	_chispas_mi.name = "Chispas"
	_chispas_mi.multimesh = mm
	_chispas_mi.material_override = _mat_chispas
	_chispas_mi.custom_aabb = mm.custom_aabb
	_chispas_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_chispas_mi)


func _roca(sh: Shader, tex: Texture2D, modo: int, llanura: float) -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("roca", tex)
	m.set_shader_parameter("modo", modo)
	m.set_shader_parameter("llanura", llanura)
	m.set_shader_parameter("mundo_lo", mundo_lo)
	m.set_shader_parameter("mundo_tam", mundo_tam)
	m.set_shader_parameter("mundo_a_dominio", Projection(Transform3D.IDENTITY))
	_mat_roca.append(m)
	return m


## figures.js figure(reach): postura apoyada mirando a +x con reach 1; los dos brazos empujan hacia el otro. Unos 1,8 m. Cápsulas: solo se leen como sombras contra el fuego.
func _figura(reach: float, mat: Material) -> Node3D:
	var g: Node3D = Node3D.new()
	var f: Callable = func(x: float) -> float: return x * reach
	var miembros: Array = [
		[[f.call(-0.05), 0.95, 0], [f.call(0.08), 1.42, 0], 0.17],
		[[f.call(-0.05), 0.92, 0.1], [f.call(-0.42), 0.48, 0.16], 0.075],
		[[f.call(-0.42), 0.48, 0.16], [f.call(-0.5), 0.04, 0.18], 0.065],
		[[f.call(-0.05), 0.92, -0.1], [f.call(0.32), 0.5, -0.14], 0.075],
		[[f.call(0.32), 0.5, -0.14], [f.call(0.28), 0.04, -0.16], 0.065],
		[[f.call(0.08), 1.5, 0.16], [f.call(0.52), 1.42, 0.12], 0.055],
		[[f.call(0.52), 1.42, 0.12], [f.call(0.9), 1.5, 0.04], 0.05],
		[[f.call(0.08), 1.5, -0.16], [f.call(0.5), 1.38, -0.12], 0.055],
		[[f.call(0.5), 1.38, -0.12], [f.call(0.9), 1.48, -0.04], 0.05]]
	for mb in miembros:
		var a: Vector3 = Vector3(mb[0][0], mb[0][1], mb[0][2])
		var b: Vector3 = Vector3(mb[1][0], mb[1][1], mb[1][2])
		var r: float = mb[2]
		var mi: MeshInstance3D = MeshInstance3D.new()
		var cm: CapsuleMesh = CapsuleMesh.new()
		cm.radius = r
		cm.height = a.distance_to(b) + 2.0 * r          # CapsuleGeometry(r, largo) de three: largo = el tramo recto
		mi.mesh = cm
		mi.material_override = mat
		mi.position = (a + b) * 0.5
		mi.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
		g.add_child(mi)
	var cabeza: MeshInstance3D = MeshInstance3D.new()
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = 0.13
	sm.height = 0.26
	cabeza.mesh = sm
	cabeza.material_override = mat
	cabeza.position = Vector3(f.call(0.12), 1.72, 0)
	g.add_child(cabeza)
	return g


## El atacante: la jugadora del juego (Pj3D, 1,8 m como la silueta de la demo, con el material de silueta) junto a la boquilla mirando al escudo.
## Si no carga el modelo, la silueta de cápsulas de la demo (figure(-1)).
func _jugadora_atacante(mat: Material) -> Node3D:
	if modo_juego and not ATACANTE_EN_JUEGO:
		# 21/12/2026 (tirón de 300 a 800 ms al crearse cada haz de agua o fuego en el bosque): en el juego `_aplicar_dibujo` esconde este nodo (y con él toda la jugadora
		# de la demo), pero cargarla (Pj3D, el modelo con su esqueleto y su AnimationPlayer) costaba ~250 ms cada vez. Se queda un nodo vacío con el mismo nombre.
		var vacio: Node3D = Node3D.new()
		vacio.name = "Atacante"
		add_child(vacio)
		return vacio
	var noz: Vector3 = params["nozzle"]
	var pj: Pj3D = Pj3D.new()
	pj.name = "Atacante"
	add_child(pj)
	if pj.cargar("jugadora_intermedia"):
		pj.set_alto(1.8)
		pj.position = Vector3(noz.x + 0.55, 0.0, noz.z)
		pj.rotation.y = -PI * 0.5           # los modelos miran a +Z: así mira a -X (al escudo)
		for mi in pj.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = mat
		pj.apagar_sombra()                  # la mancha de contacto del juego: aquí el suelo lo ilumina solo el fuego
		if pj._arbol != null:
			pj._arbol.active = false
		if pj._ap != null:
			pj._ap.active = true
			for rol in ["cast_empuje", "cast_mano_frente", "cast", "idle"]:        # el empuje a dos manos, como la silueta de la demo
				var c: String = pj.clip_de(rol)
				if c != "":
					pj._ap.play(c)
					break
		return pj
	remove_child(pj)
	pj.queue_free()
	var g: Node3D = _figura(-1.0, mat)
	g.name = "Atacante"
	g.position = Vector3(noz.x + 0.95, 0.02, noz.z)
	add_child(g)
	return g


# ------------------------------------------------------------------------------------------------------------------------------------------------ HUD (hud.js)

func _montar_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.name = "HudGas"
	_hud.layer = 20
	add_child(_hud)
	if modo_juego:
		return                                    # 22/12/2026: en el juego nunca se ve (ver `_ready`): ni rótulos ni las barras de los mandos en cada haz
	var fuente_col: Color = Color(0.81, 0.84, 0.9)
	_linea = Label.new()
	_linea.position = Vector2(12, 8)
	_linea.add_theme_font_size_override("font_size", 13)
	_linea.add_theme_color_override("font_color", fuente_col)
	_linea.text = "%s  compilando los shaders..." % calidad
	_hud.add_child(_linea)
	_ayuda = Label.new()
	_ayuda.anchor_top = 1.0
	_ayuda.anchor_bottom = 1.0
	_ayuda.offset_left = 12
	_ayuda.offset_top = -26
	_ayuda.add_theme_font_size_override("font_size", 12)
	_ayuda.add_theme_color_override("font_color", Color(fuente_col, 0.6))
	_ayuda.text = AYUDA
	_hud.add_child(_ayuda)
	var panel: VBoxContainer = VBoxContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -222
	panel.offset_right = -12
	panel.offset_top = 10
	panel.add_theme_constant_override("separation", 2)
	_hud.add_child(panel)
	for d in MANDOS:
		var et: Label = Label.new()
		et.add_theme_font_size_override("font_size", 12)
		et.add_theme_color_override("font_color", fuente_col)
		var sl: HSlider = HSlider.new()
		sl.min_value = 0.0
		sl.max_value = float(d[2])
		sl.step = float(d[2]) / 200.0
		sl.value = float(params[d[0]])
		sl.custom_minimum_size = Vector2(210, 16)
		sl.focus_mode = Control.FOCUS_NONE
		var nombre: String = d[0]
		var mostrar: Callable = func(v: float) -> void:
			et.text = "%s %s" % [d[1], ("%.3f" % v) if float(d[2]) < 1.0 else ("%.1f" % v)]
		sl.value_changed.connect(func(v: float) -> void:
			params[nombre] = v
			mostrar.call(v))
		mostrar.call(sl.value)
		panel.add_child(et)
		panel.add_child(sl)
		_sliders[nombre] = sl

