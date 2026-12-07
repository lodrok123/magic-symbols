"""24 encuentros editables y su atlas. Solo escribe sus propias rutas nuevas.

python herramientas/disenar_salas_glifos_demo.py
La fuente de posiciones es SALAS; el JSON y los TXT son exportaciones.
No modifica IA, generador, niveles existentes ni estados de aceptación.
"""
from __future__ import annotations

import html
import json
from collections import deque
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[1]
CAT = RAIZ / "herramientas/generador_mapas/catalogo"
DATOS = RAIZ / "herramientas/generador_mapas/salas_glifos_demo.json"
ATLAS = RAIZ / "docs/SALAS_COMBATE_GLIFOS_DEMO_2026-12-05.html"
ANCHO, ALTO = 13, 11


def pieza(tipo, x, y, **claves):
    return dict(tipo=tipo, x=x, y=y, claves=claves)


def barro(x, y):
    return pieza("goblin_coraza", x, y, coraza="barro")


def brasa(x, y):
    return pieza("limo", x, y, elemento="fuego", coraza="brasa")


def sala(numero, titulo, glifo, terreno, enemigos, ventaja, pregunta, receta,
         razon, atajo, criterio, necesita="fuego+flecha", dificultad=3, kit="demo"):
    return dict(id=f"gd{numero:02d}", titulo=titulo, objetivo=glifo, terreno=terreno,
                enemigos=enemigos, ventajas=ventaja, pregunta=pregunta, receta=receta,
                razon=razon, atajo=atajo, criterio=criterio, necesita=necesita,
                dificultad=dificultad, kit=kit)


