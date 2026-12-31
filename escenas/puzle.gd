class_name Puzle3D
extends "res://escenas/puzle/puzle_piezas.gd"

## ---------------------------------------------------------------------------------------------------------------------
## ESTRUCTURA DEL ARCHIVO (21/12/2026): este script se partió en una cadena de herencia, sin cambiar nada de lo que hace.
## Cada capa extiende la anterior; este archivo es la última y conserva el `class_name Puzle3D`, la documentación de arriba,
## el ciclo de vida del nodo (`_ready`, `iniciar`, `al_reaparecer`, `_process`) y la API pública que se consulta desde fuera.
##   escenas/puzle/puzle_datos.gd    señal, tablas (SENALES, CONDICIONES, ACCIONES, CLAVES…), constantes, estado, Pieza
##   escenas/puzle/puzle_bancal.gd   BancalPuzle
##   escenas/puzle/puzle_clases.gd   PuertaPuzle, VigiaPuzle, CerrojoPuzle, CofrePuzle
##   escenas/puzle/puzle_lector.gd   lector estático del texto (parsear, _leer_*, _valor, _resolver…)
##   escenas/puzle/puzle_reglas.gd   consultas y avisos, circuitos, conexiones, condiciones y acciones (_ejecutar)
##   escenas/puzle/puzle_piezas.gd   creación de las piezas (_crear y lo que monta)
## Las constantes y funciones estáticas heredadas se leen por el nombre de clase (`Puzle3D.CLAVES`). OJO: `get_script_constant_map()`,
## `get_script_method_list()` y `source_code` de ESTE script solo devuelven lo suyo, no lo heredado: recorre `get_base_script()`.
## ---------------------------------------------------------------------------------------------------------------------

