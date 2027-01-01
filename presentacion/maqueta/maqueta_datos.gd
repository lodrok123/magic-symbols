@abstract
# Maqueta (prueba_test2), capa 1 de 12: datos: constantes, estado y opciones de la maqueta (los `@export` y las variables de instancia).
extends Node3D

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func aplicar_cauce_profundo() -> void
@abstract func aplicar_agua_filtro() -> void

const TEST2 = preload("res://mundo/datos_nivel/datos_test2.gd")

const TINTE_PIEDRA = preload("res://presentacion/tinte_piedra_3d.gd")     # 7/12: piedra cálida de Terra Fina (`piedra_calida`)

const ESTILO_COMUN = preload("res://presentacion/estilo_comun_3d.gd")     # 5/12: estilo común de packs (bosque primero); Mayús+F12 lo alterna

const ARTE_ENTORNO = preload("res://presentacion/arte_entorno_3d.gd")     # 6/11: escombro en relieve, vapor por casilla y brotes de naturaleza (sin class_name: no pide reimportar)

const S: float = 2.3                ## lado de una casilla en unidades (la chibi mide ~1)

const ALTO: float = S * 0.45        ## alto de un bloque de tierra

## 23/10: la pared de la Cueva (`pared_foso_cueva.png`, 1024 × 512) cubre 2 S de ancho; en vertical se estira ×2 (= su proporción 2:1) para que las piedras no salgan alargadas.
const PARED_FOSO_ESCALA_V: float = 2.0

## La textura sale muy oscura (valor medio ~0,25) y con la luz de la cueva la pared de la charca se perdía en negro: se multiplica el albedo del costado (HDR: Color admite > 1).
const PARED_FOSO_BRILLO: float = 2.6

## 27/10: el mojado en la Cueva (ver `_construir_suelo`, estilo «cueva»): oscurece casi sin color, más brillo especular y menos rugoso.
const MOJADO_CUEVA_TINTE: Vector3 = Vector3(0.38, 0.4, 0.44)

const MOJADO_CUEVA_ESPEC: float = 1.0

const MOJADO_CUEVA_RUG: float = 0.12

## 6.16: el agua llega CASI a ras del bloque de hierba (4 cm por debajo; antes 0,6 × ALTO y se veía un escalón de 40 cm). El Lanzador y el
## Jugador leen esta constante, así que el nivel lógico del agua sube con la imagen.
const ALTO_AGUA: float = ALTO - 0.04

const VEL_ANDAR: float = 1.6

const VEL_CORRER: float = 3.0

const ZOOM_INICIAL: float = 6.0

const ZOOM_MINIMO: float = 2.0

const SEGUIMIENTO: float = 14.0

## Inclinación de la cámara, BLOQUEADA (Pablo, 6/10: «de momento lockeamos en 60 grados, siguiendo al personaje»). Solo el zoom +/- sigue libre.
## Para volver a probar otros ángulos, cambiar esta constante (las teclas R/F y 1/2/3 se quitaron).
## 27/11/2026 · PRUEBA de Pablo: 45º (antes 60º, bloqueada desde el 6/10); para volver, poner 60.
const INCLINACION: float = 45.0

const RAIZ: String = "res://arte/modelos/"

const SUELO: String = "res://arte/suelo_meshy/"

const VFX: String = "res://presentacion/vfx/"

const PRECALENTAR: float = 1.6

const RUNAS: String = VFX + "runas/"

## Cartel de Meshy: giro para que el tablero mire a la cámara y dónde queda el centro del tablero (MEDIDA 1.3).
const GIRO_CARTEL: float = 319.0

## Orientación a mano de una pieza concreta del mapa Test 2 (el de jugabilidad tiene la suya: Jugabilidad3D.GIROS): casilla (x, y) del mapa → grados sobre el eje vertical. Gana a todo lo demás
## (el giro aleatorio de cada casilla y los giros fijos del código). Ej.: Vector2i(12, 7): 90.0 gira 90° lo que haya en esa casilla.
const GIROS_CELDA: Dictionary = {
}

const RUNA_EN_TABLERO: Vector3 = Vector3(0.0, 1.0, 0.14)

## Si una pieza está en varias bibliotecas, se usa la de la primera. Antes que todas, las REGENERADAS sueltas de
## meshy/piezas/<id>.glb (una pieza por GLB; ver meshy/INTEGRAR_PIEZAS.cmd): sustituyen a la de la lámina.
const CARPETA_PIEZAS: String = Pieza3D.CARPETA_PIEZAS     ## la tabla vive en pieza_3d.gd (la usa también el editor)

const BIBLIOTECAS: Array = Pieza3D.BIBLIOTECAS     ## la tabla vive en pieza_3d.gd (la usa también el editor)

## Las piezas buenas de las bibliotecas nuevas sustituyen a las de la lámina (REGENERAR.md §1): árbol y pino
## (arboles_2), seto (arbusto_otono en vez de seto_seco), puesto (puesto_mercado) y arco (arco_ruina).
## Si la nueva falta, se usa la vieja.
const SUSTITUTAS: Dictionary = Pieza3D.SUSTITUTAS     ## la tabla vive en pieza_3d.gd (la usa también el editor)

## Empujables (todavía sin mecánica en la maqueta): cubos con la textura de tierra o de hielo.
const EMPUJABLES: Array = [["tierra", Vector2i(6, 33)], ["hielo", Vector2i(28, 26)]]

## Las texturas de suelo_meshy son claras para la paleta (V 0,8-0,99; ARTE.md pide 0,2-0,76): se oscurecen
## aquí y la luz vuelve a valores normales (antes se bajaba la luz y se apagaban también los personajes).
const OSCURECER_SUELO: float = 0.78

const LUZ_AMBIENTE: float = 0.6

const LUZ_SOL: float = 1.0

## Personajes: id del pipeline (res://arte/modelos/<id>.glb) y su alto en pantalla. Si falta, el sustituto.
const PJ_JUGADOR: Array = ["jugadora_intermedia", "jugadora_base", "woodland_wanderer", "chibi_elf_v2", "chibi_elf", "chibi_test"]   # 24/10: la jugadora nueva (jugadora_base, Mixamo + ropa por piezas) sustituye a la elfa de 100k (woodland_wanderer, 12/10), que queda de respaldo si falla la carga

const PJ_LIBRERA: Array = ["bookseller_chibi", "elfo_base", "chibi_test"]   # 22/10: elfo_base = el elfo básico de la familia (Tripo, clips de chibi_elf vía ClipsFamilia)

const PJ_GOBLIN: Array = ["goblin_warrior_chibi", "goblin_warrior"]

## Espadachín: el mismo modelo del guerrero con espada (Pj3D.MODELO_DE + Equipo3D.EQUIPO). Ocupa las "A" del
## mapa hasta que haya arquero en 3D.
const PJ_ESPADACHIN: Array = ["goblin_espadachin", "goblin_warrior_chibi"]

## Elemental de bosque (el enemigo élite lento; ver combate_3d.gd, ID_ELEMENTAL). Sin sustituto: si falta el modelo, no sale.
const PJ_ELEMENTAL: Array = ["elemental_bosque"]

## Personajes nuevos (6/10): la alquimista de los mercados, el arquero y el guardabosques. Sus GLB aún no están en el repo
## (COPIAR_MODELOS.cmd los copia desde el pipeline): mientras falten, `_personaje` usa el siguiente de la lista.
const PJ_ALQUIMISTA: Array = ["alchemist_elf", "elfo_base", "bookseller_chibi", "chibi_test"]   # 22/10: elfo_base, el elfo básico, antes que la librera

const PJ_ARQUERO: Array = ["goblin_archer_chibi", "goblin_espadachin", "goblin_warrior_chibi"]

const PJ_GUARDABOSQUES: Array = ["ranger_human", "bookseller_chibi", "chibi_test"]

const ALTO_PJ: Dictionary = {"woodland_wanderer": 1.0, "chibi_elf_v2": 1.0, "chibi_elf": 1.0, "chibi_test": 1.0, "bookseller_chibi": 0.95,
	"goblin_warrior_chibi": 0.85, "goblin_warrior": 0.85, "goblin_espadachin": 0.85, "goblin_tapadero": 0.85, "goblin_hondero": 0.85, "jugadora_base": 1.0,      # 24/10: la jugadora (base + ropa por piezas), primera de PJ_JUGADOR
	"alchemist_elf": 0.95, "elfo_base": 1.0, "goblin_archer_chibi": 0.85, "goblin_base": 0.85, "marimanta": 0.8,"goblin_asesino": 0.85, "ranger_human": 1.1,      # 10/10: el guardabosques (Meshy «Wolfwood Ranger») es un adulto: algo más alto que la elfa
	"elemental_bosque": 2.5,      # elite lento: el doble de alto que un goblin (0,85)
	"goblin_chaman": 0.85,       # 28/10: el chamán goblin (esqueleto de Marimanta + bastón), como los otros goblins
	"golem_piedra": 1.7,         # 28/10: el gólem de piedra (cuerpo riggeado), el doble de alto que un goblin
	"canouro": 0.55,      # 4/11: la altura con que se midió su marcha (MarchaCuadrupedo3D.PERFILES); VfxCanouro3D ya cuenta con ≈ 0,55
	"loberno": 0.75,      # 13/10: lobo (Meshy). Mide 0,60 u de alto y 1,02 de largo; a 0,75 sus zancadas casan con VEL_PATRULLA (walk) y VEL_PERSEGUIR (Gallop)
	"gato_guardabosques": 0.55,   # 11/10: la mascota del guardabosques; su alto incluye la cola levantada (el lomo queda a ~0,35)
	"gatipedro": 0.65,   # 27/12: el enemigo Gatipedro (misma talla que el lince del que sale)
	"lince": 0.65}      # 14/10: la mascota que sustituye al gato; su alto incluye cola y cuerno (el lomo queda a ~0,33)