SALAS = [
    sala(1, "La fila que se recompone", "línea horizontal", "pilares_bajos",
         [pieza("compana", 3, 3, animas=3, camino="3,3+9,3+9,4+3,4")],
         [pieza("jarron", 4, 8)], "¿Disparo a una o espero a que se alineen?",
         "fuego + linea_x (repetir línea para ajustar alcance)",
         "El camino presenta un tramo recto largo. La procesión repone bajas separadas; el haz alcanza varios cuerpos.",
         "Matar una a una y agotar reposiciones sigue siendo una salida real.",
         "Romper la procesión por ventana con menos bajas que la ruta de agotamiento.", dificultad=2),
    sala(2, "La galería de barro", "línea horizontal", "galeria",
         [barro(6, 2), barro(6, 3), pieza("A", 9, 2)], [pieza("caja", 3, 8)],
         "¿Cómo golpeo a los dos antes de que se separen?", "tierra + linea_x; agua para ablandar antes",
         "Los dos cuerpos ocupan el mismo eje desde la entrada; el arquero lateral impide apuntar quieta indefinidamente.",
         "Tierra + flecha mata por turnos; comparar tinta y daño recibido.",
         "Ablandar con la tinaja y cambiar de eje entre los guardias usando cobertura; el haz de tierra se corta en el primero.", "tierra+flecha", 3),
    sala(3, "El ritual tras la escolta", "línea horizontal", "pilares_bajos",
         [pieza("W", 5, 4), pieza("W", 7, 4), pieza("chaman", 6, 2)],
         [pieza("barril", 9, 7)], "¿Interrumpo el ritual o despejo a sus guardias?",
         "fuego + linea_x desde un flanco; tierra + suelo para retener la escolta",
         "La escolta móvil abre y cierra el tiro al chamán. Recolocarse hasta alinear dos enemigos tiene una recompensa visible.",
         "Si una flecha frontal interrumpe siempre el ritual, separar más la escolta del chamán.",
         "Interrumpir un ritual y tocar al menos a un guardia con el mismo haz."),
    sala(4, "Dos tiros y un muro", "línea vertical", "isla_central",
         [pieza("A", 4, 2), pieza("A", 8, 2), brasa(6, 4)],
         [pieza("caja", 3, 8)], "¿Dónde corto dos líneas de tiro con una sola cobertura?",
         "tierra + linea_z delante; agua + flecha al limo",
         "Los arqueros disparan desde el mismo sector. Un bloque bien colocado tapa ambos mientras se cambia a agua.",
         "Rodar y matar arqueros primero es válido; si gana siempre, acercar sus ángulos, no aumentar su vida.",
         "Un bloque tapa las dos trayectorias y permite romper la brasa sin recibir flechas.", "agua+flecha", 3),
    sala(5, "Cobertura con flanco", "línea vertical", "pilar_izquierdo",
         [pieza("A", 8, 2), barro(5, 4), pieza("W", 9, 5)],
         [pieza("jarron", 3, 8)], "¿Uso la columna existente o construyo otra que cubra mi retirada?",
         "tierra + linea_z; agua + flecha y tierra + flecha a la coraza",
         "La cobertura natural está desplazada. El guerrero del flanco obliga a revisar el sitio del bloque.",
         "Si la columna protege de todo sin moverse, el bloque es redundante: desplazar el arquero.",
         "Crear cobertura que permita una acción segura y abandonarla cuando llegue el flanqueador.", "tierra+flecha", 3),
    sala(6, "El núcleo bajo las flechas", "línea vertical", "pilares_laterales",
         [pieza("golem", 6, 4), pieza("A", 9, 2)], [pieza("caja", 3, 8)],
         "¿Cómo aprovecho el núcleo sin comerme un disparo por la espalda?",
         "tierra + linea_z contra el arquero; fuego + flecha al núcleo expuesto",
         "El gólem exige provocar y esquivar su mazazo; la cobertura temporal protege la ventana de castigo.",
         "Matar al arquero antes es una solución alternativa, no una prueba de uso obligatorio del muro.",
         "Sobrevivir al mazazo y aprovechar una exposición con el disparo del arquero bloqueado.", dificultad=4),
    sala(7, "El embudo de vuelta", "suelo", "embudo",
         [barro(5, 2), pieza("W", 7, 2)], [pieza("barril", 9, 8)],
         "¿Dónde preparo el suelo para que los dos tengan que pisarlo?",
         "tierra + suelo + flecha al corredor desde la antesala; tierra + flecha a la coraza",
         "El embudo deja una ruta central. La capa nace desde los pies y se prepara antes de retroceder.",
         "Disparar desde fuera de la sala puede trivializarla; medir desde la primera detección.",
         "Ambos perseguidores pisan el tramo y se abre tiempo para cambiar de página.", "tierra+flecha", 2),
    sala(8, "Cebo para dos brasas", "suelo", "dos_rutas",
         [brasa(3, 3), brasa(9, 3)], [pieza("caja", 3, 8)],
         "¿Qué ruta quiero que sigan, y cuál dejo abierta para huir?",
         "agua + suelo en seco, retirarse y atraerlos; agua + flecha para rematar",
         "La isla divide la persecución. Una trampa de agua bajo los pies debe ponerse en la ruta elegida, no en el charco.",
         "Agua + flecha sirve: la trampa solo merece quedarse si alcanza a los dos o mejora la seguridad.",
         "Activar una trampa de agua sobre suelo seco y alcanzar a dos limos.", "agua+flecha", 3),
    sala(9, "La retirada preparada", "suelo", "zigzag",
         [pieza("W", 4, 2), barro(9, 3), pieza("W", 8, 5)],
         [pieza("jarron", 3, 8)], "¿Sigo retrocediendo o preparo el siguiente giro?",
         "tierra + suelo en el giro; tierra + flecha contra el barro",
         "Dos tabiques cortos rompen el tiro continuo. Cada giro ofrece un lugar para ralentizar al perseguidor.",
         "Si todos se atascan en el primer tabique, descartar la geometría: un fallo de navegación no cuenta como control.",
         "Retirarse por dos giros y hacer pisar la capa a un perseguidor sin atasco.", "tierra+flecha", 3),
    sala(10, "Huellas junto al brasero", "suelo", "pilares_bajos",
         [pieza("asesino", 4, 3), pieza("W", 9, 4)], [pieza("brasero", 6, 7)],
         "¿Preparo una zona de detección o busco al asesino a disparos?",
         "fuego + suelo en seco y retroceder junto al brasero; fuego + flecha al revelado",
         "El asesino oculto no es apuntable por buscar; una trampa se activa cuando entra y el fuego lo revela.",
         "Encender el brasero ya revela cerca de él. Si eso basta, separar la ruta del asesino del halo del brasero.",
         "Revelar al asesino mediante una trampa activada antes de que conecte un golpe.", dificultad=3),
    sala(11, "Barro delante del ritual", "suelo", "embudo",
         [barro(6, 3), pieza("chaman", 9, 2)], [pieza("caja", 3, 8)],
         "¿Cómo gano tiempo para llegar al ritual sin que el guardia me alcance?",
         "tierra + suelo + flecha al paso; fuego + flecha al chamán; tierra al barro",
         "El barro castiga usar solo fuego y la capa desacopla la llegada del guardia del ritual.",
         "Correr directo al chamán puede ser mejor. Comparar daño recibido en esa ruta con el control del paso.",
         "Interrumpir al chamán con el guardia todavía retenido en el corredor.", "tierra+flecha", 4),
    sala(12, "Tapar el regreso", "línea vertical", "pilares_laterales",
         [pieza("mouro", 6, 3, mamoa="tumba"), pieza("A", 9, 2)],
         [pieza("mamoa", 6, 2), pieza("caja", 3, 8)],
         "¿Sigo matando al espectro o tapo su origen?",
         "tierra + linea_z sobre la mámoa; fuego + flecha cuando quede sellada",
         "La mámoa abierta mantiene al mouro en el encuentro. Un sólido de tierra sobre ella corta el rebrote; la caja ofrece otra solución.",
         "La caja puede taparla y el agua puede inundarla. No declarar exclusiva la línea vertical.",
         "Conseguir muerte definitiva sin un segundo rebrote, usando bloque o caja.", "tierra+linea | agua+flecha", 4),
    sala(13, "Dos brasas a la vez", "pulso", "isla_central",
         [brasa(5, 3), brasa(7, 3), pieza("W", 9, 4)], [pieza("jarron", 3, 8)],
         "¿Rompo dos costras con una sola llegada de agua?",
         "agua + flecha + raido hacia el grupo",
         "El pulso ocurre al terminar el proyectil; el guerrero obliga a elegir el momento sin perseguir dos objetivos por separado.",
         "El pulso debe comprobarse contra corazas en juego; si solo rompe la primera, reubicar o rechazar esta intención.",
         "Un único proyectil con pulso alcanza las dos costras, dentro del radio real.", "agua+flecha", 3),
    sala(14, "La compaña gira", "pulso", "pilares_bajos",
         [pieza("compana", 4, 2, animas=3, camino="4,2+9,2+9,4+4,4+4,2")],
         [pieza("caja", 9, 8)], "¿Espero el tramo recto o golpeo cuando la fila dobla?",
         "fuego + flecha + raido al vértice; fuego + linea_x en el tramo recto",
         "La curva concentra momentáneamente la procesión sin poner a todos en un eje. Compara dos formas válidas de resolver su ventana.",
         "El haz en la recta es una alternativa deseada. El pulso tiene que aportar otra ventana, no más daño arbitrario.",
         "Romper por ventana en el giro con pulso y en la recta con haz en dos intentos.", dificultad=3),
    sala(15, "El grupo bajo el ritual", "pulso", "dos_rutas",
         [pieza("chaman", 6, 2), pieza("W", 5, 3), barro(7, 3)],
         [pieza("barril", 9, 8)], "¿Quemo las protecciones juntas o separo la escolta?",
         "fuego + flecha + raido a los escudos de naturaleza; tierra + flecha al barro",
         "El fuego retira naturaleza; el barro no se resuelve así. Se propone un cambio entre daño de grupo y tratamiento individual.",
         "Fuego endurece el barro: no vender el pulso como respuesta a todas las defensas. No usarlo junto al barril.",
         "Afectar dos escudos de naturaleza con el pulso y cambiar a tierra antes de insistir en la coraza.", "tierra+flecha", 4),
    sala(16, "La pareja y el tirador", "pulso", "pilares_laterales",
         [pieza("W", 5, 4), pieza("W", 7, 4), pieza("A", 9, 2)],
         [pieza("caja", 3, 8)], "¿Busco un impacto que afecte a ambos sin quedarme quieta?",
         "fuego + flecha + raido a los guerreros; tierra + linea_z frente al arquero",
         "La pareja converge al avanzar y el arquero presiona desde un solo sector. Combina cobertura y castigo en área.",
         "Si las flechas individuales limpian antes de que converjan, adelantar a la pareja una casilla y repetir.",
         "Tocar a los dos guerreros con un pulso después de bloquear una flecha.", dificultad=3),
    sala(17, "Una cobertura para cruzar", "línea vertical", "charca_lateral",
         [pieza("A", 8, 2), brasa(4, 3), barro(9, 5)], [pieza("caja", 3, 8)],
         "¿En qué orden preparo cobertura, agua y tierra?",
         "tierra + linea_z; agua + flecha a la brasa; tierra + flecha al barro",
         "Dos defensas exigen dos elementos; el arquero hace relevante construir un sitio desde el que cambiar de página.",
         "No cerrar la única salida con el bloque. La ruta seca rodea la charca y evita depender de nadar.",
         "Romper ambas defensas con los elementos correctos y sin bloquear la retirada.", "agua+tierra+flecha", 4),
    sala(18, "Examen de tres páginas", "suelo", "embudo",
         [brasa(5, 2), barro(7, 2), pieza("A", 9, 3)], [pieza("jarron", 3, 8)],
         "¿Qué preparo antes de entrar y qué conservo para cuando se junten?",
         "tierra + suelo + flecha; agua + flecha + raido; tierra + linea_x",
         "El corredor permite control, el grupo premia área y los dos materiales impiden una única página elemental.",
         "Resolver con agua y tierra + flecha es válido. Comprobar si suelo y pulso ofrecen otra preparación legible y divertida.",
         "Usar control del paso y un impacto múltiple, manteniendo una ruta seca de salida.", "agua+tierra+flecha", 5),
    sala(19, "Tiro por el lateral", "rebote", "tabique_izquierdo",
         [brasa(4, 2), pieza("A", 9, 3)], [pieza("caja", 3, 8)],
         "¿Me expongo para abrir ángulo o uso la pared lateral?",
         "agua + flecha + flecha + rebote desde el lateral del tabique",
         "El objetivo está tapado desde el eje de entrada. La pared lateral deja ensayar un tiro con una reflexión.",
         "Buscar no atraviesa paredes. Comprobar la trayectoria real del rebote y su alcance antes de aceptar.",
         "Un tiro reflejado alcanza la brasa desde cobertura y cuesta menos exposición que rodear.",
         "agua+flecha", 3, "proto_bosques"),
    sala(20, "La esquina del chamán", "rebote", "tabique_derecho",
         [pieza("chaman", 8, 2), pieza("W", 4, 4)], [pieza("jarron", 3, 8)],
         "¿Interrumpo desde el ángulo protegido o rodeo al guardia?",
         "fuego + flecha + flecha + rebote hacia la pared norte",
         "El tabique separa al chamán del eje de entrada. El guerrero mantiene la presión mientras se busca la reflexión.",
         "El chamán se mueve: si sale del refugio antes de dibujar, el encuentro deja de examinar rebote.",
         "Interrumpir un ritual con un proyectil reflejado, con línea directa obstruida.",
         "fuego+flecha", 4, "proto_bosques"),
    sala(21, "Dos nichos y una decisión", "rebote", "nichos",
         [pieza("A", 3, 2), brasa(9, 2)], [pieza("caja", 3, 8)],
         "¿Desde qué lado resuelvo el primer nicho sin abrirme al segundo?",
         "agua + flecha + flecha + rebote al nicho derecho; fuego al arquero",
         "Los nichos obligan a cambiar el ángulo de entrada. El rebote puede conservar una cobertura al cambiar de objetivo.",
         "Rodear es válido. Si el primer rebote no tiene pared alcanzable, no se arregla añadiendo enemigos.",
         "Alcanzar un objetivo desde el lado protegido y resolver el segundo sin quedarse encajada.",
         "agua+flecha", 4, "proto_bosques"),
    sala(22, "La caza entre columnas", "buscar", "pilares_laterales",
         [pieza("gatopedro", 6, 3), brasa(9, 4)], [pieza("jarron", 3, 8)],
         "¿Persigo al que huye o mantengo una página capaz de corregir el tiro?",
         "agua + flecha + buscar contra la brasa; fuego + flecha + buscar al gatopedro",
         "El gatopedro corre en tramos y permite comparar el tiro manual con el seguimiento; la brasa impide usar solo fuego.",
         "Buscar requiere enemigo apuntable en cono y camino físico libre; no es una bala que rodea cualquier columna.",
         "Conectar durante una carrera con corrección visible, sin que el proyectil atraviese la columna.",
         "agua+flecha", 3, "proto_bosques"),
    sala(23, "Revelar antes de buscar", "buscar", "isla_central",
         [pieza("asesino", 4, 3), brasa(9, 3)], [pieza("brasero", 6, 7)],
         "¿Por qué mi proyectil no busca al asesino?",
         "fuego + flecha para revelar; fuego + flecha + buscar durante el revelado; agua a la brasa",
         "La invisibilidad desactiva el apuntado automático. El cambio de estado da un antes y después comprobable.",
         "Si se mata con la flecha que revela, no se ha enseñado buscar. Separar revelado y persecución, sin inflar vida.",
         "Confirmar que buscar lo ignora oculto y corrige hacia él cuando ya está revelado.",
         "agua+flecha", 4, "proto_bosques"),
    sala(24, "Del rebote al seguimiento", "rebote y buscar", "tabique_izquierdo",
         [pieza("chaman", 4, 2), pieza("W", 9, 4), brasa(8, 3)],
         [pieza("caja", 3, 8)], "¿Qué parte del tiro resuelve cada glifo?",
         "fuego + flecha + flecha + rebote + buscar; agua + flecha a la brasa",
         "La reflexión supera la oclusión inicial; después el seguimiento puede corregir hacia un objetivo visible en su cono.",
         "Buscar puede desviarlo antes de la reflexión o elegir al guerrero: es una hipótesis de combinación, no un tiro garantizado.",
         "Registrar el objetivo de cada tramo y conservar solo las posiciones donde ambos glifos aportan.",
         "agua+flecha", 5, "proto_bosques"),
]