## PUZLES DECLARADOS EN EL MAPA (Fase 12.3, 16/10, Juego). Un nivel describe sus puzles en las líneas «;» de su `mapas/<Nivel>.txt`,
## sin código: `HorneadorNivel.leer_mapa` ya las ignora (solo lee `azar_suelo` y `giro`), igual que `TerraFina3D.leer_alturas` relee las suyas.
##
## CÓMO SE ENGANCHA: como nodo hijo de la escena del nivel (nombre «Reglas», como TerraFina3D) o, si el nivel ya tiene sus reglas,
## como segundo hijo («Puzles»). `_ready` espera un fotograma (la maqueta ya está montada: simulación de agua, tinaja, jugador) y
## llama a `iniciar(get_parent())`. Un nodo de reglas propio (el laboratorio) puede crearlo con `Puzle3D.new()` y llamar él a `iniciar`.
## Lee el nivel de `mundo.nivel`; si no lo tiene, `iniciar(mundo, "NombreDelMapa")`.
##
## ---------------------------------------------------------------------------------------------------------------------
##  GRAMÁTICA  (una instrucción por línea; las que no empiezan por «pieza» ni «puzle» son comentarios)
## ---------------------------------------------------------------------------------------------------------------------
##   ; pieza <id> <tipo> <x> <y> [clave=valor …]
##   ; puzle <nombre> cuando=<id>[.<señal>] [si=<expresión: ver CONDICIONES>] hace=<id>.<acción>[(args)] [y=<id>.<acción>[(args)] …]
##
## <id> y <nombre>: letras, cifras y «_» (sin espacios ni puntos), únicos en el archivo. <x> <y>: casilla del mapa (columna, fila).
## Los valores no llevan espacios. Lista de casillas: `x,y` o un rectángulo `x0,y0..x1,y1`, y varios unidos con `+`
## (`celdas=4,10..4,12+1,12..2,12`). Booleanos: si | no (también true/false, 1/0).
##
## PIEZAS (tipo → claves, entre paréntesis el valor por defecto) y qué clase de `objetos/` es:
##   baba       seca=si|no (no)                                                     MaterialPuzle: calor seca (4 -> 3 sólido + 1 vapor), tierra rompe. No solidifica con ocupantes. Señales seca/rota/cambio; condiciones seca/rota.
##   condensador agua=<u³> (8) capacidad=<u³> (6)                                   MaterialPuzle: calor evapora de su reserva, frío llena receptor sin consumir sobrante. Señales lleno/cambio; condición lleno.
##   liquidos   agua=<u³> (1) aceite=<u³> (1) salmuera=<u³> (1)                     MaterialPuzle: agua añade (capacidad 8); viento extrae 1 por arriba hacia recipientes conservados. Señales separado/cambio; condición separado (aceite recogido >= 1).
##   coca       pozas=<lista> (obligatoria)  bajio=<casilla> (la propia x,y)  vida=<n> (150)  huecos=<lista> (ninguno: casillas de agua del suelo por donde da el coletazo; tapadas, se hace daño)   Coca3D (27/11, prototipo de primitivas): serpiente de agua; emerge por las `pozas` libres (agua sin sólido encima), echa un chorro
##              con aviso y, si todas se tapan, sale por el `bajio` y queda varada: con la runa encendida recibe daño de todo. No muere: a vida 0 se calma. Señales `calmada`, `emerge`, `chorro`, `varada`
##   logica     modo=y|o|no|reloj|orden (y)  entradas=<cond>+<cond>+… (obligatoria: condiciones como las de si=, unidas con «+»)  minimo=<n>  memoria=si  flag=<flag>  dura=<s> (5, reloj)
##              demora=<s> (y/o/no)   16/12 · Logica3D (objetos/logica_3d.gd, fase 1 de docs/PRINCIPIOS_PUZLES_2026-12-16.md): combina las entradas EN CONTINUO y avisa con
##              `activado`/`desactivado` (y `fallo`, `avance` en orden); condiciones `activo`/`inactivo`; acción `reiniciar`. Sustituye a las Y escritas con dos reglas espejo.
##              Aún sin aspecto propio (lo decide Pablo); con modo=y el surco de cada entrada llega a su cerrojo como antes. No bloquea su casilla.
##   pulsador   modo=magia|agua|presencia|palanca (magia; 16/12: palanca = detonador que se acciona con E, no con hechizos)  rearme=<s> (0)  modelo=cueva          Pulsador3D: botón, pulsador de agua o placa (modelo=cueva: la placa de piedra de la Cueva)
##              25/12: `balanza=si` con `bandeja=` de dos casillas la dibuja como una balanza de dos platos (la cuenta y la señal, las de la placa de peso).
##              26/11 `pista=tierra+barrera`: escribe bajo su rótulo el hechizo que pide (sellos y glifos del libro unidos con «+»)
##              8/12 `pisada=si` (placa de presencia): solo la PISADA la pulsa; la tierra encima (escalón, tramo, bloque) y lo que pesa NO. Evita dejar un escalón en la placa para sujetar una reja
##   compuerta  abierta (no)  abre_con=fuego|agua|hielo|rayo|explosion  cierra_con=…  estrecha (si)  vertical (sola)  caudal=<u³/s>  tarda=<s>   Compuerta3D
##                                                                                   `vertical` es solo el DIBUJO de la losa (si no se da, se orienta sola); el agua pasa por los lados de la casilla que dan a cauce/agua.
##                                                                                   `caudal` o `tarda` (26/11): al abrirse se abre ENTERA y el agua que sale de su casilla se limita a ese caudal, o al volumen del lado
##                                                                                   alto / `tarda` s: el vaciado no baja de ese tiempo (cota mínima: una sala ancha ya tarda más sola; ver compuerta_3d.gd y AguaSim3D.limitar_paso)
##              26/11 `modelo=muro`: se dibuja como el muro de sillares del muro agrietado y al abrirse salta en pedazos (la presa que rompe un barril)
##   nivel      objetivo=<u> (0.45)  banda=<u> (0)  invertido (no)                    NivelAgua3D: lee la profundidad de su casilla
##   molino     umbral=<u/s> (0.3)  vertical (si)  hechizo (si)                       Molino3D: gira a ω ∝ corriente en su plano (tope 3 rad/s), con inercia, y se baja al fondo de su casilla (foso, canal, río). `umbral` = corriente que da `girando`. `hechizo=no`: el golpe de agua solo la empuja un instante y NO cuenta para `girando` (solo lo mueve el agua del cauce)
##   barril     tam=normal|pequeno (normal)                                           Barril3D. `tam=pequeno`: barril de 0,55 u que la jugadora coge y lanza (radio 1,6, mecha 2,4 s)
##   tinaja_fragil                                                                  Apoyo de un uso: cualquier hechizo o explosión libera agua sin daño directo en hasta nueve celdas próximas. Moja, ablanda barro y rompe brasa por los contratos existentes. No es la tinaja-fuente `u`. 22/12: `vierte=n|e|s|o` + `volumen=<u³>`: tinaja grande, su agua cae en la casilla de ese lado. 23/12: con `modelo=cuba`, una cuba de duelas llena que vuelca hacia ese lado
##   nexo                                                                            NexoRayo3D (pila que conduce mojada)
##   puerta     modelo=llave (losa)                                                  losa que bloquea su casilla hasta abrirse (PuertaPuzle). `modelo=llave`: el marco
##                                                                                   de piedra y la hoja con herrajes (arte/piezas/puerta_llave_*), girados con la pared
##              8/12 `atasca=si`: al cerrarse, si hay TIERRA en su casilla (escalón, tramo de tierra + suelo + flecha, bloque, roca) NO acaba de cerrar: asoma `ALTO_ATASCO` u y se queda encajada en la cuña,
##              con la casilla libre, hasta que la tierra caduca (entonces cierra; no sobre alguien). Condición `atascada`; señales `atascada` / `desatascada`. `abrir` la suelta
##   emisor                                                                          EmisorRayo3D: la fuente eléctrica (letra «e»)
##   cuenca     celdas=<lista> (la propia x,y)  nivel=<u> (no llena)  fijo=<u>|si  bordes (no)   abre casillas c o canal al agua; `nivel` las llena a esa
##                                                                                   profundidad; `fijo=<u>` mantiene ese nivel (un desagüe);
##                                                                                   `fijo=si` lo mantiene en `nivel`
##              31/12 `lleno_si=<expr>` + `lleno=<u>`: si la expresión se cumple AL MONTAR (la flag de un pozo ya llenado), nace llena a `lleno` u (cuenta lo que rebosa: el nivel se asienta por debajo) y los
##              `puente_tablas` que flotan en ella nacen a su altura
##              26/11 `fondo=<u>`: sube el fondo de la simulación (no el dibujo): abierta a otra cuenca de fondo normal, se le vacía ENTERA (la presa)
##              2/12 `estable=si` (+ `tau=<s>`, 0.4): VASO ESTABLE (AguaSim3D.vaso_estable): el recipiente de la cuenca (sus paredes/bordes y su rebose) mantiene el nivel PLANO: sube al instante al echarle
##              agua (sin esperar a que se reparta; el tiempo de llenado deja de crecer con el ancho). `tau` = lo deprisa que sigue la mezcla. No vale con `fijo`. Apagado por defecto; ver AguaSim3D.
##   manantial  caudal=<u³/s> (0.5)  volumen=<u³> (0 = infinito)  rampa (si)  inicia (si)  celdas=<lista>
##              En x,y echa agua. `rampa=si`: arranque suave de ReaccionesAgua3D.ARRANQUE_CAUCE (abre también las `celdas`; x,y va la primera);
##              `rampa=no`: echa el caudal de golpe. `inicia=no`: espera a la acción `abrir_cauce`. `sin_piedra=si` (24/10): no dibuja la pieza de canal de ruinas de
##              sus `celdas` (el agua corre igual por el canal, a ras de suelo: la cascada de la Cueva, sin «puente»)
##   tinaja     canal=<lista>                                                         la tinaja de la MAQUETA (letra «u»), solo se enlaza por casilla;
##                                                                                   `canal` es el cauce que llena (la primera casilla recibe el agua)
##   totem                                                                           el tótem de la MAQUETA (letra «i»), enlazado por casilla
##   decorado   modelo=<pieza> (obligatoria)  giro=<grados> (0)  escala=<x> (1)         24/10: una pieza de ADORNO sin mecánica en su casilla (geoda_resonante, estalagmita_resonante…). No bloquea. 13/12: `solido=si` = la jugadora choca con el contorno de su modelo (solo ella: ver `_cuerpo_jugadora`); también vale en `contador`.
##              22/12: `bajo=si` = murete (no se cruza a pie, los hechizos pasan por encima); `pretil=si` = al revés: para también los hechizos, y solo lo sobrevuela lo que se LANZA (jarrones, barril pequeño).
##              dx=<casillas> dz=<casillas> (0)  24/11: la corre desde el centro de su casilla (las rocas de pared de LostCave van medio fuera del suelo, sobre la oscuridad)
##              27/10: también estalagmitas_a|b, cueva_pared_baja, boca_cueva, llave_pequena, bloque_enlace, roca_musgosa, raices_musgo, rocas_salpicadura, helechos_cueva, musgo_colgante
##   rostro     lado=n (n; solo vale n) escala=<x> (1) agua=si|no (si) dx=<casillas> (0)   10/12: el ROSTRO DORMIDO de Giamonios (objetos/rostro_giamonios_3d.gd): el modelo metido en la pared del norte, con su chorro de agua y su pila, vetas de savia en la barba y sus luces.
##              x,y = la casilla de SUELO pegada a la pared, bajo el rostro (la pila cae 2,45 u por delante de la pared); `dx` lo corre de lado (con una sala de ancho par, `dx=0.5` lo centra en la arista entre dos casillas). Sólido: el bloque del rostro y la pila (como en el laboratorio)
##   vena       largo=<casillas> (4)  dir=e|o|n|s (e)  llena=si|no (no)   10/12: el CANAL DE SAVIA de la sala de la vena recta (objetos/vena_savia_3d.gd): una tira de piedra con un surco, a ras de suelo (se pisa, sin colisión),
##              que empieza en x,y y corre `largo` casillas hacia `dir`. Seca: surco oscuro. Acción `llenar`: la savia roja corre por él de su principio a su final en ~1,2 s y se queda encendida con un latido lento.
##              Señal `llena` (al llegar) · condiciones `llena` | `seca`. `llena=si`: nace llena. Solo `dir=e` está mirada a fondo.
##   tintero    vena=<id de la vena>  glifo=<id del libro>  abierto=<flag>   10/12: el TINTERO DE SAVIA (objetos/tintero_savia_3d.gd): una pila de piedra con el frente tallado, sólida, en x,y (al final de la vena). Con E (o la acción `usar`)
##              pide a su `vena` que se llene; cuando llega, el tintero se llena (la superficie se pone roja) y da `glifo` con la MISMA ceremonia que un cofre con `glifo=` (CeremoniaCofre3D, sin cofre). Una sola vez:
##              `abierto` se pone al acabar y, si ya está puesta al montar, nace lleno. Señal `escrito` · condición `escrito` · acción `usar`.
##   muestrario pack=ss|lc|kit (ss)  grupo=<nombre> ("" = todo el pack)  ancho=<casillas> (12)  alto=<casillas> (8)  luz=si|no (sí en `lc` y `kit`, no en `ss`: una rejilla de luces blancas sin sombra para ver las piezas en la cueva)  celdas=<x0,y0..x1,y1> (el rectángulo: la maqueta no pone decorado automático ni hierba dentro)       27/11 (revisión de assets): SALA MUESTRARIO de las piezas de un pack, a escala del juego, en
##              filas por categoría y con el id de cada una en un rótulo que mira a la cámara (objetos/muestrario_piezas_3d.gd: packs y grupos). x,y = esquina de arriba a la izquierda del rectángulo
##              (casillas de SUELO); `alto` ha de bastar (si no, avisa con lo que pide). Las pieza del pack se ponen como un `decorado` (con `ss_*` también valen en `decorado modelo=`). No añade mecánica
##   brasero    modelo=cueva (24/10): el modelo `brasero_cueva` en vez del del Bosque (mismo reactivo; `Reactivo3D.cambiar_visual`)
##   brasero    rele=<id> espera=<s> (1.5) dura=<s> (6)  luz=<x> (1)               el brasero de la MAQUETA (letra «T»), enlazado por casilla. Sin claves es
##                                                                                   el de siempre. Con `rele` (el id de OTRO brasero), al encenderse enciende a ése
##                                                                                   `espera` s después y él se apaga a los `dura` s; `dura` sin `rele` = se apaga solo.
##                                                                                   `luz=<x>` (24/10): la llama alumbra x veces más (en la Cueva, `luz=2.2`). Un pulso de FUEGO lo enciende
##                                                                                   `encendido=si` (26/11): nace ardiendo (alumbra una sala que no es de fuego)
##   brasero    ruta=<lista de casillas> vel=<u/s> (2,5)   28/11: «el farol que no para»: va de su casilla por la `ruta` y vuelve, sin parar, a `vel` u/s (Reactivo3D.configurar_vaiven). La flecha va a 4 u/s: un farol que cruza más rápido se le escapa en línea recta y solo `busca` lo alcanza. Sin `ruta` es el de siempre
##   seto       mojable (no)                                                         el seto de la MAQUETA (letra «z»), enlazado por casilla. `mojable=si`: el agua lo
##                                                                                   moja y no prende en Reactivo3D.T_MOJADO s (el cortafuegos)
##              rebrota=<grupo>  ventana=<s> (1)   7/12: raíces que rebrotan (no se pasan la llama; solo se consumen si TODO el grupo arde «a la vez»). 10/12: `ventana` = cuántos segundos de diferencia valen
##              por «a la vez» (defecto Reactivo3D.REBROTE_VENTANA = 1 s; la sala de la vena recta pide 3 para el haz sostenido). Se escribe en cada raíz del grupo
##   contador   de=<lista de casillas>  minimo=<n> (todos)                           ContadorReactivos3D: cuenta lo que arde (`is_lit`) en esas casillas (braseros,
##                                                                                   fogatas, setos…); rótulo «ENCENDIDAS n/m» sobre su casilla
##              24/11: se ve como el TÓTEM de piedra del pack Lost Cave con un símbolo por reactivo, que se enciende en naranja al arder (sin el pack, o con
##              `modelo=placa`, la placa con gemas y el rótulo «ENCENDIDAS n/m» de antes)
##   cuerda     sostiene=<id>                                                        Cuerda3D: arde 1 s y se rompe; lo que sostiene (una compuerta o un puente) cae
##   vigia      de=<lista de casillas> (obligatoria)  flag=<nombre>  puesto=si (no, 27/10: sus arqueros son DE PUESTO, Combate3D.fijo: baten desde donde nacen sin perseguir)  carga=si (no, 8/12: al pisar `de` la jugadora, todos la ven a la vez y van a por ella, salvo los arqueros de puesto)  sale=no (de serie sí, 11/12, MS-341: al llegar la jugadora a la puerta sus enemigos salen hasta donde se les ve, se plantan un momento y pelean; `no` para emboscadas; los jefes no salen nunca)  relevo=<flag> (28/12: sus enemigos son el medio para resolver la sala. Hasta que la flag esté puesta no se da por limpia: la carga se rearma cuando ella sale de `de` y vuelven a su sitio, y si mueren todos llegan otros iguales y sin premio a los 4 s, sin ella delante; con la flag, ya no hay más y al montar se retiran)
##                              VigiaPuzle (C3): vigila a los Combate3D cuya casilla de PARTIDA (`casa`) está en `de`
##              (un rectángulo `x0,y0..x1,y1` es "la zona"). Cuando han caído todos (muertos o hundidos) emite `todos_derrotados` y, si hay
##              `flag`, la pone. Mientras no haya encontrado ninguno no se da por cumplido (una lista que no casa con nadie avisa)
##              6/11 (bloque A2): `debil=<elemento>` y `resiste=<elemento>` fijan la debilidad / resistencia de esos enemigos (sin ellas, los de fuera del Bosque no tienen ninguna:
##              `Combate3D.DEBILIDAD_GOBLIN_POR_NIVEL`). Ej.: `; pieza g vigia 0 0 de=12,8 debil=rayo resiste=agua`
##   cerrojo    celdas=<lista> (obligatoria)  sala=<lista>  hasta=<flag>             CerrojoPuzle (C3): puertas de sala (PuertaPuzle, una por casilla de `celdas`). Nacen
##              ABIERTAS; se cierran cuando el jugador pisa una casilla de `sala` (y no está en la puerta). Se abren con la acción `abrir`
##              y ya no vuelven a cerrarse. `hasta=<flag>`: con esa flag puesta (al montar o después) ni se cierra ni se queda cerrado.
##              Sin `sala` solo cierra la acción `cerrar`. El rectángulo de `sala` NO debe incluir las `celdas` de las puertas
##   lava       celdas=<lista> (la propia x,y)  vuelve=<s> (0)                       Lava3D (bloque 3 EoW): charco de lava que no se pisa y prende lo de al
##              lado; agua o hielo lo ENFRÍAN en roca (la casilla y sus 4 vecinas). `vuelve` > 0: la roca vuelve a ser lava a los `vuelve` s. El agua cuenta aunque sea la
##              flecha de agua REAL (la que se para en el borde de la lava y deja agua en la orilla de la simulación): `Lava3D.CADA_AGUA`
##              20/11: si la lava VUELVE con un `bloque`/`roca_empujable` encima, el bloque se HUNDE (desaparece entre vapor) y reaparece en su casilla del mapa a los 1,2 s (BloqueEmpujable3D.hundirse_en_lava). Un bloque que ya está sobre una placa fuera de la lava no se hunde. Ej. (Q15 de PuzlesAgua):
##              `; pieza lv lava 21 28 celdas=21,28..22,28 vuelve=22` · `; pieza r roca_empujable 19 28 tam=pequena` · `; pieza pe pulsador 23 28 modo=presencia peso=1`. Acción `enfriar` (como una flecha de agua en la casilla x,y de la pieza)
##   seta       variante=roja|azul|marron (la que toque por casilla)  rebrota=<s> (0)  madura=si (no)   Recolectable3D (la Cueva): setas que se cogen con E y dan
##              un ingrediente; un elemento lanzado antes las transforma (Objetos.PLANTAS). Sin variante se intercalan por casilla.
##              `madura=si` (24/10): un PULSO que la toca la hace brillar y la MADURA a `seta_resonante` (si aún no la había transformado un elemento)
##   rebusca    bioma=bosque|ruinas|cueva|pantano (bosque)  rebrota=<s> (0)  coge_si=<expr>   10/12: el MONTÓN DE REBUSCA (Recolectable3D): no da un objeto fijo, sino una tirada entre los objetos del `loot_<bioma>_suelo` que no tienen planta
##              propia (esquirla, mineral, seda, pluma…; `RecolectablesAzar.restos_suelo(bioma)`), con cantidad min..max. Tira al montarse y otra vez al rebrotar (el objeto se conoce antes de cogerlo).
##              No se transforma con elementos. Lo sortea `zona_recolectables` en bosque y ruinas; a mano: `; pieza <id> rebusca <x> <y> bioma=ruinas`
##   zona_recolectables   sitios=<lista de casillas> bioma=bosque|ruinas|cueva  min=<n> max=<n>  rebrota=<s> (0)     1/12: recolectables AL AZAR. NO es una planta: lleva los SITIOS CANDIDATOS (la x,y es uno de ellos) y,
##              AL MONTAR el nivel (cada carga), sortea con azar de verdad entre `min` y `max` sitios y qué planta del bioma va en cada uno (tabla y reglas en mundo/recolectables_azar.gd; con
##              `RecolectablesAzar.semilla_forzada` >= 0, siempre el mismo reparto: las pruebas). Cada elegido es un Recolectable3D normal llamado `rec_azar_N`: NO es una pieza del mapa (sin id
##              estable, no se enlaza en reglas, no guarda nada). Lo repartido: `reparto_azar()`
##   alga, basalto   coge_si=<expresión de si=>  rebrota=<s> (0)                         Recolectable3D con CONDICIÓN (docs/MATERIALES_CUEVA.md): solo se ve y se coge mientras se cumple
##              `coge_si` (alga: casilla(x,y).helada · basalto: casilla(x,y).roca). Si la condición se pierde, desaparece; si vuelve, reaparece (salvo si ya se cogió)
##   muro       golpes=<n> (2)                                                       MuroAgrietado3D (bloque 2 EoW): bloque de piedra que tapa su casilla;
##              lo rompen `golpes` impactos de tierra o una explosión (barril). Se deshace por celdas y libera la casilla
##              20/11 (F14) `termica=si` `calor=<s>` (8): ROCA TÉRMICA. Los golpes y las explosiones no la rompen: el fuego la pone al rojo `calor` s (emisión rojo-naranja, nunca amarillo; cada fuego renueva el calor) y el agua mientras sigue
##              caliente la parte de golpe (vapor). Fría, el agua no le hace nada. Señales `calienta`, `se_enfria` (además de `roto`); condiciones `caliente`|`fria`; acción `calentar` (como un hechizo de fuego). Ej.: `; pieza m muro 10 27 termica=si`
##   vagoneta   rieles=<lista> (obligatoria)  sentido=n|e|s|o                    Vagoneta3D (24/11): una vagoneta que solo pisa su VÍA (`rieles`, la casilla de la pieza incluida; la vía se dibuja sola).
##              A MANO se empuja como el bloque de piedra (pesa 3 en las placas). Con la acción `rodar` RUEDA sola hacia `sentido`, sigue las curvas y las agujas, y al chocar contra un
##              MURO agrietado lo rompe. Señales `movido`, `choca`, `reaparece`; condiciones `quieto`|`en_marcha`. Si se queda en medio sin poder moverse, vuelve a su casilla
##   aguja      a=n|e|s|o  b=n|e|s|o  tronco=n|e|s|o (el opuesto de a)            Aguja3D (24/11): el desvío de una vía en Y. Nace puesta en el ramal `a`; E a su lado (la palanca es el detonador del pack) o la acción
##              `cambiar` la pasa al otro (flecha y color). La vagoneta que llega por el tronco sigue el ramal puesto. Señal `cambia`; condiciones `en_a`|`en_b`. No bloquea
##   bloque     material=piedra|hielo (piedra)                                      BloqueEmpujable3D (27/10, docs/EMPUJAR_BLOQUES.md): bloque que la jugadora EMPUJA andando contra él (0,35 s apretando) o que el VIENTO se lleva. Bloquea
##              su casilla (jugadora, enemigos, flechas), pesa (pisa las placas) y no se guarda: al recargar vuelve a su casilla. `piedra`: una casilla por empujón (0,45 s); sobre el HUECO de una
##              veta (`enlaces=`) lo TIENDE y el pulso cruza. `hielo`: un empujón y resbala hasta que la siguiente casilla no esté libre (pared, otro bloque, una barrera de tierra, un enemigo).
##              Si queda atascado sin remedio (sin ningún movimiento posible y sin servir de nada) se deshace a los 3 s y vuelve a formarse en su casilla del mapa.
##              Señales `movido` (al acabar cada movimiento completo; la casilla) y `reaparece`; condiciones `quieto`|`en_marcha`. Usa una `placa` (pulsador modo=presencia) para saber si está encima
##   roca_empujable  tam=mediana|pequena (mediana)  variante=musgo|neutra|magma (la del bioma)  forma=<n> (1 mediana, 0 pequeña)     BloqueEmpujable3D con material `roca` (5/11/2026, docs/ROCAS_EMPUJABLES_2026-11-05.md): una
##              25/12: `aspecto=carro` la dibuja como un carro de tablones (grande el de peso 2); `atascado=si` la hunde en el barro: no se mueve nunca y al empujarla patina.
##              roca estilizada que se EMPUJA igual que el `bloque` de piedra (mismo clip, mismo tacto, una casilla por empujón, no tiende vetas) pero pesa lo suyo: mediana 2, pequeña 1 (bloque de
##              piedra 3). Modelo `roca_est[_musgo|_magma]_<forma>` (mediana) o `piedra_est[…]_<forma>` (pequeña); `forma` fuera del tamaño pedido = el de por defecto. Mismas señales y condiciones que `bloque`.
##              Las rocas GRANDES (roca_est_0 y 4) siguen siendo muro: no se piden aquí. Una placa `pulsador modo=presencia peso=<n>` solo se pisa con ≥ n de peso encima (la jugadora no cuenta)
##   cofre      cera=<dosis de fuego sostenido> con abierto=<flag> guarda la fusión en <flag>.cera. Tras abrir se lee papel=<texto> con titulo=<texto> y lectura=<flag>.
##   cofre      aparece_si=<expresión de si=> (siempre)  abierto=<flag>  modelo=legendario|epico|raro   CofrePuzle (C3): un Cofre3D (arte/piezas/cofre.tscn; `modelo=raro` = cofre_raro.tscn, apertura de pestillo, sin columna de luz ni ceremonia) en x,y. Con `abierto` ya puesta al
##              montar nace ABIERTO; si no, oculto hasta que `aparece_si` se cumpla (se reevalúa cada 0,2 s y al cambiar cualquier flag) y
##              entonces APARECE cerrado (con efecto; si ya se cumplía al montar, sin efecto). El jugador lo abre con E a ≤ 2,7 u; al acabar
##              de abrirse pone la flag `abierto`. 22/12: `fragil=si` = una explosión que lo alcance cerrado lo revienta y se pierde el premio (condición y señal `roto`). Sin `aparece_si` nace cerrado
##   cristal    cada=<s> (3)  alcance=<casillas> (12)                                CristalPulso3D (el pulso resonante, PLAN_PULSO_RESONANTE §4): EMISOR. Late (suelta un Pulso3D desde su
##              casilla) cada `cada` s (0 = solo al golpearlo) y cuando le da un hechizo (el pulso lleva su elemento). Modelo `cristal_resonante`. Bloquea su casilla
##   guardian   en=<lista> (obligatoria)  cada=<s> (0)  elemento=fuego|… (fuego)  cerca=<casillas> (0)  roto=si (no)   GuardianBarrera3D (28/10, Gruta Batida): un tótem que levanta
##              LA BARRERA (la receta elemento + ᛜ de la jugadora) en cada casilla de `en` (sus marcas, a cualquier distancia: tras una reja, al otro lado del agua). `cada` > 0: late solo
##              (con `cerca` > 0, solo con la jugadora a esas casillas o menos); `cada` = 0: dormido, lo despierta un hechizo (y la barrera lleva su elemento). `roto=si`: caído, no hace nada
##              ni bloquea (el sitio de la barrera de la jugadora). Señal `levanta`; acción `levantar`. Bloquea su casilla
##   puente     celdas=<lista> (la propia x,y)                                       PuenteReactivo3D (28/10): losas rúnicas plegadas bajo el agua de `celdas`; con la acción `tender` (o la `cuerda`
##              que lo sostiene, al quemarse) suben una a una y cada casilla se vuelve un puente que se pisa. Señal `tendido`; condición `tendido`|`plegado`
##              23/11: `estilo=losas|raices|zarcillos` (losas). `raices` = PuenteRaices3D (PUENTE DE RAÍCES, fase 1 con modelos provisionales): cada casilla es un tramo de raíces trenzadas que crece sobre el
##              agua DESDE LA PRIMERA de `celdas` (la pegada al tocón; el orden de la lista importa: «a,b..c,d» va siempre de menor a mayor, para el otro sentido usa «+»: `celdas=5,6+5,5+5,4`) hacia fuera, con el mismo escalonado que las losas y un frente verde que revela el tramo a lo largo del puente; al asentarse el tramo
##              la casilla es andable (misma ruta que las losas) y, al acabar el último, brotan hojas. `dir=n|e|s|o` fija el sentido con UNA sola casilla (con varias sale de `celdas`).
##              `tendido_si=<expresión de si=>`: si se cumple AL MONTAR (p. ej. `flag.<la flag del bancal>`, que sobrevive a recargar) el puente nace ya tendido, sin animación y con las casillas andables
##              (no emite `tendido`: nadie lo oye al montar). Vale con los tres estilos. Una expresión mala descarta la pieza (como `aparece_si`)
##              23/11 `estilo=zarcillos` (PUENTE DE ZARCILLOS, el concepto elegido; mismo PuenteRaices3D con `zarcillos=true`, modelos provisionales por código): el primer tramo es el ARRANQUE en abanico (estrecho junto al
##              nudo, del ancho del puente al otro extremo), los siguientes son TEJIDO de enrejado plano, y en la casilla que sigue al último tramo (en su sentido) se monta el ANCLAJE: dos rocas con anillos verdes que se cierran
##              al acabar el último tramo (solo decorado, no bloquea; si esa casilla es pared, agua o está fuera del mapa no se monta y avisa). `completo` sale al cerrarse los anillos. Pensado para `bancal modelo=surco`.
##              8/12 `arde=si` (PUENTE EN LLAMAS, objetos/puente_arde_3d.gd; ignora `estilo`): tablero de madera que YA arde: se pisa desde el principio pero quema (el estado «quemada» de la jugadora; prende a los enemigos) hasta que
##              un golpe de AGUA o frío (flecha, línea o el toque del sello a su casilla) lo apaga; entonces `tendido` (= `apagado`) y se cruza sin daño. `reaviva=<s>`: con un brasero encendido a ≤ 2,5 casillas vuelve a arder a los `s` s
##              de apagado (señal `reavivado`). Condiciones `apagado` | `ardiendo`; acción `tender` = apagar.
##   limo      elemento=fuego|agua|hielo|rayo|tierra|viento|sonido|naturaleza (sin teñir)  grande=si (no)   Limo3D (E1, 28/10): el limo elemental. Persigue a brincos y salta encima (15; 30 de grande),
##              se tiñe del primer elemento que le llega (hechizo o casilla), con su elemento otra vez crece y, grande, su elemento lo cura. Es un Combate3D: el vigía lo cuenta
##              (su casilla de partida es la de la pieza). No bloquea su casilla
##   golem      quieto=si (no)                                                      Golem3D (E3, 28/10): el gólem de piedra. De pie nada le hace daño; persigue lento y golpea con aviso (30 y empuje); tras el
##              golpe queda de rodillas con el núcleo a la vista (×1,5 de daño). El viento sobre una casilla helada lo hace resbalar (tumbado = núcleo a la vista; al agua honda o la
##              lava, muere). `quieto=si`: no persigue ni ataca (un blanco para probar el hielo). Es un Combate3D: el vigía lo cuenta. No bloquea su casilla
##   gatopedro  (sin claves)                                                        Gatopedro3D: el Gatipedro (27/12, docs/conceptos/gatipedro/FICHA.md). NO ataca ni muere: los hechizos le dan miedo y
##              huye. SOLO SE CAPTURA (tecla de interactuar, a un paso): dormido, con sal en la lengua o acorralado. Sin alejarse más de 9 u de su casilla.
##              Capturado cuenta como vencido (vigías y puertas). Es un Combate3D: el vigía lo cuenta. No bloquea su casilla.
##   sal        forma=cuenco|ranura dir=n|e|s|o                                     SalNivel (27/12): la sal que espanta al Gatipedro. El agua la diluye (deja cruzar) y al secarse vuelve.
##   jaula      dir=n|e|s|o (lado abierto)                                          JaulaGato3D (27/12): el Gatipedro en pánico se refugia en ella y queda capturado.
##              No se repone al reaparecer la jugadora (G1). Pide sitio: una sala abierta de unas 4 casillas de radio alrededor
##   goblin     quieto=si (no)  ardiendo=si (no)  arquero=si (no)                        27/12: `arquero=si` = el goblin arquero. 8/12: un goblin guerrero plano (sin escudo ni coraza). `ardiendo=si`: nace ARDIENDO y no se consume (`Combate3D.arde_siempre`: su quemadura no lo hiere) hasta
##              que agua, hielo o tierra lo apagan; apagado, no vuelve a arder. Es un Combate3D: el vigía lo cuenta. Condiciones `ardiendo` | `apagado` | `ciego` (el vapor lo ciega unos segundos) | `derrotado`
##   goblin_escudo  quieto=si (no)  material=madera|metal (madera)  caliente=si (no)  21/11 (arena de combate): un goblin guerrero con ESCUDO (Escudo3D). De frente para todo; el fuego lo prende y,
##              mientras arde, se quema el brazo y no ataca; consumido, pelea sin escudo. Es un Combate3D: el vigía lo cuenta. No bloquea su casilla
##              27/12: `material=metal` (de serie «madera») = espadachín con una tapadera de olla: no arde, y suena y aguanta a su manera (Escudo3D, «BLOQUEO POR MATERIAL»).
##              27/12: `caliente=si` (solo tiene sentido con `material=metal`) = la tapadera nace al rojo y así se queda (`Escudo3D.mantener_caliente`), para probar el vapor sin calentarla antes
##   chaman     quieto=si (no)                                                      Chaman3D (E2, 28/10): el chamán goblin. Cura y escuda a los goblins (traza un rombo en el suelo con el bastón, lo clava y una onda verde da un escudo de
##              naturaleza a los goblins cercanos; el fuego lo quema). 27/12: solo apoya; entre rituales se esconde detrás de ellos y sin goblins huye. Si le pegan trazando, la runa se rompe. Es un Combate3D: el vigía lo cuenta
##   druida     quieto=si (no)                                                      Druida3D (27/12): el goblin del veneno. Se esconde tras algo sólido y lobea bolas por encima (nube de 6 s y una seta venenosa donde caen, máx. 3; el fuego
##              la mata, el agua la atasca); flecha de veneno si lo ves (pilas de 30 s); de cerca huye. No hace rituales. Es un Combate3D: el vigía lo cuenta (las setas no)
##   asesino    quieto=si (no)                                                      1/12: el goblin asesino (`Combate3D.invocar_asesino`): cuerpo a cuerpo como el guerrero, con puñalada doble. Lleva el «sigilo» (casi invisible; lo revelan el fuego
##              y la luz). Es un Combate3D: el vigía lo cuenta. No bloquea su casilla. Sin su modelo sale un goblin guerrero
##   loberno    quieto=si (no)                                                      5/12: el loberno que SALTA (`Combate3D.invocar_loberno`, enemigos/loberno_salto.gd): a 2,5-6 u y con línea libre se agazapa 0,55 s (aviso ROJO con la franja de caída = jugadora + 1 u),
##              salta 0,35 s y, si la alcanza, 16 de daño y empuje; luego queda vendido 1,2 s (enfriamiento 3,5 s). A menos de 2,5 u muerde como siempre. Es un Combate3D: el vigía lo cuenta y el reintento lo repone. No bloquea su casilla
##   elemental_jefe  quieto=si (no)  epiteto=…  nombre=…  secuencia=si (no)  aparicion=suelo|muerte|dormido|sentado (suelo)  cierra=c,f+c,f…  fila=<n> (13)  radio=<u> (0)    1/12: el elemental del bosque como JEFE (`Combate3D.invocar_elemental_jefe`, enemigos/elemental_jefe.gd): rótulo con `epiteto` y `nombre`
##              `secuencia=si` (Pablo): PRESENTACIÓN DE JEFE (enemigos/secuencia_jefe.gd): hundido bajo un montículo; al llegar la jugadora a la fila `fila` (o más al norte) crujido, `cierra` (casillas de las bocas, una enredadera
##              de cierre en cada una: bloquean, no arden, se abren al morir), sale del suelo (`aparicion=suelo`) o se levanta con el clip `death` al revés (`aparicion=muerte`), o está DORMIDO a la vista (tumbado, respira, «Z»; salta por `fila`/`radio` o si le pegan: `aparicion=dormido`), primer plano, rótulo y combate. Segunda vez (flag): versión corta. Sin `secuencia=si`, como antes
##              (los «_» son espacios; de serie «Guardián de la frontera» / «Gigantón», 8/12), tres fases por vida, va a beber a las charcas (`~`) del mapa, lo aturde el muro de fuego. Es un Combate3D: el vigía lo cuenta
##   mamoa      agrietada=si (no)  tapada=si (no)                            Mamoa3D (E4): el brocal de pozo del que vuelve el mouro. Se TAPA con un bloque empujable encima, la tierra o el hielo de un hechizo vivo, o la
##              acción `tapar` (la destapa `destapar`); tapada se ve la losa. 21/11: también la tapa CUALQUIER cosa sólida en su casilla (roca, caja, jarrón soltado…) y el AGUA: con su
##              casilla mojada o helada el pozo se inunda y queda tapado para siempre. `agrietada=si` nace en su estado final (el mouro ya no vuelve). Sellada con un mouro dentro suelta las reliquias.
##              Señales `tapada`, `destapada`, `agrietada`. No bloquea su casilla (el bloque tiene que poder llegar)
##   mouro      mamoa=<id de la pieza mámoa> (sin ella, un enemigo normal)  quieto=si (no)   MouroEspectro3D (E4): el espectro de elfo. Se desliza hacia ella y la agarra (12 y raíces 1 s, con aviso);
##              al caer con la mámoa abierta se deshace y vuelve de ella a los 4 s con la vida llena, SIN LÍMITE (21/11); con la mámoa tapada muere de verdad. Lleva un aura de veneno. Es un Combate3D: el vigía lo cuenta
##   compana    animas=<n> (3)  camino=<casillas> (el de por defecto: 4 casillas al este, al sur...)   SantaCompana3D (E5): la procesión de n ánimas en fila por el camino (el x,y de la pieza es su salida; el
##              camino se recorre de ida y vuelta). No persiguen: si se les cruza, 10 y ralentiza; si las atacan, el guía (el que lleva la cruz) maldice. Al caer el guía la cruz pasa a la siguiente; si caen
##              todas en 2,5 s se acaba; si no, se reponen SIN LÍMITE (21/11). La cruz lleva una niebla que roba vida (1/s, +1 cada 5 s dentro; atraviesa muros); un muro de hechizo para
##              la fila. Cada ánima es un Combate3D: la casilla de la pieza es la de partida para el vigía
##   (puerta)   modelo=reja                                                       28/10: una REJA de barrotes que deja ver lo de detrás, sin rótulo (para y se abre igual que la losa)
##   veta       celdas=<lista> (la propia x,y)  enlaces=<lista>  aturde=<s> (0)  mineral=si (no)   VetaPulso3D: CONDUCTOR del pulso. Una losa por casilla con las vetas de `arte/suelo_meshy/veta_mineral.png`
##              (máscara × color del pulso por emisión, casilla a casilla) y un hilo guía entre casillas vecinas. No bloquea; la rejilla de vetas la conoce solo el pulso.
##              Fase 3 (24/10): `enlaces` = HUECOS de la veta (C2), casillas que solo conducen con un bloque de tierra encima (hechizo de tierra: el «bloque de enlace»); `aturde=<s>` deja sin
##              sentido, ese tiempo, a quien pisa la veta cuando pasa el frente (C4); `mineral=si` la hace reactivo de tierra: un hechizo de tierra suelta un `mineral_veta` (una vez)
##   columna    golpes=<n> (2)  cae=n|e|s|o (s)                                      MuroAgrietado3D como COLUMNA (fase 3, C2): modelo `columna_agrietada`; la rompen los PULSOS (cada uno la agrieta, al
##              `golpes`-ésimo CAE hacia `cae`, deja su casilla libre y se deshace); la tierra y los hechizos no le hacen nada. Bloquea su casilla mientras está en pie.
##              2/12 (Pablo, MS-206): `jefe=si` = COLUMNA DEL JEFE ELEMENTAL (objetos/columna_jefe_3d.gd): solo la rompe el puñetazo del elemental jefe y cae HACIA él (daño y aturdimiento); ni pulsos ni hechizos.
##              26/10: también la tumba una EXPLOSIÓN (`geoda`). `puente=<id de una lava>  largo=<casillas>  flag=<nombre>`: columna-PUENTE (C3): al caer se estira `largo` casillas hacia `cae`, NO se deshace y
##              cubre para siempre las casillas de esa lava que quedan bajo ella (se pisan y conducen el pulso); con `flag` se acuerda de que cayó (nace ya tendida). La lava tiene que estar ANTES en el archivo
##   geoda      flag=<nombre>  escala=<x> (1)  cerca=<casillas> (0)                                       GeodaPulso3D (26/10, Cueva): REACTIVO del pulso. El 1.er pulso que la toca (por su casilla o la de la veta de al lado) la CARGA 0,9 s y EXPLOTA una vez: a
##              2,8 u avisa a todo lo `explosionable` (columnas, jarrones, cajas, barriles…) y daña 30 y aturde 2 s a los Combate3D (a la jugadora no). Después desaparece; con `flag` se acuerda.
##              `cerca=<n>`: solo reacciona si la jugadora está a n casillas o menos (la demostración de C1 espera a que la veas). Señal `explota`; condición `explotada`|`intacta`. No bloquea su casilla
##   estalagmita  cae=n|e|s|o (la opuesta de por donde llegó el pulso)  flag=<nombre>    EstalagmitaPulso3D (24/10, C4): REACTIVO del pulso. El 1.er pulso que la toca (por su casilla o la de la veta de al lado) la hace vibrar;
##              el 2.º la tira hacia `cae`: aturde 3 s y daña 25 a los Combate3D de la casilla donde cae (a la jugadora no) y queda `estalagmita_rota`, un escombro bajo que NO bloquea. Con `flag`
##              se acuerda de que cayó (la pone al caer; si ya está puesta nace caída). Señal `cae`; condición `caida`|`en_pie`. No bloquea su casilla (adorno que se rodea)
##   estatuas   celdas=<lista>  secuencia=<e1,e2,…>  flag=<nombre>                  EstatuasPulso3D (fase 3, secreto de C1): una estatua de piedra por casilla de `celdas`; piden pulsos de ESOS elementos, EN ESE
##              ORDEN (las dos listas, igual de largas: `secuencia=fuego,agua,tierra`); un fallo las apaga todas; al acabar ponen `flag`. Cada una lleva a sus pies el color del elemento que pide
##   secuencia  de=<casillas EN ORDEN>  flag=<nombre>  muescas=si (no: el orden en el pie de cada brasero, 1-3 muescas)                                 SecuenciaBraseros3D (20/11, F15 del lab de fuego): braseros que hay que encender EN ESE ORDEN (el primero de `de`, luego el segundo…). Encender otro (o uno que aún no toca) los APAGA TODOS (también el nuevo)
##              y se empieza de nuevo; al encender el último en su sitio pone `flag` y emite `completa`. Hermana de `estatuas` (que pide pulsos de elementos). Vale cualquier forma de encender (hechizo, contagio, regla `encender`: las acciones de una
##              regla encienden en el orden escrito). x,y es solo el sitio del nodo. Señales `completa` | `falla` | `acierta`; condiciones `completa` | `pendiente`
##   mural      de=<casillas EN ORDEN>  flag=<nombre>                                   MuralPuzle3D (20/11, F15): una losa en el SUELO de x,y tapada de BARRO. Una casilla mojada (el suelo que moja una LÍNEA de agua, o un charco) o la acción `limpiar` quita el barro y deja ver el plano de la sala
##              con un punto y un número por casilla de `de` (1 = el primero): la pista del orden de una `secuencia`. Se queda limpia (y con `flag`, se acuerda). No bloquea. Señal `limpio`; condiciones `limpio` | `tapado`; acción `limpiar`
##   prisma     dir=n|e|s|o (n)                                                      PrismaPulso3D (fase 2): MODIFICADOR. Reemite el pulso que le llega por la casilla que mira (`dir`), con su
##              elemento, su dueño y el alcance que le quedaba; se gira 90° (horario) con un golpe de hechizo o con E. Bloquea su casilla
##   pared_hueca  flag=<nombre>  mira=n|e|s|o                                       ParedHuecaPulso3D (fase 2): REACTIVO. Suena hueca (eco) con cualquier pulso y SE ABRE solo con uno del
##              JUGADOR (el glifo ᚱ). Bloquea su casilla mientras está cerrada; `flag` se pone al abrirse. `mira`: hacia qué sala mira (grietas y luz) si tiene sala a los dos lados
##   (cofre)    abre_si=<expr> (siempre)  glifo=<id del libro>                        `abre_si`: hasta que se cumpla el cofre está sellado (E avisa y no abre). `glifo=raido`: abrirlo da ese
##              glifo con la SECUENCIA del cofre legendario (SecuenciaCofreLegendario3D) y lo desbloquea en el libro
##              sello=<elemento> (22/11, PLAN_HECHIZOS §1.5): abrirlo da ese SELLO (elemento: fuego, agua, tierra…), con la flag `global.sello.<id>` que ya rearma cada nivel (como el agua de Marimanta)
##              reto=<flag> reto_en=<x,z> (23/11, PLAN_HECHIZOS §4.5 H6, con `glifo=`): el glifo nuevo se equipa en una página y `PistaGlifo` enseña «Pulsa 2 · …» en el HUD. `reto` = la flag que lo resuelve (la pista se va al ponerse; sin ella, al primer lanzamiento con el glifo);
##              `reto_en` = la casilla (UNA) con un aro suave y la runa en el suelo: desde dónde usarlo, sin decir cómo. No se guarda: recargar la quita
##   receptor   elemento=fuego|agua|hielo|rayo|tierra|viento (cualquiera)  flag=<nombre>  rearme=<s> (0)   ReceptorPulso3D: se ACTIVA al llegarle un pulso (de ese elemento, si lo
##              pide) y se queda activo; pone `flag` con la forma de siempre (nivel.sala.hecho). `rearme` > 0: se apaga solo. Modelo `receptor_runico`. Bloquea su casilla
##   jarron, caja  botin=oro|pocion|nada|zona|<objeto> (oro)  cantidad=<n> (la de la zona)  alto=si (jarron_alto)  pequena=si (caja_pequena)  celdas=<lista>  modelo=caja (en un jarron)   Rompible3D (mapas abiertos, 23/10): un jarrón o una caja
##              que tapa su casilla y se ROMPE con cualquier golpe (un hechizo, un empujón de viento, una explosión; `golpear()` para el cuerpo a cuerpo que aún no hay), deja restos
##              y suelta su BOTÍN según la ZONA donde está (tabla `jarron_<zona>` de `botin_tablas.tsv`, F1: bosque, ruinas, cueva…). `botin=oro` da monedas, `pocion` una poción, `<objeto>` cualquier id de
##              `Objetos.DATOS`, `nada` no da nada, `zona` tira la tabla de la zona (casi siempre nada; a veces oro, poción…); `cantidad` fija cuánto. `celdas` pone uno en cada casilla (<id>, <id>_2, <id>_3…).
##              No reaparece: la flag `<nivel>.rompible.<id>` sobrevive a cambiar de nivel y a guardar
##              6/12 · `contenido=resina|agua|baba|humo` (solo jarrón; objetos/jarron_cargado.gd): JARRÓN CARGADO. Al romperse, por lo que sea y donde rompa, suelta UNA vez el efecto de la bomba de resina, el derrame de
##              agua sin daño de la tinaja, el tarro de baba o la bomba de humo. Sin `botin=` explícito no suelta botín. Lleva un aro y un tapón del color del contenido (provisional) y la pista dice «Coger (resina)»
##   salida     a=<Nivel>:<entrada> (o escena=<Nivel o escena> entrada=<nombre>)  celdas=<lista> (la propia x,y)  modo=pisar|usar (pisar)  marca=si|no (si)  modelo=<id> (aún no se dibuja)     SalidaNivel3D (transición entre niveles): al pisar sus casillas (o con E,
##              `modo=usar`) carga <Nivel> (tabla `Niveles.ESCENAS`) y deja a la jugadora en su entrada con ese nombre, con fundido a negro. Nace desarmada y se arma al salir de sus casillas.
##              Si el nivel no existe todavía, avisa en consola y en pantalla y no hace nada
##   entrada    mira=n|e|s|o (hacia dentro)                                          EntradaNivel3D: el punto de llegada de otro nivel; el ID de la pieza es su nombre (`a=Cueva:desde_bosque`).
##              La jugadora aparece en su casilla mirando a `mira` o, sin ella, hacia donde hay más suelo libre seguido. Es también su punto de reaparición. No dibuja ni bloquea
##   colmena    vacia=si deja solo el banco, sin panal ni abejas.
##   colmena    arbol=si|no (si; 13/12: trae su árbol, TIERRA en el tronco la tira con abejas) Colmena3D (F1, 29/10): colgada de un árbol. VIENTO: cae el panal (`panal` 1–2, una vez: flag `<nivel>.colmena.<id>`). FUEGO: arde, nube de
##              veneno 3 s y nada de panal. Primitivas hasta que haya pieza. Señales `cae_panal`, `arde`; condición `colgada`|`vacia`
##   nube_veneno  vida=<s> (6; 0 = permanente)  radio=<casillas> (1)                 NubeVeneno3D (F4, 29/10): una nube de veneno con vida propia. Envenena a quien esté dentro (2 de vida/s y 3 s después; el antídoto, la capucha de musgo y el
##              limo, el chamán y el gólem no se envenenan), el VIENTO la empuja y la dispersa (8 s) y el FUEGO la consume (4 s). Se guarda en la partida. Señal `disipada`
##   respiradero  cada=<s> (8)  vida=<s> (5)  radio=<casillas> (1)  crece=<s> (1.5)  dir=n|e|s|o  desfase=<s> (0)  agua=si|no (si)  quema=<s> (0.5)  arde=<s> (6)   Respiradero3D (18/11; alias `seta_veneno`): una SETA venenosa grande
##              en el suelo (x,y es una casilla de SUELO; no bloquea; antes era una reja) que EXHALA una nube de veneno (`NubeVeneno3D`, con esa `vida` y ese `radio`) cada `cada` s; un segundo antes la seta se hincha y brilla de verde
##              y al exhalar se encoge de golpe (puf). La nube NO nace completa: crece desde el centro de la seta hasta su `radio` en `crece=<s>` (de verdad: lo que envenena es el radio de cada momento; 0 = nace completa) y lleva ondas
##              (anillos que salen de la seta hasta el borde) para que se vea de dónde viene. `dir`: la nube brota media casilla hacia ese lado (sin ella, centrada en la seta).
##              `desfase` = punto del ciclo en el que empieza (0 = acaba de exhalar). El FUEGO (a la seta o a una nube suya) PRENDE EL GAS: la seta arde `arde=<s>` (6) sin exhalar ni avisar, con una llama pequeña rojo-naranja sobre el sombrero y luz cálida; su
##              nube viva se consume en `quema=<s>` (0,5; es su `consume_propio_s`: las demás nubes, 4 s de la tabla `veneno`); al acabar vuelve a su ciclo desde 0. El AGUA y el HIELO la atascan 8 s (`agua=no`: nada la atasca) y,
##              sobre una seta ardiendo, apagan la llama y la dejan atascada. Señales `exhala`, `apagado`, `prende`, `se_apaga_llama`; condición `activo`|`apagado`|`ardiendo`; acciones `apagar(s)` | `encender`
##   balsa      ruta=<lista de casillas>  cofre=<id de un cofre>  calado=<u> (0.2)  vel=<u/s> (1.5)   Balsa3D (18/11): una plataforma de tablones en x,y (una casilla `c` del foso; el REPOSO). Descansa en el fondo y FLOTA cuando el agua
##              de su casilla llega a `calado` (sube con la superficie, de ahí su altura); entonces DERIVA casilla a casilla por la `ruta` (en orden: x,y,… con «+»; la última es el MUELLE) a `vel` u/s, y solo avanza si en la
##              casilla siguiente hay agua de `calado` (si el foso se seca, queda varada y se hunde donde esté). Al llegar queda ATRACADA, aunque luego se hunda. `cofre=<id>`: lleva ese cofre encima (el cofre se mueve con
##              ella y la casilla que bloquea también); para que no se abra desde el fondo del foso vacío, el cofre lleva `abre_si=<id de la balsa>.atracada`. Ej. (Q12 de PuzlesAgua):
##              `; pieza b balsa 26 30 ruta=27,30+28,30 cofre=cf` · `; pieza cf cofre 26 30 abre_si=b.atracada`. Señales `atraca`, `flota`, `se_hunde`; condiciones `atracada`|`en_ruta`, `a_flote`|`hundida`. Sin acciones.
##   colgante   tipo=cesta|cubo|contrapeso|balanza  pide=<peso> (2)  en=x,y (el otro platillo de la balanza)  agua=<peso del agua> (3)  gotea=<s>  arde=si  lado=n|e|s|o
##              PesoColgante3D (7/12, decisión de Pablo): PESO COLGADO de un poste con polea; su cuerda va POR EL AIRE hasta una polea encima de la reja
##              (`cuando=<id>.tira hace=<reja>.abrir`; `cuando=<id>.suelta hace=<reja>.cerrar`) y la reja SUBE mientras baja el peso. La cesta baja con `pide`
##              de rocas o tierra; el cubo con agua (`hace=<id>.llenar`); el contrapeso cae con `hace=<id>.soltar` o quemando su cuerda de retención; en la balanza
##              baja el platillo que más pesa. Señales `tira`, `suelta`, `rota`; condiciones `tirando`|`floja`, `rota`; acciones `soltar`, `llenar`, `quemar`.
##   torno      molino=<id> (obligatoria)  pide=<peso> (2)  ayuda=<peso> (1)  lado=n|e|s|o (n)
##              TornoMarchas3D (16/12, concepto `torno_marchas`): torno de DOS MARCHAS movido por un molino. E en la palanca cambia de rápida (1:1) a lenta
##              (piñón engranado: fuerza × 2, velocidad ÷ 2). TIERRA al torno: cuña que no deja bajar la reja; AGUA la saca. La reja de `cuando=<id>.arriba
##              hace=<reja>.abrir` sube con el tambor. Señales `arriba`, `abajo`, `lenta`, `rapida`, `cuna`; condiciones `arriba`|`abajo`, `lenta`|`rapida`, `calzado`; acción `cambiar_marcha`.
##   ascensor   plato=x,y (la casilla de al lado)  pide=<peso> (1)  niveles=<n> (1)  cornisa=<casillas> (ninguna)  vel=<u/s al subir> (1)
##              PlataformaContrapeso3D (20/12, tierra_identidad lámina 6, F4): plataforma de madera que LLEVA a la jugadora, atada a un plato: con `pide` de peso
##              en el plato (tierra de un hechizo 1, la piedra de la tierra sola que cae en él 1, rocas 1/2/3) sube `niveles`; sin él baja despacio.
##              `cornisa=` levanta esas casillas a +`niveles`. Señales `arriba`, `abajo`; condiciones `arriba`|`abajo`.
##   nido       (sin claves)                                                        Nido3D (F1): el viento suelta una `pluma`, como mucho cada 45 s. Señal `suelta`
##   bancal     flag=<nivel.sala.hecho> (obligatoria)                                Tierra o arena. Agua (o agua → naturaleza) germina la casilla y guarda la flag. 23/11: basta el agua, decisión de la demo.
##              Señal `germino`; condiciones `germinado` y `pendiente`. La flag restaura la hierba al volver al mapa.
##              23/11: `modelo=tocon` (opcional): pone un TOCÓN en la casilla (provisional `tronco_seco` mientras está pendiente; al germinar cambia a `tronco_musgoso` con un pop de escala y esporas; ya germinado
##              al cargar, sale directamente el musgoso). El tocón NO bloquea la casilla (se le quita el cuerpo de colisión): una casilla bloqueada no recibe el agua (ReaccionesSuelo3D) y el bancal no germinaría.
##              Pensado para enlazar con un `puente estilo=raices`: `; puzle crece cuando=<bancal>.germino hace=<puente>.tender` + `tendido_si=flag.<flag del bancal>` en el puente
##              23/11: `modelo=surco` + `dir=n|e|s|o` (s): el bancal del PUENTE DE ZARCILLOS: una piedra con hueco (~¾ de la casilla, lado −dir; sin colisión) y un nudo de zarcillos dormido (verde oliva) en el borde +dir.
##              Al germinar: el agua sube en el hueco, un hilo baja por el surco, el nudo se abre (verde lima, pop, se desenrolla, esporas). La flag/`germinado` se ponen al instante, pero la SEÑAL `germino` sale cuando
##              el nudo empieza a abrirse (~0,9 s después): así `cuando=<bancal>.germino hace=<puente>.tender` arranca el puente con el nudo ya despierto. `dir` ha de coincidir con el sentido del puente.
##   arbol      modelo=arbol_redondo|arbol_redondo_2|pino|pino_2 (arbol_redondo)    Reactivo3D `arbol` (F1): bloquea su casilla; un golpe cuerpo a cuerpo (F) lo sacude y suelta la tabla `tronco_golpe`, cada 30 s
##   musgo, helecho_cueva, seta_palida   coge_si=<expresión>  rebrota=<s> (0)        Recolectable3D (F1): como `alga`, con la pieza de la columna `modelo` de su objeto (o una esfera si no la hay)
##   cofre (da=)  da=<objeto>:<n>[+<objeto>:<n>…] (`oro` es oro)  o  da=tabla:<id> (una tirada de `botin_tablas.tsv`; se mezcla con «+»). `abre_si=tener.<objeto>`: la condición `tener.<objeto>` vale mientras
##              haya ese objeto en la bolsa (también en `si=`); con `gasta=si` el cofre quita 1 de cada objeto `tener.` de su `abre_si` al abrirse (la llave de la bolsa)
##   cofre (da=)  da=<objeto>:<n>[+<objeto>:<n>…] (`oro` es oro)        Al acabar de abrirse da ESE botín una vez (oro y lo que quepa en la mochila; avisa). Un cofre que nace abierto no da
##   vigía con la sala ya limpia: si su `flag` está puesta al montar, sus enemigos (los de `de=`) NO aparecen: no se repueblan al volver de otro nivel ni al cargar partida
##   puerta (con llave)  llave=<flag>  gasta=si|no (no)  abierto=<flag> (o flag=<flag>)          La puerta pide la llave DE VERDAD: con `llave` solo se abre si esa flag está puesta Y la jugadora está delante (la toca o
##              pulsa E a ≤ PuertaPuzle.ALCANCE_USAR); sin la flag, tocarla o pulsar E avisa «Hace falta una llave». `gasta=si` quita la flag al abrir (la llave se gasta); `abierto=<flag>`
##              recuerda que se abrió (con ella puesta nace abierta). Sin `llave`, la puerta es la de siempre (la abre una regla); 16/12: también sin llave
##              vale `abierto=<flag>`: al abrirla la regla, la puerta pone la flag y con ella nace abierta (sustituye a la pareja flag.poner + cuando=flag)
##              28/12 `resuelve=<flag>`: para la que puede volver a cerrarse. Abrirla sin la flag suena a «vas bien»; «¡Puzle resuelto!» sale una vez, con la flag puesta
##   trampa_dragon   mira=n|e|s|o (s)  ciclo=<encendida>,<apagada> (2.0,1.5)  desfase=<s> (0)  alcance=3..6 (5)  elemento=fuego|agua|hielo|rayo|tierra|viento (fuego)  agua=si|no (si)  cerca=<casillas> (0)   TrampaDragon3D (5/11, docs/TRAMPAS_PARED_2026-11-05.md):
##              cabeza de dragón de cuello largo metida en el MURO de x,y (una `#`) que da a la casilla de `mira`; ESCUPE un chorro continuo (el haz real de la jugadora, relanzado cada 0,8 s) durante `encendida` s y
##              descansa `apagada` s, avisando con brasas y humo 0,5 s antes. `desfase` = punto del ciclo en el que empieza (0 = en reposo). `agua=no`: el agua y el hielo no la apagan (8 s). `cerca=<n>`: dormida (ciclo parado) mientras la jugadora esté a más de n casillas de la casilla de delante. Hiere a la jugadora 10 por tick (20/11: con `elemento=agua` es una GOTERA y no hiere: solo moja y apaga lo que arde)
##   trampa_flechas  mira=n|e|s|o (s)  cada=<s> (1.2)  desfase=<s> (0)  alcance=<casillas> (8)  vel=<casillas/s> (3.5)  elemento=fuego|ninguno|agua|… (fuego)  agua=si|no (si)  cerca=<casillas> (0)   TrampaFlechas3D (5/11): mascarón de piedra en el muro
##              que dispara cada `cada` s una FLECHA (fuego + ᛇ: hechizo real que vuela recto, prende lo inflamable y se para en muros y bloques; `elemento=ninguno`: flecha normal, 12 a la jugadora), con la ranura iluminada 0,35 s antes
##              18/11: `exenta=si` = TÓTEM DE RUINAS: x,y es una casilla de SUELO (no una `#`); el mascarón queda de pie en ella con un bloque de piedra detrás, la bloquea y dispara hacia `mira` desde su borde de delante.
##              Todo lo demás (cada, desfase, alcance, cerca, agua, apagar/encender) es igual. Ej.: `; pieza t1 trampa_flechas 17 18 mira=e exenta=si cada=3.0 desfase=0`
##   mecanismo  tipo=pinchos|pendulo|prensa|roca (pinchos)  dir=n|e|s|o (e)  cada=<s> (2.4)  desfase=<s> (0)  largo=<casillas> (2)  dura=<s> (0,65: prensa y pinchos abajo)   2/12 (ruinas): objetos/trampa_mecanica_ruinas.gd. Aviso 0,9 s -> golpe -> recuperación.
##              x,y es SUELO. pinchos: salta con la jugadora o un enemigo encima · pendulo: el mazo barre x,y y sus dos vecinas en el eje de `dir` · prensa: cae sobre x,y y, abajo, PESA 2 (pisa la placa
##              que tenga debajo) · roca: rueda `largo` casillas hacia `dir` y se para en lo que bloquee. Hiere a la jugadora y a los enemigos. Algo con peso (roca, bloque, vagoneta, tierra del hechizo)
##              en lo que barre lo ATASCA. Su golpe rompe lo `explosionable` de esas casillas (muro agrietado, jarrón, caja), rasga las cuerdas y la prensa prende la mecha de un barril.
##              Señales `golpea`, `atascada`, `libre`; condiciones `atascada`|`libre`, `activa`|`apagada`; acciones `apagar(s)` | `encender`. El agua no la para
##