## Tamaño de cada pieza de decorado (alto en unidades; las marcadas "ancho" se miden por su ancho).
const MEDIDA: Dictionary = Pieza3D.MEDIDA     ## la tabla vive en pieza_3d.gd (la usa también el editor)

const MEDIDA_ANCHO: Dictionary = Pieza3D.MEDIDA_ANCHO     ## la tabla vive en pieza_3d.gd (la usa también el editor)

## --- Alturas del suelo (6/10, Pipeline; criterio de Link's Awakening: cada casilla tiene UN nivel y lo plano va a ras) ---
## Antes cada pieza plana (placa, baldosa) se escalaba por su ancho y sobresalía lo que diera su malla (grosores distintos),
## los discos de runa iban a +0,03 y +0,05 puestos a ojo, y las bases irregulares de Meshy dejaban huecos o flotaban.
## Ahora: lo plano sobresale un grosor FIJO (PLANAS), todo decal va a una de dos alturas y toda pieza se hunde HUNDIR.
## `ALTO` y `ALTO_AGUA` no cambian de valor: el Lanzador y el Jugador los leen de aquí (ver diario).
const Y_DECAL: float = ALTO + 0.02        ## discos, runas y marcas sobre el suelo desnudo (igual que Vfx3D._marca)

const Y_SOBRE_PLANA: float = ALTO + 0.07  ## decal encima de una pieza plana (baldosa de guardado): grosor de la baldosa + 0,03

## 11/12/2026: letras que un nivel reserva para su script de reglas y que `_colocar_letras` NO interpreta. En Terra Fina la C es el gatopedro
## (terra_fina_3d.gd), y la maqueta ponía además un cuenco reactivo con agua a ras del suelo, enterrado bajo la terraza +2 y cerrando la casilla.
const LETRAS_DEL_NIVEL: Dictionary = {"TerraFina": "HC"}

const HUNDIR: float = 0.03                ## cuánto se entierra cada pieza: la base irregular de Meshy no deja hueco ni flota

## Piezas planas: lo que sobresale del suelo, en unidades, da igual lo gruesa que venga la malla (el resto queda enterrado).
const PLANAS: Dictionary = Pieza3D.PLANAS     ## la tabla vive en pieza_3d.gd (la usa también el editor)

## Sombra de contacto (elipse plana, borde duro) bajo cada pieza en pie: ancla la pieza al suelo como en Link's Awakening.
## Radio en unidades antes de la variación de tamaño de cada copia. Lo que no está aquí no lleva sombra (plano o diminuto).
const SOMBRA_CONTACTO: Dictionary = {
	"arbol_redondo": 0.95, "arbol_redondo_2": 0.95, "pino": 0.8, "pino_2": 0.8, "arbusto": 0.6, "arbusto_flores": 0.6,
	"arbusto_otono": 0.7, "seto_seco": 0.7, "roca_grande": 0.75, "roca_cristal": 0.6, "tronco": 0.6, "tocon": 0.4,
	"totem_runico": 0.5, "brasero": 0.45, "fogata": 0.5, "puesto": 1.0, "puesto_mercado": 1.0, "dummy": 0.45,
	"cartel": 0.4, "barril": 0.4, "cofre": 0.45, "caja": 0.45, "caja_pequena": 0.35, "valla": 0.4, "arco_ruina": 0.9,
	"arco_puerta": 0.9, "portal_salida": 0.9, "seta_reactiva": 0.4, "flor_reactiva": 0.4, "raiz_reactiva": 0.4,
	# 16/10 (14.2, e): las piezas de las bibliotecas nuevas de Meshy no llevaban sombra. Radio ≈ 0,55 × la huella media medida de cada una
	# (herramientas/medir_pies.gd); las de suelo (helechos, hierba alta, hojas, cañas, paja, flores) no llevan, como las matas.
	"campamento_cazo": 0.8, "campamento_cofre": 0.75, "campamento_rocas": 0.9, "campamento_tienda": 1.5, "cristal_elemental": 0.3,
	"cristal_sanctuario": 0.6, "estandarte_goblin": 0.3, "pilar": 0.5, "raiz_mundo": 0.4, "roca_musgosa": 0.45, "rocas_pequenas": 0.36,
	"tienda_goblin": 0.9, "torre_goblin": 0.9, "tinaja_ruina": 0.65, "tronco_musgoso": 0.46, "tronco_resina": 0.35,
	"tronco_sin_resina": 0.32, "troncos_apilados": 0.38,
	"nido": 0.3,     # 5/11: el nido de Meshy (ancho ~0,5) se apoya en el suelo; la colmena cuelga de un árbol y no lleva elipse
}

## Estado de la hierba por casilla (ESTADOS_SUELO.md §1.2). Una casilla sin entrada es hierba FINA.
enum Fase { CRECIDA = 1, PRENDIENDO = 2, ARDIENDO = 3, CENIZAS = 4 }

const MAX_ARDIENDO: int = 60         ## casillas de hierba encendidas a la vez; más allá no se propaga

const MAX_FX_HIERBA: int = 24        ## de ellas, las que llevan partículas (el resto solo oscurece el suelo)

const T_PRENDIENDO: float = 1.0      ## s en PRENDIENDO antes de ARDIENDO (IGNITE_TIME)

const T_ARDIENDO: float = 9.0        ## s ardiendo antes de CENIZAS (BURN_TIME); R sube lineal en ese tiempo

const FRENTE_VEL: float = 0.5        ## casillas/s a las que crece el frente de contagio (32 px/s ÷ 64)

const FRENTE_MIN: float = 0.4        ## a partir de aquí el frente puede prender (26 px)

const T_SALTO: float = 3.15           ## s que espera una casilla encendida antes de contagiar a una vecina (6.9a)

const FRENTE_MAX: float = 1.7        ## y se acaba aquí (SPREAD_RADIUS 110 px)

const CONO_VIENTO: float = 3.6       ## alcance del viento sobre hierba ardiendo (230 px)

const T_PISADO: float = 2.0          ## s que tarda en levantarse la hierba pisada (solo aspecto)

const T_CRECER: float = 0.6          ## s que tarda la hierba en brotar al regarla

## Ids pequeños del decorado en lotes que NO proyectan sombra (Paso 4): solo árboles, bloques, puestos y personajes.
const SIN_SOMBRA: Array = ["arbusto", "arbusto_flores", "arbusto_otono", "seto_seco", "piedras", "piedra", "setas",
	"seta", "tocon", "cartel", "pasadero", "juncos", "matas", "flores", "caja_pequena", "baldosa_guardado", "pocion"]

## Bloque 4 EoW: piezas del decorado cuya sombra la proyecta una copia reducida (≈ 1/8 de triángulos, MallaReducida3D) y no la malla entera.
const SOMBRA_REDUCIDA: Array = ["arbol_redondo", "arbol_redondo_2", "pino", "pino_2", "arbol_manglar", "cueva_pared", "cueva_esquina_ext", "cueva_esquina_int"]

const FRACCION_SOMBRA: float = 0.125

## Bloque 1 EoW: piezas del decorado que se mecen con el viento y con cuánta fuerza (1 = árbol de copa redonda). El pino, más rígido.
## Solo en las piezas de los lotes (el decorado que no reacciona): un seto que arde lleva los materiales de Reactivo3D.
const VIENTO_DECORADO: Dictionary = {"arbol_redondo": 1.0, "arbol_redondo_2": 1.0, "pino": 0.6, "pino_2": 0.6,
	"arbusto": 1.0, "arbusto_flores": 1.0, "arbusto_otono": 1.0,
	# 7/12 (Pablo: «enredaderas y viento»): los árboles que se quedaban quietos (pantano y variantes del pack). Los de tronco grueso, menos.
	"sauce": 0.9, "abedul_amarillo": 1.0, "arbol_viejo": 0.5, "arbol_manglar": 0.6, "arbol_sumicio": 0.8, "cipres_calvo": 0.5, "arbusto_bayas": 1.0}

const COLOR_ELEMENTO: Dictionary = {
	"fuego": Color(1.0, 0.55, 0.25), "agua": Color(0.45, 0.75, 1.0), "rayo": Color(1.0, 0.92, 0.4),
}