def apoyo(piezas, uso, coste, marcas=()):
    return dict(piezas=piezas, uso=uso, coste=coste, marcas=list(marcas), opcional=True)


# Dos oportunidades nuevas por encuentro, sin conectarlas al vigía ni al premio.
# Las marcas son suelo de hierba que se puede quemar; no son pasos obligatorios.
APOYOS = {
    "gd01": apoyo([pieza("brasero", 3, 7), pieza("brasero", 3, 8)],
        "Dos braseros en el mismo eje permiten ensayar un haz de fuego que encienda ambos y después girar hacia la procesión.",
        "El encendido es opcional; las llamas y el cambio de posición también pueden estorbar."),
    "gd02": apoyo([pieza("tinaja_fragil", 7, 3), pieza("caja", 9, 7, botin="nada")],
        "Romper la tinaja junto al barro prepara el agua sin gastar esa página; la caja ofrece cobertura rompible contra el arquero.",
        "La tinaja se gasta una vez. La caja también puede cortar tu propio tiro; el haz de tierra se corta en el primer enemigo."),
    "gd03": apoyo([pieza("tinaja_fragil", 6, 3), pieza("brasero", 3, 3)],
        "El haz puede prender brasero y hierba; la tinaja permite mojar la escolta si prefieres preparar tierra y suelo.",
        "El agua puede apagar el fuego que acabas de preparar y la hierba ardiendo afecta la retirada.", [(4, 7), (5, 7)]),
    "gd04": apoyo([pieza("tinaja_fragil", 7, 4), pieza("jarron", 9, 7, botin="pocion", cantidad=1)],
        "La tinaja junto a la brasa ofrece una apertura alternativa; el jarrón a un lado da un motivo para construir cobertura y cruzar.",
        "Ir por la poción te expone al segundo arquero. Puedes ignorar ambos objetos."),
    "gd05": apoyo([pieza("tinaja_fragil", 6, 4), pieza("caja", 7, 7, botin="nada")],
        "Agua preparada junto al barro y una cobertura frágil desplazada permiten elegir dónde completar el frente con tierra vertical.",
        "Romper la caja abre tu tiro y el del arquero a la vez; mojar antes de fuego puede apagar la quemadura."),
    "gd06": apoyo([pieza("brasero", 7, 3), pieza("caja", 6, 7, botin="nada")],
        "La caja sirve de primer refugio mientras eliges un muro; el brasero ofrece una fuente de fuego que puedes encender durante otra ventana.",
        "La caja se rompe y también tapa el paso central. Mantener el brasero encendido cerca de la pelea tiene riesgo."),
    "gd07": apoyo([pieza("caja", 5, 7, botin="nada"), pieza("caja", 7, 7, botin="nada")],
        "Las dos cajas encauzan el centro: puedes preparar tierra y suelo ahí, o romper una caja para abrir otra ruta.",
        "El mismo embudo estrecha tu retirada; romperlo sacrifica el lugar que preparaste para la trampa.", [(6, 6), (6, 7)]),
    "gd08": apoyo([pieza("tinaja_fragil", 8, 4), pieza("caja", 4, 7, botin="nada")],
        "La caja modifica una de las dos rutas y la tinaja permite un golpe de agua desde el otro lado de la isla.",
        "Romper la caja demasiado pronto dispersa la pareja; la trampa de suelo sigue necesitando tierra seca."),
    "gd09": apoyo([pieza("caja", 6, 5, botin="nada"), pieza("brasero", 7, 8)],
        "Una caja acorta el paso del giro; puedes mantenerla y preparar suelo o romperla para ampliar la salida. El brasero añade un borde de fuego opcional.",
        "El fuego cerca de una capa de tierra puede cambiar las reacciones de los perseguidores; el refugio no es permanente."),
    "gd10": apoyo([pieza("tinaja_fragil", 7, 7), pieza("caja", 5, 7, botin="nada")],
        "El brasero ilumina; la caja dibuja un borde donde dejar una trampa de suelo. Hierba y tinaja permiten ampliar o apagar esa zona de fuego.",
        "Vaciar la tinaja cerca del brasero puede devolver oscuridad y quitar tu referencia para revelar al asesino.", [(8, 3), (8, 4)]),
    "gd11": apoyo([pieza("tinaja_fragil", 7, 3), pieza("jarron", 9, 4, botin="pocion", cantidad=1)],
        "El guardia puede mojarse con la tinaja mientras preparas tierra y suelo; el jarrón lateral es una pequeña recompensa por cambiar de ángulo.",
        "Gastar el agua antes de que llegue el guardia pierde la ocasión de ablandarlo; acercarte al jarrón abre el flanco."),
    "gd12": apoyo([pieza("roca_empujable", 5, 2), pieza("tinaja_fragil", 7, 2)],
        "Roca al lado de la mámoa y agua preparada ofrecen otras formas de resolver el regreso, además de levantar un bloque.",
        "El agua puede deshacer tu preparación de fuego; mover la roca te acerca al mouro. La tinaja no es una llave del cofre."),
    "gd13": apoyo([pieza("geoda", 6, 4), pieza("barril", 9, 7, tam="pequeno")],
        "Un pulso puede activar la geoda cuando se acerque el grupo. El barril pequeño permite otra preparación: llevarlo y encenderlo después.",
        "La geoda se consume aunque el grupo ya se haya alejado. El barril sí puede herirte, incluso en las manos."),
    "gd14": apoyo([pieza("geoda", 6, 5), pieza("columna", 3, 3, golpes=2, cae="n")],
        "La geoda junto al giro suma una oportunidad de área; la columna es cobertura que puedes conservar o retirar con pulsos.",
        "La columna no golpea enemigos al caer. Gastar pulsos en quitarla también elimina un refugio contra la maldición."),
    "gd15": apoyo([pieza("geoda", 8, 4), pieza("tinaja_fragil", 4, 3)],
        "Geoda en un flanco para atraer la escolta y agua preparada en el otro: dos apoyos que favorecen cambiar la forma del grupo antes del pulso.",
        "Disparar ambos consumibles sin esperar a los enemigos desperdicia su efecto; el agua puede apagar el fuego útil."),
    "gd16": apoyo([pieza("geoda", 6, 3), pieza("columna", 6, 6, golpes=2, cae="n")],
        "La columna crea un refugio corto contra el arquero. Un pulso puede activar la geoda y agrietar esa misma cobertura.",
        "Preparar área y destruir tu refugio pueden ocurrir en la misma acción: decide cuándo te conviene abrir el centro."),
    "gd17": apoyo([pieza("tinaja_fragil", 8, 4), pieza("caja", 7, 7, botin="nada")],
        "Agua junto al barro y cobertura frágil junto a la charca: puedes preparar el enemigo o completar la cobertura con tu muro.",
        "La caja no cubre todos los ángulos. La tinaja no reemplaza el control del segundo enemigo."),
    "gd18": apoyo([pieza("tinaja_fragil", 6, 3), pieza("geoda", 9, 4)],
        "Agua preparada junto a ambas defensas y geoda junto al tirador permiten decidir qué amenaza resolver con el escenario y cuál con tus páginas.",
        "Ambos apoyos son de un uso; gastarlos juntos puede dejarte sin recurso para una segunda ventana."),
    "gd19": apoyo([pieza("tinaja_fragil", 3, 2), pieza("barril", 8, 4, tam="pequeno")],
        "Tras el tabique hay un recipiente al que puedes llegar con un rebote: el impacto libera agua junto a la brasa. El barril propone un desvío explosivo.",
        "La tinaja también se puede romper rodeando. La pólvora cuesta tiempo y tiene fuego amigo; el rebote debe conservar alcance suficiente."),
    "gd20": apoyo([pieza("brasero", 9, 3), pieza("caja", 6, 7, botin="nada")],
        "Un brasero tras la esquina ofrece un segundo blanco de rebote; la caja permite preparar el tiro y decidir cuándo abrir el paso.",
        "Con buscar, el brasero apagado puede atraer el fuego antes que el chamán. Encenderlo cambia la selección del objetivo."),
    "gd21": apoyo([pieza("tinaja_fragil", 8, 2), pieza("barril", 4, 3, tam="pequeno")],
        "Cada nicho ofrece una ayuda distinta: agua rompible junto a la brasa y pólvora cerca del arquero. Puedes probar un rebote al objeto en vez de al enemigo.",
        "La explosión cercana también amenaza tu recorrido entre nichos y la tinaja solo se aprovecha una vez."),
    "gd22": apoyo([pieza("brasero", 8, 8, ruta="8,8+10,8", vel=2.2), pieza("tinaja_fragil", 9, 3)],
        "Un brasero móvil y apagado permite probar buscar también contra un objeto encendible; el agua junto a la brasa deja otra forma de preparar al perseguidor.",
        "El brasero puede robar un proyectil de fuego que querías dirigir al gatopedro; encendido deja de atraer buscar."),
    "gd23": apoyo([pieza("tinaja_fragil", 7, 7), pieza("caja", 8, 6, botin="nada")],
        "Hierba cerca del asesino amplía la zona que puedes iluminar; una caja cambia el ángulo de persecución y el agua permite apagar tu fuego.",
        "Buscar no atraviesa la caja y el agua junto al brasero puede ocultar otra vez al asesino.", [(4, 4), (5, 4)]),
    "gd24": apoyo([pieza("brasero", 3, 3), pieza("tinaja_fragil", 9, 3)],
        "El brasero tras el tabique sirve de blanco visible para ensayar rebote y buscar; la tinaja añade una llegada de agua al flanco de la brasa.",
        "Buscar puede desviarse hacia el brasero apagado: primero encenderlo es una elección, no un requisito para limpiar."),
}
for _sala in SALAS:
    _sala["apoyos"] = APOYOS[_sala["id"]]