## SEÑALES (`cuando=<id>.<señal>`; sin señal vale la primera de cada fila):
##   pulsador   pulsado | soltado           compuerta  abierta | cerrada          nivel   alcanzado | perdido
##   molino     girando | parado            nexo       conduce | corta            barril  explota
##   puerta     abierta | cerrada           totem      activado                   tinaja  agua_llega
##   emisor     descarga
##   trampa_dragon  escupe | calla | apagada          trampa_flechas  dispara | apagada          respiradero  exhala | apagado | prende | se_apaga_llama
##   brasero    encendido | apagado          contador   todos | no_todos            cuerda  rota
##   seto       consumido
##   vigia      todos_derrotados             cerrojo  cerrado | abierto            cofre   aparecido | abierto
##   muro       roto                         lava     enfriada | apagada        seta     recogida
##   secuencia  completa | falla | acierta     mural    limpio
##   cristal    late                         receptor activado | apagado   prisma gira | emite   pared_hueca abierta | eco
##   jarron, caja  roto                      salida   usada             columna cae    estatuas completa | falla | acierta
## CONDICIONES (`si=<id>.<cond>`: la regla solo actúa si en ese momento se cumple):
##   compuerta/puerta  abierta | cerrada    nivel  alcanzado | perdido     nexo    conduce | corta    molino  girando | parado
##   barril  explotado | encendido | entero    pulsador  activo | libre
##   brasero apagado | encendido   contador  todos | no_todos   cuerda  rota | entera   seto  ardiendo
##   vigia  todos | quedan     cerrojo  cerrado | abierto     cofre  oculto | cerrado | abierto     muro  roto | entero     lava  activa | apagada     seta  recogida | en_suelo
##   secuencia  completa | pendiente    mural  limpio | tapado
##   receptor  activo | libre     pared_hueca  abierta | cerrada     jarron, caja  roto | entero     columna  caida | en_pie     estatuas  completa | pendiente
##
## CONDICIONES COMPUESTAS (C2, 21/10). `si=` es una EXPRESIÓN de términos:
##   término    <id>.<cond> (de arriba) | flag.<nombre> | casilla(x,y).<estado>
##   «!»        delante de UN término lo niega:   si=!k.abierta     si=!casilla(3,4).mojada     si=!flag.bosque1.s3.placa
##   «+»        Y:   si=a.abierta+b.encendido            (las dos a la vez)
##   «|»        O:   si=a.abierta|b.encendido            (basta una)
##   Precedencia: Y antes que O, SIN paréntesis. `a+b|c` = (a Y b) O c;   `a|b+c` = a O (b Y c);   `!a+b` = (NO a) Y b.
##   Todo junto:  si=casilla(2,5).mojada+casilla(3,5).mojada+casilla(4,5).mojada+!br.encendido
##                ("abre si las tres casillas están mojadas y el brasero está apagado" — o `br.apagado`, que da igual)
##   casilla(x,y).<estado>   estado = mojada | helada | quemada | electrificada | segada (EstadosSuelo3D, B1) | agua (Terreno3D.es_agua) | roca (lava enfriada que aún
##        no ha vuelto a ser lava: Lava3D.es_roca).
##        La coma de «casilla(3,4)» es de la casilla: SOLO «+» y «|» separan términos. Sin espacios. No hace falta que haya una pieza
##        en esa casilla. Se lee en el momento del disparo (si la casilla se moja DESPUÉS, la regla no se vuelve a evaluar sola: la
##        dispara su `cuando=`; para «cuando se moje la última» usa un pulsador/contador que dispare, o un `cuando` que ocurra después).
##   Con una sola condición de pieza sin «!» la regla sigue guardando `si_id`/`si_cond` (las pruebas viejas); la expresión entera
##   está siempre en `si_expr` (lista de grupos O, cada uno una lista de términos Y).
##   AVISOS (la línea se ignora y sale en `avisos`; NUNCA se abre "a medias"): `si=a+` o `si=+a` o `si=a||b` (separador sin condición),
##   `si=!` o `si=!!a.abierta` (el «!» va delante de UNA condición), `casilla(3.mojada` / `casilla(a,4).mojada` / `casilla(3,4)mojada`
##   (casilla mal escrita), `casilla(3,4).mojadaa` (estado desconocido: salen los que valen), id de pieza o condición que no existen.
##
## PLANTILLA `$` (C2): para no escribir una regla por puerta. En `si=` y en `hace=`/`y=`, `$…` se sustituye, al leer, por datos de la
## pieza que DISPARA la regla (`cuando=<id>`; con `cuando=flag.…` no hay pieza y `$` da aviso):
##   $id        el id del disparador            $x  $y     su casilla
##   $1 $2 …    los valores de sus claves, en el orden en que las escribiste en su línea `pieza` (sí/no para los booleanos; en una
##              lista de casillas, su primera casilla «x,y»). Una clave de tipo id (rele=, sostiene=) es, pues, el id de OTRA pieza.
## Ejemplo: «; pieza br brasero 5 5 rele=pu» y «; puzle abre cuando=br.encendido si=!casilla($x,$y).mojada hace=$1.abrir» equivale a
## «… si=!casilla(5,5).mojada hace=pu.abrir»: copiando la pareja pieza+regla y cambiando la clave, cada brasero abre SU puerta sin tocar
## la regla (la regla se queda con la misma forma, sólo cambias `rele=`). `$` desconocido ($7 sin 7 claves, $z) = aviso y regla ignorada.
## Forma mínima: la regla sigue siendo UNA por disparador (no hay `cuando=` con comodín); lo que se ahorra es reescribir sus ids y casillas.
## ACCIONES (`hace=<id>.<acción>`, con argumentos entre paréntesis separados por comas si los admite):
##   compuerta, puerta   abrir | cerrar | alternar          pulsador   pulsar
##   barril              encender | apagar                    nexo       mojar | secar
##   tinaja              mojar | abrir_cauce(caudal,volumen) | apagar_fuente
##   manantial           abrir_cauce(caudal,volumen) | apagar_fuente | helar(s)
##   cuenca              helar(s)        (hiela sus casillas `s` segundos; sin argumento, AguaSim3D.DURA_HIELO)
##   brasero             encender | apagar        seto    encender (lo prende)        cuerda  quemar
##   cerrojo             abrir (definitivo) | cerrar                              cofre   abrir (como si el jugador pulsara E) | aparecer (lo fuerza)
##   cristal             latir (suelta un pulso ahora)                            receptor  activar | apagar     prisma  girar     pared_hueca  abrir
##   emisor              pulso(alcance) (la fuente suelta un Pulso3D de rayo por el agua y las vetas; alcance en casillas, 12 por defecto)
##   trampa_dragon, trampa_flechas   apagar(s) (s segundos; sin argumento, hasta `encender`) | encender         (condiciones: activa | apagada)
##   respiradero         apagar(s) (quita también la llama) | encender         (condiciones: activo | apagado | ardiendo)
##   mural               limpiar (como si se mojara su casilla)                     muro  romper | calentar (20/11: solo la roca `termica=si`; la pone al rojo como un hechizo de fuego)
##   jarron, caja        romper (como un golpe)                salida   usar (la dispara, como si la jugadora la pisara)      columna  romper (la tumba)
##   zona       poner(<estado>[,<segundos>]) | quitar(<estado>)     (F4, 29/10: los estados DINÁMICOS del mundo de `estados_mundo.tsv`, p. ej. `hace=zona.poner(tormenta,60)` o `zona.poner(vendaval)`; sin segundos, los de la tabla
##              o hasta `zona.quitar`. «zona» es palabra reservada como «flag»; el veneno no se pone así: es de las nubes (`nube_veneno`))
## `abrir_cauce` sin argumentos usa los de la pieza (manantial) o Surtidor3D.CAUDAL_TINAJA / VOL_TINAJA (tinaja).
##
## FLAGS (C1, 21/10): lo que el juego RECUERDA entre partidas (`nucleo/flags.gd`). «flag» es una palabra reservada: ninguna pieza se
## puede llamar así. El nombre de la flag es `<nivel>.<sala>.<hecho>` (minúsculas, cifras y «_»; ej. `bosque1.s3.placa_norte`).
##   señal      cuando=flag.<nombre>           salta cuando la flag se PONE (pasa a verdadera; también al cargar una partida que la trae) y UNA vez al montar el nivel si ya estaba puesta
##                                             (volver de otra escena: lo resuelto se recuerda con la pareja `cuando=<pieza>.<señal> hace=flag.poner(x)` + `cuando=flag.x hace=<pieza>.<acción>`)
##   condición  si=flag.<nombre>               se cumple si la flag está puesta
##   acciones   hace=flag.poner(<nombre>) | flag.quitar(<nombre>)
## Ejemplo (dos piezas enlazadas solo por una flag): «; puzle marca cuando=b.pulsado hace=flag.poner(bosque1.s3.placa)» y
## «; puzle abre cuando=flag.bosque1.s3.placa hace=p.abrir». Lo de dentro de una sala sigue en las piezas, no en flags.
##
## EJEMPLO DE SALA CERRADA (C3): se entra, la sala se cierra, se derrota a los tres goblins, se abre, aparece el cofre y recuerda que se abrió:
##   ; pieza v  vigia   0 0 de=3,2..6,5 flag=bosque1.s3.limpia
##   ; pieza cj cerrojo 2 3 celdas=2,3..2,4 sala=3,2..6,5 hasta=bosque1.s3.limpia
##   ; pieza cf cofre   5 4 aparece_si=v.todos abierto=bosque1.s3.cofre
##   ; puzle sala_abre cuando=v.todos_derrotados hace=cj.abrir
## (`aparece_si=flag.bosque1.s3.limpia` sirve igual y sobrevive a recargar la partida; `v.todos` solo vale mientras la sala está viva.)
## Al recargar con `bosque1.s3.cofre` puesta el cofre nace abierto; con solo `bosque1.s3.limpia`, la sala nace abierta y el cofre cerrado y visible.
##
## EJEMPLO (una sala: cada pulsador abre la compuerta y, cuando el agua llega a 0,35, se abre la puerta):
##   ; pieza k    compuerta 4 3 abre_con=fuego
##   ; pieza n    nivel     6 3 objetivo=0.35
##   ; pieza p    puerta    1 6
##   ; pieza b    pulsador  2 6 modo=magia
##   ; puzle boton cuando=b.pulsado hace=k.abrir
##   ; puzle abre  cuando=n.alcanzado hace=p.abrir
##   ; puzle cierra cuando=n.perdido hace=p.cerrar
##
## ERRORES: una línea mal escrita, un id repetido o una referencia a algo que no existe NO tumban el nivel: esa línea se ignora,
## sale `push_warning("Puzle3D: línea N: …")` con el texto de la línea, queda en `avisos` y se pinta un rótulo AVISO en el HUD.
## Para las pruebas: `pieza(id)` (la ficha, con `.nodo`), `nodo(id)`, `puzle(nombre)` (la regla, con `veces`), `parsear(texto)` sin mundo.
##
## DEPENDENCIA CON LA MAQUETA: las piezas se cuelgan de `mundo._props` (el contenedor del decorado; si no existe, del propio mundo) y el
## emisor eléctrico recibe el mundo. La tinaja y el tótem se buscan en el grupo `reactivo3d`. Nada más.