## Mezcla del suelo: un mapa de tipos por casilla (R hierba, G camino, B tierra, A piedra) que el shader
## lee DEFORMADO por un campo de ruido para que los bordes salgan ondulados y no cuadrados. El ruido es una
## textura hecha en CPU (`_campo_ruido`), así la hierba 3D (Hierba3D) sabe exactamente dónde está el borde.
## Además: dos muestras de cada textura a escalas y giros distintos mezcladas por ruido (no se ve la
## repetición en cuadros) y una variación suave de tono a gran escala.
## 14.2 (e): la sombra de contacto es ahora SombraContacto3D (degradado suave; antes un disco de borde duro con alfa 0,30). `SOMBRA_DUREZA` 1 vuelve al disco.
const SOMBRA_ALFA: float = 0.34

const SOMBRA_DUREZA: float = 0.0

## Decorado en lotes (MultiMesh por pieza). El prerender del Test 2D lo apaga: necesita cada pieza como nodo.
@export var decorado_por_lotes: bool = true

## Círculo de transparencia alrededor del jugador: lo que queda entre la cámara y él (árboles, setos, el puesto) se
## vuelve translúcido en ese círculo. Solo afecta al decorado en lotes y a los objetos reactivos (Ocluso3D).
@export var transparencia_jugador: bool = true

## 4/11 (Pablo): el decorado se ve ENTERO y la jugadora se ve con contorno (Pj3D.contorno_oculto). Radio 0 = sin agujero; 1.9 devuelve la transparencia por dither.
@export var radio_transparencia: float = 0.0

## Bloque 1 EoW: cuánto se mecen árboles y arbustos (`VIENTO_DECORADO`; 0 = quietos). Necesita `transparencia_jugador` (es el mismo material).
@export var viento_decorado: float = 1.0

## La Cueva (23/10): «bosque» (de serie: árboles en las paredes, hierba) o «cueva» (paredes de roca del kit de cueva según sus vecinas, suelo de
## roca y basalto, estalagmitas). Ver `_pared_cueva`.
@export var estilo: String = "bosque"      ## «pantano» (8/11): suelo de BARRO (ver `_textura_barro`); el resto del estilo es el del bosque

## «ruinas» (25/11): el bosque, pero los `#` que tocan suelo son MUROS FINOS del pack Stylescape: Ruins por el eje de la casilla
## (presentacion/paredes_stylescape.gd); los `#` de más adentro siguen siendo árboles. Sin el pack generado, todo árboles (bosque).
## 24/11 (pack Stylized Lost Cave): con estilo «cueva», «lostcave» viste los `#` con las rocas del pack en vez del kit de Tripo (ver
## presentacion/paredes_lostcave.gd) y siembra junto a las paredes setas y cristalitos del pack. "" = el kit de siempre. Si el pack no está
## generado en esta máquina (arte/lostcave, fuera de git) vuelve solo al kit.
@export var paredes_cueva: String = ""

## 7/12 (identidad de Terra Fina, Pablo: «el color de piedra de la cara, un gris más cálido»): 0..1, cuánto se lleva el tono de la piedra del
## nivel (muros, rocas y suelo) al de la piedra del rostro de Giamonios, sin cambiar su valor. 0 = como siempre. Ver presentacion/tinte_piedra_3d.gd.
@export_range(0.0, 1.0) var piedra_calida: float = 0.0

## Bloque 4 EoW: escala del render 3D (1 = nativa). Medido en una Intel UHD 620 (Bosque): 0,75 da ≈ +20 % de FPS; el HUD sigue nítido.
@export_range(0.5, 1.0, 0.05) var escala_render: float = 1.0

## Bloque 4 EoW: la sombra de árboles y pinos la proyecta una copia reducida (`SOMBRA_REDUCIDA`). Desmarcar = la malla entera, como antes.
@export var sombra_reducida: bool = true

## 17/12 (Pablo): árboles por distancia (modo Rápido) en los bosques: calidad normal cerca; lejos, LOD basto y sin sombra. Desmarcar = como antes.
@export var arboles_por_distancia: bool = true

## Bloque 3 EoW: bruma baja en el fondo de los cauces secos hondos (NieblaFoso3D). Desmarcar = sin niebla.
@export var niebla_fosos: bool = true

## 8/11 (Pantano): bruma baja sobre el AGUA de la simulación (NieblaFoso3D.montar_agua: las mismas láminas que los fosos, en las casillas con agua). Desmarcada por defecto.
@export var niebla_agua: bool = false

## Quita la parte delantera del toldo del puesto de mercado (desde la cámara tapaba al tendero).
@export var recortar_toldo: bool = true

## Hierba de todo el mapa a la vez (el prerender 2D la necesita entera). Si no, solo alrededor de la chibi.
@export var hierba_completa: bool = false

## Niveles editables: la hierba (las briznas 3D y lo que prende con el fuego) solo crece en las casillas ZONA_V (la verde
## fuerte de la paleta). Así un fuego no incendia todo el nivel: el suelo normal (SUELO) no arde. Sin marcar, vuelve lo de
## antes: hierba en todo el suelo que pinta hierba. No afecta al Test 2 (su aldea conserva sus letras).
@export var hierba_solo_en_zona_v: bool = true

## Al empezar, tapa la pantalla un instante y lanza los seis elementos para compilar sus shaders (el prerender 2D lo apaga).
@export var precalentar_al_inicio: bool = true

## 9/10: fuego luminoso aditivo (VfxKit3D) en vez del facetado. Mientras Pablo no lo apruebe sale el viejo.
@export var fuego_nuevo: bool = false

## Tamaño de los efectos con el kit nuevo (`Vfx3D.escala`; en el Lab es la tecla X). Pablo lo fijó en 0,6 el 10/10.
const ESCALA_VFX_NUEVO: float = 0.6

## Objetos que reaccionan a los hechizos (Reactivo3D, tarea 4.7: seto, tronco, telaraña, tótems, fogatas, antorchas, puente
## y placa). El prerender del Test 2D los apaga: allí son decorado.
@export var objetos_reactivos: bool = true

## 13/12 (Pablo, revisión de reactivos: «no veo el asset» del cofre de letra): la letra `Z` del mapa NO la monta la maqueta (en Bosque 01 el cofre lo hace aparecer
## el script del nivel; en los laboratorios de puzles `Z` es otra cosa). Con esto a true, cada `Z` se ve como el cofre normal cerrado (arte/piezas/cofre.tscn) y
## bloquea su casilla. Solo visual: el cofre que se abre y da botín es la pieza `; pieza <id> cofre` del motor de puzles.
@export var cofres_de_letra: bool = false

## Qué nivel monta esta escena: "test2" (el laboratorio de elementos, 40×40) o "jugabilidad" (el Test de jugabilidad
## de siempre, 23×23, con sus cuatro tareas: ver jugabilidad_3d.gd). Lo elige PruebaJugabilidad3D.tscn.
@export var nivel: String = "test2"

## 7.14: qué REGLAS lleva el nivel, aparte de cuál es. "" = automático (las del Test de jugabilidad solo si
## `nivel == "jugabilidad"`), "ninguna" o "jugabilidad" (tareas, puerta final, botín, NPC que hablan y guardados, leídos de
## los marcadores del nivel). Así un nivel nuevo (Nivel_Bosque.tscn) tiene tareas sin tocar código.
@export var reglas: String = ""

## 6.10 camino A: si existe `poc_25d/niveles/<nivel>.tscn` (se crea con F9, «hornear»), el decorado y lo que bloquea salen de
## sus nodos Pieza3D y no de las letras del mapa (las letras siguen dando el suelo, los personajes y los objetos reactivos).
## Se puede editar ese .tscn en Godot: mover, girar, escalar, borrar y añadir piezas. Poner a false para volver a las letras.
@export var usar_escena: bool = true

## 9.7 · VITRINA de los VFX del Bosque: sin reglas (Bosque3D) que los gobiernen, deja puestos a la vista las runas de la puerta
## encendidas, el cauce lleno, el agua conectada electrificada y el surtidor echando chorro cada pocos segundos. Con reglas
## no hace nada: mandan ellas (encender_runa, llenar_cauce…). Solo vale en un nivel con esas piezas.
@export var vitrina_vfx: bool = false

## 13/10: agua del río con el aspecto low-poly estilizado (facetas, dos tonos, espuma nítida). Desmarcar = el agua pintada de antes.
@export var agua_estilizada: bool = true

## 12/10 (Fase 11.7): el agua se dibuja desde la SIMULACIÓN (AguaRender3D lee Lanzador3D.agua) en vez de plano + tiras del canal. Por
## defecto apagado hasta que Pablo lo apruebe. Encendido: las casillas de agua llevan solo su lecho (Lanzador3D.LECHO_AGUA bajo la superficie
## de antes, como en la simulación) y el canal de Canal3D no se monta. Sin simulación (Lanzador3D.agua_sim) no se dibuja agua.
@export var agua_fisica: bool = false

## 23/10 (Cueva): el agua del mapa corre hacia el sur como un río (`_flujo_rio`). Desmarcar donde el agua es una charca quieta: si no,
## las franjas de la corriente se dibujan sobre agua parada (en la charca de la Cueva se veían como goteras blancas).
@export var agua_corre: bool = true

