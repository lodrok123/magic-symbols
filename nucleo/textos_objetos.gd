class_name TextosObjetos
extends RefCounted

## B4 (tercera tanda, 2/11): lo que dice la mochila de cada objeto y el libro de cada glifo, en una o dos frases verdaderas.
## DESCRIPCION: id de `nucleo/datos/objetos.tsv` → texto (los ingredientes cuentan qué ETIQUETAS aportan a las recetas de `recetas.tsv`; los consumibles, lo que hace su `efecto`).
## GLIFO: nombre de glifo de `Sigils` (el id, no el nombre que ve la jugadora: ᚷ es `pulso` y se ve «crecer», ᚱ es `raido` y se ve «pulso», ⧖ es `retardo` y se ve «carga») → qué hace, con los
## números de `Sigils.GLIFOS` y del playtest del 30/10 (diario 294). Si cambia un número en `Sigils`, cambia aquí: `prueba_textos_objetos` solo comprueba que no falte ninguno.
## `Objetos.descripcion(id)` lee de aquí y, si falta, de la columna `desc` de la tabla.

const DESCRIPCION: Dictionary = {
	"oro": "La moneda del reino. Sirve para comprar en las tiendas y pagar las mejoras del alquimista.",
	# --- Setas ---
	"seta": "Seta común del bosque. Aporta vitalidad. Si la quemas, la mojas, la hielas o la electrificas, se vuelve otra seta.",
	"seta_asada": "Una seta que pasó por el fuego y huele a brasa. Aporta vitalidad y calor; va en la Brasa embotellada.",
	"seta_humeda": "Una seta empapada de agua. Aporta vitalidad y agua.",
	"seta_helada": "Una seta cubierta de escarcha. Aporta vitalidad y frío; va en el Frasco de frescor.",
	"seta_electrificada": "Una seta que chisporrotea. Aporta vitalidad y electricidad.",
	"esporas": "Esporas que dispersa el viento. Aportan viento a las recetas.",
	"seta_resonante": "Una seta que madura al compás del pulso. Aporta vitalidad y resonancia.",
	"esporas_luminosas": "Esporas que brillan en la oscuridad. Aportan resonancia, viento y tinta; van en el Pigmento Azul de Eco.",
	"seta_cristalizada": "Una seta cristalizada por el frío que tintinea al tocarla. Aporta resonancia y frío.",
	"seta_palida": "Crece donde no llega la luz y es tóxica: no la comas. Aporta toxicidad y algo de vitalidad a las recetas.",
	# --- Flores y plantas ---
	"flor_luna": "Una flor de pétalos pálidos. Aporta vitalidad y tinta.",
	"flor_ardiente": "Sus pétalos arden sin quemarse. Aporta tinta y calor; va en el Pigmento Resina Carmesí.",
	"flor_rocio": "Gotas que no se secan. Aporta tinta y agua; va en el Tónico de tinta.",
	"flor_chispa": "Pica al tocarla. Aporta tinta y electricidad.",
	"flor_escarcha": "Fría y quebradiza. Aporta tinta y frío.",
	"petalos": "Pétalos ligeros como el aire. Aportan tinta y viento.",
	"lavanda": "Huele a calma y calma a las criaturas del bosque. Aporta vitalidad y viento.",
	"baya": "Bayas dulces y rojas. Aportan vitalidad; van en el Trago de savia y en el Antídoto.",
	"helecho": "Hojas frescas. Aportan vitalidad; son la base de la Infusión de brezo.",
	"flor_silvestre": "Crece por todo el prado. Aporta algo de tinta; va en el Tónico de tinta.",
	"alga_cueva": "Un alga atrapada en el hielo de la charca. Aporta agua y vitalidad.",
	"alga_seca": "Quebradiza y salada. Aporta calor y tierra.",
	"alga_cargada": "Zumba dentro del frasco. Aporta electricidad y agua.",
	"musgo_cueva": "Musgo siempre húmedo. Aporta agua, vitalidad y tinta.",
	"helecho_cueva": "Crece junto a la cascada de la cueva. Aporta vitalidad.",
	# --- Raíces ---
	"raiz": "Una raíz retorcida. Aporta tierra y vitalidad.",
	"raiz_cenizas": "Negra y dura, de quemada. Aporta tierra y calor.",
	"raiz_hinchada": "Llena de agua. Aporta tierra y agua.",
	"raiz_magnetica": "Atrae el metal. Aporta tierra y electricidad.",
	"cristal_tierra": "Se forma al golpear una raíz con tierra. Aporta tierra.",
	# --- Materiales del mundo ---
	"resina": "Pegajosa y dorada: sale del tronco al golpearlo. Aporta calor y tinta; va en el Pigmento Resina Carmesí y en la Brasa embotellada.",
	"corteza": "Dura como un escudo pequeño. Aporta protección y tierra; va en el Bálsamo protector.",
	"panal": "El viento lo descuelga de la colmena. Aporta vitalidad y tinta.",
	"pluma": "Cae del nido cuando sopla el viento. Aporta viento y vitalidad.",
	"seda": "Una telaraña helada se recoge entera. Aporta frío y protección.",
	"carbon": "Lo que queda de un seto que ardió. Aporta calor y tierra.",
	"piedra": "Una piedra del camino. Aporta tierra.",
	"mineral_veta": "Un trozo de la veta del pulso. Aporta tierra y resonancia.",
	"esquirla_cristal": "Zumba muy bajito. Aporta resonancia.",
	"basalto": "Roca de lava enfriada. Aporta tierra y calor.",
	"obsidiana": "Lava enfriada de golpe con hielo. Aporta tierra, frío y calor.",
	"polvo_cristal": "El pigmento azul del pulso. Aporta resonancia y tinta; es la base del Pigmento Azul de Eco.",
	"cristal_cargado": "Una esquirla que guarda un rayo. Aporta resonancia y electricidad.",
	"ceniza_geoda": "Lo que deja la geoda al explotar. Aporta resonancia y tierra.",
	# --- Botín de enemigos ---
	"colmillo_goblin": "Amarillento y astillado. Aporta tierra y protección; va en el Bálsamo protector.",
	"jiron_escudo": "Cuero chamuscado de un escudo que ardió. Aporta calor y protección.",
	"pelaje_loberno": "Lo deja un loberno al caer. Aporta frío y protección a las recetas.",
	"garra_canouro": "La deja un canouro al caer. Aporta viento y tierra a las recetas.",
	"baba_limo": "Tiembla sola; una lesma la deja al caer. Aporta agua y toxicidad; va en el Antídoto.",
	"pluma_chaman": "Del tocado del chamán goblin. Aporta viento y toxicidad.",
	"gota_veneno": "Una gota de veneno puro con un aura morada. Aporta toxicidad fuerte a las recetas; no es para beber.",
	"polvo_golem": "Piedra molida que aún pesa. Aporta tierra y protección.",
	# --- Épicos y glifo ---
	"nucleo_eco": "Late dentro como un segundo corazón. Material épico que no se vende: lo pide el alquimista para el Frasco hondo II.",
	"geoda_resonante": "Hueca y cantarina. Material épico: lo pide el alquimista para el Frasco de reserva II.",
	"savia_elemental": "La esencia viva del elemental del bosque, que queda al caer. Material épico.",   # 24/11: antes «Savia del elemental» (se confundía con la savia de Giamonios); su uso está por definir
	"glifo_resonancia": "Del cofre legendario. Al usarlo escribe el glifo ᚱ «pulso» en el libro: suelta un pulso resonante con el elemento del hechizo.",
	# --- Consumibles ---
	"pocion": "Un trago de savia. Cura 40 de vida al beberlo, 1,5 s quieto; un golpe lo interrumpe. Equípalo y usa Q.",
	"pocion_grande": "Un frasco entero de savia. Cura 80 de vida, el doble que el trago, y tarda lo mismo en beberse.",
	"pocion_mayor": "Savia vieja, espesa y oscura. Cura 120 de vida y, al terminar de beberla, regenera 2 por segundo durante 10 s.",
	"tonico_tinta": "Recarga un frasco de tinta vacío. Solo sirve si falta algún frasco.",
	"balsamo_protector": "Absorbe por completo el próximo golpe. Dura 20 s; si nadie te pega, se pierde.",
	"infusion_brezo": "Regenera 3 de vida por segundo durante 12 s. Un golpe no corta el efecto.",
	"antidoto": "Quita el veneno y te protege de él durante 90 s.",
	"frescor": "Quita la quemadura y el agobio del calor, y te protege del calor durante 90 s.",
	"abrigo": "Quita el frío y la lentitud del hielo, y te protege del frío durante 90 s.",
	"savia_aislante": "Quita el aturdimiento del rayo y te protege del rayo y del suelo electrificado durante 90 s.",
	"elixir_filtro": "Te protege del veneno y del rayo durante 60 s. No quita lo que ya tengas: para eso, el antídoto.",
	"elixir_templado": "Te protege del frío y del calor durante 60 s. No quita lo que ya tengas.",
	# --- Pigmentos ---
	"pigmento_carmesi": "Tinta roja: el siguiente hechizo de fuego sale con ×1,5 de daño. Si lanzas otro elemento, la carga se queda.",
	"pigmento_rocio": "Tinta azul clara: el siguiente hechizo de agua sale con ×1,5 de daño. Si lanzas otro elemento, la carga se queda.",
	"pigmento_ocre": "Tinta ocre: el siguiente hechizo de tierra sale con ×1,5 de daño. Si lanzas otro elemento, la carga se queda.",
	"pigmento_escarcha": "Tinta blanca: el siguiente hechizo de hielo sale con ×1,5 de daño. Si lanzas otro elemento, la carga se queda.",
	"pigmento_ambar": "Tinta ámbar: el siguiente hechizo de rayo sale con ×1,5 de daño. Si lanzas otro elemento, la carga se queda.",
	"pigmento_musgo": "Tinta verde: el siguiente hechizo de viento sale con ×1,5 de daño. Si lanzas otro elemento, la carga se queda.",
	"pigmento_eco": "Tinta de pulso: el siguiente hechizo con ᚱ no paga el recargo de tinta del glifo.",
	# --- Lanzables (G lanza el elegido de la rueda) ---
	"bulbo_luz": "Lánzalo con G: ilumina 3 casillas alrededor de donde cae durante 60 s. Para la oscuridad.",
	"bomba_resina": "Lánzala con G: prende lo inflamable de la casilla donde cae y hace 10 de daño. Poco daño y poca área.",
	"bola_helada": "Lánzala con G: hiela el agua de la casilla donde cae, como un hechizo de hielo pequeño. Una plataforma breve.",
	"bomba_humo": "Lánzala con G: los enemigos cerca pierden de vista 4 s. No te olvidan: van a buscarte donde te vieron por última vez.",
	"tarro_baba": "Lánzalo con G: la casilla y sus cuatro vecinas quedan pegajosas 6 s y frenan mucho a quien las pise. También a ti.",
	"cebo_miel": "Lánzalo con G: los lobernos y canouros cercanos van a comérselo durante 8 s. Los goblins no pican.",
	"fruto_chispa": "Lánzalo con G: electrifica el agua donde cae y activa lo que se activa con rayo. Si estás cerca, también te alcanza.",
	# --- Piezas de mejora (11/11): no ocupan hueco y suben su mejora solas ---
	"fragmento_savia": "Un fragmento de savia cristalizada de Giamonios. Al reunir tres, la savia vuelve a fluir y tu vida máxima sube 20 (hasta 200).",
	"fragmento_tintero": "Un trozo del tintero de un escriba, con la veta de tinta aún viva. Al reunir tres, el tintero se recompone y tu tinta máxima sube 20 (hasta 300).",
	"frasco_vacio": "Un frasco de reserva para la tinta. Al cogerlo tienes un frasco más, lleno (hasta 6).",
	"engarce_glifo": "Un engarce para el círculo del libro. Fija los huecos de glifo por página: el mayor entre los del libro y 1 más tus engarces (hasta 6).",
	"hoja_grimorio": "Una hoja para coser al grimorio: una página más (hasta 8).",
	# --- Objetos clave ---
	"llave": "Abre la puerta de la Cueva (C4).",
	"llave_goblin": "La llave del campamento goblin: abre su puerta.",
	"perla": "Objeto de misión: guárdala hasta que alguien la pida.",
	"aletas": "Con ellas puedes nadar.",
	# --- Ropa ---
	"capa": "La capa-caperuza roja del uniforme de Monte Sumicio (ranura exterior). El alquimista puede bordarla con seda helada.",
	"capucha": "La capucha roja de punta caída del uniforme: tapa el pelo y poco más (ranura de cabeza). El alquimista puede forrarla de musgo.",
	"piernas": "Bombachos, polainas y botines del uniforme de Monte Sumicio (ranura de piernas).",
	"tunica": "Túnica de viaje (ranura del medio). El alquimista puede teñirla con resina y jirones.",
	"capa_verde": "La capa corta verde de viaje, la de siempre (ranura exterior). Va con el atuendo de viaje.",
	"capucha_verde": "La capucha verde en punta: tapa el pelo y poco más (ranura de cabeza). Va con el atuendo de viaje.",
	"tunica_lobo": "Chaleco azul cruzado con la banda roja al hombro, el broche de loberno, el cinturón y el faldón, todo de una pieza (ranura del medio). Del atuendo del loberno.",
	"piernas_lobo": "Mallas marrones de montar, ceñidas, con zapatos de hebilla (ranura de piernas). Del atuendo del loberno.",
	# --- Atuendos (Vestuario del menú; Atuendos) ---
	"atuendo_teja": "Túnica cruzada con mangas de lino y pañuelo rojo.",
	"atuendo_aventurera": "Túnica verde de manga corta en el brazo del Resguardo.",
	"atuendo_verde": "Túnica, capa corta y capucha verdes de viaje.",
	"atuendo_sumicio": "El uniforme de Monte Sumicio: capa-caperuza roja de punta caída.",
	"atuendo_lobo": "Chaleco azul cruzado, banda roja con broche de loberno y mallas de montar.",
	"capa_escarcha": "Capa bordada con seda helada: te hace inmune al frío y da 1 de defensa.",
	"tunica_salamandra": "Túnica teñida con resina y jirones: te hace inmune al calor y da 1 de defensa.",
	"capucha_musgo": "Capucha forrada de musgo: filtra las esporas, te hace inmune al veneno y da 1 de defensa.",
}