const BROCAL: GDScript = preload("res://presentacion/brocal_piedra_3d.gd")

func _ready() -> void:
	call_deferred("_arrancar")

func _arrancar() -> void:
	if not _iniciado and get_parent() != null:
		iniciar(get_parent())

## Entrada pública. `p_nivel`: nombre del mapa («PuzlesAgua»); vacío = `mundo.nivel`. `p_texto`: el contenido del .txt (para las pruebas;
## vacío = se lee `mapas/<nivel>.txt`).
func iniciar(p_mundo: Variant, p_nivel: String = "", p_texto: String = "") -> void:
	if _iniciado:
		return
	_iniciado = true
	mundo = p_mundo
	nivel = p_nivel
	if nivel == "" and mundo is Object:
		var nv: Variant = (mundo as Object).get("nivel")          # null si el mundo no tiene «nivel» (un mundo falso de prueba)
		if nv != null:
			nivel = String(nv)
	var texto: String = p_texto
	if texto == "":
		texto = _leer_archivo(nivel)
	var r: Dictionary = parsear(texto)
	for a in (r["avisos"] as Array):
		_avisar(String(a))
	for pz in (r["piezas"] as Array):
		_orden.append(pz)
		_piezas[(pz as Pieza).id] = pz
	_reglas = r["reglas"]
	_azar = []                                # 1/12: el reparto al azar de ESTE nivel se va acumulando zona a zona
	_azar_n = 0
	RecAzar.ultimo_reparto = []
	for pz in _orden:
		_crear(pz as Pieza)
	for pz in _orden:
		_enlazar(pz as Pieza)             # lo que apunta a otra pieza (`rele=`, `sostiene=`) se enlaza cuando ya están todas
	_conectar()
	BROCAL.montar(mundo, _contenedor(), _orden)      # 25/12: el bordillo de sillares de estanques y simas (solo dibujo)
	ConexionesPuzle3D.montar(self, _contenedor())      # 7/12 (Pablo): el surco de cada activador a lo que abre, con su cerrojo (solo dibujo)
	for pz in _orden:
		if (pz as Pieza).tipo == "logica" and is_instance_valid((pz as Pieza).nodo):
			((pz as Pieza).nodo as Logica3D).arrancar()      # 16/12: con las reglas ya conectadas, aplica su estado de partida
	restaurar_glifos()
	set_process(true)
	listo = true
	for rf in _flags_al_montar:
		_disparar(rf as Dictionary)
	_flags_al_montar.clear()