## 24/10 (Bosque 01 v01): las `A` del mapa son goblins ARQUEROS de verdad (flechas) aunque el nivel no lleve las reglas por nombre `bosque`. Sin esto, un nivel con sus reglas como nodo hijo
## (Bosque 01) ponía en cada `A` un espadachín cuerpo a cuerpo.
@export var arqueros: bool = false

## 12/10 (11.16): el kit de hechizos de esta escena. El Lanzador lo lee (`mundo.get("kit")`, 11.15) y, si no está vacío, lo usa en lugar del
## nombre del nivel: «pruebas» = todos los hechizos y glifos (con hielo) para iterar sin tocar el kit del nivel de verdad.
@export var kit: String = ""

## 16/10 (Fase 14.2, a): DIORAMA. Profundidad de campo «tilt-shift» como en Echoes of Wisdom: nítido donde está la protagonista y cada vez más borroso
## hacia el fondo, lo que da escala de maqueta y esconde el horizonte y el borde del mapa. Es `CameraAttributesPractical` (desenfoque lejano), así
## que SOLO existe en Forward+ y Mobile: en Compatibilidad no hace nada (se apaga solo). Se apaga a mano con F7 o desmarcando `diorama`.
@export var diorama: bool = true

## albedos (22/10, `Albedos3D`, PLAN_EOW_VISUAL §1.2 + pendiente OSCURECER_SUELO de ARTE.md §10): iguala el contraste y el valor de los albedos de la hierba, el suelo y las piezas
## del decorado en los SHADERS (compresión hacia la media de cada textura + ajuste de valor por familia; constantes en `Albedos3D`). false = el aspecto de antes.
@export var albedos_eow: bool = true

## Cuánto desenfoca: 0 = nada, 1 = el máximo razonable (`dof_blur_amount` 0,12); 0,5 es sutil.
@export_range(0.0, 1.0) var diorama_fuerza: float = 0.5

## Qué parte de media pantalla (hacia el fondo) queda nítida antes de empezar a desenfocar. 0,6 = el 60 %.
@export_range(0.2, 1.0) var diorama_nitidez: float = 0.6

## 16/10 (Fase 14.2, b): falda biselada al pie de cada escalón y borde de agua + anillo de cantos rodados en el labio (BordePiedras3D).
@export var bordes_blandos: bool = true

## 29/11 (Pablo: «la orilla es demasiado recta y cuadrada»): playa + talud con costa irregular (ruido de mundo) en vez de la pared vertical a escuadra del río y las charcas `~` del
## estilo bosque (OrillaNatural3D; solo dibujo). false = la orilla de antes (labio, falda y ribera curva de BordePiedras3D). Cueva y ruinas no la usan nunca.
@export var orilla_natural: bool = true

## 17/11: el acabado del terreno, en todos los niveles (antes cada parte estaba atada a un nivel). `orilla_integrada`: la orilla del agua como
## en Bosque 01 v01 (orilla integrada, ribera curva con cantos, juntas suaves; ver `_preparar_contacto_suelo`). `juntas_entremezcladas`: las
## juntas y los bordes de Monte Sumicio (ver `_aplicar_juntas_entremezcladas`). Poner a false en la escena de un nivel para dejarlo como estaba.
@export var orilla_integrada: bool = true

@export var juntas_entremezcladas: bool = true

## 26/11 (Pablo: «integra en el generador los assets de Unreal»): la VARIEDAD del decorado por bioma. `decorado_bioma`: los árboles, arbustos, rocas y
## flores de las piezas del pack Pure Nature (y los restos del pack Stylescape) que lista `presentacion/tabla_decorado_bioma.gd` se mezclan con los
## de siempre. false = solo lo de siempre (las listas de antes, ahora también leídas de la tabla): los niveles hechos a mano no cambian. El exportador del
## generador de mapas lo enciende en las escenas que genera.
@export var decorado_bioma: bool = false

## 27/11 (Pablo: «para las ruinas también pon el suelo; quiero el ejemplo de un nivel completo de bioma ruinas»): el SUELO y el VESTIDO del estilo «ruinas»
## (`presentacion/ruinas_completas_3d.gd`): salas y pasillos enlosados con losas rotas y la hierba asomando, pilares pegados a los muros, un arco sobre cada
## puerta y escombros sobre la hierba. Solo con `estilo = "ruinas"`; es aspecto (la colisión y la rejilla no cambian). false = como antes: los niveles ya
## exportados no cambian. El exportador del generador lo enciende con el parámetro `ruinas_completas`.
@export var ruinas_completas: bool = false

## 10/12: las líneas `; ss` y `; atrezo` del mapa TAMBIÉN con `estilo = "cueva"` (de serie solo las leen las ruinas). Lo piden los lugares únicos de cueva (`; pide_escena atrezo_en_cueva=true`,
## p. ej. la sala del rostro de Giamonios) y los mapas generados que los llevan; sin ellos, la cueva sigue exactamente igual.
@export var atrezo_en_cueva: bool = false

## 2/12/2026 (Pablo: «en el generador con ruinas no debe parecer un bosque sino un interior, como una mazmorra»): RUINAS DE INTERIOR. Solo con
## `estilo = "ruinas"`. Todo el suelo de salas y pasillos es losa (sin hierba asomando, ni flores, ni setas, ni riqueza de bosque), los `#` que no
## llevan muro fino no ponen árbol sino nada, con el suelo oscuro bajo ellos (`OSCURO_INTERIOR`) y fondo casi negro: fuera de las salas es roca
## a oscuras. Y la pared SUR de las salas va CORTADA (ver `paredes_stylescape.gd`, `interior`). Es aspecto: colisión y rejilla no cambian.
## El exportador del generador lo enciende con el parámetro `interior` (de serie en el estilo «ruinas»). false = las ruinas al aire libre de antes.
@export var ruinas_interior: bool = false

## 2/12/2026 (referencia «Ciudadela de Gondemunde»): MUROS GRUESOS del pack (1 m en vez de 0,5 m) en el estilo «ruinas». Solo dibujo (ver `gruesos` en paredes_stylescape.gd).
@export var ruinas_muros_gruesos: bool = false

## 2/12/2026: altura de la pared SUR de las ruinas de interior, sobre el medio muro del pack (0,86 u). 0 = el corte de siempre (0,35: un bordillo de 0,3 u); 1 = el medio muro entero.
@export var ruinas_corte_pared_sur: float = 0.0

## Color del suelo bajo la masa de muro de las ruinas de interior (casi negro, algo cálido: la piedra de los muros es beige).
const OSCURO_INTERIOR: Color = Color(0.04, 0.04, 0.042)      ## 2/12: neutro (la piedra pasa de beige a gris)

## 26/11 (Pablo: «que el suelo con hierba también genere hierba corta, flores pequeñas, etc.»): la CAPA DE RIQUEZA del suelo de hierba
## (`presentacion/riqueza_suelo_3d.gd`): matas de hierba corta de varios modelos, flores en corros, trébol y musgo, rocas pequeñas y ramas, y de vez
## en cuando un resto de ruina suelto. Solo decorado (sin colisión) y por lotes. false = apagada. Las constantes con nombre para afinarla, en ese script.
@export var riqueza_suelo: bool = false

## Semilla del mapa generado (el exportador la escribe): entra en el azar de la variedad y de la riqueza, para que dos mapas distintos no repitan el reparto.
@export var semilla_decorado: int = 0

## 20/11: cámara confinada a la sala (CamaraSalas): se frena en el borde de la sala de las líneas `; camara` del mapa (en los
## pasillos, en el del mapa) y en las salas que no caben en el encuadre se acerca poco a poco. Apagado de serie; lo encienden
## las escenas del generador de mapas.
@export var camara_por_sala: bool = false

## 28/11 (Pablo, arena de la Coca: «arregla que el jefe se corte por el borde»): con `camara_por_sala`, en vez de moverse dentro de la sala la cámara se queda QUIETA en su centro con el zoom
## justo para que la sala ENTERA (la línea `; camara` del mapa) quepa en pantalla, sea cual sea la forma de la ventana. Para arenas de jefe: nada se sale por un borde, esté donde esté la jugadora.
@export var camara_encuadra_sala: bool = false

const CamaraSalas = preload("res://presentacion/camara_salas.gd")

const CUESTAS = preload("res://mundo/cuestas_3d.gd")     # 22/12: terrazas y rampas del mapa (`; desnivel`, `; rampa`); sin esas líneas no hace nada

var _salas_camara: Array[Rect2i] = []

var _sala_camara: int = -1

var _limites_mapa_cam := Rect2()

var _limites_vista_cam := Rect2()

var _zoom_vista: float = -1.0          ## el zoom que se ve (el pedido, `_tam_camara`, o menos en una sala pequeña)

var _zoom_destino_sala: float = -1.0   ## el que toca en la última sala pisada (en los pasillos se conserva: no bombea entre salas)

var _camara_sala_lista: bool = false

var _vel_zoom: Array = [0.0]           ## velocidad del zoom automático (amortiguado)

var _dt_camara: float = 0.0            ## el delta del fotograma (para suavizar)

var _camara_salto: bool = true         ## colocar sin suavizar la próxima vez (al montar o teletransportar)

var _t_cruce_sala: float = 0.0

