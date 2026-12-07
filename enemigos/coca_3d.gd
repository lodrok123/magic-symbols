class_name Coca3D
extends Node3D

## LA COCA DE REDONDELA (arte/meshy/PROMPTS_COCA.md §0; DC-04 de docs/INVENTARIO_MONTE_SUMICIO.md). Dueño: Juego. Desde el 28/11 se dibuja con los MODELOS DE MESHY (cabeza y cuello,
## alas, arco y cola: ver «LOS MODELOS DE MESHY» más abajo); el prototipo de primitivas queda de reserva (USAR_MODELO = false, o si falta el .glb). Sin AnimationPlayer: todo se mueve por código.
##
## Serpiente de agua, jefe de la Cueva del Lago Termal. Para la historia es la amiga encantada de la Moura: NO MUERE, SE CALMA.
##   · SUMERGIDA (BAJO_AGUA_S): bajo el agua no se la ve ni reacciona a nada. Elige una POZA LIBRE (agua que no tapa un sólido de la jugadora), distinta de la última si hay más de una.
##     Si no queda ninguna libre, sale por el BAJÍO (la poza poco profunda de la orilla) y queda VARADA.
##   · EMERGE → ACECHA (gira hacia la jugadora) → POSE (quieta; el aviso `AvisoAtaque3D.rectangulo` del chorro, recortado en el primer sólido) → CHORRO (hiere y aparta a la
##     jugadora que esté en la línea sin sólido por medio; la voltereta la libra) → HUNDE → SUMERGIDA.
##   · VARADA (VARADA_S): la runa se enciende y recibe daño de CUALQUIER hechizo ×1. Al acabar se hunde y sigue el ciclo.
##   · En cualquier otra fase es INVULNERABLE (golpe sordo y «Escamas», lo ineficaz, C20).
##   · Vida a 0: NO muere, pasa a CALMA (se yergue, la runa gira 180° y se queda encendida), señal `calmada`, y deja de atacar y de reaccionar. `reiniciar` (G1) la devuelve al
##     principio salvo que ya esté calmada.
## DIBUJO POR CÓDIGO: el cuello son SEGMENTOS esferas colocadas sobre una Bézier cúbica de 4 puntos (coordenadas locales: Y arriba, +Z hacia donde mira, origen en la superficie del
## agua de la poza). Cada pose (`POSES`) son esos 4 puntos; cambiar de pose es interpolarlos. Encima, siempre, una onda lateral. La cabeza va al final, orientada con la tangente.

signal emerge(celda: Vector2i)
signal chorro
signal varada
signal calmada
signal fase_dos
signal fase_tres

enum Fase { SUMERGIDA, EMERGE, ACECHA, POSE, CHORRO, HUNDE, VARADA, CALMA, POSE_MORDISCO, MUERDE, MORDIDA, ATURDIDA, COLA_AVISO, COLA_GOLPE }

# ---------------------------------------------------------------------------------------------------------------------
#  28/11 (Pablo: «que estire la cabeza hacia la jugadora intentando morderla; ponerle un muro o púas hacia ella le hace daño» y «huecos en el escenario donde ponga la cola; si los tapas
#  golpea la tapa y se hace daño»). Al acabar de ACECHAR elige ataque (`_elegir_ataque`):
#    · MORDISCO, si la jugadora está a MORDISCO_ALCANCE_CASILLAS o menos: POSE_MORDISCO (se recoge; aviso CIRCULAR donde está la jugadora en ese instante) → se lanza a ese punto.
#        - Si hay un SÓLIDO en el camino (muro de tierra, pared): se estrella, pierde DANO_MURO, rompe la tierra y queda ATURDIDA.
#        - Si durante la pose le han llegado PÚAS (tierra + ᛁ horizontal): se las clava al lanzarse, pierde DANO_PUAS y queda ATURDIDA.
#        - Si no: MUERDE (hiere a quien siga en el círculo; la voltereta la libra) y se queda con la cabeza tendida, MORDIDA (MORDIDA_S), hasta recogerse y hundirse.
#      MUERDE, MORDIDA y ATURDIDA son VULNERABLES como VARADA (la runa encendida): cualquier hechizo le quita vida.
#    · COLETAZO, uno de cada dos ataques si hay `huecos` y alguno queda a COLA_ALCANCE_CASILLAS de la jugadora: COLA_AVISO (aviso circular en el hueco) → COLA_GOLPE (la cola sale por el hueco
#      y barre COLA_RADIO a su alrededor). Si el hueco está TAPADO con la losa de tierra + suelo: la cola golpea la tapa por debajo, la rompe, pierde DANO_TAPA y queda ATURDIDA.
#    · CHORRO, en los demás casos (lo de siempre).
#  Y al emerger y al hundirse SALPICA (ella, el arco y la cola): `Vfx3D.salpicadura`.
# ---------------------------------------------------------------------------------------------------------------------
static var MORDISCO_ALCANCE_CASILLAS: float = 2.4
static var POSE_MORDISCO_S: float = 2.0             ## 28/11 (Pablo: «falta más anticipación, todo es muy rápido»): antes 0,7
static var MUERDE_S: float = 0.35
static var MORDIDA_S: float = 2.6
static var DANO_MORDISCO: float = 25.0
static var RADIO_MORDISCO: float = 1.0              ## radio (u) del círculo del mordisco
static var DANO_MURO: float = 0.0                  ## lo que pierde al estrellarse contra un sólido
static var DANO_PUAS: float = 0.0                  ## lo que pierde al clavarse las púas
## 28/11 (Pablo: «haz impact frames cuando dañas al enemigo, con parpadeo y temblor sutil. Da espacio para hacerle al menos 3 flechas seguidas»).
## Cada flecha que hiere en la runa: ella se queda CLAVADA en blanco un instante (IMPACTO_PARON_S, el fotograma de impacto), luego PARPADEA blanco/normal (IMPACTO_PARPADEO_S a
## IMPACTO_PARPADEO_HZ) mientras el cuerpo tiembla un poco (IMPACTO_SACUDE, en u, apagándose) y la cámara da un toque (IMPACTO_TEMBLOR). La jugadora se clava una fracción.
static var IMPACTO_PARON_S: float = 0.09
static var IMPACTO_PARPADEO_S: float = 0.36
static var IMPACTO_PARPADEO_HZ: float = 11.0
static var IMPACTO_SACUDE: float = 0.07
static var IMPACTO_TEMBLOR: float = 0.1
static var IMPACTO_PARON_JUGADORA: float = 0.5      ## fracción del parón que se clava también ella
## Sitio para TRES flechas seguidas: la flecha recarga en 1 s, así que en cada ventana (varada, mordida, aturdida) las FLECHAS_SEGUIDAS − 1 primeras flechas que la hieren le dejan,
## como poco, RESPIRO_FLECHA_S más con la runa encendida (el reloj de la ventana retrocede si le quedaba menos). La que hace FLECHAS_SEGUIDAS ya no alarga: la ventana no es infinita.
static var FLECHAS_SEGUIDAS: int = 3
static var RESPIRO_FLECHA_S: float = 1.8
static var ATURDIDA_S: float = 3.5
static var COLA_ALCANCE_CASILLAS: float = 2.5       ## a cuánto de la jugadora tiene que haber un hueco para que use la cola
static var COLA_AVISO_S: float = 2.2                ## antes 0,9
static var COLA_GOLPE_S: float = 1.1
static var COLA_RADIO: float = 1.6                  ## radio (u) del barrido de la cola alrededor del hueco
static var DANO_COLA: float = 15.0
static var DANO_TAPA: float = 0.0                  ## lo que pierde al golpear la tapa de un hueco
# FASES POR VIDA (28/11, Pablo: «Sí, fases»). Al bajar de FASE_2_VIDA y de FASE_3_VIDA (fracción de la vida) cambia de fase: suelta un rugido, se HUNDE aunque estuviera varada o aturdida
# (la ventana de daño se corta ahí: no se la puede vaciar de una sentada), pasa CAMBIO_FASE_S más bajo el agua y la sala cambia:
#   · fase 2 («el lago sube»): las casillas `inunda` de la pieza (cauce seco `c` en el mapa: se pisan) se llenan de agua de verdad (`PruebaTest2.llenar_cauce`). Señal `fase_dos`.
#   · fase 3 («otro hueco»): las casillas `huecos3` (también `c`) se llenan y pasan a ser huecos de la cola. Señal `fase_tres`.
# Y en cada fase acecha menos tiempo (ACECHA_POR_FASE). La sala no se seca: `reiniciar` la devuelve a la fase 1 de vida, pero lo inundado se queda.
static var FASE_2_VIDA: float = 2.0 / 3.0
static var FASE_3_VIDA: float = 1.0 / 3.0
static var CAMBIO_FASE_S: float = 3.0                ## lo que tarda de más en volver a salir tras cambiar de fase
static var ACECHA_POR_FASE: Array = [1.0, 0.85, 0.7] ## × ACECHA_S en las fases 1, 2 y 3
const COLA_HUECO_ESCALA: float = 1.25               ## la cola que sale por un hueco, respecto a la del lago (se ve de cerca y tiene que leerse)
const MORRO_DELANTE: float = 1.31                   ## lo que sobresale el morro por delante del final del cuello (u)

static var VIDA: float = 150.0
## 28/11, tras el playtest grabado de Pablo («mucho más lento»): de un salir del agua al siguiente pasaban ~9 s y no daba tiempo a preparar nada (tapar, levantar un muro). Ahora el ciclo del
## chorro dura ~13 s, con más descanso bajo el agua. `RITMO` multiplica TODO a la vez (1 = estos tiempos; 0,8 = un 20 % más lenta todavía; 1,25 = más viva).
static var RITMO: float = 1.0
static var BAJO_AGUA_S: float = 2.5
## 28/11 (Pablo: «falta más anticipación, todo es muy rápido. Haz movimientos exagerados»): la PREPARACIÓN de cada cosa es larga y amplia y el golpe sigue siendo seco (T_CHORRO_A_LANZADA, MUERDE_S).
## Antes: emerger 0,7 · acechar 1,5 · pose 0,6 · hundirse 0,6, y salía del agua sin avisar.
static var AVISO_EMERGE_S: float = 1.8              ## antes de salir, la poza elegida BURBUJEA y salpica este tiempo (se ve por dónde va a salir)
static var EMERGE_S: float = 1.4
static var ACECHA_S: float = 3.0
static var POSE_S: float = 2.0
static var CHORRO_S: float = 1.0
static var HUNDE_S: float = 1.2
## 28/11 (Pablo, con dos vídeos de referencia: «que haya un movimiento cuando se esconde y se desplaza; una referencia para moverse y otra para salir»):
##   · ESCONDERSE: no se hunde en vertical; hace un ARCO por encima del agua hacia la poza a la que va y entra de cabeza (referencia de salir/entrar: el jefe que salta en arco).
##   · DESPLAZARSE: mientras está sumergida se la ve NADAR de una poza a la otra: lomos que asoman y se hunden en fila, culebreando en S, con la cola detrás y estela (referencia de moverse).
##   · SALIR: en la poza de destino, ANILLOS que se abren en el agua además del burbujeo, y al salir un estallido de salpicaduras alrededor.
static var NADO_LOMOS: int = 3                      ## lomos que asoman al nadar
static var NADO_SEPARA: float = 1.7                 ## u entre un lomo y el siguiente
static var NADO_ANCHO: float = 0.7                  ## cuánto culebrea a cada lado (u)
static var NADO_ONDA: float = 1.1                   ## rad de onda por u de camino (más = eses más cortas)
static var GIRO_ZAMBULLIDA_RAD_S: float = 6.0       ## lo que gira hacia su destino mientras hace el arco para esconderse
const FRACCION_ARCO: float = 0.55                   ## qué parte de HUNDE_S dura el arco; el resto, la entrada al agua
## 28/11 (Pablo: «haz un bucle para que parezca que abre la boca cuando escupe; no tiene que quedar perfecto, se va a tapar con el agua»): mientras dura el chorro la mandíbula no se queda
## fija: se abre mucho y BOQUEA en bucle (BOCA_HZ veces por segundo), y la cabeza se echa un poco hacia arriba al compás, como si empujara el agua. El modelo viene con la boca cerrada y la
## mandíbula se abre estirando la malla, así que de cerca no es limpio; el haz de agua sale justo de ahí y lo tapa.
static var BOCA_CHORRO: float = 0.95                ## apertura media de la mandíbula durante el chorro (rad)
static var BOCA_BUCLE: float = 0.3                  ## cuánto se abre y se cierra alrededor de esa media (rad)
static var BOCA_HZ: float = 4.0                     ## boqueadas por segundo
static var CABEZA_SUBE: float = 0.3                 ## cuánto levanta el morro por cada rad de boca abierta (solo en el dibujo: el chorro sigue saliendo de donde decía)
## 28/11 (Pablo: «tiene que aparecer la vida que tiene»): la BARRA DE VIDA de jefe (`PresentacionJefe`, la misma del dragón), arriba en el centro. Sale con el rótulo la primera vez que
## emerge y ya no se va hasta que se calma. La parte blanca es la vida recién perdida.
static var NOMBRE_JEFE: String = "Coca"
static var BARRA_BAJA: float = 66.0                 ## px que baja la barra (y el rótulo) respecto a su sitio: arriba del todo pisaba los textos de depuración de las salas de prueba
static var EPITETO_JEFE: String = "La serpiente del Lago Termal"
## 28/11 (Pablo: «haz que el jefe quede aturdido y enseñando la cabeza. El daño se hace con flecha + sello (salvo agua)» y «el daño se le hace pegándole a la runa»):
##   · El muro, las púas y la tapa ya NO le quitan vida (DANO_MURO / DANO_PUAS / DANO_TAPA a 0): la dejan ATURDIDA, con la cabeza tendida hacia la jugadora y la runa a la vista.
##   · El CUERPO rebota siempre («Escamas»), también aturdida o varada.
##   · Solo le quita vida un golpe EN LA RUNA (`RunaCoca`: un volumen en la cabeza, activo mientras la runa está encendida) y solo si es una FLECHA con sello que no sea agua
##     (`hiere`): fuego + flecha, tierra + flecha. El agua le resbala; un muro, un haz o un suelo no son flechas.
static var RADIO_RUNA: float = 1.0                  ## radio (u) del volumen de la runa: la cabeza entera, para que una flecha a la altura de la mano la alcance
static var ATURDIDA_ALCANCE: float = 5.5            ## hasta dónde tiende la cabeza hacia la jugadora al quedar aturdida (u)
## 28/11 (Pablo: «haz un burbujeo de anticipación donde va a salir la cola, acompañándolo a la serpiente metiendo la cola por el agua»): el aviso del coletazo en dos tiempos.
##   1.º hasta COLA_METE (fracción de COLA_AVISO_S): la cola que asoma a su lado en el lago se LEVANTA, colea y se ZAMBULLE con un salpicón.
##   2.º desde ahí: el hueco por el que va a salir BURBUJEA cada vez más y se abren los anillos. (El círculo rojo del suelo está todo el tiempo.)
static var COLA_METE: float = 0.42
static var COLA_SUBE: float = 1.0                   ## cuánto levanta la cola antes de meterla (u)
static var FRACCION_RECOGER: float = 0.65           ## qué parte de la pose (del chorro y del mordisco) tarda en echarse atrás; el resto, quieta y temblando
static var TEMBLOR_POSE: float = 0.09               ## cuánto tiembla la cabeza (u) al final de la pose, cuando ya va a soltar
static var VARADA_S: float = 5.0
static var ALCANCE_CHORRO_CASILLAS: float = 6.0
static var ANCHO_CHORRO: float = 0.5                ## media anchura del aviso y de su golpe
static var DANO_CHORRO: float = 20.0
static var EMPUJE_JUGADORA: float = 2200.0          ## la unidad de `Jugador3D.push` (la misma que el verraco)
static var GIRO_RAD_S: float = 1.6                  ## gira más despacio: corriendo de lado se le saca ventaja
static var TEMBLOR_CHORRO: float = 0.3
const RADIO_JUGADORA: float = 0.3                   ## lo que suma a la media anchura para saber si el chorro la pilla
const PUNTA_CABEZA_Z: float = 0.9                   ## el morro, en el eje de la cabeza (el cráneo, centrado en 0,4 y de largo 1,0)
const SEGMENTOS: int = 10
const RADIO_BASE: float = 0.45
const RADIO_PUNTA: float = 0.32
const T_POSE_A_RECOGIDA: float = 0.25               ## POSE: erguida → recogida y quieta el resto
const T_CHORRO_A_LANZADA: float = 0.15              ## CHORRO: recogida → lanzada y se sostiene
const T_VARADA_A_TENDIDA: float = 0.4
const T_CALMA: float = 1.0                          ## yergue el cuello y gira la runa 180° en este tiempo
const COLOR_TURQUESA: Color = Color(0.10, 0.55, 0.50)
const COLOR_CREMA: Color = Color(0.86, 0.78, 0.58)
const COLOR_AMBAR: Color = Color(1.0, 0.62, 0.12)
const COLOR_RUNA_APAGADA: Color = Color(0.13, 0.10, 0.07)
const COLOR_CHORRO: Color = Color(0.55, 0.82, 1.0, 0.55)
const COLOR_DANO: Color = Color(1.0, 0.55, 0.15)

## Poses del cuello: 4 puntos de control de una Bézier cúbica (local: Y arriba, +Z hacia donde mira, origen en el agua de la poza).
const POSES: Dictionary = {
	"hundida": [Vector3(0, -3.0, 0), Vector3(0, -2.6, 0), Vector3(0, -2.2, 0), Vector3(0, -1.8, 0)],
	"erguida": [Vector3(0, 0, 0), Vector3(0, 1.0, -0.3), Vector3(0, 2.0, -0.2), Vector3(0, 2.5, 0.4)],
	"recogida": [Vector3(0, 0, 0), Vector3(0, 1.2, -0.9), Vector3(0, 2.3, -1.1), Vector3(0, 2.2, -0.3)],
	"lanzada": [Vector3(0, 0, 0), Vector3(0, 0.9, 0.3), Vector3(0, 1.5, 1.2), Vector3(0, 1.4, 2.2)],
	"varada": [Vector3(0, 0, 0), Vector3(0, 0.5, 0.8), Vector3(0, 0.3, 2.0), Vector3(0, 0.35, 3.0)],
	"calma": [Vector3(0, 0, 0), Vector3(0, 1.0, -0.2), Vector3(0, 1.9, 0.1), Vector3(0, 1.9, 0.8)],
}
enum Suave { SUAVE, REBOTE, ANTICIPA }