def plano(nombre):
    g = [["#"] * ANCHO for _ in range(ALTO)]
    for y in range(1, 10):
        for x in range(2, 11):
            g[y][x] = "."
    g[10] = list("." * ANCHO)  # antesala, como las plantillas existentes

    def rect(x0, y0, x1, y1, letra="#"):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                g[y][x] = letra

    if nombre == "pilares_bajos":
        rect(3, 5, 4, 6); rect(8, 5, 9, 6)
    elif nombre == "galeria":
        rect(3, 4, 4, 5); rect(8, 4, 9, 5)
    elif nombre in ("isla_central", "dos_rutas"):
        rect(5, 5, 7, 6)
    elif nombre == "pilar_izquierdo":
        rect(3, 5, 4, 6)
    elif nombre == "pilares_laterales":
        rect(3, 5, 4, 6); rect(8, 6, 9, 7)
    elif nombre == "embudo":
        rect(2, 5, 4, 6); rect(8, 5, 10, 6)
    elif nombre == "zigzag":
        rect(2, 4, 5, 5); rect(8, 6, 10, 7)
    elif nombre == "charca_lateral":
        rect(4, 5, 5, 6, "~"); rect(8, 6, 9, 7)
    elif nombre == "tabique_izquierdo":
        rect(3, 4, 5, 5)
    elif nombre == "tabique_derecho":
        rect(7, 4, 9, 5)
    elif nombre == "nichos":
        rect(2, 4, 4, 5); rect(8, 4, 10, 5)
    else:
        raise ValueError(nombre)
    return g