## 28/11 (salto de cámara al cruzar una puerta): el foco FINAL del fotograma anterior (tras los límites) y si la cámara estaba RETENIDA por un límite o SUELTÁNDOLO. Ver `_confinar_camara_sala`, punto 3.
var _foco_final: Vector3 = Vector3.ZERO

var _foco_retenido: bool = false

var _foco_soltando: bool = false

## 1/12 (Pablo, arena del elemental jefe: «que el jefe sea visible siempre»): nodos que la cámara mantiene EN PANTALLA además de la jugadora (`camara_tambien_ver`). Mientras haya
## alguno, la cámara centra el conjunto (pies y cabeza de cada uno, con margen) y abre el zoom lo justo para que quepan, nunca por debajo del pedido (`_tam_camara`) ni por encima de
## `ZOOM_TAMBIEN_MAX` veces ese. Manda sobre el confinamiento por sala. Al irse el último (muerto o liberado) vuelve poco a poco al zoom y al seguimiento normales.
## El alto de cada nodo sale de su metadato `alto_camara` (si no, `ALTO_TAMBIEN`).
const ZOOM_TAMBIEN_MAX := 2.0

const MARGEN_TAMBIEN := 0.1            ## fracción de pantalla libre en cada borde

const ALTO_TAMBIEN := 2.5

const RAPIDEZ_TAMBIEN := 4.0           ## suavizado del foco y del zoom (1/s)

var _camara_tambien: Array[Node3D] = []

var _foco_tambien: Vector3 = Vector3.ZERO

var _zoom_tambien: float = -1.0

## 1/12 (Pablo, presentación de jefe «inspirada en Zelda»): CÁMARA GUIONIZADA. Mientras está activa (`camara_guion`), el foco y el zoom van (suave, exponencial) a lo que pida el guion y MANDAN
## sobre `_encuadrar_tambien` y sobre el confinamiento por sala. NO gira ni cambia de ángulo (decisión de Pablo): solo foco y zoom. `camara_guion_soltar` la deja en manos de lo de siempre,
## empalmando sin tirón (el foco y el zoom del guion son los de partida de `_encuadrar_tambien`). Sin guion, todo igual que antes.
const RAPIDEZ_GUION := 5.0             ## suavizado por defecto del foco y del zoom del guion (1/s)

var _guion_activo: bool = false

var _guion_foco: Vector3 = Vector3.ZERO     ## adónde va el foco

var _guion_zoom: float = 6.0                ## adónde va el zoom (`_camara.size`)

var _guion_rapidez: float = RAPIDEZ_GUION

var _guion_foco_ahora: Vector3 = Vector3.ZERO

var _guion_zoom_ahora: float = 6.0

## 21/10 (V3 de PLAN_EOW_VISUAL): el LABIO redondeado de la arista de arriba de los bordes (orillas del agua, escalones de `Terreno3D.alturas`, borde del
## mapa y huecos del mapa): una tira de `BORDE_LABIO_ANCHO` u por encima del bloque (ver BordePiedras3D). Desmarcar = las aristas vivas de antes.
@export var bisel_suelo: bool = true

## labio cauce (22/10): el mismo labio + falda + cantos en el borde del CAUCE SECO (casillas `c`): el suelo ya no termina plano y de arista viva contra el bloque hundido.
## Visual puro (sin colisión). Desmarcar (o `bisel_suelo = false`) = el escalón recto de antes. Cambiarlo en vivo: `reconstruir_bordes_cauce()`.
@export var bisel_cauce: bool = true

## cauce profundo (22/10, Pablo: «piedrecitas blancas que vienen del fondo» y «no veo sensación de profundidad»): el lecho seco sigue 0,1 u bajo el suelo (se PISA a ras: `Terreno3D.y_pies` de una `c`
## cerrada es `alto_suelo`, así que un lecho más hondo dejaría al jugador flotando), pero se lee más hondo: oclusión falsa hacia las paredes, pared y falda más oscuras, labio con sombra y grava
## pequeña de tonos del lecho (los guijarros de antes salían casi blancos y como pastillas). Desmarcar = el cauce de antes, tal cual. En vivo: se aplica solo (`aplicar_cauce_profundo`).
@export var cauce_profundo: bool = true:
	set(v):
		cauce_profundo = v
		if is_node_ready():
			aplicar_cauce_profundo()

## cauce hondo (22/10, Pablo: «que el jugador se caiga, y que tenga un desnivel; si no, no habrá sensación de profundidad»): el cauce seco es un FOSO de `Terreno3D.PROF_CAUCE` (0,94 u)
## con el fondo donde ya lo ponía la simulación de agua. Se anda por el fondo, se entra cayendo y se sale trepando; el agua lo llena desde el fondo real. Desmarcar = el cauce de antes
## (lecho a 0,1 u bajo el suelo, se pisa a ras). En vivo: se aplica solo. Ver `Terreno3D.cauce_hondo`.
@export var cauce_hondo: bool = true:
	set(v):
		cauce_hondo = v
		Terreno3D.fijar_cauce_hondo(v)
		if is_node_ready():
			aplicar_cauce_profundo()

## 21/10 (V4 de PLAN_EOW_VISUAL): el ESTADO del suelo (mojado, quemado, helado) leído del estado del juego (`Mundo3D.textura_estados()`), con el borde
## irregular por ruido (sin casillas), carbón y ceniza al quemarse, charco que refleja y escarcha con fresnel. Desmarcar = el shader de antes
## (bordes de casilla, quemado sin pintar, mojado y hielo sin reflejo; B2: lee el mismo estado oficial, solo cambia cómo se pinta).
@export var estado_suelo_eow: bool = true

## joints (PLAN_EOW_VISUAL §1.3, 22/10): TIRAS DE TRANSICIÓN entre suelos distintos, con el filo cortado por ruido (ver `JOINTS_PARES` y el bloque «joints» del shader
## del suelo). Desmarcar = el suelo de antes (sin migas ni matas nuevas). Se pone antes de añadir la maqueta al árbol.
@export var joints_suelo: bool = true

## joints lámina (22/10): las cinco tiras (camino→tierra, camino→piedra, tierra→piedra, hierba→camino, hierba→piedra) salen del ATLAS pintado
## `joints_atlas.png`. Desmarcar = la tira procedural de antes. Si falta el archivo del atlas también cae a la procedural. Antes de añadir la maqueta al árbol.
@export var joints_lamina: bool = true

const JOINTS_ATLAS: String = "res://arte/suelo_meshy/joints_atlas.png"

const JOINTS_CONTRASTE: float = 0.85    ## CONSERVACIÓN del contraste: 1 = atlas como está pintado (máximo contraste); 0 = todo a la media local (liso). Antes 0,55; más alto = losas y migas con más presencia

const JOINTS_ESCALA: float = 5.5        ## u de mundo que mide el atlas a lo ancho (1024 px); la fila (128 px) mide 1/8 de eso (0,69 u) × el ancho de la pareja, y una losa del atlas ~0,55 u

const JOINTS_LINEA: float = 0.40        ## fracción de la fila donde cae la frontera de los dos suelos

const JOINTS_AFINA: float = 0.6         ## 0-1: cuánto se tiñen las losas del atlas al color medio del suelo de piedra (y la arena/tierra hacia su suelo)

const JOINTS_PIEDRA_REF: float = 0.30   ## luminancia lineal media de las losas pintadas (para teñir conservando su luminancia relativa)

const BORDE_LABIO_ANCHO: float = 0.2         ## u: lo que se adentra el labio en la cara de arriba y baja por la pared (0,15–0,25)

const BORDE_LABIO_SOBRESALE: float = 0.05    ## u: lo que asoma sobre la arista viva (la tira va por fuera del bloque y la tapa)

var _camara_dof: CameraAttributesPractical = null

## 21/10 (F1–F3 de PLAN_EOW, entrada 233): luz por zona, banda tilt-shift y sonda de reflejos. Los tres se prueban con teclas (AvPág / RePág / Inicio).
## `zona_luz` es una fila de `LuzZona3D.ZONAS` (sol y ambiente de dos colores). «bosque» es EXACTAMENTE la luz de antes: no cambia el aspecto de nada.
@export var zona_luz: String = "bosque"

## Banda de tilt-shift (nítido en el centro, borroso arriba y abajo). V1 (21/10): ENCENDIDA de serie (`Posproceso3D.TILT_SHIFT_DEFECTO`); RePág la apaga para comparar.
@export var tilt_shift: bool = Posproceso3D.TILT_SHIFT_DEFECTO

## 16/12: acabado visual V1–V10 del laboratorio de Bosque 01 (presentacion/acabado_bosque/), DE SERIE en los mapas de estilo «bosque»
## (no en cueva ni ruinas). Con el diorama (V10) encendido, sustituye al tilt-shift y a la viñeta. false = el bosque de antes.
@export var acabado_bosque: bool = true

## 17/12: estilo pintado de serie en los bosques con acabado (presentacion/acabado_bosque/pintado/bosque_01_pintado.gd). False = como antes.
@export var estilo_pintado: bool = true

var _acabado_bosque = null      # presentacion/acabado_bosque/acabado_bosque_3d.gd