# ---------------------------------------------------------------------------------------------------------------------
#  LOS MODELOS DE MESHY (28/11; arte/meshy/PROMPTS_COCA.md): cuatro piezas sueltas, sin rig, cada una normalizada a 1 en su eje largo.
#    · `coca_cabeza` (cabeza + cuello en columna vertical, hocico hacia +Z): se le pone por código un esqueleto de HUESOS_CUELLO huesos a lo largo del cuello + cabeza + mandíbula,
#      con pesos sacados de la geometría (como `TrampaPared3D._modelo_con_huesos`), y los huesos siguen la MISMA Bézier de las poses.
#    · `coca_ala` (abierta y plana, la bola del hombro en −X): rígida, dos copias en espejo que giran en una bisagra en el hombro, a media altura del cuello.
#    · `coca_arco` (un lomo en arco, en el plano XY) y `coca_cola` (vertical, la punta en gancho): rígidas, asoman del agua hacia el centro del lago y se hunden con ella.
#  Si falta `coca_cabeza.glb` (o USAR_MODELO = false) se dibuja el prototipo de primitivas de siempre.
# ---------------------------------------------------------------------------------------------------------------------
const MODELO_CABEZA: String = "res://arte/meshy/coca_cabeza.glb"
const MODELO_ALA: String = "res://arte/meshy/coca_ala.glb"
const MODELO_ARCO: String = "res://arte/meshy/coca_arco.glb"
const MODELO_COLA: String = "res://arte/meshy/coca_cola.glb"
static var USAR_MODELO: bool = true
static var MOD_ESCALA: float = 3.8                  ## alto (u) de la pieza cabeza + cuello: el cuello mide 0,64 de eso y la cabeza 1,35 u de hocico a nuca
static var ALA_ESCALA: float = 3.0                  ## envergadura (u) de cada ala
static var ARCO_ESCALA: float = 2.6                 ## ancho (u) del arco de lomo
static var COLA_ESCALA: float = 3.0                 ## alto (u) de la cola
static var ARCO_LEJOS: float = 2.1                  ## a cuánto (u) de ella asoma el arco, y la cola
static var COLA_LEJOS: float = 3.9
const HUESOS_CUELLO: int = 8
const T_BASE_CUELLO: float = -0.12                  ## el corte de abajo del cuello queda bajo el agua (la curva se alarga hacia abajo ese tanto)
# Medidas en las coordenadas del modelo (alto 1, de y −0,5 a 0,5):
const MOD_Y_BASE: float = -0.5
const MOD_Y_NUCA: float = 0.14                      ## donde acaba el cuello y empieza la cabeza
const MOD_EJE_Z: float = -0.095                     ## el eje de la columna del cuello (va de z −0,24 a 0,05)
const MOD_PIVOTE_CABEZA: Vector3 = Vector3(0.0, 0.16, -0.095)
const MOD_BISAGRA: Vector3 = Vector3(0.0, 0.205, 0.03)       ## la articulación de la mandíbula
const MOD_BOCA: Vector3 = Vector3(0.0, 0.21, 0.255)          ## la punta del hocico, en la línea de la boca
const MOD_CORONILLA: Vector3 = Vector3(0.0, 0.437, -0.02)    ## el centro del escudo craneal (donde va la runa)
const MOD_INCL_CORONILLA: float = 0.38                       ## lo que cae el escudo hacia el hocico (rad)
const MOD_ALA_BOLA: Vector3 = Vector3(-0.44, 0.10, 0.0)      ## la bola del hombro del ala
const ALA_T: float = 0.45                                    ## a qué altura del cuello (0..1 de la curva) nacen las alas
const ALA_HOMBRO: Vector3 = Vector3(0.38, 0.0, -0.38)        ## el hombro respecto al eje del cuello (X a cada lado, −Z = el lomo)
const ESCALA_RUNA_MODELO: float = 2.2
## La runa ᛃ (Jera) en su cuadro de −0,5..0,5 (x a la derecha, y hacia la nuca): un gancho «‹» arriba a la izquierda y otro «›» abajo a la derecha, con los brazos paralelos y sin tocarse.
## Girada media vuelta (lo que hace al calmarse) es la misma runa: el ciclo.
const RUNA_JERA: Array = [
	[Vector2(0.02, 0.5), Vector2(-0.36, 0.14), Vector2(0.02, -0.22)],
	[Vector2(-0.02, 0.22), Vector2(0.36, -0.14), Vector2(-0.02, -0.5)],
]
## 28/11 (Pablo: «lo mejor es que la runa la metas en textura; ahora mismo parece una cosa flotante. Con un color creíble, parecido a una runa que se ha dibujado»): en el modelo la runa
## NO es una pieza: va PINTADA en la textura de la cabeza (almagre, como pigmento sobre la piedra) y se enciende con una máscara de emisión de esa misma pintura. Las dos texturas las
## hornea `arte/meshy/pintar_runa_coca.py` a partir de `coca_cabeza.glb` (ahí se mueve, se agranda o se cambia de color). Si faltan, salen los trazos de antes sobre la cabeza.
const TEX_CABEZA_RUNA: String = "res://arte/meshy/coca_cabeza_runa.png"
const TEX_CABEZA_RUNA_LUZ: String = "res://arte/meshy/coca_cabeza_runa_luz.png"
static var RUNA_BRILLO: float = 4.0                 ## energía de la emisión de la runa pintada cuando está encendida
static var RUNA_LUZ: float = 1.6                    ## energía de la lucecita ámbar que la acompaña (para que se note de lejos)
const RUNA_TAM: float = 0.27                        ## alto de la runa antes de la escala del nodo (en el modelo, × ESCALA_RUNA_MODELO ≈ 0,6 u: lo que mide el escudo de la coronilla)
const RUNA_GROSOR: float = 0.028                    ## ancho del trazo que se enciende (el surco de alrededor, algo más del doble)
const COLOR_SURCO: Color = Color(0.20, 0.15, 0.10)

## Las poses para el modelo: la curva acaba en el PIVOTE de la cabeza (la nuca), y la cabeza lleva su propio cabeceo (`CABECEO`), porque en el modelo mira en perpendicular al cuello.
const POSES_MODELO: Dictionary = {
	"hundida": [Vector3(0, -4.8, 0), Vector3(0, -4.2, 0), Vector3(0, -3.6, 0), Vector3(0, -3.0, 0)],
	"erguida": [Vector3(0, 0, 0), Vector3(0, 0.9, -0.35), Vector3(0, 1.8, -0.35), Vector3(0, 2.5, 0.0)],
	"recogida": [Vector3(0, 0, 0), Vector3(0, 1.3, -1.5), Vector3(0, 2.8, -2.2), Vector3(0, 3.3, -1.7)],      # 28/11: mucho más atrás y más alta (antes acababa en 2,7 / −0,9): se ve que va a escupir
	"amenaza": [Vector3(0, 0, 0), Vector3(0, 1.6, -1.1), Vector3(0, 3.2, -1.2), Vector3(0, 3.7, -0.2)],       # antes de morder: se alza todo lo que da y mira abajo, a la jugadora
	"zambullida": [Vector3(0, 0, 0), Vector3(0, 2.5, 0.4), Vector3(0, 2.7, 2.1), Vector3(0, 0.4, 3.0)],       # el arco para esconderse: sube, pasa por encima y baja de cabeza por delante (delante = hacia su destino)
	"bajo_delante": [Vector3(0, -1.4, 0.7), Vector3(0, -1.1, 1.7), Vector3(0, -1.6, 2.7), Vector3(0, -3.4, 3.5)],   # y entra en el agua por ahí
	"asoma": [Vector3(0, 0, 0), Vector3(0, 1.2, -0.3), Vector3(0, 2.5, -0.3), Vector3(0, 3.4, 0.1)],          # al emerger se pasa de alta y luego se asienta en «erguida»
	"lanzada": [Vector3(0, 0, 0), Vector3(0, 1.0, 0.4), Vector3(0, 0.5, 1.6), Vector3(0, 0.95, 2.1)],      # baja: el haz de agua sale horizontal de la boca, a la altura del pecho de la jugadora
	"varada": [Vector3(0, 0, 0), Vector3(0, 0.9, 0.7), Vector3(0, 0.45, 1.9), Vector3(0, 0.7, 2.6)],
	"calma": [Vector3(0, 0, 0), Vector3(0, 0.9, -0.3), Vector3(0, 1.7, -0.2), Vector3(0, 2.3, 0.2)],
}
## Cabeceo de la cabeza en cada pose (rad; 0 = hocico horizontal, positivo = mira hacia abajo).
const CABECEO: Dictionary = {"hundida": 0.0, "erguida": 0.35, "recogida": -0.55, "amenaza": 0.75, "asoma": 0.1, "zambullida": 1.35, "bajo_delante": 1.5, "lanzada": 0.08, "varada": 0.05, "calma": 0.5}
## Las alas en cada fase: [barrido hacia atrás (rad; 0 = abiertas de lado, 1,4 = plegadas contra el lomo), alzado (rad; positivo = puntas arriba)].
const ALAS_FASE: Dictionary = {
	Fase.SUMERGIDA: [1.4, -0.9], Fase.EMERGE: [0.1, 0.6], Fase.ACECHA: [0.9, -0.25], Fase.POSE: [0.0, 0.75],        # 28/11: sale con las alas abiertas de golpe y las abre del todo al recogerse
	Fase.CHORRO: [1.2, -0.35], Fase.HUNDE: [1.4, -0.9], Fase.VARADA: [0.1, -0.35], Fase.CALMA: [1.2, -0.6],
	Fase.POSE_MORDISCO: [0.0, 0.8], Fase.MUERDE: [1.3, -0.5], Fase.MORDIDA: [0.4, -0.3], Fase.ATURDIDA: [0.2, -0.4],
	Fase.COLA_AVISO: [0.1, 0.65], Fase.COLA_GOLPE: [0.9, -0.2],
}

var fase: int = Fase.SUMERGIDA
var vida: float = VIDA
var vida_max: float = VIDA
var pozas: Array[Vector2i] = []
var bajio: Vector2i = Vector2i.ZERO
var celda: Vector2i = Vector2i.ZERO                 ## la poza por la que está saliendo (o el bajío)
var casa: Vector3 = Vector3.ZERO
var dir: Vector3 = Vector3(0, 0, 1)
var _mundo: Node = null
var _t: float = 0.0
var _tiempo: float = 0.0
var _ultima: Vector2i = Vector2i(-9999, -9999)      ## la última poza por la que salió
var _por_bajio: bool = false
var _largo_u: float = 0.0                           ## largo del chorro (u), ya recortado en el primer sólido
var _aviso: AvisoAtaque3D = null
var _lanz: Lanzador3D = null
var _rng := RandomNumberGenerator.new()
# La pose que se dibuja y la interpolación hacia la siguiente
var _pose: Array[Vector3] = []
var _pose_desde: Array[Vector3] = []
var _pose_hasta: Array[Vector3] = []
var _pose_dur: float = 0.001
var _pose_t: float = 0.0
var _pose_suave: int = Suave.SUAVE
var _amp: float = 1.0                               ## amplitud de la onda (×0,3 varada)
var _k_fuera: float = 0.0                           ## 0 = sumergida, 1 = fuera (para los arcos)
var _runa_luz: float = 0.0                          ## 0 apagada, 1 encendida
var _runa_enciende: bool = false
var _apertura: float = 0.0                          ## mandíbula
# Para las pruebas
var emergencias: int = 0
var chorros: int = 0
var varadas: int = 0
var golpes_sin_efecto: int = 0
var golpes_dano: int = 0
var golpes_jugadora: int = 0
var reinicios: int = 0
var calmada_ya: bool = false
var ultimo_emerger: Vector2i = Vector2i(-9999, -9999)

var _raiz: Node3D = null
var _segmentos: Array[MeshInstance3D] = []
var _cabeza: Node3D = null
var _mandibula: Node3D = null
var _runa: Node3D = null
var _runa_giro: Node3D = null
var _mat_runa: StandardMaterial3D = null
var _mat_cuerpo: StandardMaterial3D = null
var _arcos: Array[Node3D] = []
var _chorro_mesh: MeshInstance3D = null
var _cuerpo: CuerpoCoca = null
var _forma: CollisionShape3D = null
var _destello: float = 0.0
var _paron: float = 0.0                             ## s que le quedan clavada en el fotograma de impacto (tiempo real)
var _parpadeo: float = 0.0                          ## s que le quedan parpadeando y temblando tras el impacto
var _golpes_ventana: int = 0                        ## flechas que la han herido en esta ventana (runa encendida)
var respiros: int = 0                               ## veces que una flecha le ha alargado la ventana (para las pruebas)
var _registrada: bool = false                       ## las pozas ya están dichas al Lanzador (tierra tapable)
var _lanz_reg: Lanzador3D = null
var _marcas_raiz: Node3D = null                     ## las piedras y burbujas de las pozas (top_level: no siguen a la Coca)
var _burbujas: Dictionary = {}                      ## poza → Node3D con sus burbujas (visible solo si la poza está libre)
var _t_marcas: float = 0.0
# El modelo de Meshy
var _con_modelo: bool = false
var _esq: Skeleton3D = null
var _ancla: Node3D = null                           ## sigue al hueso de la cabeza (lleva la runa)
var _ancla_alas: Node3D = null                      ## sigue al cuello a la altura ALA_T
var _alas: Array[Node3D] = []                       ## las dos bisagras
var _ala_barrido: float = 1.4
var _ala_alzado: float = -0.9
var _lejos: Node3D = null                           ## el arco y la cola (top_level: en el agua, hacia el centro del lago)
var _cabeceo: float = 0.0
# Mordisco y coletazo (28/11)
var huecos: Array[Vector2i] = []                    ## casillas de agua en el suelo de la sala por las que saca la cola
var _objetivo: Vector3 = Vector3.ZERO               ## dónde muerde (mundo): donde estaba la jugadora al empezar la pose
var _dist_mordisco: float = 0.0                     ## de ella a ese punto (u)
var _puas_esperan: bool = false                     ## le han llegado púas durante la pose del mordisco: se las clava al lanzarse
var _hueco: Vector2i = Vector2i(-9999, -9999)       ## el hueco del coletazo en curso
var _ataques: int = 0
var _viaja: bool = false                            ## se esconde para ir a OTRA poza: hace el arco hacia ella y luego se la ve nadar
var _hunde_2: bool = false                          ## ya ha pasado del arco a la entrada al agua
var _nado_desde: Vector3 = Vector3.ZERO             ## de dónde sale nadando (mundo)
var _aviso_ok: bool = false                         ## ya ha empezado a avisar en la poza de destino (anillos y burbujeo)
var _bolsa: Array[Vector2i] = []                    ## las pozas por las que aún no ha salido en esta vuelta: pasa por todas antes de repetir
var _nado: Node3D = null                            ## los lomos y la cola que se ven al nadar (top_level)
var _anillo: MeshInstance3D = null                  ## el anillo de aviso en el agua (top_level)
var _mat_anillo: StandardMaterial3D = null
var _t_estela: float = 0.0
var nados: int = 0                                  ## viajes a nado empezados
var _runa_en_textura: bool = false                  ## la runa va pintada en la textura de la cabeza (no hay trazos sueltos)
var _luz_runa: OmniLight3D = null
var presentacion: PresentacionJefe = null            ## el rótulo y la barra de vida
var _presentada: bool = false
var _cola_metida: bool = false                      ## en el aviso del coletazo: ya ha metido la cola en el agua
var _poza_avisada: bool = false                      ## ya ha elegido por dónde sale y está avisando (burbujeo)
var _proxima: Vector2i = Vector2i.ZERO
var _proxima_bajio: bool = false
var _t_burbuja: float = 0.0
var avisos_salida: int = 0
var burbujeos: int = 0
var _tiembla: float = 0.0                          ## temblor de la cabeza al final de una pose (u)
var _cola_hueco: Node3D = null                      ## la cola que sale por el hueco (top_level)
var mordiscos: int = 0
var mordiscos_jugadora: int = 0
var choques_muro: int = 0
var empaladas: int = 0
var coletazos: int = 0
var coletazos_jugadora: int = 0
var golpes_tapa: int = 0
var salpicaduras: int = 0
var fase_vida: int = 1                              ## 1, 2 o 3 según la vida que le queda
var cambios_fase: int = 0
## 30/11 · «DÉJALA SIN AGUA» (la variante en gris con varias soluciones; ver `CocaSinAgua`). Con `sin_agua` puesto (pieza `coca` con `modo=sin_agua`), una poza tampoco vale si está CALIENTE
## o el lago está SECO. Antes de salir TANTEA cada poza recién cerrada (va hasta ella, la rechaza a la vista: «¡Quema!», «Tapada», «Seca») y solo cuando no le queda ninguna se vara.
## Al volver al agua tras vararse todo se reabre (pozas frías, tapas rotas, caño abierto). Al cambiar de fase SE ADAPTA a lo que más se ha usado contra ella.
var sin_agua: CocaSinAgua = null
## 30/11 (Pablo, con el vídeo del playtest: «el cambio de fase y cuando evaporan son sonidos molestos»). Medido: era el «glu-glu» de llenado de pozo (`Sfx.llenado`, −10 dB y subiendo
## de tono), que la maqueta toca cada 0,8 s POR CADA casilla abierta que sube: 33 veces en la crecida de la fase 2, 44 en la 3 y 57 cada vez que el lago volvía a llenarse tras secarlo.
## Aquí se calla en las casillas de la Coca (`_callar_pozos`) y en su lugar suena UN rumor de agua fluyendo (el bucle «agua» de `Sfx3D`, más grave), que entra y sale con un fundido
## mientras el agua se mueve: la crecida, el lago que baja y el lago que sube.
static var AGUA_MUEVE_DB: float = -4.0              ## el archivo viene a −37 dBFS de media: queda discreto, algo por encima del ambiente del lago
static var AGUA_MUEVE_TONO: float = 0.8
static var AGUA_MUEVE_FUNDIDO_DB_S: float = 45.0    ## dB por segundo del fundido (de −60 a su nivel en ~1,2 s)
var _snd_agua: AudioStreamPlayer = null
var _agua_mueve_t: float = 0.0                      ## s que le quedan de agua moviéndose (la crecida)
var _tantea: bool = false                           ## va hacia una poza cerrada, a comprobarla
var _probadas: Dictionary = {}                      ## pozas cerradas que ya ha tanteado (se olvidan al reabrirse)
var _rompe_tapas: bool = false                      ## adaptación: al tantear una poza tapada, rompe la tapa (una por salida)
var _tapa_rota: bool = false
var rechazos: int = 0
var ultimo_rechazo: String = ""
var usos: Dictionary = {}                           ## motivo -> pozas cerradas así en las varadas de esta fase
var ultima_varada: Dictionary = {}                  ## lo mismo, solo de la última varada (para las pruebas y el registro)
var adaptaciones: Array[String] = []
var pozas_enfriadas: int = 0
var inunda: Array[Vector2i] = []                    ## casillas `c` que se inundan al entrar en la fase 2
var huecos_fase3: Array[Vector2i] = []              ## casillas `c` que se abren como huecos de la cola al entrar en la fase 3
var _fase_max: int = 1                              ## la fase más alta a la que ha llegado (la sala no se seca al reiniciar)
var _espera_extra: float = 0.0
var _fase_recien: bool = false
var golpes_runa: int = 0                            ## golpes que han dado en la runa encendida
var golpes_runa_sin_efecto: int = 0                 ## … de los que no eran flecha + sello, o eran de agua
var _runa_area: CuerpoCoca = null                   ## el volumen de la runa (en la cabeza)
var _estrellas: Node3D = null                       ## las estrellas que le dan vueltas a la cabeza mientras está aturdida
var losas_rotas: int = 0                           ## casillas de losa que ha deshecho con el chorro
# El chorro dibujado con el haz de agua de la jugadora (28/11)
static var CHORRO_CON_HAZ: bool = true              ## false = la caja azul del prototipo
static var CHORRO_GLIFOS: int = 3                   ## cuántas ᛁ lleva el hechizo del dibujo: da el grosor del haz (1 = fino … más = grueso)
var chorro_desde: Vector3 = Vector3.ZERO            ## de dónde a dónde va el último chorro (mundo): la boca y el final del rectángulo del aviso
var chorro_hasta: Vector3 = Vector3.ZERO
var chorros_con_haz: int = 0
var chorro_choques: Array = []                      ## contra qué chocó el último chorro: [{punto, normal, tipo}] (el tope que lo recorta, la jugadora si la pilla)
var _chorro_toy: Node3D = null
var _hechizo_chorro: Hechizo = null
var _cab_desde: float = 0.0
var _cab_hasta: float = 0.0