def exportar_sala(s):
    g = plano(s["terreno"])
    a = s["apoyos"]
    for x, y in a["marcas"]:
        assert g[y][x] == ".", (s["id"], "hierba sobre pared")
        g[y][x] = "v"
    lineas = [f"; catalogo {s['id']}", f"; titulo {s['titulo']}", "; tipo combate",
              f"; necesita {s['necesita']}", "; validacion pendiente",
              f"; dificultad {s['dificultad']}", "; entrada s", "; espejo auto",
              f"; pide {s['objetivo']} (intención táctica; ver atlas, no requisito exclusivo)",
              "; resuelto vg.todos_derrotados",
              f";  Kit de revisión: {s['kit']}. {s['pregunta']}",
              f";  Receta sugerida: {s['receta']}", f";  Geometría: {s['razon']}",
              f";  Atajo a contrastar: {s['atajo']}", f";  Criterio: {s['criterio']}"]
    lineas += [f";  Apoyo opcional: {a['uso']}", f";  Coste del apoyo: {a['coste']}"]
    posiciones = []
    lineas_piezas = []
    for i, p in enumerate(s["enemigos"] + s["ventajas"] + a["piezas"]):
        x, y, tipo = p["x"], p["y"], p["tipo"]
        assert g[y][x] in ".v", (s["id"], tipo, x, y, "sobre obstáculo")
        assert (x, y) not in posiciones, (s["id"], "solapamiento", x, y)
        posiciones.append((x, y))
        if tipo in ("W", "A"):
            g[y][x] = tipo
        else:
            ident = "tumba" if tipo == "mamoa" else f"pz{i+1}"
            claves = " ".join(f"{k}={v}" for k, v in p["claves"].items())
            lineas_piezas.append(f"; pieza {ident} {tipo} {x} {y} {claves}".rstrip())
    filas = ["".join(f) for f in g]
    # No se confunde distancia de Manhattan con acceso real: BFS sobre suelo seco.
    vistos = {(6, 10)}
    pendientes = deque(vistos)
    while pendientes:
        x, y = pendientes.popleft()
        for nx, ny in ((x+1, y), (x-1, y), (x, y+1), (x, y-1)):
            if 0 <= nx < ANCHO and 0 <= ny < ALTO and g[ny][nx] not in "#~" and (nx, ny) not in vistos:
                vistos.add((nx, ny)); pendientes.append((nx, ny))
    assert all(c in vistos for c in posiciones), (s["id"], "objetivo inaccesible por seco")
    # La ruta de combate existe con TODOS los apoyos intactos. Una caja,
    # columna o tinaja nunca convierte su uso en requisito para llegar al enemigo.
    solidos = {(p["x"], p["y"]) for p in s["ventajas"] + a["piezas"]
               if p["tipo"] not in ("geoda", "mamoa")}
    libres = {(6, 10)}
    cola = deque(libres)
    while cola:
        x, y = cola.popleft()
        for n in ((x+1, y), (x-1, y), (x, y+1), (x, y-1)):
            if n in vistos and n not in solidos and n not in libres:
                libres.add(n); cola.append(n)
    assert all((p["x"], p["y"]) in libres for p in s["enemigos"]), (s["id"], "un apoyo obliga a abrir paso")
    assert (6, 8) in libres, (s["id"], "premio inaccesible con apoyos intactos")
    for p in s["enemigos"]:
        if "camino" in p["claves"]:
            ruta = [tuple(map(int, punto.split(","))) for punto in p["claves"]["camino"].split("+")]
            for (ax, ay), (bx, by) in zip(ruta, ruta[1:]):
                assert ax == bx or ay == by, (s["id"], "tramo diagonal no previsto")
                for y in range(min(ay, by), max(ay, by) + 1):
                    for x in range(min(ax, bx), max(ax, bx) + 1):
                        assert (x, y) in vistos and 2 <= x <= 10 and 1 <= y <= 9, (s["id"], "ruta fuera de sala o sobre pared")
    # La recompensa nace después de la limpieza, sin cerrojo ni truco de victoria.
    assert (6, 8) not in posiciones
    txt = "\n".join(lineas + filas + lineas_piezas + [
        "; pieza vg vigia 2 1 de=2,1..10,9 flag=$NIVEL.$ID.limpio puesto=si",
        "; pieza premio cofre 6 8 aparece_si=flag.$NIVEL.$ID.limpio abierto=$NIVEL.$ID.cofre da=oro:40",
    ]) + "\n"
    s["filas"] = filas
    s["entrada"] = [6, 10]
    s["sala"] = [2, 1, 10, 9]
    s["cofre"] = [6, 8]
    s["ruta_catalogo"] = f"herramientas/generador_mapas/catalogo/{s['id']}.txt"
    return txt


REVISION = [
    ["Guerrero y arquero", "enemigos/combate_3d.gd", "La pareja persigue o busca ángulo; el arquero de puesto mantiene el tiro.", "Sirven como presión y flanco. Por sí solos no exigen cambiar de glifo. Máximo dos arqueros de puesto; no usan las fichas del coordinador."],
    ["Escudo de madera", "enemigos/escudo_3d.gd", "Protege un cono frontal de 120°. El fuego lo consume; el flanco permite eludirlo.", "Enseña dirección y fuego. No usarlo como prueba de que hace falta pulso o rebote."],
    ["Corazas de barro y brasa", "enemigos/coraza_elemento_3d.gd", "Barro: tierra rompe, agua ablanda, fuego endurece. Brasa: agua rompe, fuego aviva, tierra no sirve.", "Contraste elemental más claro. Cubren todo el cuerpo; no prometer que buscar o disparar por detrás evita la coraza."],
    ["Limo elemental", "enemigos/limo_3d.gd", "Absorbe su elemento, crece y después se cura. El fuego divide a los teñidos de otro elemento.", "Agrupar para agua en área; comprobar cómo las divisiones se incorporan al vigía. El fuego no divide al limo que ya es de fuego."],
    ["Chamán", "enemigos/chaman_3d.gd", "Protege aliados y se retira; el impacto durante el ritual lo cancela.", "Crea prioridad y una ventana para alinear escolta y soporte; su IA puede deshacer la formación inicial."],
    ["Gólem", "enemigos/golem_3d.gd", "Invulnerable armado; se expone tras el mazazo.", "Ritmo y esquiva. La solución de hielo y viento está fuera del kit demo; aquí se usa una sola pareja gólem y arquero."],
    ["Asesino", "enemigos/asesino_sigilo.gd", "Oculto no es apuntable. Fuego o iluminación lo revelan.", "Suelo y pulso pueden ayudar a detectarlo; buscar empieza a ayudar después de revelar, nunca antes."],
    ["Gatopedro", "enemigos/gatopedro_3d.gd", "Huye por tramos y ofrece pausas; no ataca.", "Candidato para buscar y páginas preparadas. Una pareja agresiva añade decisión; perseguirlo solo es un ejercicio de puntería."],
    ["Mouro", "enemigos/mouro_espectro_3d.gd", "Vuelve mientras la mámoa esté abierta. Una tumba sellada o el hundimiento cortan el bucle.", "Objetivo de escenario. Tierra sólida, caja o agua son opciones; debe morir definitivamente antes del premio."],
    ["Santa Compaña", "enemigos/santa_compana_3d.gd", "Fila con trayectoria fija, ventana de bajas conjuntas y reposiciones limitadas.", "El mejor candidato actual para premiar haz o pulso. Matar uno a uno hasta agotar reposiciones sigue siendo posible."],
    ["Verraco", "enemigos/verraco_3d.gd", "Carga, choca con sólidos y pierde placas; el suelo mojado prolonga la embestida.", "Buen ejercicio futuro de bloque y agua. Exige limpieza por señal derrotado, no el vigía común. Queda fuera de este lote para no falsear el premio."],
    ["Canouro", "enemigos/canouro_v2.gd", "Niebla, carrera tangencial y mordisco. Buscar lo ignora con niebla; fuego la disipa.", "Prometedor para revelar y perseguir. No se inventa una pieza canouro en el catálogo: necesita comprobar su vía de aparición."],
    ["Coca y jefes", "enemigos/coca_3d.gd", "La coca se calma y usa pozas; elemental y dragón tienen fases y contratos propios.", "Reservar encuentros dedicados. No tratarlos como bajas de un grupo estándar ni mezclarlos para inflar las propuestas."],
]