## Sonda de reflejos de la sala (el agua y el hielo reflejan lo que hay alrededor). V1 (21/10): ENCENDIDA de serie (`Posproceso3D.SONDA_DEFECTO`); Inicio la quita / la vuelve a hornear.
@export var sonda_reflejos: bool = Posproceso3D.SONDA_DEFECTO

## agua EoW (22/10): UNA sonda por sala con agua o hielo (en vez de una para todo el mapa). Sala = el rectángulo que ofrece el laboratorio (`salas_rects()`), o un bloque de
## `LuzZona3D.SONDA_BLOQUE` × `LuzZona3D.SONDA_BLOQUE` casillas si el nivel no tiene salas; solo donde hay agua, con la caja ajustada al agua más `SONDA_MARGEN`. Desmarcar = la sonda única de antes.
@export var sondas_por_sala: bool = true

## agua EoW (22/10): la refracción del agua física (AguaRender3D; ver sus constantes REFR_*). Desmarcar = el agua de antes, que mezcla por alfa sin leer la pantalla.
@export var agua_refraccion: bool = AguaRender3D.REFRACCION

## agua EoW (22/10): la tercera escala de olas (AguaRender3D, constantes OLA3_*). Desmarcar = las olas de antes.
@export var agua_olas_tercera: bool = AguaRender3D.OLA3_ACTIVA

## agua filtro (22/10): el agua como FILTRO turquesa casi transparente sobre un fondo real (lecho de cantos con cáusticas, guijarros pequeños y desaturados, algas/rocas si hay modelos),
## superficie casi limpia y espuma solo en la orilla (AguaRender3D, constantes FILTRO_*; LechoRio3D). Desmarcar = el agua estilizada de antes, exacta. Cambiarlo en vivo: `aplicar_agua_filtro()`.
@export var agua_filtro: bool = AguaRender3D.FILTRO:
	set(v):
		agua_filtro = v
		if is_node_ready():
			aplicar_agua_filtro()

## adornos agua (22/10): algas y rocas de río sobre el lecho (LechoRio3D.construir_adornos; MultiMesh, sin colisión, las algas se balancean con la corriente). Solo con `agua_filtro`: con el agua
## estilizada (casi opaca en lo hondo) no se verían y solo costarían triángulos, y el agua de antes tiene que quedar exacta. Cambiarlo en vivo reconstruye el lecho (`aplicar_agua_filtro`).
@export var agua_adornos: bool = true:
	set(v):
		agua_adornos = v
		if is_node_ready():
			aplicar_agua_filtro()

var _env: Environment = null

var _tilt: TiltShift3D = null

var _sonda: ReflectionProbe = null

var _sondas: Array = []                         ## agua EoW: las sondas por sala (la primera es también `_sonda`)

var _bordes: BordePiedras3D = null              ## orilla del agua

var _rastrojo: Rastrojo3D = null                ## lo que queda de la hierba segada o quemada (14.2 · P3)

var _bordes_terraza: BordePiedras3D = null      ## escalones de altura (Terreno3D.alturas, las pone el nivel después de montarse la maqueta)

var _bordes_mapa: BordePiedras3D = null         ## V3: labio del borde del mapa (solo labio)

var _bordes_cauce: BordePiedras3D = null        ## labio cauce: suelo ↔ lecho seco (`c` cerrada); falda con el material del lecho

var _bordes_cauce_abierto: BordePiedras3D = null   ## labio cauce: suelo ↔ `c` abierta a cuenca (pozo); se trata como orilla de agua (falda con el material del costado)

var _mat_labio_terraza: StandardMaterial3D = null   ## V3: el labio de las terrazas, de color de vértice como ellas

var _mat_lado_suelo: Material = null

var _hash_alturas: int = 0

var _t_alturas: float = 0.0

var _agua_render: AguaRender3D = null

## La correa fija de la mochila (los 8 huecos y el oro, abajo) la monta `bolsa_ui.gd` (Juego) y siempre está a la vista. Pablo (10/10)
## la quiere fuera: la mochila solo sale con I. Con `false` se esconde desde aquí, sin tocar el archivo del Juego.
@export var mostrar_correa_mochila: bool = false

const NIVELES: String = "res://mundo/datos_nivel/"

var _modo_escena: bool = false

var _registro: Array = []       ## cada _poner: [id pedido, casilla, Transform3D, bloquea, origen "decor" | "marcador"] (lo que F9 hornea)

## 7.2: nivel editable `Nivel_<Nombre>.tscn` (suelo en GridMap, piezas instanciadas, marcadores). Si existe, MANDA sobre las letras.
var _modo_nivel: bool = false

var _nivel_raiz: Node = null           ## el .tscn instanciado (fuera del árbol: solo se lee)

var _marcas: Array = []                ## marcadores de datos: {grupo, tipo, c, giro} (botín, empujables…)

var _en_marcador: bool = false         ## true mientras se coloca algo que sale de un marcador/letra, no del decorado

var _cel_barrera: Array = []           ## casillas `B` (barrera de fuego) del mapa activo, para agruparlas en paredes (7.11)

var _muros_def: Array = []             ## paredes de fuego del nivel editable: {celdas, vertical} (de los marcadores `B` con `largo`)

var _celdas_canal: Dictionary = {}      ## casillas con una pieza canal_recto/canal_codo de un nivel horneado ANTIGUO (los nuevos usan marcadores `-` `L`)

var _canal_llenos: Dictionary = {}      ## casillas de canal cuyo marcador pide `lleno` (empiezan con agua)

var _canal_tf: Dictionary = {}          ## casilla de canal (`-` `L`) -> Transform3D REAL de su marcador (posición, giro y escala, como en el editor)

var _marca_tf: Dictionary = {}          ## 13/10: casilla -> Transform3D REAL de cualquier marcador (posición, giro y escala), como lo dibuja el editor

var _desvios: Dictionary = {}           ## casilla -> Vector2 (x, z): lo que el marcador de la tinaja está desplazado del centro de su casilla

var _puentes_def: Array = []           ## puentes reactivos del nivel editable (marcadores `P`): {celdas, activador (casilla o (-1,-1))}

var _celdas_pieza: Dictionary = {}     ## casillas bloqueadas por una pieza del .tscn (Vector2i -> true)

## 12/10 (Pablo): lo que cuenta como MURO. Su casilla bloquea ENTERA, siempre: no se roza ni se cuela por un hueco de su forma.
const MUROS_COLISION: Array = ["empalizada_goblin", "puerta_goblin", "arco_ruina", "arco_puerta"]

## 12/11 (Pablo: «las colisiones MUY próximas al tamaño del asset; ni muros invisibles»): un muro ya NO bloquea su casilla entera (2,3 u para una empalizada de 0,5 de
## grosor: 0,9 u de pared invisible por cada cara). Los MACIZOS chocan con el casco de la pieza ENTERA (sin huecos por los que colarse, que era lo que se quería el 12/10);
## los arcos, con sus dos pilares y el paso libre (como dice `ColisionPieza` y la letra `U`: «arco por el que se pasa»). Una puerta cerrada la cierra su objeto, no el arco.
const MUROS_MACIZOS: Array = ["empalizada_goblin", "puerta_goblin"]

## 12/11 (Pablo: «los tocones no [se atraviesan]… que un impacto cualquiera de fuego los prenda»): un tocón es SIEMPRE sólido y de madera que arde, lo diga o no el nivel
## (`bloquea`) y venga de donde venga (pieza del .tscn, letra o decorado sembrado). Antes era decorado: el fuego no le hacía nada (el metadato `inflamable` de las piezas
## no lo lee nadie) y, según el nivel, se atravesaba. Ahora es un Reactivo3D de tipo `tronco` (inflamable, propaga la llama, el agua lo apaga; arde y se consume, y al
## consumirse libera su casilla). `tocon_roca` queda fuera: es sobre todo piedra.
const TOCONES: Array = ["tocon", "tocon_alto", "tocon_hueco", "tocon_seco"]

var _celdas_muro: Dictionary = {}      ## casillas de muro (Vector2i -> true)

## 12/10 (Pablo): NPCs y objetos (reactivos) colisionan por su CONTORNO: un círculo en los pies, no la casilla entera.
const RADIO_CONTORNO_NPC: float = 0.3

var _npcs_contorno: Array = []         ## Pj3D de NPC quietos (los registra `_npc`)

var _solidos: Node3D = null            ## cuerpos de colisión de esas piezas

var _mapa: PackedStringArray = PackedStringArray()

var _giros: Dictionary = {}                ## giros a mano del mapa activo (Jugabilidad3D.GIROS o GIROS_CELDA)

## Escala de cada marcador del nivel (.tscn), por casilla: Vector3. Solo la usan los objetos que la admiten (de momento la
## telaraña); sin entrada, escala 1. En el modo letras está vacío.
var _escalas: Dictionary = {}

## Nivel editable: la casilla del GridMap que pasa a ser la (0, 0) de la maqueta (la esquina mín. de las casillas pintadas) y
## el tamaño real (ancho × alto) del rectángulo pintado. La maqueta trabaja en un cuadrado de `_lado` = el mayor de los dos,
## con la parte sobrante vacía (letra " ": sin suelo, bloqueada). Todo el .tscn se desplaza -_origen casillas al cargarlo.
var _origen: Vector2i = Vector2i.ZERO