## Vuelve a desbloquear los glifos que el jugador ganó en cofres de otros niveles (flags `global.glifo.<id>`): el repertorio lo reinicia cada nivel al montarse.
## 30/12/2026: estática, porque Monte Sumicio no pasa por Puzle3D y la llama desde su guion (monte_sumicio_visita.gd): allí el libro perdía rebote, buscar, suelo y Carga.
static func restaurar_glifos() -> void:
	for nombre in Flags.i().nombres(FLAG_GLIFO_GANADO):
		var id: String = String(nombre).trim_prefix(FLAG_GLIFO_GANADO)
		if GestureLibrary.SIGILS.has(id):
			Repertoire.unlock_sigil(id)
	EncargoMarimanta.rearmar_sellos()       # 13/11: los sellos ganados (la runa de agua del cofre de Marimanta) también se conservan entre niveles

func _leer_archivo(p_nivel: String) -> String:
	var ruta: String = HorneadorNivel.ruta_mapa(p_nivel)
	if ruta == "":
		_avisar("no hay mapa «%s» (mundo/datos_nivel/mapas/%s.txt)" % [p_nivel, p_nivel])
		return ""
	var f := FileAccess.open(ruta, FileAccess.READ)
	if f == null:
		_avisar("no se puede leer %s" % ruta)
		return ""
	return f.get_as_text()