def crear_atlas(salas):
    datos = json.dumps(salas, ensure_ascii=False).replace("</", "<\\/")
    revision = "".join(f"<tr><th>{html.escape(n)}</th><td><a href='../{p}'>{html.escape(p)}</a></td><td>{html.escape(h)}</td><td>{html.escape(u)}</td></tr>" for n, p, h, u in REVISION)
    return r'''<!doctype html><html lang="es"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>24 salas de combate con glifos de la demo</title>
<style>
:root{color-scheme:dark;font:16px/1.5 system-ui;background:#111b20;color:#e5e9e4}body{max-width:1450px;margin:auto;padding:28px}h1{font-size:2.4rem;line-height:1.1}h2{margin-top:42px}a{color:#8edaca}p{max-width:1000px}button,select,input{font:inherit;background:#25343b;color:inherit;border:1px solid #536a74;border-radius:7px;padding:8px}nav{display:flex;gap:12px;flex-wrap:wrap;position:sticky;top:0;background:#111b20ed;padding:12px 0;z-index:2}#salas{display:grid;grid-template-columns:repeat(auto-fit,minmax(390px,1fr));gap:22px}.card{background:#1b2a31;border:1px solid #3c5159;border-radius:12px;padding:20px}.card h3{margin:0}.tag{color:#e2c47f}.mapa{display:block;width:100%;max-height:340px;margin:12px 0;background:#10171c;border-radius:7px}small{color:#b4c6cb}table{border-collapse:collapse;width:100%;font-size:14px}td,th{border-bottom:1px solid #3c5159;text-align:left;padding:10px;vertical-align:top}td a{overflow-wrap:anywhere}code{color:#a7e1d3}.nota{border-left:4px solid #e2c47f;padding:8px 18px;background:#233038}details{margin:12px 0}summary{cursor:pointer}label{display:flex;gap:8px;align-items:center}.mini{font-size:13px}.criterio{color:#a7e1d3}@media(max-width:500px){body{padding:14px}#salas{grid-template-columns:1fr}table{display:block;overflow:auto}}
</style>
<h1>24 salas de combate con glifos de la demo</h1>
<p>5 de diciembre de 2026 · Propuestas para playtest · 18 salas para <code>demo</code> y 6 para <code>proto_bosques</code>.</p>
<p>La posición debe cambiar la decisión: alinear un grupo, bloquear un tiro, preparar una retirada, golpear en área o corregir una trayectoria. Cada plano tiene una pregunta, una receta sugerida y un atajo que puede demostrar que el diseño todavía no funciona.</p>
<p class="nota"><b>Dirección revisada:</b> los glifos y los apoyos del escenario ofrecen opciones; no se exige una solución concreta. Una victoria con flechas individuales es válida. El playtest comprueba que las otras opciones se entienden y aportan decisiones, oportunidades o maneras distintas de preparar el encuentro.</p>
<h2>Qué kit se está probando</h2>
<table><tr><th>Kit real</th><th>Sellos</th><th>Glifos efectivos</th><th>Uso en este lote</th></tr><tr><td>demo</td><td>fuego, agua, tierra</td><td>flecha, línea, pulso (<code>raido</code>), suelo</td><td>gd01–gd18</td></tr><tr><td>proto_bosques</td><td>fuego, agua</td><td>flecha, línea, rebote, buscar</td><td>gd19–gd24</td></tr><tr><td>demo_inicio</td><td>fuego</td><td>flecha</td><td>Solo referencia inicial; todavía no permite evaluar diversidad.</td></tr></table>
<p>Fuente vigente: <a href="../magia/lanzador_3d.gd">PROGRESIONES</a> y <a href="../nucleo/repertoire.gd">filtro de demo</a>. <b>Línea horizontal</b> = <code>linea_x</code>, haz; <b>vertical</b> = <code>linea_z</code>, muro o bloque sin flecha. Pulso es <code>raido</code>; <code>pulso</code> en código es crecer y queda fuera. Suelo nace a los pies: fuego/agua dejan trampa de un uso; tierra ralentiza. Buscar necesita un objetivo apuntable en cono y no atraviesa paredes.</p>
<h2>Revisión de los enemigos</h2><table><tr><th>Enemigo</th><th>Código revisado</th><th>Comportamiento actual</th><th>Uso en estas propuestas</th></tr>REVISION</table>
<h2>Planos para el generador</h2>
<p class="nota"><b>Apoyos opcionales añadidos:</b> cada sala incorpora dos objetos con una función táctica concreta y un coste explicado en su ficha. Ninguno está enlazado al premio ni bloquea el único camino al combate. El objetivo es que cada glifo tenga más ocasiones interesantes de uso; puedes combatir ignorando estos apoyos.</p>
<table><tr><th>Apoyo</th><th>Opción que añade</th><th>Coste o decisión</th></tr><tr><td>Braseros alineados y hierba</td><td>Encender un frente con el haz o preparar un borde de fuego junto a suelo.</td><td>Las llamas también molestan al retirarse; el agua puede apagar tu preparación.</td></tr><tr><td>Cajas y columnas</td><td>Completar cobertura con tierra vertical, encauzar una trampa o abrir otro ángulo.</td><td>También tapan tus disparos. Los pulsos retiran columnas y con ello tu refugio; su caída no daña enemigos.</td></tr><tr><td>Geodas y barriles pequeños</td><td>Activar un área con pulso, o transportar una explosión al sitio elegido.</td><td>Consumibles: activarlos fuera de tiempo pierde la ocasión. El barril puede herirte; la geoda no.</td></tr><tr><td>Brasero móvil</td><td>Buscar sigue también braseros apagados que el fuego pueda encender.</td><td>Puede atraer un proyectil destinado a un enemigo; encendido deja de atraerlo.</td></tr><tr><td>Tinaja de agua rompible, nueva</td><td>Cualquier hechizo o explosión la vacía: agua sin daño directo en hasta nueve celdas próximas, por los contratos existentes de suelo, barro, brasa y objetos.</td><td>Se gasta una vez y puede apagar tu propio fuego o mojar un escudo que querías quemar. El derrame no cruza paredes ni sube pisos. Pieza <code>tinaja_fragil</code>, con cerámica azul provisional y agua visible; distinta de la tinaja-fuente del juego.</td></tr></table>
<p>Coordenadas locales <code>(x,y)</code>, origen arriba a la izquierda; x crece al este, y al sur. Retícula de 13 × 11; entrada sur en (6,10), recinto del vigía (2,1)..(10,9). La fila sur es antesala. Todas las piezas están dentro del recinto. Cofre en (6,8), visible tras limpiar. Las variantes reflejadas intercambian x con 12−x, incluidos caminos y áreas; la entrada sur se conserva.</p>
<details><summary>Ver la tinaja nueva con su modelo provisional</summary><p>Cerámica azul y agua visible. Esta imagen se ha renderizado en Godot; el aspecto final puede sustituirse sin cambiar el comportamiento.</p><img src="../output/salas_glifos_demo/tinaja.png" width="480" style="max-width:100%" alt="Tinaja de agua rompible, modelo provisional renderizado en Godot"></details>
<p class="mini">W guerrero · A arquero de puesto · B barro · F limo de fuego con brasa · C chamán · G gólem · S asesino · T gatopedro · M mouro · P compaña · O mámoa · b barril · j jarrón · c caja · L brasero · $ premio · triángulo entrada. u tinaja rompible · D geoda · I columna · R roca. Gris = pared, azul = agua, verde = hierba.</p>
<nav><input id="buscar" placeholder="Buscar título, intención o receta" aria-label="Buscar salas"><select id="kit" aria-label="Filtrar kit"><option value="">Ambos kits</option><option>demo</option><option>proto_bosques</option></select><select id="glifo" aria-label="Filtrar glifo"><option value="">Todos los glifos</option><option>línea horizontal</option><option>línea vertical</option><option>suelo</option><option>pulso</option><option>rebote</option><option>buscar</option></select><label><input id="espejo" type="checkbox">Reflejar este y oeste</label><span id="cuenta"></span></nav>
<div id="salas"></div>
<h2>Reglas de combinación y progresión</h2>
<p><b>Prioridad de primera tanda:</b> gd01, gd04, gd07, gd13, gd19 y gd22. Una por intención. Después probar gd14, gd17, gd18 y gd24 como síntesis. Los identificadores ordenan el catálogo; no prometen un recorrido de dificultad generado.</p>
<p><b>Mapa de anclas:</b> entrada (6,10); preparación (6,8); contacto (5..7,4..5); soporte (4..8,2); flancos (3 o 9,3..5); ventajas (3 o 9,8). Cada ficha fija las posiciones exactas. No trasladar enemigos a una casilla ocupada, agua, columna o antesala; no rotar 90° sin rehacer entradas, caminos y áreas.</p>
<p><b>Combinatoria útil:</b> reflejar el encuentro; desplazar una pareja una casilla por su eje; intercambiar la profundidad del soporte y el flanqueador; alternar caja y jarrón en el ancla de ventaja. Cada cambio modifica una sola variable, conserva acceso seco y se revalida. Las fichas y sus reflejos dan 48 colocaciones concretas; los otros cambios son una pauta de exploración, no salas ya verificadas. No barajar tipos libremente: sustituir un barro por brasa cambia el sello mínimo y un asesino deja de ser un objetivo válido para buscar.</p>
<p><b>Presión:</b> máximo un soporte y un gólem por sala; máximo dos arqueros de puesto. El coordinador limita a dos atacantes genéricos, pero arqueros de puesto, limo, chamán y gólem tienen otra lógica: el presupuesto no se deduce de contar enemigos. No añadir una segunda brasa a una sala de gólem para subir dificultad.</p>
<p><b>Cobertura de un recorrido:</b> incluir control, geometría y área antes del examen final; alternar familias de objetivo, dejar recuperación entre salas de dificultad 4–5 y entregar sus runas antes del encuentro. Las seis de proto no sustituyen a las de demo: ninguno de los dos kits iniciales contiene la unión de todos los glifos. El lote de revisión prueba cada sala por separado.</p>
<h2>Cómo incorporarlas y comprobarlas</h2>
<p>La <a href="../output/salas_glifos_demo/validacion.log">validación de las salas</a> comprueba 48 estampados, lectura de las 24 escenas, kits y rutas reflejadas. La <a href="../output/salas_glifos_demo/tinaja_validacion.log">prueba de la tinaja nueva</a> verifica radio, estado mojado, daño cero, alturas e impactos únicos. <a href="../output/salas_glifos_demo/exportacion.log">Registro de exportación</a>. Estas comprobaciones no sustituyen el playtest de las recetas.</p>
<p>Los TXT <code>gd01…gd24</code> ya usan el formato nativo y se descubren al recargar el catálogo. En Generador → Puzles del catálogo, elegir la ficha por su título y usar su prueba individual. Están en <code>pendiente</code>; no entran en mapas que exijan solo aceptados. <code>necesita</code> declara una vía mínima posible; <code>pide</code> describe la intención. No se falsea necesita para bloquear flecha.</p>
<p>Fuente editable de posiciones: <a href="../herramientas/disenar_salas_glifos_demo.py">disenar_salas_glifos_demo.py</a>. Datos para el generador o herramientas: <a href="../herramientas/generador_mapas/salas_glifos_demo.json">salas_glifos_demo.json</a>. Lote nativo con una sala por nivel: <a href="../herramientas/generador_mapas/lotes/glifos_demo.json">glifos_demo.json</a>. Exportación: <code>godot --headless --path . --script res://herramientas/generar_salas_glifos_demo.gd -- --exportar</code>. Sin <code>--exportar</code> solo comprueba. Los nombres PtGlifos01…24 son nuevos; no cambia los mapas existentes.</p>
<p><b>Prueba de variedad:</b> jugar tres veces ignorando los apoyos y tres aprovechándolos, con el mismo kit y entrada. Registrar qué objeto se reconoció, qué decisión cambió, si el efecto fue legible y si se pudo seguir combatiendo tras gastarlo. Comparar además tiempo, tinta y daño, sin exigir que la alternativa sea siempre superior. Conservar un apoyo si crea una opción comprensible; ajustar si no se ve, no hace lo anunciado, bloquea el combate o resuelve automáticamente toda la sala. Ganar solo con flecha no invalida el encuentro.</p>
<p>La validación automática comprueba formato, acceso seco, posiciones, kit, reflejo, estampado y exportación. No prueba puntería, navegación real, rebotes útiles ni balance. Especialmente gd19–gd21 y gd24 necesitan observar las trayectorias en el juego. La compaña se prueba por ventana y también por agotamiento; el mouro por muerte definitiva. No se usan pasos derrota todos como evidencia de diversidad táctica.</p>
<script>
const salas=DATOS;
const esc=s=>String(s).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const simbolos={W:'W',A:'A',goblin_coraza:'B',limo:'F',chaman:'C',golem:'G',asesino:'S',gatopedro:'T',mouro:'M',compana:'P',mamoa:'O',barril:'b',jarron:'j',caja:'c',brasero:'L',tinaja_fragil:'u',geoda:'D',columna:'I',roca_empujable:'R'};
const terreno={'#':'#56656d','~':'#3c7b9b','.':'#273c40',v:'#485f3c',W:'#273c40',A:'#273c40'};
function render(){const q=document.querySelector('#buscar').value.toLowerCase(),k=document.querySelector('#kit').value,g=document.querySelector('#glifo').value,ref=document.querySelector('#espejo').checked;const visibles=salas.filter(s=>(!k||s.kit===k)&&(!g||s.objetivo.includes(g))&&JSON.stringify(s).toLowerCase().includes(q));document.querySelector('#cuenta').textContent=visibles.length+' salas';document.querySelector('#salas').innerHTML=visibles.map(s=>{let svg='',pos='';for(let y=0;y<11;y++)for(let x=0;x<13;x++){const xx=ref?12-x:x;svg+=`<rect x="${xx*24}" y="${y*24}" width="23" height="23" fill="${terreno[s.filas[y][x]]||'#273c40'}"/>`;}const puntos=[...s.enemigos,...s.ventajas,...s.apoyos.piezas,{tipo:'premio',x:6,y:8,claves:{}},{tipo:'entrada',x:6,y:10,claves:{}}];puntos.forEach(p=>{const x=ref?12-p.x:p.x,color=p.tipo==='premio'?'#f6d487':p.tipo==='entrada'?'#8edaca':s.enemigos.includes(p)?'#ffb4a0':'#b8d5c9',letra=p.tipo==='premio'?'$':p.tipo==='entrada'?'▲':simbolos[p.tipo];svg+=`<text x="${x*24+11}" y="${p.y*24+17}" text-anchor="middle" fill="${color}" font-size="16" font-family="monospace" font-weight="bold">${letra}</text>`;if(p.claves.camino||p.claves.ruta){const pts=(p.claves.camino||p.claves.ruta).split('+').map(v=>{let[a,b]=v.split(',').map(Number);return `${(ref?12-a:a)*24+11},${b*24+11}`}).join(' ');svg+=`<polyline points="${pts}" fill="none" stroke="#e2c47f" stroke-width="2" stroke-dasharray="4 4"/>`;}pos+=`<tr><td>${esc(p.tipo)}</td><td>(${x},${p.y})</td><td>${esc(JSON.stringify(p.claves))}</td></tr>`;});return `<article class="card"><small>${s.id.toUpperCase()} · ${s.kit} · dificultad ${s.dificultad}/5 · pendiente</small><h3>${esc(s.titulo)}</h3><span class="tag">${esc(s.objetivo)}</span><svg class="mapa" viewBox="0 0 312 264" role="img" aria-label="Plano de ${esc(s.titulo)}">${svg}</svg><b>${esc(s.pregunta)}</b><p><code>${esc(s.receta)}</code></p><p>${esc(s.razon)}</p><details open><summary>Apoyos opcionales del escenario</summary><p>${esc(s.apoyos.uso)}</p><p><small>Coste o riesgo: ${esc(s.apoyos.coste)}</small></p></details><details><summary>Atajo que puede invalidar la intención</summary><p>${esc(s.atajo)}</p></details><p class="criterio">Comprobar: ${esc(s.criterio)}</p><details><summary>Coordenadas ${ref?'reflejadas':'base'} y piezas</summary><table><tr><th>Pieza</th><th>x,y</th><th>Parámetros base</th></tr>${pos}</table><small>El camino del dibujo se refleja; los parámetros de esta tabla son los originales del TXT.</small></details><a href="../${s.ruta_catalogo}">Abrir plantilla nativa</a></article>`;}).join('');}
document.querySelectorAll('input,select').forEach(e=>e.addEventListener('input',render));render();
</script></html>'''.replace("REVISION", revision).replace("DATOS", datos)