## El cuerpo que reciben los hechizos (capa de reactivos, como el del verraco).
class CuerpoCoca extends Area3D:
	var coca: Coca3D = null
	var es_runa: bool = false                          ## el volumen de la runa: lo que da aquí puede herir

	func montar(c: Coca3D) -> void:
		coca = c
		monitoring = false
		monitorable = true
		collision_mask = 0
		collision_layer = Lanzador3D.CAPA_REACTIVO

	func on_spell_hit(rune_data: RuneData, direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
		if coca != null:
			if es_runa:
				coca.golpe_en_runa(rune_data, direccion, hechizo)
			else:
				coca.on_spell_hit(rune_data, direccion, hechizo)

	func spell_reacts(_r: RuneData, _d: Vector3 = Vector3.ZERO, _h: Hechizo = null) -> bool:
		if es_runa:
			return coca != null and coca.vulnerable()
		return coca != null and coca.fase != Coca3D.Fase.SUMERGIDA and coca.fase != Coca3D.Fase.CALMA

	func carried_element() -> RuneData:
		return null


## Lo monta la pieza `coca` de Puzle3D: `p_pozas` son las casillas de agua por las que emerge, `p_bajio` la poza poco profunda de la orilla.
func preparar(p_pozas: Array, p_bajio: Vector2i, p_vida: float, p_mundo: Node, p_huecos: Array = [], p_inunda: Array = [], p_huecos3: Array = []) -> void:
	_mundo = p_mundo
	inunda.clear()
	for c in p_inunda:
		inunda.append(c as Vector2i)
	huecos_fase3.clear()
	for c in p_huecos3:
		huecos_fase3.append(c as Vector2i)
	pozas.clear()
	for c in p_pozas:
		pozas.append(c as Vector2i)
	huecos.clear()
	for c in p_huecos:
		huecos.append(c as Vector2i)
	bajio = p_bajio
	vida = p_vida if p_vida > 0.0 else VIDA
	vida_max = vida
	celda = pozas[0] if not pozas.is_empty() else bajio
	casa = _centro_agua(celda)
	position = casa
	_con_modelo = USAR_MODELO and ResourceLoader.exists(MODELO_CABEZA)
	_poner_pose("hundida")
	_construir()
	_construir_marcas()
	_dibujar(0.0)
	_registrar_pozas()
	_callar_pozos()
	AmbienteZona.pedir_tipo(_mundo, "lago")                    # 30/11: en su lago suena agua fluyendo, bajito, en vez del goteo de la cueva
	presentacion = PresentacionJefe.crear(self, EPITETO_JEFE, NOMBRE_JEFE)
	presentacion.offset = Vector2(0.0, BARRA_BAJA)


func _ready() -> void:
	add_to_group("coca")
	_rng.randomize()


func _exit_tree() -> void:
	_olvidar_pozas()
	if sin_agua != null and is_instance_valid(sin_agua):
		sin_agua.queue_free()


## Lo llama la pieza `coca` con `modo=sin_agua`: monta las pozas calentables, los mojones y el caño (`p_cano`: su casilla, o vacío si no hay).
func activar_sin_agua(p_cano: Array = []) -> void:
	if sin_agua != null or get_parent() == null:
		return
	sin_agua = CocaSinAgua.new()
	get_parent().add_child(sin_agua)
	sin_agua.montar(self, pozas, p_cano, _mundo)


## 27/11: la tierra de la jugadora puede levantarse sobre el agua de estas pozas (y solo de ellas; el bajío NO): se las dice al Lanzador. Si aún no existe, se reintenta en `_physics_process`.
func _registrar_pozas() -> void:
	if _registrada:
		return
	var l: Lanzador3D = lanzador()
	if l == null:
		return
	for c in pozas:
		l.registrar_poza(c)
	for c in huecos:
		l.registrar_poza(c)                                      # 28/11: los huecos de la cola también admiten la losa de tierra + suelo (la tapa)
	_lanz_reg = l
	_registrada = true


func _olvidar_pozas() -> void:
	if _registrada and _lanz_reg != null and is_instance_valid(_lanz_reg):
		for c in pozas:
			_lanz_reg.olvidar_poza(c)
		for c in huecos:
			_lanz_reg.olvidar_poza(c)
	_registrada = false
	_lanz_reg = null


## ¿Está ella, emergida, en la casilla `c`? (La tierra no se levanta sobre ella.) Sumergida no ocupa nada.
func ocupa(c: Vector2i) -> bool:
	return fase != Fase.SUMERGIDA and c == celda


func lanzador() -> Lanzador3D:
	if _lanz == null or not is_instance_valid(_lanz):
		_lanz = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D if is_inside_tree() else null
	return _lanz


func jugadora() -> Node3D:
	var l: Lanzador3D = lanzador()
	return l.jugador as Node3D if l != null and l.jugador != null and is_instance_valid(l.jugador) else null


static func _centro_agua(c: Vector2i) -> Vector3:
	return Terreno3D.centro_de(c, Terreno3D.alto_agua) if Terreno3D.en_mapa(c) else Vector3.ZERO


# ---------------------------------------------------------------------------------------------------------------------
#  Marcha
# ---------------------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_sonar_agua(delta)
	_parpadeo = maxf(0.0, _parpadeo - delta)
	if _paron > 0.0:
		# Fotograma de impacto: no avanza nada suyo (ni el reloj de la fase, ni la pose); solo se la ve en blanco.
		_paron -= delta
		_impacto_visual()
		return
	delta *= RITMO
	_t += delta
	_tiempo += delta
	_destello = maxf(0.0, _destello - delta)
	if not _registrada:
		_registrar_pozas()
	match fase:
		Fase.SUMERGIDA:
			# El destino viene elegido de cuando se escondió (`_preparar_viaje`); si no viene de esconderse (arranque, reinicio, una prueba), se elige ahora y no hay viaje.
			# Pasado el tiempo bajo el agua (en el que se la ve nadar hacia allí), AVISA en esa poza AVISO_EMERGE_S (anillos y burbujeo) y sale. Si el destino ya no vale al empezar a
			# avisar, elige otro sin esperar; si se lo tapan DURANTE el aviso, elige otro y vuelve a avisar.
			var listo: float = BAJO_AGUA_S + _espera_extra
			if not _poza_avisada:
				_viaja = false
				_elegir_poza()
			if _t >= listo and _tantea and not poza_libre(_proxima):
				_rechazar()                                          # ha llegado a una poza cerrada: la rechaza a la vista y busca otra
			elif _t >= listo:
				_tantea = false
				if not _aviso_ok:
					if not _destino_vale():
						_viaja = false
						_elegir_poza()
					_aviso_ok = true
				_burbujear(_centro_agua(_proxima), clampf((_t - listo) / maxf(AVISO_EMERGE_S, 0.01), 0.0, 1.0), delta)
				if _t >= listo + AVISO_EMERGE_S:
					if not _destino_vale():
						if sin_agua != null and not _proxima_bajio:
							_rechazar()                                  # se la han cerrado cuando ya iba a salir
						else:
							_aviso_ok = false
							_viaja = false
							_elegir_poza()
							_t = listo
					else:
						_espera_extra = 0.0
						_salir_por(_proxima, _proxima_bajio)
		Fase.EMERGE:
			if _t >= EMERGE_S:
				_cambiar(Fase.VARADA if _por_bajio else Fase.ACECHA)
		Fase.ACECHA:
			_girar(delta)
			if _t >= ACECHA_S * float(ACECHA_POR_FASE[clampi(fase_vida, 1, 3) - 1]) and _jugadora_viva():
				_elegir_ataque()
		Fase.POSE_MORDISCO:
			if _t >= POSE_MORDISCO_S:
				_morder()
		Fase.MUERDE:
			if _t >= MUERDE_S:
				_cambiar(Fase.MORDIDA)
		Fase.MORDIDA:
			if _t >= MORDIDA_S:
				_cambiar(Fase.HUNDE)
		Fase.ATURDIDA:
			if _t >= ATURDIDA_S:
				_cambiar(Fase.HUNDE)
		Fase.COLA_AVISO:
			if not _cola_metida and _t >= COLA_AVISO_S * COLA_METE:
				_cola_metida = true                                  # la cola entra en el agua: salpicón donde estaba
				_salpicar(_cola_lago_en(), 1.7)
			if _cola_metida:
				_burbujear(_centro_agua(_hueco), clampf((_t / maxf(COLA_AVISO_S, 0.01) - COLA_METE) / maxf(1.0 - COLA_METE, 0.01), 0.0, 1.0), delta)      # y entonces el hueco burbujea cada vez más: por ahí va a salir
			if _t >= COLA_AVISO_S:
				_golpear_con_cola()
		Fase.COLA_GOLPE:
			if _t >= COLA_GOLPE_S:
				_cambiar(Fase.HUNDE)
		Fase.POSE:
			if _t >= POSE_S:
				_empezar_chorro()
		Fase.CHORRO:
			if _t >= CHORRO_S:
				_cambiar(Fase.HUNDE)
		Fase.HUNDE:
			if _viaja:
				# El arco: gira hacia la poza a la que va mientras sube y pasa por encima; a mitad, entra en el agua de cabeza (con su salpicón).
				var hacia: Vector3 = _centro_agua(_proxima) - global_position
				if Vector2(hacia.x, hacia.z).length() > 0.1:
					rotation.y += clampf(angle_difference(rotation.y, atan2(hacia.x, hacia.z)), -GIRO_ZAMBULLIDA_RAD_S * delta, GIRO_ZAMBULLIDA_RAD_S * delta)
				if not _hunde_2 and _t >= HUNDE_S * FRACCION_ARCO:
					_hunde_2 = true
					_pose_hacia("bajo_delante", HUNDE_S * (1.0 - FRACCION_ARCO))
					_salpicar(global_position + Vector3(sin(rotation.y), 0.0, cos(rotation.y)) * 3.0, 1.8)
			if _t >= HUNDE_S:
				_cambiar(Fase.SUMERGIDA)
		Fase.VARADA:
			if _t >= VARADA_S:
				_cambiar(Fase.HUNDE)
	_animar(delta)
	_impacto_visual()


## Cambia de fase y deja dispuesto lo que ella hace en la nueva: la pose a la que va, la runa, el cuerpo que recibe hechizos.
func _cambiar(nueva: int) -> void:
	var anterior: int = fase
	fase = nueva
	if anterior == Fase.VARADA and nueva != Fase.VARADA and sin_agua != null:
		_reabrir_pozas()                                         # vuelve al agua: todo como al principio
	if not (anterior == Fase.VARADA or anterior == Fase.MUERDE or anterior == Fase.MORDIDA or anterior == Fase.ATURDIDA):
		_golpes_ventana = 0                                      # ventana nueva: vuelve a haber sitio para tres flechas
	_t = 0.0
	_t_burbuja = 0.0
	if nueva == Fase.SUMERGIDA:
		_aviso_ok = false
		if anterior != Fase.HUNDE:
			_poza_avisada = false                                   # solo conserva el destino si viene de esconderse (lo eligió entonces)
			_viaja = false
		elif _viaja:
			nados += 1
	if nueva != Fase.CHORRO:
		_quitar_chorro()
	if nueva != Fase.POSE and nueva != Fase.CHORRO:
		_quitar_aviso()                                          # el aviso del chorro solo vive en POSE (y su destello en CHORRO): en cualquier otra fase no hay ataque que avisar
	match nueva:
		Fase.SUMERGIDA:
			_poner_pose("hundida")
		Fase.EMERGE:
			_pose_hacia("asoma", EMERGE_S, Suave.REBOTE)                 # sale disparada, más alta de la cuenta
		Fase.ACECHA:
			_pose_hacia("erguida", 0.6)                                   # y se asienta
		Fase.POSE:
			_pose_hacia("recogida", POSE_S * FRACCION_RECOGER)             # se echa atrás DESPACIO: es la anticipación
		Fase.CHORRO:
			_pose_hacia("lanzada", T_CHORRO_A_LANZADA, Suave.REBOTE)        # el latigazo: seco y pasándose
		Fase.HUNDE:
			_runa_enciende = false
			_preparar_viaje()
			if _viaja:
				_pose_hacia("zambullida", HUNDE_S * FRACCION_ARCO, Suave.ANTICIPA)      # toma impulso y hace el arco hacia donde va
			else:
				_pose_hacia("hundida", HUNDE_S, Suave.ANTICIPA)                # no va a ningún sitio: se alza un poco y se zambulle en vertical
			_salpicar_todo()
		Fase.POSE_MORDISCO:
			_pose_hacia("amenaza", POSE_MORDISCO_S * FRACCION_RECOGER)
		Fase.MUERDE:
			_runa_enciende = true
			_pose_a_puntos(_puntos_tendida(_dist_mordisco, 0.75), 0.15, MUERDE_S * 0.6, Suave.REBOTE)
		Fase.MORDIDA:
			_runa_enciende = true
		Fase.ATURDIDA:
			_runa_enciende = true
			_pose_a_puntos(_puntos_tendida(_dist_mordisco, 0.95), 0.85, 0.35, Suave.REBOTE)      # se desploma con el morro abajo y la coronilla (la runa) hacia quien la mira
		Fase.COLA_AVISO:
			_pose_hacia("amenaza", COLA_AVISO_S * FRACCION_RECOGER)        # se alza con las alas abiertas mientras la cola busca el hueco
		Fase.VARADA:
			_runa_enciende = true
			_pose_hacia("varada", T_VARADA_A_TENDIDA)
			varadas += 1
			PlayLog.event("coca_varada", {"celda": [celda.x, celda.y]})
			varada.emit()
		Fase.CALMA:
			_runa_enciende = true
			_pose_hacia("calma", T_CALMA)
	_ajustar_cuerpo()


func _jugadora_viva() -> bool:
	var j: Node3D = jugadora()
	return j != null and not bool(j.get("muerto"))


## ¿Sigue siendo una poza por la que puede salir? Es agua y no la tapa la losa de tierra + suelo de la jugadora (ni tierra apilada).
func poza_libre(c: Vector2i) -> bool:
	if not Terreno3D.en_mapa(c) or not Lanzador3D.es_agua(c):
		return false
	if sin_agua != null and sin_agua.estado(c) != "":
		return false                                               # 30/11: caliente, o el lago seco
	if Terreno3D.plataformas_tierra.has(c):
		return false                                               # 28/11: la losa de tierra + suelo la tapa (lo único que la tapa en el juego)
	if Terreno3D.celda_solida(c, 0):
		return false
	if not Lanzador3D.POZAS_CON_MURO:
		return true                                                # un muro (ᛁ vertical) plantado en el agua no la tapa
	var l: Lanzador3D = lanzador()
	return l == null or l.solidez_en(Vector3(_centro_agua(c).x, Terreno3D.alto_suelo + 0.8, _centro_agua(c).z)) == null


func pozas_libres() -> Array[Vector2i]:
	var libres: Array[Vector2i] = []
	for c in pozas:
		if poza_libre(c):
			libres.append(c)
	return libres


func _elegir_poza() -> void:
	_tantea = false
	if sin_agua != null:
		# Primero va a comprobar la poza cerrada más cercana que aún no haya tanteado: así se VE por qué no sale por ahí.
		for c in _probadas.keys():
			if poza_libre(c):
				_probadas.erase(c)
		var mejor: Vector2i = Vector2i(-9999, -9999)
		var mejor_d: float = INF
		for c in pozas:
			if poza_libre(c) or _probadas.has(c):
				continue
			var d: float = _centro_agua(c).distance_to(position)
			if d < mejor_d:
				mejor_d = d
				mejor = c
		if pozas.has(mejor):
			_tantea = true
			_avisar_salida(mejor, false)
			return
	var libres: Array[Vector2i] = pozas_libres()
	if libres.is_empty():
		_avisar_salida(bajio, true)
		return
	var candidatas: Array[Vector2i] = []
	for c in libres:
		if c != _ultima:
			candidatas.append(c)
	if candidatas.is_empty():
		candidatas = libres
	# 28/11 (revisión del bucle; en el playtest de Pablo salió por (8,6) y (5,5) seis veces seguidas sin pisar la tercera): pasa por TODAS las pozas antes de repetir.
	var de_bolsa: Array[Vector2i] = []
	for c in candidatas:
		if _bolsa.has(c):
			de_bolsa.append(c)
	if de_bolsa.is_empty():
		_bolsa = pozas.duplicate()
		for c in candidatas:
			if _bolsa.has(c):
				de_bolsa.append(c)
	var elegida: Vector2i = de_bolsa[_rng.randi() % de_bolsa.size()] if not de_bolsa.is_empty() else candidatas[_rng.randi() % candidatas.size()]
	_bolsa.erase(elegida)
	_avisar_salida(elegida, false)


## ¿Sigue valiendo el destino elegido? Una poza, si sigue libre; el bajío, solo si sigue sin haber ninguna poza libre.
func _destino_vale() -> bool:
	if _tantea:
		return true                                                # va a una poza cerrada a propósito
	return pozas_libres().is_empty() if _proxima_bajio else poza_libre(_proxima)


## Por qué no puede salir por `c`: "tapada", "calor", "seca" o "" si puede.
func motivo(c: Vector2i) -> String:
	if Terreno3D.plataformas_tierra.has(c) or Terreno3D.celda_solida(c, 0):
		return "tapada"
	if sin_agua != null and sin_agua.estado(c) != "":
		return sin_agua.estado(c)
	return "" if poza_libre(c) else "tapada"


## Ha llegado a una poza cerrada: se nota por qué (texto, vapor o salpicón) y nada hacia la siguiente. Adaptada, rompe una tapa por salida.
func _rechazar() -> void:
	var c: Vector2i = _proxima
	var por: String = motivo(c)
	_probadas[c] = true
	rechazos += 1
	ultimo_rechazo = por
	var texto: String = "¡Quema!" if por == "calor" else ("Seca" if por == "seca" else "Tapada")
	if por == "tapada" and _rompe_tapas and not _tapa_rota and _romper_tapa(c):
		_tapa_rota = true
		texto = "¡Rompe la tapa!"
		_probadas.erase(c)
	if por == "calor":
		sin_agua._vapor(c)
	else:
		_salpicar(_centro_agua(c), 1.2)
	_temblar(0.12)
	Combate3D.flotante(get_parent(), _centro_agua(c) + Vector3(0, 1.6, 0), texto, COLOR_CREMA, 1.2)
	PlayLog.event("coca_rechaza", {"celda": [c.x, c.y], "por": por})
	_nado_desde = _centro_agua(c)
	position = _centro_agua(c)
	_elegir_poza()
	var hacia: Vector3 = _centro_agua(_proxima) - _nado_desde
	_viaja = Vector2(hacia.x, hacia.z).length() > 1.0
	_aviso_ok = false
	_espera_extra = 0.0
	_t = 0.0


## Deshace la losa que tapa la poza `c`, si la hay.
func _romper_tapa(c: Vector2i) -> bool:
	var l: Lanzador3D = lanzador()
	if l == null:
		return false
	for pl in l._plataformas_tierra.duplicate():
		if (pl["celdas"] as Array).has(c):
			l._deshacer_plataforma_tierra(pl)
			_salpicar(_centro_agua(c), 1.4)
			losas_rotas += 1
			return true
	return false


## Vuelve al agua después de vararse: pozas frías, tapas rotas y caño abierto.
func _reabrir_pozas() -> void:
	sin_agua.reiniciar()
	for c in pozas:
		_romper_tapa(c)
	_probadas.clear()


## Al cambiar de fase encarece la solución que más se ha usado contra ella desde el cambio anterior (no la prohíbe).
func _adaptarse() -> void:
	var cual: String = ""
	var cuantas: int = 0
	for m in ["calor", "tapada", "seca"]:
		if int(usos.get(m, 0)) > cuantas:
			cuantas = int(usos.get(m, 0))
			cual = m
	usos.clear()
	var texto: String = ""
	match cual:
		"calor":
			sin_agua.calor_k *= 0.6
			texto = "Las pozas se enfrían antes"
		"tapada":
			_rompe_tapas = true
			texto = "Ahora rompe una tapa"
		"seca":
			sin_agua.tapon_k *= 0.6
			texto = "El tapón aguanta menos"
	if cual == "":
		return
	adaptaciones.append(cual)
	Combate3D.flotante(get_parent(), global_position + Vector3(0, 4.2, 0), texto, COLOR_CREMA, 2.2)
	PlayLog.event("coca_se_adapta", {"a": cual})


## El chorro enfría las pozas calientes que cruza.
func _enfriar_con_chorro() -> void:
	if sin_agua == null:
		return
	var lado: Vector3 = Vector3(-dir.z, 0.0, dir.x)
	for c in pozas:
		if c == celda or not sin_agua.caliente(c):
			continue
		var rel: Vector3 = _centro_agua(c) - global_position
		rel.y = 0.0
		var s: float = rel.dot(dir)
		if s > 0.0 and s <= _largo_u and absf(rel.dot(lado)) <= ANCHO_CHORRO + Terreno3D.casilla * 0.45:
			sin_agua.enfriar(c, true)
			pozas_enfriadas += 1


## Al esconderse: elige YA por dónde va a salir y, si es otro sitio, viaja (arco hacia allí y nado visible). Calmada no elige nada.
func _preparar_viaje() -> void:
	_hunde_2 = false
	_viaja = false
	if calmada_ya or not is_inside_tree():
		return
	_nado_desde = global_position
	_elegir_poza()
	var hacia: Vector3 = _centro_agua(_proxima) - global_position
	_viaja = Vector2(hacia.x, hacia.z).length() > 1.0


## Apunta por dónde va a salir; el burbujeo lo hace `_physics_process` mientras sigue sumergida.
func _avisar_salida(c: Vector2i, por_bajio: bool) -> void:
	_proxima = c
	_proxima_bajio = por_bajio
	_poza_avisada = true
	_t_burbuja = 0.0
	avisos_salida += 1


## Un corro de salpicaduras alrededor de `p` (no cuentan en `salpicaduras`: son adorno del estallido al salir).
func _estallido(p: Vector3, radio: float, cuantas: int, tam: float) -> void:
	var fx: Variant = _mundo.get("_fx") if _mundo != null else null
	if not (fx is Vfx3D):
		return
	for i in cuantas:
		var a: float = TAU * float(i) / float(maxi(cuantas, 1))
		(fx as Vfx3D).salpicadura(Vector3(p.x + cos(a) * radio, Terreno3D.alto_agua, p.z + sin(a) * radio), tam)


## Burbujeo de aviso en `p`: salpicaduras pequeñas cada vez más seguidas y más grandes (`k` de 0 a 1).
func _burbujear(p: Vector3, k: float, delta: float) -> void:
	_t_burbuja -= delta
	if _t_burbuja > 0.0:
		return
	_t_burbuja = lerpf(0.34, 0.12, k)
	var fx: Variant = _mundo.get("_fx") if _mundo != null else null
	burbujeos += 1
	if fx is Vfx3D:
		var a: float = _rng.randf() * TAU
		(fx as Vfx3D).salpicadura(Vector3(p.x + cos(a) * 0.5 * k, Terreno3D.alto_agua, p.z + sin(a) * 0.5 * k), lerpf(0.35, 1.1, k))


func _salir_por(c: Vector2i, por_bajio: bool) -> void:
	_tapa_rota = false
	_tantea = false
	if por_bajio and sin_agua != null:
		ultima_varada = {}
		for p in pozas:
			var m: String = motivo(p)
			if m != "":
				ultima_varada[m] = int(ultima_varada.get(m, 0)) + 1
				usos[m] = int(usos.get(m, 0)) + 1
		PlayLog.event("coca_sin_agua", ultima_varada)
	celda = c
	_ultima = c
	_por_bajio = por_bajio
	ultimo_emerger = c
	position = _centro_agua(c)
	_mirar_a_la_jugadora(true)
	_colocar_lejos()
	_salpicar_todo()
	_estallido(global_position, 1.3, 6, 1.0)             # sale reventando el agua
	if presentacion != null and not calmada_ya:
		if not _presentada:
			_presentada = true
			presentacion.mostrar_titulo()                        # el rótulo, solo la primera vez que asoma
		presentacion.mostrar_barra()
		presentacion.fijar_vida(vida / maxf(vida_max, 0.001))
	_temblar(0.3)
	emergencias += 1
	PlayLog.event("coca_emerge", {"celda": [c.x, c.y], "bajio": por_bajio})
	emerge.emit(c)
	_cambiar(Fase.EMERGE)


## Gira la raíz hacia la jugadora (de golpe si `de_golpe`, o a lo sumo GIRO_RAD_S) y deja `dir` al día.
func _mirar_a_la_jugadora(de_golpe: bool, delta: float = 0.0) -> void:
	var j: Node3D = jugadora()
	if j != null:
		var rel: Vector3 = j.global_position - global_position
		rel.y = 0.0
		if rel.length() > 0.1:
			var objetivo: float = atan2(rel.x, rel.z)
			var d: float = angle_difference(rotation.y, objetivo)
			rotation.y = objetivo if de_golpe else rotation.y + clampf(d, -GIRO_RAD_S * delta, GIRO_RAD_S * delta)
	dir = Vector3(sin(rotation.y), 0.0, cos(rotation.y))


func _girar(delta: float) -> void:
	_mirar_a_la_jugadora(false, delta)


func _empezar_pose() -> void:
	dir = Vector3(sin(rotation.y), 0.0, cos(rotation.y))      # se fija: en la pose y el chorro no gira
	_largo_u = _largo_chorro()
	_cambiar(Fase.POSE)
	_quitar_aviso()
	if _largo_u > 0.2 and is_inside_tree() and get_parent() != null:
		_aviso = AvisoAtaque3D.rectangulo(get_parent(), global_position, dir, _largo_u, ANCHO_CHORRO, POSE_S, self, 0.0)


func _empezar_chorro() -> void:
	# El aviso acaba solo en su instante (se guarda por si hay que quitarlo antes: `_cambiar` lo cancela al salir de CHORRO).
	_largo_u = _largo_chorro()                                 # por si ha aparecido (o ha caído) un sólido durante la pose
	_cambiar(Fase.CHORRO)
	chorros += 1
	_dibujar_chorro()
	_golpear_con_chorro()
	_romper_losas_del_chorro()
	_enfriar_con_chorro()
	_temblar(TEMBLOR_CHORRO)
	PlayLog.event("coca_chorro", {"largo": snappedf(_largo_u, 0.01)})
	chorro.emit()


## 28/11 (Pablo, de las ideas de puzle: «Rompe tapas con chorro»): el chorro DESHACE las losas de tierra que cruza (tierra + agua = barro): las tapas de las pozas y de los huecos que queden en su
## línea, hasta donde llega (un muro que lo recorte protege lo que tiene detrás). Así no vale tapar en su línea de tiro: hay que tapar a un lado, o ponerle antes un muro delante.
## Se miran la línea central y los dos bordes del rectángulo del aviso. Una losa de varias casillas (un tramo) cae entera.
func _romper_losas_del_chorro() -> void:
	var l: Lanzador3D = lanzador()
	if l == null or Terreno3D.plataformas_tierra.is_empty():
		return
	var lado: Vector3 = Vector3(-dir.z, 0.0, dir.x)
	var paso: float = Terreno3D.casilla * 0.25
	var tocadas: Dictionary = {}
	var s: float = paso
	while s <= _largo_u:
		for k in [0.0, -ANCHO_CHORRO, ANCHO_CHORRO]:
			var c: Vector2i = Terreno3D.celda_de(global_position + dir * s + lado * float(k))
			if Terreno3D.plataformas_tierra.has(c):
				tocadas[c] = true
		s += paso
	if tocadas.is_empty():
		return
	for pl in l._plataformas_tierra.duplicate():
		var cae: bool = false
		for c in (pl["celdas"] as Array):
			cae = cae or tocadas.has(c)
		if not cae:
			continue
		for c in (pl["celdas"] as Array):
			losas_rotas += 1
			_salpicar(Terreno3D.centro_de(c as Vector2i, Terreno3D.alto_suelo), 1.2)
			Combate3D.flotante(get_parent(), Terreno3D.centro_de(c as Vector2i, Terreno3D.alto_suelo + 1.0), "Barro", COLOR_CREMA, 0.9)
		l._deshacer_plataforma_tierra(pl)
	PlayLog.event("coca_rompe_losas", {"casillas": tocadas.size()})


## ¿Hay algo sólido en `c` (donde el punto `p`) que pare el chorro? Pared, árbol, tierra apilada o una barrera viva de la jugadora.
func _solido_en(c: Vector2i, p: Vector3) -> bool:
	if not Terreno3D.en_mapa(c) or Terreno3D.celda_solida(c, 0):
		return true
	var l: Lanzador3D = lanzador()
	return l != null and l.solidez_en(Vector3(p.x, Terreno3D.alto_suelo + 0.8, p.z)) != null


## Largo (u) del chorro desde ella: ALCANCE_CHORRO_CASILLAS, recortado donde entra en la primera casilla sólida de la línea.
func _largo_chorro() -> float:
	return _largo_libre(ALCANCE_CHORRO_CASILLAS * Terreno3D.casilla)


## Cuánto (u) hay libre desde ella hacia `dir`, hasta `maximo`: se corta donde entra en la primera casilla sólida de la línea (pared, tierra apilada, muro vivo).
func _largo_libre(maximo: float) -> float:
	var paso: float = Terreno3D.casilla * 0.25
	var propia: Vector2i = Terreno3D.celda_de(global_position)
	var s: float = paso
	while s <= maximo:
		var p: Vector3 = global_position + dir * s
		var c: Vector2i = Terreno3D.celda_de(p)
		if c != propia and _solido_en(c, p):
			return maxf(s - paso, 0.0)
		s += paso
	return maximo


## Al empezar el chorro: si la jugadora está en el rectángulo (y no hay sólido por medio: el largo ya viene recortado), la hiere y la aparta. La voltereta la libra (`recibir_dano`).
func _golpear_con_chorro() -> void:
	var j: Node3D = jugadora()
	if j == null or bool(j.get("muerto")):
		return
	var rel: Vector3 = j.global_position - global_position
	rel.y = 0.0
	var lado: Vector3 = Vector3(-dir.z, 0.0, dir.x)
	var l: float = rel.dot(lado)
	if not jugadora_en_chorro():
		return
	var vida0: float = float(j.get("vida"))
	if j.has_method("recibir_dano"):
		j.call("recibir_dano", DANO_CHORRO, global_position)
	if float(j.get("vida")) < vida0:
		golpes_jugadora += 1
		if j.has_method("push"):
			j.call("push", (dir + lado * signf(l) * 0.3).normalized(), EMPUJE_JUGADORA)


# ---------------------------------------------------------------------------------------------------------------------
#  Hechizos
# ---------------------------------------------------------------------------------------------------------------------

## Un hechizo ha dado en el CUERPO: golpe sordo y «Escamas», siempre (28/11: el daño entra solo por la runa, `golpe_en_runa`). Sumergida y calmada no reaccionan.
func on_spell_hit(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	if fase == Fase.SUMERGIDA or fase == Fase.CALMA:
		return
	if fase == Fase.POSE_MORDISCO and hechizo != null and hechizo.elemento == "tierra" and hechizo.haz:
		_puas_esperan = true                                       # las púas hacia ella: se las clava al lanzarse (`_morder`)
	# El cuerpo rebota siempre: el daño solo entra por la runa (`golpe_en_runa`).
	golpes_sin_efecto += 1
	Sensacion3D.golpe_sordo(self)
	if golpes_sin_efecto % 3 == 1:
		Combate3D.flotante(get_parent(), global_position + Vector3(0, 2.4, 0), "Escamas", Contacto.COLOR_INEFICAZ, 0.9)


## ¿Este hechizo hiere a la Coca si da en la runa? Solo una FLECHA (lleva el glifo `flecha`) con un sello que no sea agua.
static func hiere(hechizo: Hechizo) -> bool:
	return hechizo != null and hechizo.glifos.has("flecha") and hechizo.elemento != "agua"


## Un hechizo ha dado en la RUNA (el volumen de la cabeza). Con la runa apagada no pasa nada (ese volumen ni siquiera está activo); encendida, hiere si es flecha + sello que no sea agua.
func golpe_en_runa(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	if not vulnerable():
		return
	golpes_runa += 1
	if not hiere(hechizo):
		golpes_runa_sin_efecto += 1
		Sensacion3D.golpe_sordo(self)
		var porque: String = "El agua le resbala" if (hechizo != null and hechizo.elemento == "agua") else "Solo flechas"
		Combate3D.flotante(get_parent(), _ancla_mundo() + Vector3(0, 1.6, 0), porque, Contacto.COLOR_INEFICAZ, 1.0)
		return
	var d: float = hechizo.dano
	if d <= 0.0 and rune_data != null and rune_data.get("damage") != null:
		d = float(rune_data.get("damage"))
	golpes_dano += 1
	_destello = 0.1
	recibir(d)
	_impacto()
	if vulnerable() and fase != Fase.MUERDE:
		_golpes_ventana += 1
		if _golpes_ventana < FLECHAS_SEGUIDAS:
			var dura: float = VARADA_S if fase == Fase.VARADA else (MORDIDA_S if fase == Fase.MORDIDA else ATURDIDA_S)
			if _t > dura - RESPIRO_FLECHA_S:
				_t = dura - RESPIRO_FLECHA_S                        # le queda sitio para la flecha siguiente
				respiros += 1


## El fotograma de impacto de una flecha que la hiere: parón, parpadeo, temblor del cuerpo y un toque de cámara.
func _impacto() -> void:
	_paron = IMPACTO_PARON_S
	_parpadeo = IMPACTO_PARON_S + IMPACTO_PARPADEO_S
	_temblar(IMPACTO_TEMBLOR)
	var j: Node3D = jugadora()
	if j != null and j.has_method("hitstop"):
		j.call("hitstop", IMPACTO_PARON_S * IMPACTO_PARON_JUGADORA)
	_impacto_visual()


## ¿Se la ve en blanco ahora? Clavada en el fotograma de impacto, sí; después parpadea; y el destello corto de siempre (cuando se hace daño ella sola).
func _blanco() -> bool:
	if _paron > 0.0:
		return true
	if _parpadeo > 0.0:
		return fmod(_parpadeo * IMPACTO_PARPADEO_HZ, 1.0) > 0.5
	return _destello > 0.0


## Lo que se ve del impacto: el blanco del cuerpo y el temblor (se va apagando). Va aparte de `_dibujar` porque durante el parón no se dibuja nada más.
func _impacto_visual() -> void:
	if _raiz == null:
		return
	if _mat_cuerpo != null:
		if _runa_en_textura:
			_mat_cuerpo.albedo_color = Color(2.4, 2.4, 2.4) if _blanco() else Color.WHITE
		else:
			_mat_cuerpo.emission_enabled = _blanco()
	var k: float = clampf(_parpadeo / maxf(IMPACTO_PARON_S + IMPACTO_PARPADEO_S, 0.01), 0.0, 1.0)
	_raiz.position = Vector3(randf_range(-1.0, 1.0), randf_range(-0.4, 0.4), randf_range(-1.0, 1.0)) * IMPACTO_SACUDE * k if k > 0.0 else Vector3.ZERO


## Dónde está la cabeza (mundo): para los textos.
func _ancla_mundo() -> Vector3:
	return _ancla.global_position if _ancla != null and is_instance_valid(_ancla) else global_position + Vector3(0, 1.0, 0)


## Lo que brilla la runa ahora mismo (la energía de emisión de lo que se dibuja: la pintura de la cabeza o, sin ella, los trazos).
func brillo_runa() -> float:
	if _runa_en_textura and _mat_cuerpo != null:
		return _mat_cuerpo.emission_energy_multiplier
	return _mat_runa.emission_energy_multiplier if _mat_runa != null else 0.0


## ¿Le quitan vida los hechizos ahora? Varada, y con la cabeza tendida tras morder o tras hacerse daño.
func vulnerable() -> bool:
	return fase == Fase.VARADA or fase == Fase.MUERDE or fase == Fase.MORDIDA or fase == Fase.ATURDIDA


func recibir(d: float) -> void:
	if d <= 0.0 or fase == Fase.CALMA:
		return
	vida = maxf(vida - d, 0.0)
	Combate3D.flotante(get_parent(), global_position + Vector3(0, 2.6, 0), str(int(round(d))), COLOR_DANO, 1.1)
	_fase_recien = false
	if presentacion != null:
		presentacion.fijar_vida(vida / maxf(vida_max, 0.001))
	if vida <= 0.0:
		_calmar()
	else:
		_mirar_fase()


## ¿Ha bajado de un umbral de vida? Cambia de fase: se hunde ya (aunque estuviera varada o aturdida), tarda más en salir y la sala cambia la primera vez que llega a cada fase.
func _mirar_fase() -> void:
	var fr: float = vida / maxf(vida_max, 0.001)
	var n: int = 3 if fr <= FASE_3_VIDA else (2 if fr <= FASE_2_VIDA else 1)
	if n <= fase_vida:
		return
	fase_vida = n
	cambios_fase += 1
	_fase_recien = true
	_espera_extra = CAMBIO_FASE_S
	for k in range(_fase_max + 1, n + 1):
		_aplicar_fase(k)
	_fase_max = maxi(_fase_max, n)
	_temblar(0.5)
	PlayLog.event("coca_fase", {"fase": n, "vida": snappedf(vida, 0.1)})
	_cambiar(Fase.HUNDE)


## Inunda `celdas` CON AVISO (28/11; medido: sin él, a la jugadora que estaba en la orilla se le abría el suelo de golpe, caía al fondo y quedaba nadando sin poder lanzar):
## primero AVISO_CRECIDA_S de aviso rojo sobre las casillas (un rectángulo si están en fila; si no, un círculo por casilla) y después se llenan una tras otra (`PruebaTest2.llenar_cauce`,
## 0,35 s entre casillas) EMPEZANDO POR LAS MÁS LEJANAS A LA JUGADORA: la suya es la última, así que tiene el aviso y lo que tarda el resto para salirse. Si aun así la pilla, nada
## (no pierde vida, no puede lanzar) y sale andando hacia tierra.
static var AVISO_CRECIDA_S: float = 2.5
static var CRECIDA_ENTRE_S: float = 0.5            ## lo que tarda en empezar a llenarse cada casilla tras la anterior
var crecidas: int = 0

func _crecida(celdas: Array) -> void:
	if celdas.is_empty() or not is_inside_tree() or get_parent() == null:
		return
	crecidas += 1
	var cas: float = Terreno3D.casilla
	var lo: Vector2i = celdas[0]
	var hi: Vector2i = celdas[0]
	for c in celdas:
		lo = lo.min(c as Vector2i)
		hi = hi.max(c as Vector2i)
	var y: float = Terreno3D.alto_suelo
	if (hi.y == lo.y or hi.x == lo.x) and (hi - lo).x + (hi - lo).y + 1 == celdas.size() and celdas.size() > 1:
		var a_lo_largo: Vector3 = Vector3(1, 0, 0) if hi.y == lo.y else Vector3(0, 0, 1)
		var origen: Vector3 = Terreno3D.centro_de(lo, y) - a_lo_largo * cas * 0.5
		AvisoAtaque3D.rectangulo(get_parent(), origen, a_lo_largo, float(celdas.size()) * cas, cas * 0.5, AVISO_CRECIDA_S, self, 0.0)
	else:
		for c in celdas:
			AvisoAtaque3D.circulo(get_parent(), Terreno3D.centro_de(c as Vector2i, y), cas * 0.5, AVISO_CRECIDA_S, self)
	get_tree().create_timer(AVISO_CRECIDA_S, false).timeout.connect(_crecida_ya.bind(celdas.duplicate()))


func _crecida_ya(celdas: Array) -> void:
	if _mundo == null or not is_instance_valid(_mundo) or not _mundo.has_method("llenar_cauce"):
		return
	_callar_pozos()
	_agua_mueve_t = CRECIDA_ENTRE_S * float(celdas.size()) + 2.5      # el rumor de agua dura lo que la crecida
	var j: Node3D = jugadora()
	var orden: Array = celdas.duplicate()
	if j != null:
		var pj: Vector3 = j.global_position
		orden.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			var pa: Vector3 = Terreno3D.centro_de(a, 0.0)
			var pb: Vector3 = Terreno3D.centro_de(b, 0.0)
			return Vector2(pa.x - pj.x, pa.z - pj.z).length_squared() > Vector2(pb.x - pj.x, pb.z - pj.z).length_squared())
	# De una en una y cada una a su tiempo: `llenar_cauce` con la lista entera ABRE todas las casillas al agua en el acto (solo escalona el cambio de letra) y el lago entraba en la de la
	# jugadora desde el primer instante (medido). Así cada casilla sigue siendo suelo firme hasta que le toca.
	for i in orden.size():
		if i == 0:
			_llenar_una(orden[i])
		else:
			get_tree().create_timer(CRECIDA_ENTRE_S * float(i), false).timeout.connect(_llenar_una.bind(orden[i]))
	_rellenar_lago_en(CRECIDA_ENTRE_S * float(orden.size()) + 1.4)


## Calla el «glu-glu» de llenado de pozo en las casillas que inunda la Coca (la maqueta lo toca por casilla; ver arriba). Es su reloj de espera, puesto muy lejos.
func _callar_pozos() -> void:
	if _mundo == null or not is_instance_valid(_mundo):
		return
	var relojes: Variant = _mundo.get("_t_sonido_pozo")
	if not (relojes is Dictionary):
		return
	for c in inunda + huecos + huecos_fase3:
		(relojes as Dictionary)[c] = 1.0e9


## ¿Se está moviendo el agua de la sala ahora? (La crecida, o el lago bajando o subiendo.)
func agua_moviendose() -> bool:
	return _agua_mueve_t > 0.0 or (sin_agua != null and is_instance_valid(sin_agua) and sin_agua.moviendose())


## El rumor de agua fluyendo mientras el agua se mueve: un solo reproductor, con fundido de entrada y de salida.
func _sonar_agua(delta: float) -> void:
	_agua_mueve_t = maxf(0.0, _agua_mueve_t - delta)
	var suena: bool = agua_moviendose()
	if _snd_agua == null:
		if not suena:
			return
		var flujo: AudioStream = Sfx3D.bucle("agua")
		if flujo == null:
			return
		_snd_agua = AudioStreamPlayer.new()
		_snd_agua.name = "AguaMueve"
		_snd_agua.stream = flujo
		_snd_agua.bus = Sfx3D.BUS_MUNDO if AudioServer.get_bus_index(Sfx3D.BUS_MUNDO) >= 0 else &"Master"
		_snd_agua.pitch_scale = AGUA_MUEVE_TONO
		_snd_agua.volume_db = -60.0
		add_child(_snd_agua)
	var meta: float = AGUA_MUEVE_DB if suena else -60.0
	_snd_agua.volume_db = move_toward(_snd_agua.volume_db, meta, AGUA_MUEVE_FUNDIDO_DB_S * delta)
	if suena and not _snd_agua.playing:
		_snd_agua.play()
	elif not suena and _snd_agua.playing and _snd_agua.volume_db <= -59.5:
		_snd_agua.stop()


func _llenar_una(c: Vector2i) -> void:
	if _mundo != null and is_instance_valid(_mundo) and _mundo.has_method("llenar_cauce"):
		_mundo.call("llenar_cauce", [c])


## El lago SUBE, no se reparte: al abrirse las casillas nuevas el agua del lago entra en ellas y su nivel baja (medido: de 0,90 a 0,61 u). Pasados `segundos` (lo que tarda `llenar_cauce`),
## toda el agua del mapa (las casillas `~`) vuelve a su nivel de siempre.
func _rellenar_lago_en(segundos: float) -> void:
	if not is_inside_tree():
		return
	get_tree().create_timer(segundos, false).timeout.connect(_rellenar_lago)


func _rellenar_lago() -> void:
	var sim: AguaSim3D = Terreno3D.agua_sim
	if sim == null or not Terreno3D.hay_mundo():
		return
	for y in range(Terreno3D.mapa.size()):
		for x in range(Terreno3D.mapa[y].length()):
			var c := Vector2i(x, y)
			if Terreno3D.letra_de(c) == "~" and not Terreno3D.plataformas_tierra.has(c) and Terreno3D.altura_en(c) == 0:
				sim.llenar_casilla(c, Terreno3D.alto_agua)


## Lo que le pasa a la sala al llegar por primera vez a la fase `n`.
func _aplicar_fase(n: int) -> void:
	if sin_agua != null:
		_adaptarse()
	var llenar: bool = _mundo != null and _mundo.has_method("llenar_cauce")
	if n == 2:
		if llenar and not inunda.is_empty():
			_crecida(inunda)
			Combate3D.flotante(get_parent(), global_position + Vector3(0, 3.6, 0), "¡El lago sube!", COLOR_CREMA, 1.6)
		fase_dos.emit()
	elif n == 3:
		if not huecos_fase3.is_empty():
			if llenar:
				_crecida(huecos_fase3)
			var l: Lanzador3D = lanzador()
			for h in huecos_fase3:
				if not huecos.has(h):
					huecos.append(h)
				if l != null:
					l.registrar_poza(h)
			Combate3D.flotante(get_parent(), global_position + Vector3(0, 3.6, 0), "¡Otro hueco!", COLOR_CREMA, 1.6)
		fase_tres.emit()


## Vida a 0: no muere. Se yergue, la runa da media vuelta y se queda encendida; deja de atacar y de reaccionar.
func _calmar() -> void:
	_quitar_aviso()
	calmada_ya = true
	if presentacion != null and is_inside_tree():
		get_tree().create_timer(2.0, false).timeout.connect(presentacion.ocultar_barra)      # calmada ya no es un combate: la barra se va
	_cambiar(Fase.CALMA)
	_temblar(0.3)
	PlayLog.event("coca_calmada", {})
	Combate3D.soltar_recogibles_jefe(self)               # 6/12: tinta grande y, según la curva, savia (la coca no es un Combate3D y antes no soltaba nada)
	calmada.emit()


## G1 (morir y reintentar): vuelve al principio, entera y sumergida. Calmada, se queda calmada.
func reiniciar() -> void:
	if fase == Fase.CALMA:
		return
	_quitar_aviso()
	position = casa
	celda = pozas[0] if not pozas.is_empty() else bajio
	vida = vida_max
	if presentacion != null:
		presentacion.fijar_vida(1.0)
	_viaja = false
	_poza_avisada = false
	fase_vida = 1                                               # vuelve a la fase 1 de vida; lo inundado y los huecos abiertos se quedan (`_fase_max`)
	_espera_extra = 0.0
	_ultima = Vector2i(-9999, -9999)
	_por_bajio = false
	_runa_enciende = false
	_runa_luz = 0.0
	reinicios += 1
	if sin_agua != null:
		_reabrir_pozas()
		_tantea = false
	_cambiar(Fase.SUMERGIDA)


# ---------------------------------------------------------------------------------------------------------------------
#  Elegir ataque · mordisco · coletazo · salpicaduras (28/11)
# ---------------------------------------------------------------------------------------------------------------------

func _elegir_ataque() -> void:
	_ataques += 1
	var j: Node3D = jugadora()
	var rel: Vector3 = (j.global_position - global_position) if j != null else Vector3(999.0, 0.0, 0.0)
	rel.y = 0.0
	if rel.length() <= MORDISCO_ALCANCE_CASILLAS * Terreno3D.casilla:
		_empezar_mordisco(j.global_position, rel.length())
		return
	if not huecos.is_empty() and _ataques % 2 == 0:
		var h: Vector2i = hueco_cercano()
		if huecos.has(h):
			_empezar_coletazo(h)
			return
	_empezar_pose()


## El hueco más cercano a la jugadora, si está a COLA_ALCANCE_CASILLAS o menos; si no, (-9999, -9999).
func hueco_cercano() -> Vector2i:
	var j: Node3D = jugadora()
	var mejor: Vector2i = Vector2i(-9999, -9999)
	if j == null:
		return mejor
	var dist: float = COLA_ALCANCE_CASILLAS * Terreno3D.casilla
	for h in huecos:
		var p: Vector3 = _centro_agua(h)
		var d: float = Vector2(p.x - j.global_position.x, p.z - j.global_position.z).length()
		if d <= dist:
			dist = d
			mejor = h
	return mejor


func _empezar_mordisco(punto: Vector3, distancia: float) -> void:
	dir = Vector3(sin(rotation.y), 0.0, cos(rotation.y))       # se fija: muerde hacia donde mira ahora
	_dist_mordisco = maxf(distancia, 1.6)
	_objetivo = global_position + dir * _dist_mordisco
	_objetivo.y = punto.y
	_puas_esperan = false
	_cambiar(Fase.POSE_MORDISCO)
	_quitar_aviso()
	if is_inside_tree() and get_parent() != null:
		_aviso = AvisoAtaque3D.circulo(get_parent(), Vector3(_objetivo.x, Terreno3D.alto_suelo, _objetivo.z), RADIO_MORDISCO, POSE_MORDISCO_S, self)


## Se lanza al punto del aviso. Por orden: las púas que le esperan, el sólido que haya en el camino, y si no, el mordisco.
func _morder() -> void:
	mordiscos += 1
	var libre: float = _largo_libre(_dist_mordisco)
	if _puas_esperan:
		_puas_esperan = false
		empaladas += 1
		_dist_mordisco = maxf(minf(libre, _dist_mordisco), 1.6)
		_danarse(DANO_PUAS, "¡Púas!")
		PlayLog.event("coca_puas", {})
		return
	if libre < _dist_mordisco - 0.3:
		choques_muro += 1
		_romper_tierra_en(global_position + dir * (libre + Terreno3D.casilla * 0.3))
		_dist_mordisco = maxf(libre, 1.6)
		_danarse(DANO_MURO, "¡Crac!")
		PlayLog.event("coca_muro", {"a": snappedf(libre, 0.01)})
		return
	_cambiar(Fase.MUERDE)
	_temblar(0.2)
	PlayLog.event("coca_muerde", {"a": snappedf(_dist_mordisco, 0.01)})
	var j: Node3D = jugadora()
	if j == null or bool(j.get("muerto")):
		return
	var rel: Vector3 = j.global_position - _objetivo
	rel.y = 0.0
	if rel.length() > RADIO_MORDISCO + RADIO_JUGADORA:
		return
	var vida0: float = float(j.get("vida"))
	if j.has_method("recibir_dano"):
		j.call("recibir_dano", DANO_MORDISCO, global_position)
	if float(j.get("vida")) < vida0:
		mordiscos_jugadora += 1
		if j.has_method("push"):
			j.call("push", dir, EMPUJE_JUGADORA * 0.6)


## Se hace daño ella sola (el muro, las púas, la tapa): pierde vida aunque no esté varada y queda ATURDIDA, con la cabeza tendida y la runa encendida (vulnerable). Si llega a 0, se calma.
func _danarse(d: float, texto: String) -> void:
	_destello = 0.15
	_temblar(0.35)
	Combate3D.flotante(get_parent(), global_position + Vector3(0, 3.2, 0), texto, COLOR_DANO, 1.2)
	recibir(d)
	if fase != Fase.CALMA and not _fase_recien:                # si ese daño la cambia de fase, se hunde en vez de quedar aturdida
		_caer_hacia_la_jugadora()                                # siempre cae hacia ella, enseñando la cabeza (el muro ya está roto)
		_cambiar(Fase.ATURDIDA)


## Para quedar aturdida enseñando la cabeza: se vuelve hacia la jugadora y la tiende hacia ella, hasta quedarse a un paso (o hasta donde le da el cuello, ATURDIDA_ALCANCE).
func _caer_hacia_la_jugadora() -> void:
	_mirar_a_la_jugadora(true)
	var j: Node3D = jugadora()
	var lejos: float = ATURDIDA_ALCANCE
	if j != null:
		var rel: Vector3 = j.global_position - global_position
		rel.y = 0.0
		lejos = rel.length() - 1.6
	_dist_mordisco = clampf(lejos, 2.0, ATURDIDA_ALCANCE)


## Deshace el bloque de tierra de la casilla de `p` (el muro contra el que se ha estrellado), si lo hay.
func _romper_tierra_en(p: Vector3) -> void:
	var l: Lanzador3D = lanzador()
	if l == null:
		return
	var c: Vector2i = Terreno3D.celda_de(p)
	for b in l._bloques.duplicate():
		if (b["celda"] as Vector2i) == c:
			l._deshacer_bloque(b)
	# … y la barrera viva del muro (su `SolidezV2`): si quedara en pie, pararía las flechas que van a la runa.
	var sv: Lanzador3D.SolidezV2 = l.solidez_en(Vector3(p.x, Terreno3D.alto_suelo + 0.8, p.z))
	if sv != null and is_instance_valid(sv):
		sv.golpe(1.0e6)


func _empezar_coletazo(h: Vector2i) -> void:
	_hueco = h
	_cola_metida = false
	_cambiar(Fase.COLA_AVISO)
	_quitar_aviso()
	if is_inside_tree() and get_parent() != null:
		var p: Vector3 = _centro_agua(h)
		_aviso = AvisoAtaque3D.circulo(get_parent(), Vector3(p.x, Terreno3D.alto_suelo, p.z), COLA_RADIO, COLA_AVISO_S, self)


## Dónde asoma su cola en el lago (mundo); sin modelo, su propia poza.
func _cola_lago_en() -> Vector3:
	var n: Node3D = _lejos.get_node_or_null("Cola") as Node3D if _lejos != null else null
	return n.global_position if n != null else global_position


## ¿Está tapado el hueco `h` con la losa de tierra + suelo?
func hueco_tapado(h: Vector2i) -> bool:
	return Terreno3D.plataformas_tierra.has(h)


## La cola sale por el hueco: si está tapado, golpea la tapa por debajo (la rompe y se hace daño); si no, barre COLA_RADIO a su alrededor.
func _golpear_con_cola() -> void:
	coletazos += 1
	var centro: Vector3 = _centro_agua(_hueco)
	if hueco_tapado(_hueco):
		golpes_tapa += 1
		var l: Lanzador3D = lanzador()
		if l != null:
			for pl in l._plataformas_tierra.duplicate():
				if (pl["celdas"] as Array).has(_hueco):
					l._deshacer_plataforma_tierra(pl)
		_salpicar(centro, 1.2)
		_danarse(DANO_TAPA, "¡Tapa!")
		PlayLog.event("coca_tapa", {"hueco": [_hueco.x, _hueco.y]})
		return
	_cambiar(Fase.COLA_GOLPE)
	_salpicar(centro, 1.6)
	_temblar(0.25)
	PlayLog.event("coca_coletazo", {"hueco": [_hueco.x, _hueco.y]})
	var j: Node3D = jugadora()
	if j == null or bool(j.get("muerto")):
		return
	var rel: Vector3 = j.global_position - centro
	rel.y = 0.0
	if rel.length() > COLA_RADIO + RADIO_JUGADORA:
		return
	var vida0: float = float(j.get("vida"))
	if j.has_method("recibir_dano"):
		j.call("recibir_dano", DANO_COLA, centro)
	if float(j.get("vida")) < vida0:
		coletazos_jugadora += 1
		if j.has_method("push"):
			j.call("push", rel.normalized() if rel.length() > 0.05 else dir, EMPUJE_JUGADORA * 0.6)


## Una salpicadura del agua del juego en `p` (mundo).
func _salpicar(p: Vector3, tam: float) -> void:
	salpicaduras += 1
	var fx: Variant = _mundo.get("_fx") if _mundo != null else null
	if fx is Vfx3D:
		(fx as Vfx3D).salpicadura(Vector3(p.x, Terreno3D.alto_agua, p.z), tam)


## Al emerger y al hundirse: salpica ella y, si están, el arco y la cola.
func _salpicar_todo() -> void:
	if not is_inside_tree():
		return
	_salpicar(global_position, 2.0)
	if _lejos != null:
		for h in _lejos.get_children():
			_salpicar((h as Node3D).global_position, 1.2)


## Los 4 puntos del cuello tendido hacia delante hasta `d` u (ahí llega el morro), con el final a `alto_fin` de alto.
func _puntos_tendida(d: float, alto_fin: float) -> Array:
	var z: float = maxf(d - (MORRO_DELANTE if _con_modelo else PUNTA_CABEZA_Z), 0.8)
	return [Vector3(0, 0, 0), Vector3(0, 1.1, 0.25 * z), Vector3(0, 0.7, 0.7 * z), Vector3(0, alto_fin, z)]


## Cambiar a una pose dada por sus 4 puntos y su cabeceo (las que dependen de la distancia: el mordisco).
func _pose_a_puntos(puntos: Array, cabeceo: float, dur: float, suave: int = Suave.SUAVE) -> void:
	_pose_desde = _pose.duplicate()
	_cab_desde = _cabeceo
	_cab_hasta = cabeceo
	_pose_hasta.clear()
	for p in puntos:
		_pose_hasta.append(p as Vector3)
	_pose_dur = maxf(dur, 0.001)
	_pose_t = 0.0
	_pose_suave = suave


func _quitar_aviso() -> void:
	if _aviso != null and is_instance_valid(_aviso):
		_aviso.cancelar()
	_aviso = null


func _quitar_chorro() -> void:
	if _chorro_mesh != null and is_instance_valid(_chorro_mesh):
		_chorro_mesh.queue_free()
	_chorro_mesh = null


func _temblar(intensidad: float) -> void:
	var fx: Variant = _mundo.get("_fx") if _mundo != null else null
	if fx is Vfx3D:
		(fx as Vfx3D).temblor(intensidad)


# ---------------------------------------------------------------------------------------------------------------------
#  Poses y dibujo (primitivas: una cadena de esferas sobre una Bézier cúbica)
# ---------------------------------------------------------------------------------------------------------------------

## Las poses que tocan: las del modelo o las de las primitivas.
func _tabla_poses() -> Dictionary:
	return POSES_MODELO if _con_modelo else POSES


## Los 4 puntos de una pose: los de la tabla que toca y, si ahí no está (las poses nuevas solo se han dibujado para el modelo), los del modelo.
func _puntos_de(nombre: String) -> Array:
	var tabla: Dictionary = _tabla_poses()
	return (tabla[nombre] if tabla.has(nombre) else POSES_MODELO[nombre]) as Array


func _poner_pose(nombre: String) -> void:
	_pose.clear()
	for p in _puntos_de(nombre):
		_pose.append(p as Vector3)
	_pose_desde = _pose.duplicate()
	_pose_hasta = _pose.duplicate()
	_pose_t = 1.0
	_pose_dur = 0.001
	_cabeceo = float(CABECEO[nombre])
	_cab_desde = _cabeceo
	_cab_hasta = _cabeceo


## Cambiar de pose: interpola los 4 puntos desde la que se dibuja ahora hasta la de `nombre`, en `dur` s.
func _pose_hacia(nombre: String, dur: float, suave: int = Suave.SUAVE) -> void:
	_pose_desde = _pose.duplicate()
	_cab_desde = _cabeceo
	_cab_hasta = float(CABECEO[nombre])
	_pose_hasta.clear()
	for p in _puntos_de(nombre):
		_pose_hasta.append(p as Vector3)
	_pose_dur = maxf(dur, 0.001)
	_pose_t = 0.0
	_pose_suave = suave


static func _suavizar(k: float, tipo: int) -> float:
	k = clampf(k, 0.0, 1.0)
	if tipo == Suave.REBOTE:
		var c1: float = 1.70158
		var c3: float = c1 + 1.0
		return 1.0 + c3 * pow(k - 1.0, 3.0) + c1 * pow(k - 1.0, 2.0)      # ease out back
	if tipo == Suave.ANTICIPA:
		var a1: float = 2.6
		return (a1 + 1.0) * k * k * k - a1 * k * k                    # ease in back: primero va un poco al revés (toma impulso) y luego sale disparado
	return k * k * (3.0 - 2.0 * k)


static func bezier(p: Array, t: float) -> Vector3:
	var u: float = 1.0 - t
	return (p[0] as Vector3) * (u * u * u) + (p[1] as Vector3) * (3.0 * u * u * t) + (p[2] as Vector3) * (3.0 * u * t * t) + (p[3] as Vector3) * (t * t * t)


static func tangente(p: Array, t: float) -> Vector3:
	var u: float = 1.0 - t
	return ((p[1] as Vector3) - (p[0] as Vector3)) * (3.0 * u * u) + ((p[2] as Vector3) - (p[1] as Vector3)) * (6.0 * u * t) + ((p[3] as Vector3) - (p[2] as Vector3)) * (3.0 * t * t)


func _caja(nombre: String, tam: Vector3, pos: Vector3, mat: Material, padre: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nombre
	var bm := BoxMesh.new()
	bm.size = tam
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	padre.add_child(mi)
	return mi


func _esfera(nombre: String, radio: float, mat: Material, padre: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nombre
	var sm := SphereMesh.new()
	sm.radius = radio
	sm.height = radio * 2.0
	sm.radial_segments = 14
	sm.rings = 8
	mi.mesh = sm
	mi.material_override = mat
	padre.add_child(mi)
	return mi


func _construir() -> void:
	_raiz = Node3D.new()
	_raiz.name = "Raiz"
	add_child(_raiz)
	_mat_cuerpo = StandardMaterial3D.new()
	_mat_cuerpo.albedo_color = COLOR_TURQUESA
	_mat_cuerpo.roughness = 0.45
	var crema := StandardMaterial3D.new()
	crema.albedo_color = COLOR_CREMA
	crema.roughness = 0.8
	_mat_runa = StandardMaterial3D.new()
	_mat_runa.albedo_color = COLOR_RUNA_APAGADA
	_mat_runa.roughness = 0.6
	_mat_runa.emission_enabled = true
	_mat_runa.emission = COLOR_AMBAR
	_mat_runa.emission_energy_multiplier = 0.0
	if _con_modelo and _construir_modelo():
		_construir_cuerpo_hechizos()
		return
	_con_modelo = false
	# El cuello: SEGMENTOS esferas, de RADIO_BASE a RADIO_PUNTA.
	for i in range(SEGMENTOS):
		var r: float = lerpf(RADIO_BASE, RADIO_PUNTA, float(i) / float(SEGMENTOS - 1))
		_segmentos.append(_esfera("Segmento%d" % i, r, _mat_cuerpo, _raiz))
	# La cabeza: caja turquesa alargada, mandíbula crema que se abre, tres cajas finas de cresta y la runa en la frente.
	_cabeza = Node3D.new()
	_cabeza.name = "Cabeza"
	_raiz.add_child(_cabeza)
	_caja("Craneo", Vector3(0.55, 0.4, 1.0), Vector3(0.0, 0.0, 0.4), _mat_cuerpo, _cabeza)
	_mandibula = Node3D.new()
	_mandibula.name = "Mandibula"
	_mandibula.position = Vector3(0.0, -0.2, 0.0)
	_cabeza.add_child(_mandibula)
	_caja("MandibulaCaja", Vector3(0.45, 0.12, 0.85), Vector3(0.0, 0.0, 0.45), crema, _mandibula)
	for k in range(3):
		var cr: MeshInstance3D = _caja("Cresta%d" % k, Vector3(0.06, 0.34, 0.16), Vector3(0.0, 0.3, 0.05 + 0.25 * float(k)), _mat_cuerpo, _cabeza)
		cr.rotation.x = -0.35
	# La runa (ᛃ Jera, a grandes rasgos): un parche crema en la frente con dos trazos que son su material propio, oscuro apagado y emisivo ámbar encendido.
	_construir_runa(_cabeza, Vector3(0.0, 0.21, 0.55), -PI * 0.5, 1.0, crema)      # el quad mira hacia arriba
	# Dos arcos de cuerpo detrás de la poza (5 esferas en semicírculo cada uno): suben y bajan con desfase y se hunden con ella.
	for k in range(2):
		var arco := Node3D.new()
		arco.name = "Arco%d" % k
		_raiz.add_child(arco)
		var zc: float = -2.4 - 2.2 * float(k)
		for j in range(5):
			var a: float = PI * float(j) / 4.0
			var e: MeshInstance3D = _esfera("Lomo%d" % j, 0.34, _mat_cuerpo, arco)
			e.position = Vector3(0.0, 0.9 * sin(a) - 0.2, zc + 0.9 * cos(a))
		_arcos.append(arco)
	_construir_cuerpo_hechizos()


## La runa: dos trazos de material propio (oscuro apagado, emisivo ámbar encendido) que giran juntos; con `parche`, sobre un cuadrado de ese material (las primitivas; en el modelo el parche es el escudo craneal).
func _construir_runa(padre: Node3D, pos: Vector3, giro_x: float, escala: float, parche_mat: Material, con_trazos: bool = true) -> void:
	_runa = Node3D.new()
	_runa.name = "Runa"
	_runa.position = pos
	_runa.rotation.x = giro_x
	_runa.scale = Vector3.ONE * escala
	padre.add_child(_runa)
	if parche_mat != null:
		var parche := MeshInstance3D.new()
		parche.name = "Parche"
		var qp := QuadMesh.new()
		qp.size = Vector2(0.3, 0.3)
		parche.mesh = qp
		parche.material_override = parche_mat
		_runa.add_child(parche)
	_runa_giro = Node3D.new()
	_runa_giro.name = "Giro"
	_runa_giro.position = Vector3(0.0, 0.0, 0.005)
	_runa.add_child(_runa_giro)
	# 28/11 (Pablo: «créale al modelo inscrita la runa en la cabeza»): la ᛃ (Jera) de verdad, GRABADA: dos ganchos en ángulo, uno abierto a cada lado, encajados sin tocarse. Cada trazo es un
	# surco oscuro (el borde de la talla, siempre igual) y, dentro, el fondo del surco con el material de la runa: oscuro apagada, ámbar que brilla encendida. Antes eran dos rayas sueltas.
	var mat_surco := StandardMaterial3D.new()
	mat_surco.albedo_color = COLOR_SURCO
	mat_surco.roughness = 1.0
	var n_trazo: int = 0
	for gancho in (RUNA_JERA if con_trazos else []):                  # con la runa pintada en la textura no hay trazos: quedan los nodos vacíos
		var pts: Array = gancho as Array
		for i in range(pts.size() - 1):
			var p0: Vector2 = (pts[i] as Vector2) * RUNA_TAM
			var p1: Vector2 = (pts[i + 1] as Vector2) * RUNA_TAM
			var largo_t: float = p0.distance_to(p1)
			var medio: Vector2 = (p0 + p1) * 0.5
			var ang: float = (p1 - p0).angle()
			for capa in [["Surco", RUNA_GROSOR * 2.1, mat_surco, 0.0, 0.5], ["Trazo", RUNA_GROSOR, _mat_runa, 0.004, 0.25]]:
				var trazo := MeshInstance3D.new()
				trazo.name = "%s%d" % [String(capa[0]), n_trazo]
				var qt := QuadMesh.new()
				qt.size = Vector2(largo_t + float(capa[1]) * float(capa[4]) * 2.0, float(capa[1]))      # algo más largo que el tramo: las esquinas de cada gancho cierran
				trazo.mesh = qt
				trazo.material_override = capa[2] as Material
				trazo.position = Vector3(medio.x, medio.y, float(capa[3]))
				trazo.rotation.z = ang
				trazo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_runa_giro.add_child(trazo)
			n_trazo += 1


## El cuerpo que recibe los hechizos.
func _construir_cuerpo_hechizos() -> void:
	_cuerpo = CuerpoCoca.new()
	_cuerpo.name = "Cuerpo"
	add_child(_cuerpo)
	_cuerpo.montar(self)
	_forma = CollisionShape3D.new()
	_forma.shape = BoxShape3D.new()
	_cuerpo.add_child(_forma)
	_ajustar_cuerpo()


## La caja de los hechizos: alrededor del cuello erguido; varada, alargada hacia delante cubriendo el cuello tendido. Sumergida y calmada no reaccionan.
func _ajustar_cuerpo() -> void:
	if _cuerpo == null:
		return
	var caja: BoxShape3D = _forma.shape as BoxShape3D
	# Con la runa encendida el cuerpo acaba ANTES de la cabeza: la cabeza es del volumen de la runa (si el cuerpo la cubriera, pararía él las flechas).
	if fase == Fase.VARADA:
		caja.size = Vector3(1.4, 1.3, 2.4 if _con_modelo else 4.0)
		_forma.position = Vector3(0.0, 0.45, 0.8 if _con_modelo else 1.6)
	elif fase == Fase.MUERDE or fase == Fase.MORDIDA or fase == Fase.ATURDIDA:
		var hasta: float = maxf(_dist_mordisco - MORRO_DELANTE - 0.5, 0.8)      # el cuello tendido, sin la cabeza
		caja.size = Vector3(1.5, 1.6, hasta + 0.4)
		_forma.position = Vector3(0.0, 0.8, (hasta + 0.4) * 0.5 - 0.4)
	elif _con_modelo:
		caja.size = Vector3(1.6, 4.0, 2.2)                           # el modelo es más alto y la cabeza sale hacia delante
		_forma.position = Vector3(0.0, 1.9, 0.3)
	else:
		caja.size = Vector3(1.4, 3.0, 1.6)
		_forma.position = Vector3(0.0, 1.3, 0.1)
	_cuerpo.collision_layer = 0 if (fase == Fase.SUMERGIDA or fase == Fase.CALMA) else Lanzador3D.CAPA_REACTIVO
	if _runa_area != null:
		_runa_area.collision_layer = Lanzador3D.CAPA_REACTIVO if vulnerable() else 0


func _animar(delta: float) -> void:
	if _raiz == null:
		return
	# La pose hacia la que va.
	_pose_t = minf(_pose_t + delta, _pose_dur)
	var k: float = _suavizar(_pose_t / _pose_dur, _pose_suave)
	for i in range(4):
		_pose[i] = _pose_desde[i].lerp(_pose_hasta[i], k)
	_cabeceo = lerpf(_cab_desde, _cab_hasta, k)
	var alas: Array = ALAS_FASE[fase]
	_ala_barrido = move_toward(_ala_barrido, float(alas[0]), delta * 3.5)
	_ala_alzado = move_toward(_ala_alzado, float(alas[1]), delta * 3.5)
	# Lo que asoma del agua, la luz de la runa, la boca y la onda.
	var objetivo_fuera: float = 0.0 if (fase == Fase.SUMERGIDA or fase == Fase.HUNDE) else 1.0
	_k_fuera = move_toward(_k_fuera, objetivo_fuera, delta / maxf(EMERGE_S if objetivo_fuera > _k_fuera else HUNDE_S, 0.05))
	_runa_luz = move_toward(_runa_luz, 1.0 if _runa_enciende else 0.0, delta * 3.0)
	var abre: float = 0.75 if fase == Fase.CHORRO else (0.12 if fase == Fase.VARADA else 0.0)
	if fase == Fase.POSE:
		abre = 0.5 * clampf(_t / maxf(POSE_S, 0.01), 0.0, 1.0)      # va abriendo la boca mientras se echa atrás
	elif fase == Fase.POSE_MORDISCO:
		abre = 0.95                                                 # abre la boca al recogerse; al morder la cierra de golpe
	elif fase == Fase.ATURDIDA:
		abre = 0.2
	if fase == Fase.CHORRO:
		abre = BOCA_CHORRO + BOCA_BUCLE * sin(_t * TAU * BOCA_HZ)       # el bucle: boquea mientras escupe
	_apertura = move_toward(_apertura, abre, delta * (16.0 if fase == Fase.CHORRO else (12.0 if fase == Fase.MUERDE else 4.0)))
	var amp_obj: float = 0.3 if (fase == Fase.VARADA or fase == Fase.MORDIDA or fase == Fase.ATURDIDA) else (2.4 if fase == Fase.ACECHA else 1.0)      # acechando se balancea de lado a lado, mucho
	_amp = move_toward(_amp, amp_obj, delta * 3.0)
	# Al final de la pose, cuando ya se ha recogido del todo, TIEMBLA: está a punto de soltar.
	var tiembla_obj: float = 0.0
	if fase == Fase.POSE:
		tiembla_obj = TEMBLOR_POSE * smoothstep(FRACCION_RECOGER * 0.7, 1.0, _t / maxf(POSE_S, 0.01))
	elif fase == Fase.POSE_MORDISCO:
		tiembla_obj = TEMBLOR_POSE * smoothstep(FRACCION_RECOGER * 0.7, 1.0, _t / maxf(POSE_MORDISCO_S, 0.01))
	elif fase == Fase.COLA_AVISO:
		tiembla_obj = TEMBLOR_POSE * 0.6 * smoothstep(0.5, 1.0, _t / maxf(COLA_AVISO_S, 0.01))
	_tiembla = tiembla_obj
	_runa_giro.rotation.z = PI * clampf(_t / T_CALMA, 0.0, 1.0) if fase == Fase.CALMA else 0.0     # en CALMA da media vuelta y se queda así
	_dibujar(delta)
	_colocar_chorro()
	_animar_marcas(delta)


## Coloca el cuello, la cabeza, los arcos y la runa según la pose actual y el reloj.
func _dibujar(_delta: float) -> void:
	if _raiz == null:
		return
	var visible_cuello: bool = fase != Fase.SUMERGIDA
	if _con_modelo:
		_dibujar_modelo(visible_cuello)
	else:
		for i in range(SEGMENTOS):
			var t: float = float(i) / float(SEGMENTOS)
			var p: Vector3 = bezier(_pose, t)
			p.x += 0.08 * t * sin(_tiempo * 2.0 - t * 4.0) * _amp
			_segmentos[i].position = p
			_segmentos[i].visible = visible_cuello
		var pc: Vector3 = bezier(_pose, 1.0)
		pc.x += 0.08 * sin(_tiempo * 2.0 - 4.0) * _amp
		var tg: Vector3 = tangente(_pose, 1.0)
		_cabeza.position = pc
		_cabeza.visible = visible_cuello
		if tg.length() > 0.001:
			var z: Vector3 = tg.normalized()
			var ref: Vector3 = Vector3.UP if absf(z.dot(Vector3.UP)) < 0.98 else Vector3.BACK
			var x: Vector3 = ref.cross(z).normalized()
			_cabeza.basis = Basis(x, z.cross(x), z)
		_mandibula.rotation.x = _apertura
	_mat_runa.albedo_color = COLOR_RUNA_APAGADA.lerp(COLOR_AMBAR, _runa_luz)
	_mat_runa.emission_energy_multiplier = 3.0 * _runa_luz
	if _mat_cuerpo != null and _runa_en_textura:
		# La emisión del material es la RUNA pintada (su máscara); el destello de daño se hace aclarando el color, no con emisión.
		_mat_cuerpo.emission_energy_multiplier = RUNA_BRILLO * _runa_luz
		_mat_cuerpo.albedo_color = Color(2.4, 2.4, 2.4) if _destello > 0.0 else Color.WHITE
		if _luz_runa != null:
			_luz_runa.light_energy = RUNA_LUZ * _runa_luz
	elif _mat_cuerpo != null:
		_mat_cuerpo.emission_enabled = _destello > 0.0
		_mat_cuerpo.emission = Color.WHITE
		_mat_cuerpo.emission_energy_multiplier = 1.5
	for n in range(_arcos.size()):
		var arco: Node3D = _arcos[n]
		arco.visible = _k_fuera > 0.01
		arco.position.y = 0.15 * sin(_tiempo * 1.8 + float(n) * 2.1) - (1.0 - _k_fuera) * 2.5


# ---------------------------------------------------------------------------------------------------------------------
#  El modelo de Meshy: montaje y pose
# ---------------------------------------------------------------------------------------------------------------------

## La primera malla de un .glb y su material: [Mesh, Material], o [] si no está.
static func _malla_glb(ruta: String) -> Array:
	if not ResourceLoader.exists(ruta):
		return []
	var escena: PackedScene = load(ruta) as PackedScene
	if escena == null:
		return []
	var suelto: Node = escena.instantiate()
	var pila: Array = [suelto]
	var res: Array = []
	while not pila.is_empty() and res.is_empty():
		var n: Node = pila.pop_back()
		pila.append_array(n.get_children())
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi != null and mi.mesh != null:
			res = [mi.mesh, mi.get_active_material(0)]
	suelto.free()
	return res


## La misma malla reflejada en X (vértices y normales con la X cambiada de signo y los triángulos dados la vuelta), con su material.
static func _malla_espejada(m: Mesh) -> ArrayMesh:
	var a: Array = m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var nor: PackedVector3Array = a[Mesh.ARRAY_NORMAL] if a[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	for i in v.size():
		v[i].x = -v[i].x
	for i in nor.size():
		nor[i].x = -nor[i].x
	a[Mesh.ARRAY_VERTEX] = v
	if not nor.is_empty():
		a[Mesh.ARRAY_NORMAL] = nor
	a[Mesh.ARRAY_TANGENT] = null                                  # sin mapa de normales no hacen falta
	if a[Mesh.ARRAY_INDEX] != null:
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for t in range(0, idx.size() - 2, 3):
			var tmp: int = idx[t + 1]
			idx[t + 1] = idx[t + 2]
			idx[t + 2] = tmp
		a[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	am.surface_set_material(0, m.surface_get_material(0))
	return am


## Una pieza rígida (ala, arco, cola): su malla tal cual, a `escala`, con `centro` (coordenadas del modelo) puesto en el origen del nodo.
static func _pieza_rigida(nombre: String, datos: Array, escala: float, centro: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nombre
	mi.mesh = datos[0] as Mesh
	mi.scale = Vector3.ONE * escala
	mi.position = -centro * escala
	return mi


## Monta la cabeza con su esqueleto, la runa en el escudo, las alas, el arco y la cola. Devuelve false si no hay modelo de cabeza (y entonces se dibujan las primitivas).
func _construir_modelo() -> bool:
	var datos: Array = _malla_glb(MODELO_CABEZA)
	if datos.is_empty():
		return false
	var a: Array = (datos[0] as Mesh).surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: int = HUESOS_CUELLO
	var huesos := PackedInt32Array()
	var ws := PackedFloat32Array()
	huesos.resize(v.size() * 4)
	ws.resize(v.size() * 4)
	for i in v.size():
		var p: Vector3 = v[i]
		# Cabeza: por encima de una línea inclinada (la garganta, delante, empieza más abajo que la nuca, detrás). Mandíbula: de la cabeza, lo que queda bajo la línea de la boca y por delante de la bisagra.
		var w_cab: float = smoothstep(0.12, 0.26, p.y + 0.5 * (p.z - MOD_EJE_Z))
		var w_man: float = w_cab * (1.0 - smoothstep(0.19, 0.215, p.y)) * smoothstep(0.03, 0.10, p.z)
		var u: float = clampf((p.y - MOD_Y_BASE) / (MOD_Y_NUCA - MOD_Y_BASE), 0.0, 1.0) * float(n - 1)
		var k0: int = mini(int(floor(u)), n - 2)
		var f: float = u - float(k0)
		huesos[i * 4] = k0
		huesos[i * 4 + 1] = k0 + 1
		huesos[i * 4 + 2] = n
		huesos[i * 4 + 3] = n + 1
		ws[i * 4] = (1.0 - w_cab) * (1.0 - f)
		ws[i * 4 + 1] = (1.0 - w_cab) * f
		ws[i * 4 + 2] = w_cab - w_man
		ws[i * 4 + 3] = w_man
		v[i] = p * MOD_ESCALA
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_BONES] = huesos
	a[Mesh.ARRAY_WEIGHTS] = ws
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mat: Material = (datos[1] as Material).duplicate() if datos[1] != null else null
	var mat_std: StandardMaterial3D = mat as StandardMaterial3D
	if mat_std != null and ResourceLoader.exists(TEX_CABEZA_RUNA) and ResourceLoader.exists(TEX_CABEZA_RUNA_LUZ):
		mat_std.albedo_texture = load(TEX_CABEZA_RUNA) as Texture2D           # la misma textura de Meshy, con la runa pintada en la coronilla
		mat_std.emission_enabled = true
		mat_std.emission_texture = load(TEX_CABEZA_RUNA_LUZ) as Texture2D     # solo brilla donde hay pintura
		mat_std.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY       # por defecto SUMA: brillaba la cabeza entera
		mat_std.emission = COLOR_AMBAR
		mat_std.emission_energy_multiplier = 0.0
		_runa_en_textura = true
	am.surface_set_material(0, mat)
	_mat_cuerpo = mat as StandardMaterial3D                      # el destello blanco al recibir daño
	_esq = Skeleton3D.new()
	_esq.name = "Esqueleto"
	_raiz.add_child(_esq)
	var skin := Skin.new()
	for k in range(n):                                           # los del cuello van sueltos (sin padre): cada uno se coloca sobre la curva
		_esq.add_bone("Cuello%d" % k)
		var piv: Vector3 = Vector3(0.0, lerpf(MOD_Y_BASE, MOD_Y_NUCA, float(k) / float(n - 1)), MOD_EJE_Z) * MOD_ESCALA
		_esq.set_bone_rest(k, Transform3D(Basis(), piv))
		skin.add_bind(k, Transform3D(Basis(), piv).affine_inverse())
	_esq.add_bone("Cabeza")
	_esq.set_bone_rest(n, Transform3D(Basis(), MOD_PIVOTE_CABEZA * MOD_ESCALA))
	skin.add_bind(n, Transform3D(Basis(), MOD_PIVOTE_CABEZA * MOD_ESCALA).affine_inverse())
	_esq.add_bone("Mandibula")
	_esq.set_bone_parent(n + 1, n)
	_esq.set_bone_rest(n + 1, Transform3D(Basis(), (MOD_BISAGRA - MOD_PIVOTE_CABEZA) * MOD_ESCALA))
	skin.add_bind(n + 1, Transform3D(Basis(), MOD_BISAGRA * MOD_ESCALA).affine_inverse())
	_esq.reset_bone_poses()
	var malla := MeshInstance3D.new()
	malla.name = "Malla"
	malla.mesh = am
	malla.skin = skin
	_esq.add_child(malla)
	malla.skeleton = NodePath("..")
	# `_cabeza`: un nodo vacío con +Z hacia el hocico y la punta de la boca en (0, 0, PUNTA_CABEZA_Z), como la cabeza de primitivas (de ahí sale el chorro: `punta_boca`).
	_cabeza = Node3D.new()
	_cabeza.name = "Cabeza"
	_raiz.add_child(_cabeza)
	_ancla = Node3D.new()
	_ancla.name = "AnclaCabeza"
	_raiz.add_child(_ancla)
	# La runa, sobre el escudo craneal (sin parche: el parche es el escudo), inclinada como él.
	_construir_runa(_ancla, (MOD_CORONILLA - MOD_PIVOTE_CABEZA) * MOD_ESCALA + Vector3(0.0, 0.03, 0.0), -PI * 0.5 + MOD_INCL_CORONILLA, ESCALA_RUNA_MODELO, null, not _runa_en_textura)
	if _runa_en_textura:
		_luz_runa = OmniLight3D.new()                                # una luz pequeña sobre la coronilla, solo mientras la runa está encendida
		_luz_runa.name = "LuzRuna"
		_luz_runa.light_color = COLOR_AMBAR
		_luz_runa.omni_range = 2.6
		_luz_runa.light_energy = 0.0
		_luz_runa.shadow_enabled = false
		_luz_runa.position = (MOD_CORONILLA - MOD_PIVOTE_CABEZA) * MOD_ESCALA + Vector3(0.0, 0.5, 0.2)
		_ancla.add_child(_luz_runa)
	# El volumen de la RUNA: una esfera en la cabeza (entre la nuca y la coronilla, algo hacia el morro), que la sigue. Solo está activo con la runa encendida (`_ajustar_cuerpo`).
	_runa_area = CuerpoCoca.new()
	_runa_area.name = "RunaGolpeable"
	_ancla.add_child(_runa_area)
	_runa_area.montar(self)
	_runa_area.es_runa = true
	_runa_area.collision_layer = 0
	_runa_area.position = (MOD_CORONILLA - MOD_PIVOTE_CABEZA) * MOD_ESCALA * 0.5 + Vector3(0.0, 0.0, 0.45)
	var forma_r := CollisionShape3D.new()
	var esfera_r := SphereShape3D.new()
	esfera_r.radius = RADIO_RUNA
	forma_r.shape = esfera_r
	_runa_area.add_child(forma_r)
	# Las ESTRELLAS del aturdimiento: tres bolitas ámbar que giran sobre la cabeza.
	_estrellas = Node3D.new()
	_estrellas.name = "Estrellas"
	_estrellas.position = (MOD_CORONILLA - MOD_PIVOTE_CABEZA) * MOD_ESCALA + Vector3(0.0, 0.7, 0.0)
	_estrellas.visible = false
	_ancla.add_child(_estrellas)
	var mat_e := StandardMaterial3D.new()
	mat_e.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_e.albedo_color = Color(1.0, 0.85, 0.3)
	for k in range(3):
		var est: MeshInstance3D = _esfera("Estrella%d" % k, 0.13, mat_e, _estrellas)
		est.position = Vector3(cos(TAU * float(k) / 3.0), 0.0, sin(TAU * float(k) / 3.0)) * 0.75
	# Las alas: una malla, dos copias en espejo, cada una con su bisagra en la bola del hombro.
	var ala: Array = _malla_glb(MODELO_ALA)
	if not ala.is_empty():
		_ancla_alas = Node3D.new()
		_ancla_alas.name = "AnclaAlas"
		_raiz.add_child(_ancla_alas)
		# La izquierda es una malla espejada de verdad (no una escala negativa: con ella el ala salía a oscuras).
		var ala_izq: Array = [_malla_espejada(ala[0] as Mesh), ala[1]]
		for lado in [1.0, -1.0]:
			var bisagra := Node3D.new()
			bisagra.name = "AlaDerecha" if lado > 0.0 else "AlaIzquierda"
			bisagra.position = Vector3(ALA_HOMBRO.x * float(lado), ALA_HOMBRO.y, ALA_HOMBRO.z)
			_ancla_alas.add_child(bisagra)
			bisagra.add_child(_pieza_rigida("Ala", ala if lado > 0.0 else ala_izq, ALA_ESCALA, Vector3(MOD_ALA_BOLA.x * float(lado), MOD_ALA_BOLA.y, MOD_ALA_BOLA.z)))
			_alas.append(bisagra)
	# El arco de lomo y la cola: en el agua, en coordenadas del mundo (no giran con ella cuando acecha).
	var arco: Array = _malla_glb(MODELO_ARCO)
	var cola: Array = _malla_glb(MODELO_COLA)
	if not arco.is_empty() or not cola.is_empty():
		_lejos = Node3D.new()
		_lejos.name = "ArcoYCola"
		_lejos.top_level = true
		add_child(_lejos)
		if not arco.is_empty():
			var pa: MeshInstance3D = _pieza_rigida("Arco", arco, ARCO_ESCALA, Vector3(0.0, -0.3, 0.0))      # los pies del arco (y −0,3) en el origen
			var na := Node3D.new()
			na.name = "Arco"
			na.position = Vector3(0.0, -0.25, ARCO_LEJOS)
			na.rotation.y = PI * 0.5                                 # el arco viene en el plano XY: se pone a lo largo de la línea hacia la cola
			na.add_child(pa)
			_lejos.add_child(na)
		if not cola.is_empty():
			var pc: MeshInstance3D = _pieza_rigida("Cola", cola, COLA_ESCALA, Vector3(0.0, -0.5, 0.0))      # la base de la cola en el origen
			var nc := Node3D.new()
			nc.name = "Cola"
			nc.position = Vector3(0.0, -0.5, COLA_LEJOS)
			nc.rotation.y = -PI * 0.5                                # el gancho de la punta (hacia +X en el modelo) mira hacia fuera
			nc.add_child(pc)
			_lejos.add_child(nc)
		_colocar_lejos()
	# El NADO: los lomos (la pieza del arco, algo menor) y la cola que se ven ir de una poza a otra mientras está sumergida.
	if not arco.is_empty():
		_nado = Node3D.new()
		_nado.name = "Nado"
		_nado.top_level = true
		_nado.visible = false
		add_child(_nado)
		for i in range(maxi(NADO_LOMOS, 1)):
			var lomo := Node3D.new()
			lomo.name = "Lomo%d" % i
			var pl: MeshInstance3D = _pieza_rigida("Arco", arco, ARCO_ESCALA * 0.8, Vector3(0.0, -0.3, 0.0))
			pl.rotation.y = PI * 0.5                             # el arco, a lo largo de la marcha (+Z del nodo)
			lomo.add_child(pl)
			_nado.add_child(lomo)
		if not cola.is_empty():
			var rabo := Node3D.new()
			rabo.name = "Rabo"
			var pr: MeshInstance3D = _pieza_rigida("Cola", cola, COLA_ESCALA * 0.65, Vector3(0.0, -0.5, 0.0))
			pr.rotation.x = -1.05                                # tendida hacia atrás, la punta fuera del agua
			rabo.add_child(pr)
			_nado.add_child(rabo)
	# El ANILLO de aviso en el agua: se abre y se desvanece, tres veces, donde va a salir (y, más pequeño, en el hueco del coletazo).
	_anillo = MeshInstance3D.new()
	_anillo.name = "AnilloAviso"
	_anillo.top_level = true
	_anillo.visible = false
	var toro := TorusMesh.new()
	toro.inner_radius = 0.88
	toro.outer_radius = 1.0
	toro.rings = 40
	toro.ring_segments = 6
	_anillo.mesh = toro
	_mat_anillo = StandardMaterial3D.new()
	_mat_anillo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_anillo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_anillo.albedo_color = Color(0.85, 0.98, 1.0, 0.0)
	_anillo.material_override = _mat_anillo
	_anillo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_anillo)
	# La cola que sale por los huecos del suelo en el coletazo (otra copia de la misma pieza, algo menor).
	if not cola.is_empty() and not (huecos.is_empty() and huecos_fase3.is_empty()):
		_cola_hueco = Node3D.new()
		_cola_hueco.name = "ColaHueco"
		_cola_hueco.top_level = true
		_cola_hueco.visible = false
		add_child(_cola_hueco)
		_cola_hueco.add_child(_pieza_rigida("Cola", cola, COLA_ESCALA * COLA_HUECO_ESCALA, Vector3(0.0, -0.5, 0.0)))
	return true


## El arco y la cola asoman a un costado, en casillas de AGUA que no sean la suya; si no caben los dos, se prueban otros rumbos (el otro costado, y algo hacia atrás o hacia delante).
func _colocar_lejos() -> void:
	if _lejos == null:
		return
	var centro: Vector3 = Vector3.ZERO
	for c in pozas:
		centro += _centro_agua(c)
	# De LADO respecto a donde mira (no delante: taparían su cabeza y el chorro), por el costado que da al centro del lago.
	var al_centro: Vector3 = (centro / float(maxi(pozas.size(), 1))) - position
	var lado: Vector3 = Vector3(-dir.z, 0.0, dir.x)
	var hacia: Vector3 = lado if al_centro.dot(lado) >= 0.0 else -lado
	var mejor: Vector3 = hacia
	var mejor_n: int = -1
	for ang in [0.0, 0.4, -0.4, PI, PI - 0.4, PI + 0.4, 0.9, -0.9, PI - 0.9, PI + 0.9]:
		var d: Vector3 = hacia.rotated(Vector3.UP, float(ang))
		var cuantas: int = 0
		for lejos in [ARCO_LEJOS, COLA_LEJOS]:
			var c: Vector2i = Terreno3D.celda_de(position + d * float(lejos))
			if c != celda and Terreno3D.en_mapa(c) and Lanzador3D.es_agua(c) and not Terreno3D.celda_solida(c, 0) and not Terreno3D.plataformas_tierra.has(c):
				cuantas += 1
		if cuantas > mejor_n:
			mejor_n = cuantas
			mejor = d
		if cuantas == 2:
			break
	_lejos.global_transform = Transform3D(Basis(Vector3.UP, atan2(mejor.x, mejor.z)), position)


## Un punto de la curva del cuello; por debajo de 0 sigue recta hacia abajo (el tramo sumergido).
func _punto_curva(t: float) -> Vector3:
	var p: Vector3 = (_pose[0] + tangente(_pose, 0.0) * t) if t < 0.0 else bezier(_pose, t)
	p.x += 0.10 * maxf(t, 0.0) * sin(_tiempo * 2.0 - t * 4.0) * _amp
	p.x += _tiembla * maxf(t, 0.0) * sin(_tiempo * 46.0)
	return p


## Lo que se inclina el cuello hacia delante en ese punto de la curva (rad; 0 = vertical, PI/2 = tendido hacia +Z con el vientre abajo).
func _inclinacion_curva(t: float) -> float:
	var tg: Vector3 = tangente(_pose, clampf(t, 0.0, 1.0))
	return atan2(tg.z, tg.y) if tg.length() > 0.001 else 0.0


## Coloca los huesos sobre la curva de la pose, la cabeza con su cabeceo, la mandíbula, las alas, el arco y la cola.
func _dibujar_modelo(se_ve: bool) -> void:
	_esq.visible = se_ve
	var n: int = HUESOS_CUELLO
	for k in range(n):
		var fr: float = float(k) / float(n - 1)
		var t: float = lerpf(T_BASE_CUELLO, 1.0, fr)
		# Los últimos huesos van girando hacia el cabeceo de la cabeza, para que la nuca no haga un codo.
		var incl: float = lerpf(_inclinacion_curva(t), _cabeceo, 0.5 * smoothstep(0.6, 1.0, fr))
		_esq.set_bone_pose_position(k, _punto_curva(t))
		_esq.set_bone_pose_rotation(k, Quaternion(Vector3.RIGHT, incl))
	var pc: Vector3 = _punto_curva(1.0)
	var giro := Quaternion(Vector3.RIGHT, _cabeceo)
	_esq.set_bone_pose_position(n, pc)
	# Solo en el dibujo: con la boca abierta en el chorro, el morro sube un poco (la mandíbula de abajo baja lo mismo de más): la boca se abre hacia los dos lados.
	var sube: float = _apertura * CABEZA_SUBE if fase == Fase.CHORRO else 0.0
	_esq.set_bone_pose_rotation(n, Quaternion(Vector3.RIGHT, _cabeceo - sube))
	_esq.set_bone_pose_rotation(n + 1, Quaternion(Vector3.RIGHT, _apertura + sube))
	_ancla.transform = Transform3D(Basis(giro), pc)
	_ancla.visible = se_ve
	_cabeza.transform = _ancla.transform * Transform3D(Basis(), (MOD_BOCA - MOD_PIVOTE_CABEZA) * MOD_ESCALA - Vector3(0.0, -0.05, PUNTA_CABEZA_Z))
	if _ancla_alas != null:
		_ancla_alas.visible = se_ve
		_ancla_alas.transform = Transform3D(Basis(Vector3.RIGHT, _inclinacion_curva(ALA_T)), _punto_curva(ALA_T))
		for i in range(_alas.size()):
			var bate: float = 0.06 * sin(_tiempo * 1.6 + float(i) * 0.4) * _amp
			var lado: float = 1.0 if i == 0 else -1.0                # la izquierda gira al revés (es la espejada)
			_alas[i].basis = Basis(Vector3.UP, _ala_barrido * lado) * Basis(Vector3.BACK, (_ala_alzado + bate) * lado)
	if _lejos != null:
		_lejos.visible = _k_fuera > 0.01
		for h in _lejos.get_children():
			var nodo: Node3D = h as Node3D
			var es_cola: bool = nodo.name == "Cola"
			var alto: float = COLA_ESCALA if es_cola else ARCO_ESCALA * 0.6
			var fuera: float = _k_fuera
			var sube_cola: float = 0.0
			var colea: float = 0.0
			if es_cola and (fase == Fase.COLA_AVISO or fase == Fase.COLA_GOLPE):
				# La cola del lago: primero se levanta y colea (se ve que va a hacer algo con ella) y luego se zambulle; ya no vuelve a asomar hasta que acaba el coletazo.
				var ka: float = _t / maxf(COLA_AVISO_S, 0.01) if fase == Fase.COLA_AVISO else 1.0
				var k_sube: float = clampf(ka / maxf(COLA_METE * 0.8, 0.01), 0.0, 1.0)
				fuera = 1.0 - smoothstep(COLA_METE * 0.8, COLA_METE * 1.1, ka)
				sube_cola = COLA_SUBE * sin(k_sube * PI * 0.5) * fuera
				colea = k_sube * fuera
			nodo.position.y = (-0.5 if es_cola else -0.25) - (1.0 - fuera) * (alto + 0.3) + 0.12 * sin(_tiempo * 1.8 + (2.1 if es_cola else 0.0)) + sube_cola
			if es_cola:
				nodo.rotation.x = 0.10 * sin(_tiempo * 1.3) + 0.45 * colea * sin(_tiempo * 11.0)
				nodo.rotation.z = 0.08 * sin(_tiempo * 1.7 + 1.0) + 0.30 * colea * sin(_tiempo * 9.0 + 0.7)
	_dibujar_nado()
	_dibujar_anillo()
	if _estrellas != null:
		_estrellas.visible = fase == Fase.ATURDIDA
		_estrellas.rotation.y = _tiempo * 5.0
	if _cola_hueco != null:
		# El coletazo: la cola sale de golpe por el hueco, inclinada, y barre en redondo; al acabar se hunde.
		var sale: bool = fase == Fase.COLA_GOLPE
		_cola_hueco.visible = sale
		if sale:
			var k: float = clampf(_t / 0.15, 0.0, 1.0) * clampf((COLA_GOLPE_S - _t) / 0.2, 0.0, 1.0)
			var c: Vector3 = _centro_agua(_hueco)
			_cola_hueco.global_transform = Transform3D(Basis(Vector3.UP, _tiempo * 9.0) * Basis(Vector3.RIGHT, 0.45), Vector3(c.x, c.y - 0.3 - (1.0 - k) * COLA_ESCALA * COLA_HUECO_ESCALA, c.z))


## El nado: mientras está sumergida y viaja, los lomos van de `_nado_desde` a la poza de destino en fila, culebreando en S y asomando y hundiéndose uno tras otro; detrás, la cola. Deja estela.
## Cada pieza solo se ve mientras está entre las dos pozas (sale por la de origen y se pierde en la de destino).
func _dibujar_nado() -> void:
	if _nado == null:
		return
	var nada: bool = fase == Fase.SUMERGIDA and _viaja and _poza_avisada and not _aviso_ok      # al empezar el aviso ya ha llegado: no queda nada nadando
	_nado.visible = nada
	if not nada:
		return
	var a: Vector3 = _nado_desde
	var b: Vector3 = _centro_agua(_proxima)
	a.y = b.y
	var largo: float = a.distance_to(b)
	if largo < 0.5:
		_nado.visible = false
		return
	var d: Vector3 = (b - a) / largo
	var lado: Vector3 = Vector3(-d.z, 0.0, d.x)
	var piezas: Array = _nado.get_children()
	var tren: float = NADO_SEPARA * float(piezas.size())
	var u: float = smoothstep(0.0, 1.0, clampf(_t / maxf(BAJO_AGUA_S + _espera_extra, 0.1), 0.0, 1.0))
	var frente: float = u * (largo + tren)
	for i in piezas.size():
		var nodo: Node3D = piezas[i] as Node3D
		var s: float = frente - NADO_SEPARA * (float(i) + 0.5)
		nodo.visible = s > 0.3 and s < largo - 0.3
		if not nodo.visible:
			continue
		var fase_onda: float = s * NADO_ONDA - _tiempo * 3.0
		var p: Vector3 = a + d * s + lado * NADO_ANCHO * sin(fase_onda)
		var es_rabo: bool = nodo.name == "Rabo"
		var asoma_k: float = 0.5 + 0.5 * sin(_tiempo * 5.0 - float(i) * 1.6)
		p.y = b.y - (0.35 if es_rabo else ARCO_ESCALA * 0.8 * 0.6 * (0.8 - 0.55 * asoma_k))      # el lomo sube y baja: entre casi hundido y medio fuera
		var rumbo: float = atan2(d.x, d.z) + atan(NADO_ANCHO * NADO_ONDA * cos(fase_onda)) * 0.8
		nodo.global_transform = Transform3D(Basis(Vector3.UP, rumbo), p)
	if _tiempo - _t_estela > 0.28:
		_t_estela = _tiempo
		var fx: Variant = _mundo.get("_fx") if _mundo != null else null
		if fx is Vfx3D and frente > 0.3 and frente < largo:
			var pe: Vector3 = a + d * frente
			(fx as Vfx3D).salpicadura(Vector3(pe.x, Terreno3D.alto_agua, pe.z), 0.5)


## El anillo de aviso: tres ondas que se abren y se apagan en la poza por la que va a salir (mientras burbujea) y, más pequeñas, en el hueco del coletazo.
func _dibujar_anillo() -> void:
	if _anillo == null:
		return
	var k: float = -1.0
	var centro: Vector3 = Vector3.ZERO
	var radio: float = 1.6
	if fase == Fase.SUMERGIDA and _aviso_ok:
		k = clampf((_t - (BAJO_AGUA_S + _espera_extra)) / maxf(AVISO_EMERGE_S, 0.01), 0.0, 1.0)
		centro = _centro_agua(_proxima)
	elif fase == Fase.COLA_AVISO and _cola_metida:
		k = clampf((_t / maxf(COLA_AVISO_S, 0.01) - COLA_METE) / maxf(1.0 - COLA_METE, 0.01), 0.0, 1.0)
		centro = _centro_agua(_hueco)
		radio = 1.0
	_anillo.visible = k >= 0.0
	if k < 0.0:
		return
	var f: float = fposmod(k * 3.0, 1.0)
	var e: float = radio * lerpf(0.25, 1.0, f)
	_anillo.global_transform = Transform3D(Basis.from_scale(Vector3(e, 0.35, e)), Vector3(centro.x, Terreno3D.alto_agua + 0.05, centro.z))
	_mat_anillo.albedo_color.a = (1.0 - f) * 0.85


## El chorro: una caja azul claro semitransparente desde la boca hasta el primer sólido (o el alcance).
func _dibujar_chorro() -> void:
	_quitar_chorro()
	# De dónde a dónde: de la boca (donde queda al acabar de lanzarse) al final del rectángulo del aviso.
	var boca: Vector3 = _boca_lanzada()
	chorro_desde = global_transform * boca
	chorro_hasta = global_position + dir * maxf(_largo_u, boca.z + 0.5)
	chorro_hasta.y = Terreno3D.alto_suelo
	if CHORRO_CON_HAZ and _dibujar_chorro_haz():
		return
	_chorro_mesh = MeshInstance3D.new()
	_chorro_mesh.name = "Chorro"
	var bm := BoxMesh.new()
	bm.size = Vector3(0.6, 0.45, 1.0)
	_chorro_mesh.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = COLOR_CHORRO
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(0.4, 0.7, 1.0)
	mat.emission_energy_multiplier = 0.6
	mat.roughness = 0.2
	_chorro_mesh.material_override = mat
	add_child(_chorro_mesh)
	_colocar_chorro()


## 28/11 (Pablo: «para el chorro usa el mismo haz de agua»): el chorro se dibuja con el MISMO haz de agua de un hechizo de la jugadora (agua + ᛁ horizontal: `VfxToyJuego.haz_suelto`, con su gas,
## su salpicadura y su rocío). Solo es el dibujo: el daño sigue siendo el del rectángulo del aviso. Devuelve false si el juego no dibuja el agua con toys (y entonces sale la caja del prototipo).
func _dibujar_chorro_haz() -> bool:
	var toys: VfxToyJuego = _mundo.get_node_or_null("VfxToyJuego") as VfxToyJuego if _mundo != null else null
	if toys == null:
		return false
	if _hechizo_chorro == null:
		var runa: RuneData = load("res://nucleo/water_rune.tres") as RuneData
		if runa == null:
			return false
		_hechizo_chorro = Hechizo.construir(runa, {"linea_x": maxi(CHORRO_GLIFOS, 1)})
	# 28/11 (Pablo: «haz que el agua choque volumétricamente»): el haz sabe contra qué choca. El sólido que lo recorta (pared, muro de tierra) es su TOPE: el gas se abre contra él; y la jugadora
	# es un cuerpo sólido para este haz: el agua la rodea en vez de atravesarla, y si la pilla, salpica en ella.
	chorro_choques = []
	var cuerpos: Array = []
	if chorro_cortado():
		var tope: Vector3 = global_position + dir * (_largo_u + Terreno3D.casilla * 0.125)
		var en_x: bool = absf(dir.x) >= absf(dir.z)                # la cara golpeada, recta como las casillas
		chorro_choques.append({"punto": Vector3(tope.x, chorro_desde.y, tope.z), "normal": Vector3(-signf(dir.x), 0.0, 0.0) if en_x else Vector3(0.0, 0.0, -signf(dir.z)), "tipo": "muro"})
	var j: Node3D = jugadora()
	if j != null and not bool(j.get("muerto")):
		cuerpos.append(j)
		if jugadora_en_chorro():
			chorro_choques.append({"punto": Vector3(j.global_position.x, chorro_desde.y, j.global_position.z), "normal": -dir, "tipo": "enemigo"})
	_chorro_toy = toys.haz_suelto("agua", _hechizo_chorro, chorro_desde, chorro_hasta, Terreno3D.alto_suelo, CHORRO_S, chorro_choques, cuerpos)
	if _chorro_toy == null:
		return false
	chorros_con_haz += 1
	return true


## ¿El chorro se ha recortado contra un sólido antes de su alcance?
func chorro_cortado() -> bool:
	return _largo_u < ALCANCE_CHORRO_CASILLAS * Terreno3D.casilla - 0.01


## ¿Está la jugadora dentro del rectángulo del chorro (el del aviso)? Es la misma cuenta del golpe.
func jugadora_en_chorro() -> bool:
	var j: Node3D = jugadora()
	if j == null:
		return false
	var rel: Vector3 = j.global_position - global_position
	rel.y = 0.0
	var a: float = rel.dot(dir)
	return a >= 0.0 and a <= _largo_u and absf(rel.dot(Vector3(-dir.z, 0.0, dir.x))) <= ANCHO_CHORRO + RADIO_JUGADORA


## Dónde queda la boca (local de la Coca) con la pose «lanzada» ya puesta: de ahí nace el haz (la cabeza tarda T_CHORRO_A_LANZADA en llegar).
func _boca_lanzada() -> Vector3:
	if not _con_modelo:
		return punta_boca()
	var fin: Vector3 = (POSES_MODELO["lanzada"] as Array)[3] as Vector3
	return fin + Basis(Vector3.RIGHT, float(CABECEO["lanzada"])) * ((MOD_BOCA - MOD_PIVOTE_CABEZA) * MOD_ESCALA)


## La punta de la boca (local de la Coca): el morro del cráneo (centrado en z 0,4 y largo 1,0, así que acaba en 0,9), un poco por debajo del eje de la cabeza.
func punta_boca() -> Vector3:
	return _cabeza.position + _cabeza.basis * Vector3(0.0, -0.05, PUNTA_CABEZA_Z)


## Coloca la caja del chorro: arranca en la punta de la boca (la cabeza se mueve los primeros 0,15 s, así que se recoloca cada fotograma) y sigue la dirección HORIZONTAL del aviso (+Z local = `dir`),
## hasta `_largo_u` desde la poza (donde acaba el rectángulo), con una ligera caída desde la altura de la boca hasta el suelo.
func _colocar_chorro() -> void:
	if _chorro_mesh == null or not is_instance_valid(_chorro_mesh):
		return
	var boca: Vector3 = punta_boca()
	var y_suelo: float = Terreno3D.alto_suelo - position.y + 0.3                 # un poco por encima del suelo (la poza está más baja que la orilla)
	var fin: Vector3 = Vector3(boca.x, minf(boca.y, y_suelo), maxf(_largo_u, boca.z + 0.5))
	var largo: float = boca.distance_to(fin)
	_chorro_mesh.visible = largo >= 0.2
	(_chorro_mesh.mesh as BoxMesh).size = Vector3(0.6, 0.45, maxf(largo, 0.2))
	_chorro_mesh.transform = Transform3D(Basis.looking_at(fin - boca, Vector3.UP), (boca + fin) * 0.5)


# ---------------------------------------------------------------------------------------------------------------------
#  Marca de las pozas (primitivas): un anillo de piedras claras y, si la poza está libre, unas burbujas que suben y bajan. El bajío no lleva marca.
# ---------------------------------------------------------------------------------------------------------------------

const PIEDRAS_POR_POZA: int = 6
const RADIO_ANILLO: float = 1.15                    ## casi el borde de la casilla (2,3 u)
const BURBUJAS_POR_POZA: int = 3
const COLOR_PIEDRA: Color = Color(0.80, 0.78, 0.70)
const COLOR_BURBUJA: Color = Color(0.75, 0.93, 1.0, 0.6)


func _construir_marcas() -> void:
	if _marcas_raiz != null:
		return
	_marcas_raiz = Node3D.new()
	_marcas_raiz.name = "MarcasPozas"
	_marcas_raiz.top_level = true                                  # coordenadas del mundo: la Coca cambia de poza y no las arrastra
	add_child(_marcas_raiz)
	var piedra := StandardMaterial3D.new()
	piedra.albedo_color = COLOR_PIEDRA
	piedra.roughness = 0.9
	var burbuja := StandardMaterial3D.new()
	burbuja.albedo_color = COLOR_BURBUJA
	burbuja.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	burbuja.roughness = 0.1
	burbuja.emission_enabled = true
	burbuja.emission = Color(0.6, 0.85, 1.0)
	burbuja.emission_energy_multiplier = 0.4
	for c in pozas:
		if not Terreno3D.en_mapa(c):
			continue
		var centro: Vector3 = _centro_agua(c)
		var anillo := Node3D.new()
		anillo.name = "Poza_%d_%d" % [c.x, c.y]
		_marcas_raiz.add_child(anillo)
		for k in range(PIEDRAS_POR_POZA):
			var a: float = TAU * float(k) / float(PIEDRAS_POR_POZA) + 0.3
			var tam: Vector3 = Vector3(0.42, 0.24, 0.32) * (0.85 + 0.3 * float((k * 7) % 5) / 4.0)
			var p: Vector3 = Vector3(centro.x + cos(a) * RADIO_ANILLO, centro.y + tam.y * 0.3, centro.z + sin(a) * RADIO_ANILLO)
			var mi: MeshInstance3D = _caja("Piedra%d" % k, tam, p, piedra, anillo)
			mi.rotation.y = a * 1.7
		var bs := Node3D.new()
		bs.name = "Burbujas"
		anillo.add_child(bs)
		for k in range(BURBUJAS_POR_POZA):
			var b: MeshInstance3D = _esfera("Burbuja%d" % k, 0.08 + 0.02 * float(k % 2), burbuja, bs)
			b.set_meta("base", centro + Vector3(cos(float(k) * 2.4 + 0.5) * 0.45, 0.0, sin(float(k) * 2.4 + 0.5) * 0.45))
			b.set_meta("fase", float(k) * 2.1)
		_burbujas[c] = bs


## Las burbujas suben y bajan; solo se ven en las pozas libres (sin sólido encima y sin la Coca en ella). El estado se mira cada 0,15 s.
func _animar_marcas(delta: float) -> void:
	if _marcas_raiz == null:
		return
	_t_marcas -= delta
	if _t_marcas <= 0.0:
		_t_marcas = 0.15
		for c in _burbujas.keys():
			(_burbujas[c] as Node3D).visible = poza_libre(c) and not ocupa(c)
	for c in _burbujas.keys():
		var bs: Node3D = _burbujas[c]
		if not bs.visible:
			continue
		for b in bs.get_children():
			var base: Vector3 = b.get_meta("base")
			var s: float = 0.5 + 0.5 * sin(_tiempo * 2.2 + float(b.get_meta("fase")))
			(b as Node3D).position = base + Vector3(0.0, 0.08 + 0.35 * s, 0.0)