var _ancho: int = 0

var _alto: int = 0

var _desplaza: Vector3 = Vector3.ZERO

var _lado: int = 40

var _bloqueadas: Dictionary = {}

var _bibliotecas: Array[Node3D] = []

var _props: Node3D = null

var _efectos: Node3D = null

var _girar: Array[Node3D] = []

var _goblins: Array[Pj3D] = []

var _jugador: Pj3D = null

var _mat_agua: ShaderMaterial = null

var _mat_suelo: ShaderMaterial = null

var _tex_estado_extra: ImageTexture = null    ## la segunda imagen de estado (R escombro · G costra), solo la lee el suelo

var _tex_estado_juego: ImageTexture = null   ## `Mundo3D.textura_estados()` (R quemada · G mojada · B helada · A segada): la ÚNICA imagen de estado; la leen suelo, agua y hierba

## B2: lo PISADO (hierba aplastada por la chibi o el viento) no es un hecho del juego y no cabe en el estado oficial (avisaría a todo el juego a cada
## paso): textura propia de un canal (R8, una casilla por píxel, 0..1) que solo lee el shader de la hierba. Se levanta sola en `T_PISADO` s.
var _img_pisado: Image = null

var _tex_pisado: ImageTexture = null

var _pisado_sucio: bool = false

var _mojada: Dictionary = {}             ## Vector2i -> s de `_reloj_hierba` hasta los que la hierba no prende (la acaba de mojar el agua)

var _reloj_hierba: float = 0.0           ## s de juego (se para con la pausa y sigue la escala de tiempo)

const T_MOJADA_S: float = 8.0

const RADIO_APAGAR: int = 2               ## el agua apaga en un cuadrado de (2r+1) casillas, no solo en la del impacto

const FrenteFuego := preload("res://presentacion/vfx/frente_fuego.gd")

var _frente_fuego: FrenteFuego

var _hf: Dictionary = {}                  ## Vector2i -> {fase, t, v, frente, contagia, fx}: hierba que no es FINA

var _pisadas: Dictionary = {}             ## casillas con pisado > 0 (se levantan solas)

var _mundo: Mundo3D = null                ## 13/10 (M2): el mundo vivo. «¿Está helada?» ya no se guarda aquí: `Terreno3D.helada(c)`

var _fx: Vfx3D = null

var _dir_hechizo: Vector3 = Vector3(0.0, 0.0, 1.0)

var _t_cast: float = 0.0

var _precalentando: bool = false

var externo: bool = false                 ## true: Jugador3D (Juego) mueve al jugador y Combate3D a los goblins

var _velo: Control = null

var _t_velo: float = 0.0

var _f_velo: int = 0

var _ms_velo: int = 0

## 13/11 (viajes): los shaders de los efectos ya se compilaron en un nivel anterior de esta sesión (Godot guarda los pipelines): el velo ya no
## espera los PRECALENTAR segundos, solo sus fotogramas. Volver de Monte Sumicio al Bosque 02 se ahorra ~2 s de negro.
static var _ya_precalentado: bool = false

var _ms_estado: float = 0.0

var _bloques_reales: Array[BloqueEmpujable3D] = []   ## los empujables del nivel (BloqueEmpujable3D reales; ya no hay cubos visuales)

var _contraste: float = 2.5

var _rugosidad: float = 0.5     ## relieve del suelo (tecla B): 0 · 0,5 · 1

var _hierba: Hierba3D = null

var _sin_hierba: Dictionary = {}          ## casillas con runa en el suelo: la hierba no la tapa

## 27/11 (`ruinas_completas`): lo que decide `RuinasCompletas.planificar` para el suelo de las ruinas. `_rc_tipo`: casilla -> tipo de suelo que PINTA el shader (solo el mapa de tipos de
## `_img_mapa`: `_tipo_suelo`, que decide qué crece y arde, no cambia); `_rc_enlosada`: casillas con losa entera (no crece hierba); `_rc_piezas`: losas del pack encima [id, casilla, giro, y extra].
var _rc_tipo: Dictionary = {}

var _rc_enlosada: Dictionary = {}

var _rc_piezas: Array = []

## 7/12: el material de las losas del pack del suelo de las ruinas (`RuinasCompletas.material_losas`): recibe el estado del juego como el suelo pintado.
var _mat_losas: ShaderMaterial = null

var ruinas_cuentas: Dictionary = {}        ## lo que ha puesto `RuinasCompletas.vestir` (para las pruebas y el informe)

var _img_mapa: Image = null

var _arte_entorno: Node3D = null            ## ArteEntorno3D: lo que se ve de los estados escombro/vapor y de la hierba germinada

var _tex_mapa: ImageTexture = null         ## la textura de `_img_mapa` que lee el shader del suelo (se actualiza al germinar una casilla)

## 6/11 (arte del entorno): casillas donde la naturaleza ha GERMINADO la tierra en juego (`poner_material(c, "hierba")`). Cuentan como hierba para `_tipo_suelo`, `_es_hierba` y el fuego.
var _germinadas: Dictionary = {}           ## Vector2i -> true

var _img_zona_v: Image = null              ## solo las casillas ZONA_V (R = 1): el mapa de la hierba cuando `hierba_solo_en_zona_v`

var _img_campo: Image = null

var _camara: Camera3D = null

var _sol: DirectionalLight3D = null

var _panel_luz: PanelLuz3D = null                   ## F3: panel de luz del mapa (PanelLuz3D)

var _foco: Vector3 = Vector3.ZERO

var _tam_camara: float = ZOOM_INICIAL

var _incl: float = INCLINACION

## 28/11 (Pablo, sala de la Coca: «el enemigo es poco visible, usaría una cámara más inclinada»): inclinación y zoom PROPIOS de la sala, fijos durante todo el nivel (la cámara sigue sin girar ni
## cambiar de vista jugando). `inclinacion_camara` son grados desde la vertical (como INCLINACION: más = más tumbada, se ve más de lado y más lejos); 0 = la de siempre. `zoom_camara` 0 = el de siempre.
@export var inclinacion_camara: float = 0.0:
	set(v):
		inclinacion_camara = v
		if v > 0.0:
			_incl = v

@export var zoom_camara: float = 0.0:
	set(v):
		zoom_camara = v
		if v > 0.0:
			_tam_camara = v

## 4/11 (Pablo, tras el Bosque 02): la cámara queda FIJA mirando al norte. `true` devuelve el giro de 90° con Z/C (_giro_cam).
@export var camara_gira: bool = false

var _giro_cam: float = 0.0              ## giro de la cámara en pasos de 90° (Z/C): para ver qué tapa algo desde el otro lado

var _hud: Label = null

var _t_hud: float = 0.0

var _avisos: PackedStringArray = PackedStringArray()

var _avisos_emitidos: Dictionary = {}       ## avisos ya sacados por la consola (uno por aviso nuevo)

var _hud_lab_visible: bool = false

var _lotes: Dictionary = {}          ## id -> Array[Transform3D] de las copias puestas

var _plantillas: Dictionary = {}     ## id -> [[Mesh, Transform3D local, Material], ...] (vacío si no hay pieza)

var _n_lotes: int = 0

var _sombras: Array[Transform3D] = []   ## elipses de contacto de las piezas puestas en lotes (se dibujan en un solo MultiMesh)

var _canal: Canal3D = null               ## el canal por el que corre el agua de la tinaja (10/10)

var _reactivos: Array[Reactivo3D] = []   ## los objetos de 4.7 (para enlazar el tótem de rayo con el puente)

## Los datos del nivel (de test_2.gd o de jugabilidad_3d.gd, según `nivel`).
## Las reglas del nivel: Jugabilidad3D (reglas "jugabilidad") o Bosque3D (reglas "bosque", 9.8, del Juego). Sin tipo a propósito:
## Bosque3D lo hace el Juego y se carga solo si existe `bosque_3d.gd`; las dos tienen iniciar, colocar, registrar_npc y registrar_losa.
var _reglas = null

## 9.5: el mapa salió de `niveles/mapas/<nivel>.txt` (no del .tscn ni de las constantes de siempre).
var _de_archivo: bool = false

## 9.7 · Bosque 1: cauce seco (`c`), runas de la puerta (`X`) y agua electrificada. Lo maneja el Juego con llenar_cauce,
## encender_runa y electrificar_agua (abajo, «API del Bosque»).
const ALTO_CAUCE: float = ALTO - 0.1          ## el lecho va 0,1 por debajo del suelo: se lee como zanja, y el agua lo tapa

const ALTO_RUNAS: float = 3.1                 ## sobre el suelo: encima del dintel del arco

## cauce profundo · constantes (cauce seco cerrado). Todo es visual: no toca colisión, `Terreno3D` ni la simulación de agua.
const GUIJARROS_ANTES: int = 9                 ## sin `cauce_profundo`: los 9 de siempre

const GUIJARROS_CAUCE: int = 5                 ## por casilla (antes 9): grava dispersa, no un tapiz de pastillas