def crear_resumen_svg(salas):
    """Seis planos prioritarios para comparar de una mirada, sin navegador."""
    partes = ['<svg xmlns="http://www.w3.org/2000/svg" width="1440" height="1060" viewBox="0 0 1440 1060">',
              '<rect width="1440" height="1060" fill="#111b20"/>',
              '<g font-family="Segoe UI, sans-serif" fill="#e5e9e4">',
              '<text x="30" y="44" font-size="28" font-weight="bold">Seis encuentros para empezar el playtest</text>',
              '<text x="30" y="75" font-size="17">24 propuestas en el atlas · coordenadas locales · entrada sur · pendientes de playtest</text>']
    iconos = dict(W="W", A="A", goblin_coraza="B", limo="F", chaman="C", golem="G",
                  asesino="S", gatopedro="T", mouro="M", compana="P", mamoa="O",
                  barril="b", jarron="j", caja="c", brasero="L", tinaja_fragil="u",
                  geoda="D", columna="I", roca_empujable="R")
    for i, indice in enumerate([0, 3, 6, 12, 18, 21]):
        s = salas[indice]
        ox, oy = 24 + (i % 3) * 472, 104 + (i // 3) * 442
        partes.extend([f'<rect x="{ox}" y="{oy}" width="450" height="422" rx="12" fill="#1b2a31" stroke="#3c5159"/>',
                       f'<text x="{ox+16}" y="{oy+27}" font-size="19" font-weight="bold">{s["id"].upper()} · {html.escape(s["titulo"])}</text>',
                       f'<text x="{ox+16}" y="{oy+51}" font-size="16" fill="#e2c47f">{s["objetivo"]} · {s["kit"]}</text>'])
        mx, my, paso = ox+67, oy+77, 24
        for y, fila in enumerate(s["filas"]):
            for x, ch in enumerate(fila):
                color = "#56656d" if ch == "#" else "#3c7b9b" if ch == "~" else "#485f3c" if ch == "v" else "#273c40"
                partes.append(f'<rect x="{mx+x*paso}" y="{my+y*paso}" width="23" height="23" fill="{color}"/>')
        for x in range(13):
            partes.append(f'<text x="{mx+x*paso+11}" y="{my-8}" font-size="11" text-anchor="middle">{x}</text>')
        for y in range(11):
            partes.append(f'<text x="{mx-12}" y="{my+y*paso+16}" font-size="11" text-anchor="middle">{y}</text>')
        for p in s["enemigos"]:
            if p["tipo"] == "compana":
                puntos = " ".join(f"{mx+int(c.split(',')[0])*paso+11},{my+int(c.split(',')[1])*paso+11}" for c in p["claves"]["camino"].split("+"))
                partes.append(f'<polyline points="{puntos}" fill="none" stroke="#e2c47f" stroke-width="2" stroke-dasharray="5 5"/>')
        for p in s["enemigos"] + s["ventajas"] + s["apoyos"]["piezas"] + [pieza("premio", 6, 8), pieza("entrada", 6, 10)]:
            letra = "$" if p["tipo"] == "premio" else "▲" if p["tipo"] == "entrada" else iconos[p["tipo"]]
            color = "#ffb4a0" if p in s["enemigos"] else "#a7e1d3"
            partes.append(f'<text x="{mx+p["x"]*paso+11}" y="{my+p["y"]*paso+17}" text-anchor="middle" font-size="17" font-weight="bold" fill="{color}">{letra}</text>')
        receta_corta = s["receta"].split(";")[0]
        if len(receta_corta) > 46:
            receta_corta = receta_corta[:43] + "…"
        partes.append(f'<text x="{ox+16}" y="{oy+377}" font-size="15">{html.escape(receta_corta)}</text>')
        partes.append(f'<text x="{ox+16}" y="{oy+401}" font-size="14" fill="#b4c6cb">Dificultad {s["dificultad"]}/5 · premio al limpiar · ruta de huida</text>')
    partes.extend(['<text x="30" y="1019" font-size="16">A arquero · W guerrero · B barro · F brasa · T gatopedro · P compaña · c caja · j jarrón · b barril</text>',
                   '<text x="30" y="1045" font-size="16" fill="#e2c47f">u tinaja de agua · D geoda de pulso · I columna · R roca · ayudas opcionales, sin llave del premio</text>', '</g></svg>'])
    return "\n".join(partes)


def main():
    assert len(SALAS) == 24 and len({s['id'] for s in SALAS}) == 24
    for s in SALAS:
        texto = exportar_sala(s)
        (CAT / f"{s['id']}.txt").write_text(texto, encoding="utf-8")
    DATOS.write_text(json.dumps({"version": 2, "fecha": "2026-12-05", "salas": SALAS}, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    lote = dict(lote="glifos_demo", descripcion="24 propuestas de combate, una sala por nivel; pendientes de playtest", comun={}, niveles=[])
    for s in SALAS:
        lote["niveles"].append(dict(nombre="PtGlifos" + s["id"][2:], base="prueba", kit=s["kit"],
            parametros=dict(semilla=1, lado_min=11, lado_max=14, ancho=52, alto=44, n_salas=4),
            colocar=dict(modo="en_orden", puzles=[s["id"]], semilla_ini=1, semillas_max=60),
            post_mapa=["zonas_playtest"], post_escena=[dict(nombre="AtajosPlaytest", tipo="Node", script="res://escenas/atajos_playtest.gd", id="9_atajos")]))
    # La colocación y los retoques del lote existente pertenecen al editor.
    ruta_lote = RAIZ / "herramientas/generador_mapas/lotes/glifos_demo.json"
    if not ruta_lote.exists():
        ruta_lote.write_text(json.dumps(lote, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    ATLAS.write_text(crear_atlas(SALAS), encoding="utf-8")
    ATLAS.with_suffix(".svg").write_text(crear_resumen_svg(SALAS), encoding="utf-8")
    print("24 salas: posiciones sin solapamientos, acceso seco y atlas exportados.")


if __name__ == "__main__":
    main()