# ---------------------------------------------------------------------------------------------------------------------
#  Lo que se puede preguntar (las pruebas, el HUD del laboratorio)
# ---------------------------------------------------------------------------------------------------------------------

func piezas() -> Array:
	return _orden.duplicate()

## La pieza de un tipo en una casilla (el primer pulsador de (10,2), …). `tipo` vacío = cualquiera.
func pieza_en(c: Vector2i, tipo: String = "") -> Pieza:
	for pz in _orden:
		if (pz as Pieza).celda == c and (tipo == "" or (pz as Pieza).tipo == tipo):
			return pz
	return null

func puzle(nombre: String) -> Dictionary:
	for r in _reglas:
		if String((r as Dictionary)["nombre"]) == nombre:
			return r
	return {}

func reglas() -> Array:
	return _reglas.duplicate()


## =====================================================================================================
##  G1 de PLAN_COMBATE (22/11): MORIR Y REINTENTAR. Regla de Pablo: lo permanente (cofres, misiones, atajos, puzles resueltos: flags) se queda; la vida y la fase de los enemigos
##  del encuentro se restauran; los ataques, avisos y efectos de paso se retiran; una recompensa única no se vuelve a dar.
## =====================================================================================================

## Se engancha a `Jugador3D.reaparecio` en cuanto hay jugadora (la maqueta la monta antes o después que este nodo, según el nivel).
func _vigilar_reaparecer() -> void:
	if _jugador_reintentar != null and is_instance_valid(_jugador_reintentar):
		return
	var lz: Node = get_tree().get_first_node_in_group("spellcaster") if is_inside_tree() else null
	var j: Variant = lz.get("jugador") if lz != null else null
	if j is Jugador3D:
		_jugador_reintentar = j as Jugador3D
		if not _jugador_reintentar.reaparecio.is_connected(al_reaparecer):
			_jugador_reintentar.reaparecio.connect(al_reaparecer)