const GUIJARRO_RADIO_MIN: float = 0.045        ## u (antes 0,10–0,24): de grava, no de piedra

const GUIJARRO_RADIO_VAR: float = 0.05         ## u que se suman al mínimo según el hash

const GUIJARRO_ALARGADO: float = 1.3           ## largo/ancho (antes 1,4)

const GUIJARRO_ALTO: float = 0.6               ## alto/ancho (antes 0,45: óvalos planos)

const GUIJARRO_GRIS_MIN: float = 0.27          ## luminancia sRGB de los tonos tierra-gris (el lecho ronda 0,40: los guijarros más oscuros que él, nunca blancos)

const GUIJARRO_GRIS_VAR: float = 0.12

const GUIJARRO_TINTE: Color = Color(1.08, 0.96, 0.84)   ## multiplicador del gris: tierra parda, como el lecho

const LECHO_CAUCE_OSCURO: float = 0.88         ## el lecho en conjunto, algo más oscuro que el suelo que lo rodea

const OCLUSION_ANCHO: float = 0.9              ## u desde la pared hacia dentro en las que el lecho se oscurece (casilla de 2,3 u)

const OCLUSION_FUERZA: float = 0.62            ## cuánto se oscurece pegado a la pared (0 = nada, 1 = negro)

const OCLUSION_REJILLA: int = 8                ## divisiones por lado de la tapa del lecho (los colores de vértice interpolan en ellas)

const PARED_CAUCE_OSCURA: float = 0.6          ## multiplicador de la falda del cauce (la pared interior): más oscura que el lecho

const LADRILLO_FOSO_ESCALA: float = 2.5        ## 2/12 (ruinas): casillas por repetición del ladrillo del pack en la pared del foso (1 = el tamaño de los muros)

const PARED_FOSO_PACK: float = 0.95           ## 2/12 (ruinas): brillo del ladrillo del pack en la pared del foso hondo (el oscurecido lo pone su color de vértice)

const PARED_FOSO_OSCURA: float = 0.72         ## cauce hondo: multiplicador de la piedra de la pared del foso (más oscura que la del pozo de una cuenca)

const PIE_LABIO_CAUCE: float = 0.0          ## normal del pie del labio (ver `BordePiedras3D.labio_pie_arriba`): 0 = pared vertical, más oscura que el suelo

var _guijarros: MultiMeshInstance3D = null

var _celdas_cauce: Array[Vector2i] = []        ## cauce profundo: las casillas `c` (para rehacer tapas y guijarros en vivo)

var _mat_falda_cauce: StandardMaterial3D = null  ## cauce profundo: la falda (pared interior) del lecho seco, más oscura que el lecho

var _albedo_lecho_base: Color = Color.WHITE

var _malla_lecho_plano: ArrayMesh = null       ## la tapa lisa de antes (sin oclusión)## agua filtro: el material del lecho del río (LechoRio3D), el del suelo que sustituye, la malla del bloque (para cambiarle el material en vivo) y las casillas de agua (para rehacer guijarros y adornos).

var _mat_lecho_agua: ShaderMaterial = null

var _mat_suelo_lecho: Material = null

var _malla_lecho_agua: ArrayMesh = null

var _celdas_agua: Array[Transform3D] = []

var _adornos_lecho: Node3D = null

var _lecho_rio_medida: Dictionary = {}     ## {n, diam_max (de los guijarros pequeños), sat (media)}: para las pruebas (el MultiMesh no se puede leer sin GPU)

var _agua_cauce: Dictionary = {}             ## casilla `c` -> MeshInstance3D de su agua (oculta hasta llenar_cauce)

## 13.9 (15/10, DIARIO 92): la casilla `c` ABIERTA a la simulación (`Terreno3D.es_cuenca`) es un POZO con fondo (PozoCauce3D), no el bloque macizo de
## ALTO_CAUCE. Cerrada se ve como siempre (el lecho seco del Bosque). `_actualizar_pozos` mira cada 0,1 s si alguna se abrió o se cerró.
var _tapas_cauce: Dictionary = {}            ## casilla `c` -> MeshInstance3D del bloque del lecho seco (visible mientras NO es cuenca)

var _pozos_cauce: Dictionary = {}            ## casilla `c` -> PozoCauce3D (se crea la primera vez que se abre: así lee el alto del agua ya configurado)

var _estado_pozo: Dictionary = {}            ## casilla `c` -> bool: último estado visto (abierta = pozo). Con `cauce_hondo` es siempre true: el foso se dibuja también seco

var _estado_abierta: Dictionary = {}         ## cauce hondo: casilla `c` -> bool, último estado «con agua»: cuenca abierta a la simulación o ya pasada a «~» (borde de orilla; si no, borde de lecho seco)

var _mat_piedra_pozo_hondo: StandardMaterial3D = null   ## cauce hondo: la piedra de la pared del foso, más oscura que la del pozo de una cuenca

var _guijarros_cauce: Dictionary = {}        ## casilla `c` -> [índice del primer guijarro, Array de sus 9 transformadas con la tapa puesta]

var _mat_lecho_cauce: StandardMaterial3D = null

var _mat_piedra_pozo: StandardMaterial3D = null

var _t_pozos: float = 0.0

var _nivel_pozo: Dictionary = {}              ## casilla `c` -> último nivel visto (0..1 de la altura del pozo): para saber si SUBE

var _t_sonido_pozo: Dictionary = {}           ## casilla `c` -> s hasta el siguiente «glu glu» del llenado

var _t_caida_fx: Dictionary = {}              ## posición redondeada de una caída -> segundos (reloj) de su último efecto (para no apilarlos)

var _runas_puerta: Dictionary = {}           ## elemento -> [StandardMaterial3D del símbolo, posición]

var _canal_orden: Array = []                 ## 13/10: casillas del canal en orden de llenado (índice = el de Canal3D)

var _chispas_agua: Dictionary = {}           ## casilla -> Node3D con las chispas del agua electrificada

var _t_rayo_agua: Timer = null             ## chispazos sueltos por el agua electrificada

const REGLAS_BOSQUE: String = "res://escenas/bosque_3d.gd"

var _guardados: Array = []

var _suelo_obj: Array = []

var _rotulos: Dictionary = {}

var _color_prueba: Dictionary = {}

var _empuj_def: Array = EMPUJABLES

@export_group("Ribera curva", "ribera_")
## Ruido de la silueta. La frecuencia se mide en coordenadas de mundo.
@export var ribera_ruido: FastNoiseLite

## Ancho de partida de la pendiente, en unidades de mundo.
@export_range(0.06, 0.85, 0.01) var ribera_ancho: float = 0.48

## Cuánto puede ensancharse o estrecharse la ribera por el ruido.
@export_range(0.0, 0.75, 0.01) var ribera_amplitud: float = 0.48

@export_group("")
var _ribera_curva: MeshInstance3D

## 3/12/2026 (Pablo: «quiero que rellenes los bordes negros, puedes crear vegetación sutil exterior»): VEGETACIÓN DEL EXTERIOR de las ruinas de interior.
## Sobre la masa de muro (los `#` sin suelo alrededor), tierra oscura con musgo y plantas bajas del pack Pure Nature: ver `presentacion/exterior_ruinas_3d.gd`.
## Por lotes y sin colisión. false = la masa de muro negra de antes.
@export var ruinas_exterior_vegetal: bool = true

## Hierba en macizos con claros entre ellos (como Link's Awakening / Echoes of Wisdom). Solo en los niveles de la siembra por zonas (`_solo_zona_v`: Bosque 01/02, etc.);
## el Test 2 y los laboratorios siguen con el reparto pareja de siempre.
@export var hierba_en_matas: bool = true

## Adornos pequeños (setas y piedrecitas pisables, sin colisión) en los claros de hierba: solo en el bosque (no en cueva ni lava).
@export var adornos_en_claros: bool = true

## 6/11 (Pablo: «en vez de esparcir… pequeños bloques; lo mismo con pedruscos y demás; quitar la planicie»): la hierba sale procedural (`Hierba3D.procedural`) y los
## adornos van en CORROS por ruido (`ADORNOS`), con zonas sin ninguno. false = el reparto parejo de antes (capturas antes/después).
@export var detalle_en_bloques: bool = true

## 2/12/2026 (Pablo: «revisa si las salas permiten una cámara más fija»): ZONA MUERTA de la cámara, en casillas (ancho, fondo). Mientras la
## jugadora se mueve dentro de ese rectángulo alrededor del foco, la cámara NO se mueve; al salir, la arrastra lo justo por el borde (y sin el
## adelanto del gamefeel, que la movía con cada giro). Vector2.ZERO = como siempre. Medido el 2/12: con el zoom de serie se ven ~4,6 × 3,7
## casillas y las salas de puzle de las ruinas miden 11–15: encuadrar la sala entera pediría alejar 3–4,5 veces; esto es lo más fijo que cabe.
## El ángulo y el giro no cambian. El exportador la pone en las ruinas de interior (`ZONA_MUERTA_RUINAS` en exportador_mapa.gd).
@export var camara_zona_muerta: Vector2 = Vector2.ZERO