## Glifos: el id de `Sigils` (GLIFOS, FORM, OPERATOR y GLYPHS). Los números son los de `Sigils.GLIFOS` y el playtest del 30/10.
const GLIFO: Dictionary = {
	"flecha": "Flecha: el hechizo viaja en línea recta. La 1.ª da 2 casillas de alcance y cada una más suma 1 (tope 6) y un empujón hacia arriba.",
	"barrera": "Barrera: el hechizo te rodea y bloquea proyectiles. Cada una multiplica su solidez por 1,5 (tope 3) y, desde la 2.ª, suma 1 s de permanencia.",
	"repeticion": "Repetición: lo que lanzas sale varias veces. Cada una suma una copia (hasta 4 en total).",
	"rebote": "Rebote: al acabar, el proyectil rebota y vuelve a volar. Cada uno suma un rebote y una casilla de vuelo (tope 3).",
	"pulso": "Crecer: el hechizo crece mientras vive (+0,6 m/s, tope 1,8) y cada ᚷ multiplica su tamaño final por 1,30.",
	"permanencia": "Permanencia: lo que sale se queda donde nace o donde para. Cada una suma 2 s (tope 25 s).",
	"raido": "Pulso: al llegar al final de un proyectil, o a intervalos si el hechizo se queda, suelta un pulso con tu elemento. Cada ᚱ suma 4 casillas de alcance (tope 12); con barrera o permanencia cuesta un 25 % más de tinta.",
	"linea": "Línea (antiguo, vale por Haz y Muro): un trazo VERTICAL levanta un muro delante de ti; uno HORIZONTAL, sola con un elemento, es un rayo. Haz o Muro: en una página solo uno; si mezclas los dos, se borran.",
	"haz": "Haz: trazo HORIZONTAL. Sola con un elemento es un rayo (con la tierra, púas) de 2 casillas. Repetirlo no lo alarga: lo hace más fuerte. Haz o Muro: en una página solo uno; si juntas los dos, se borran.",
	"muro": "Muro: trazo VERTICAL. Levanta un muro delante de ti (el de tierra se pisa y para el agua y las flechas; el de agua para proyectiles). La 1.ª ensancha 1 casilla y cada línea siguiente 0,5: un muro de 3 casillas pide 3. Haz o Muro: en una página solo uno; si juntas los dos, se borran.",
	"linea_x": "Haz (línea horizontal): sola con un elemento es un rayo (con la tierra, púas) de 2 casillas. Cada ᛁ de más no lo alarga: lo hace más fuerte. Tras lanzarlo, vuelve a pulsar y MANTÉN la tecla: sigue saliendo y hiere a quien siga dentro. Haz o Muro: en una página solo uno; si juntas los dos, se borran.",
	"linea_z": "Muro (línea vertical): levanta un MURO delante de ti (el de tierra se pisa y para el agua y las flechas; el de agua para proyectiles). La 1.ª ensancha 1 casilla y cada ᛁ siguiente 0,5 casillas: un muro de 3 casillas pide 3. Haz o Muro: en una página solo uno; si juntas los dos, se borran.",
	"altura": "Altura: eleva el hechizo. El 1.º suma 0,30 m de semieje y cada siguiente un 15 % menos que el anterior (decreciente, sin tope): 1 = 1 nivel, 3 = 2 niveles y 6 = 3 niveles.",
	"levitacion": "Levitación: cuenta como altura (ᛏ). Eleva el hechizo: 1 = 1 nivel y 6 = 3 niveles (rendimiento decreciente, sin tope).",
	"perforar": "Perforar: el proyectil atraviesa 1 enemigo más por glifo (tope 3) antes de pararse. Sin flecha, el haz atraviesa hasta esas casillas sólidas o barreras.",
	"retorno": "Retorno: al acabar la ida, el proyectil vuelve y golpea de nuevo. Un segundo ᛃ no suma nada más.",
	"buscar": "Buscar: el proyectil se imanta al enemigo vivo más cercano de su cono. Cada ᚨ abre más el cono: ±60°, ±90° y ±120° (tope 3).",
	"retardo": "Carga: lo que sale tarda 1 s más por glifo en salir (tope 3 s) y a cambio cada uno multiplica su tamaño por 1,69 y su potencia por 1,5.",
	"suelo": "Suelo: el hechizo se planta a tus pies (con posición, en la casilla que señalas) y no viaja. Tierra + suelo + flecha tiende suelo pisable hacia donde apuntas: 2 casillas y 1 más por cada línea; sobre un vacío es un puente. Hielo sobre agua: plataforma que se pisa; hielo en suelo: escarcha que hace patinar a los enemigos pequeños y medianos. Tierra sobre un vacío: plataforma; sobre agua: nada; en suelo: capa que ralentiza. Con cualquier otro elemento es una trampa de un solo uso que explota cuando un enemigo la pisa (a los 20 s sin pisar se va; cada ᛉ la alarga).",
	"posicion": "Posición: el hechizo nace en el punto de suelo que señalas dentro del anillo de alcance.",
	"atraccion": "Atracción: lo que toca es tirado hacia ti si viaja, o hacia el centro si se queda.",
	"espejo": "Espejo: lo que viaja o nace lejos sale también hacia atrás.",
	"amplificar": "Amplificar: duplica el daño del hechizo y sube la intensidad de su efecto.",
}


## La descripción de un objeto; "" si no está en la tabla (entonces `Objetos.descripcion` usa la de objetos.tsv).
static func descripcion(id: String) -> String:
	return String(DESCRIPCION.get(id, ""))


## Qué hace un glifo (por su id de `Sigils`); "" si no se conoce.
static func glifo(nombre: String) -> String:
	return String(GLIFO.get(nombre, ""))