## Lo que pasa al reaparecer (público: las pruebas lo pueden llamar).
func al_reaparecer() -> void:
	if not REINTENTAR or not is_inside_tree():
		return
	reintentos += 1
	CoordinadorEncuentro.reiniciar()                 # G2: nadie conserva su ficha de ataque
	var lz: Lanzador3D = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
	var j: Jugador3D = lz.jugador as Jugador3D if lz != null else null
	var m3: Node3D = mundo as Node3D
	# 1) Lo de paso: avisos en el suelo, flechas y bolas de veneno en vuelo.
	for a in get_tree().get_nodes_in_group(AvisoAtaque3D.GRUPO):
		(a as AvisoAtaque3D).cancelar()
	if m3 != null:
		for n in m3.get_children():
			if n.has_meta("flecha_goblin") or n is FlechaTrampa3D or n is BolaVeneno3D:
				n.queue_free()
	# 2) Los encuentros (vigías) empezados y sin resolver: sus enemigos vuelven como al empezar. Y las puertas de sus salas se abren.
	var en_encuentro: Array = []
	for pz in _orden:
		var p: Pieza = pz as Pieza
		if p.tipo == "vigia" and p.nodo is VigiaPuzle:
			var cambios: Dictionary = (p.nodo as VigiaPuzle).reiniciar(m3, j, lz)
			for viejo in cambios:
				_cambiar_nodo(viejo, cambios[viejo])
			en_encuentro.append_array((p.nodo as VigiaPuzle).vistos)
		elif p.tipo == "cerrojo" and p.nodo is CerrojoPuzle:
			(p.nodo as CerrojoPuzle).reiniciar()
		elif (p.tipo == "dragon_jefe" or p.tipo == "verraco" or p.tipo == "coca") and p.nodo != null and is_instance_valid(p.nodo) and p.nodo.has_method("reiniciar"):
			p.nodo.call("reiniciar")
	# 3) Los enemigos sueltos que siguen vivos: dejan de perseguirla y se curan.
	for n in get_tree().get_nodes_in_group("combate3d"):
		if n is Combate3D and not en_encuentro.has(n):
			(n as Combate3D).olvidar_pelea()
	PlayLog.event("reintentar", {"n": reintentos})

func _process(delta: float) -> void:
	for circuito in _circuitos:
		circuito.avanzar(delta)
	_vigilar_reaparecer()
	# Hielos puestos por una regla: caducan como los del hechizo (con el reloj de este nodo: va con la simulación y con las pruebas sin ventana).
	for c in _hielos.keys():
		_hielos[c] = float(_hielos[c]) - delta
		if float(_hielos[c]) <= 0.0:
			_hielos.erase(c)
			if Terreno3D.agua_sim != null:
				Terreno3D.agua_sim.helar_casilla(c, false)
			Terreno3D.poner_helada(c, false)
