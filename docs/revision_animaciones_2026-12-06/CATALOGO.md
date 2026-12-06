# Catálogo de animaciones a mejorar (6/12/2026)

Revisión a ojo de tiras de fotogramas (frente y lado, con esqueleto) de los clips que marcó el medidor. Se abre en el laboratorio con `REVISION_ANIMACIONES.cmd`. Fuera quedan las que Pablo ya validó o descartó en el laboratorio y las que se ven bien.

## Arregladas: falta que Pablo las compruebe (fotos de después en fotos_despues/ y tiras_despues/)

- **elemental_bosque · Mixamo_ElemIncorpora2** (sin rol). Qué pasaba: Pablo: «Brazos al reves.» Qué se ha hecho: Pablo: «brazos al revés» (y «cruzados» en Sentado, Sentado2, Incorpora y Erguirse). El rig de Meshy del elemental tiene otro reposo de brazos que el Y Bot de Mixamo y el retarget le cruzaba los brazos por delante del pecho. Ahora sus clips de Mixamo alinean brazo, antebrazo y mano con la fuente (ClipsFamilia.ALINEAR_REPOSO), como los goblins. Arreglados los cinco; las pruebas del jefe elemental siguen en 0 fallos.
- **goblin_archer_chibi · TensarSostenido** (sin rol). Qué pasaba: Pedido por Pablo en el lab. Qué se ha hecho: Pablo: «usa esta animación sosteniendo cuando apunta en 0,910». Clip nuevo hecho de Mixamo_TensarArco: de 0 a 0,91 s igual, sostiene esa pose apuntando 0,5 s y suelta (la flecha sale a 1,41 s, 0,904 del clip). Es su ataque (Pj3D.CLIPS_DE); Combate3D lo empieza desde el principio (antes ArcheryShot desde 0,6 s). Del primer tirón a la flecha: 1,16 s en el juego.
- **goblin_asesino · PunaladaDoble** (attack). Qué pasaba: La estocada en zancada se lee y vuelve a la guardia a 0.99 s. A 0.43 s hay un giro de tronco muy brusco (columna 68°) con el brazo izquierdo cruzando el pecho de golpe: entre 0.30 y 0.43 s el brazo salta de posición en un solo fotograma, y en la vista 3/4 la daga izquierda pasa por delante de la tripa casi tocándola. Qué se ha hecho: Pablo: «extendería los fotogramas del 0,213 a 0,367». Ese tramo (fin de la carga y arranque de la zancada) va el doble de lento: el clip pasa de 1,00 a 1,15 s y el golpe de 0,43 a 0,51 del clip (PunaladaDoble.ESTIRA).
- **goblin_asesino · walk** (walk). Qué pasaba: Andar sigiloso con los pies casi sobre una misma línea: a 0.53 s (vista 3/4) la pierna derecha pisa por delante de la izquierda, y a 0.20 s las rodillas van juntas (patizambo). Queda algo torpe para un asesino ágil. Qué se ha hecho: Pablo: «separar un poco los pies y separar las piernas». Cada muslo se abre 9° hacia fuera y el pie conserva su orientación: de lado los tobillos pasan de 1–3 cm a 6–8 cm y la pierna derecha ya no se cruza por delante (correcciones_revision_asesino.gd).
- **goblin_base · hablar** (talk). Qué pasaba: El bucle no casa: a 9.95 s los brazos cuelgan a los lados y en el fotograma siguiente (9.96 = 0.00 s) aparecen las manos juntas delante del pecho. Al repetirse hay un salto de brazos muy visible. El resto del gesto de hablar está bien. Qué se ha hecho: Los últimos 0,8 s del bucle se funden con el principio (jugador/correcciones_revision_npc.gd, cerrar_bucle): el salto al repetirse baja de 58° a 0,1°. Vale para todos los que usan este «hablar»: goblin_base, benvito, elfo_base y los NPC de Sumicio.
- **goblin_chaman · ManoQuemada** (mano_quemada). Qué pasaba: A 0.20 s la mano izquierda está pegada a la cara (vista 3/4) y a 0.24 s el brazo ya está estirado hacia fuera: el brazo salta de sitio en un fotograma. De 0.24 s al final solo sacude la mano con el brazo estirado y rígido, sin reacción del torso ni de la cabeza. Qué se ha hecho: Hecha de nuevo con giros en ejes del modelo (correcciones_revision_npc.gd, mano_quemada): el brazo se adelanta, el codo se dobla y la mano queda delante del pecho (11 cm por delante, ya no en la cara); sacude a 3 por segundo, se encoge un poco y mira la mano. Sin saltos: el mayor paso de la mano baja de 12 a 8 cm por décima.
- **goblin_chaman · Mixamo_Rezar** (sin rol). Qué pasaba: Pablo: «Brazos dentro del cuerpo.» Qué se ha hecho: Pablo: «brazos dentro del cuerpo». Los dos brazos se abren 18° hacia fuera: los codos quedan fuera del torso.
- **goblin_chaman · clavar** (clavar). Qué pasaba: Los dos brazos saltan de golpe (giros de 140–160° de un fotograma al siguiente a 0,1–0,6 s) y acaban cruzados delante de la cara: parece que se rasca la cara, no que alce y clave el bastón. Todo pasa en 1 s, sin anticipación ni peso. Qué se ha hecho: Rehecho en AnimacionesChaman: la IK de dos huesos ya no voltea el antebrazo (el giro peor entre fotogramas baja de 159° a 75°, y solo en el golpe); alza el bastón por encima de la cabeza con anticipación más larga (0,2 s) y clava agachándose. En las fotos el bastón se queda plantado porque el lab no lo agarra; en el juego lo agarra Pj3D.agarrar_baston. 7/12, Pablo: «están los brazos metidos dentro del cuerpo»: los codos van ahora hacia fuera, a los lados (POLO_CLAVAR), y no hacia abajo.
- **goblin_chaman · death** (sin rol). Qué pasaba: Pablo: «Brazo derecho muy pegado. El baston quedo firme, hazlo desaparecer cuando muera.» Qué se ha hecho: Pablo: «brazo derecho muy pegado; el bastón, hazlo desaparecer cuando muera». El brazo derecho se abre 22° hacia fuera del cuerpo (el giro sigue al cuerpo mientras cae). El bastón se oculta al morir, al ser empujado, al levantarse y al ahogarse (Pj3D.EQUIPO_OCULTO_EN); en estas fotos se ve porque el lab no lo esconde.
- **goblin_chaman · lanzar** (lanzar). Qué pasaba: Movimiento muy pequeño para un lanzamiento: el brazo izquierdo apenas se mueve hacia delante y el cuerpo no gira ni carga peso. En la vista 3/4 el bastón queda delante de la cara y la bola junto al gorro todo el clip, y a 0.53 s el antebrazo derecho pega un tirón (se ve el bastón separarse de golpe en la vista de lado). Qué se ha hecho: Pablo: «haz el arreglo que propones». Rehecho (AnimacionesChaman._estado_lanzar): echa el bastón atrás por encima del hombro con el cuerpo hacia atrás y el brazo libre apuntando (0,40 s), lo lanza estirando el brazo con el tronco volcado adelante y el brazo libre atrás (0,55 s), aguanta y vuelve. La mano del bastón va por su lado derecho, no delante de la cara, y a 14 cm del hombro (antes 6: codo cerrado del todo).
- **grandmaster · charged_spell_cast_001** (cast). Qué pasaba: Los huesos de la túnica deforman la malla: a 0.54 y 2.17 s las mangas y faldones se estiran hacia arriba como láminas planas por encima de la cabeza, y a 1.07 s (agachado) el faldón se aplasta y se alarga por el suelo. El esqueleto del cuerpo se mueve bien; lo que falla es la ropa. Qué se ha hecho: Las mangas anchas van pesadas a brazo y antebrazo, no a huesos de ropa: al alzar las manos subían como láminas. Ahora brazo y antebrazo no pasan de 40° y 15° sobre la horizontal (lo que sobra se recorta un 85 %): abre los brazos en vez de alzarlos y las mangas caen (0,54 y 2,17 s). Lo mismo en el 002. QUEDA: al arrodillarse (1,07 s) el faldón se aplasta porque va pesado a las piernas; eso es de pesos del modelo (Blender), no de la animación.

## Mal: hay que arreglarlas

- **goblin_warrior_chibi · ManoQuemada** (mano_quemada; peor instante 0.97 s). A 0.96-0.97 s se lleva la mano izquierda a la boca sin soltar el escudo: en la vista de lado el escudo y el antebrazo se meten en la cara. Termina (1.19 s) con los dos brazos abiertos y rígidos en cruz, sin parecerse a la pose inicial. El cambio de 0.00 a 0.23 s (la maza cruza delante del pecho) es muy brusco. Arreglo: Abrir el codo izquierdo para que el escudo quede fuera de la cabeza (o soplar sin acercarlo tanto), terminar en una pose cercana al idle y suavizar la entrada de 0.00 a 0.23 s. Pablo: «La animación elegida no es correcta debe ser una animación de sacudirse el fuego desde idle 02» (Pendiente).

## Mejorables

- **goblin_asesino · drowning** (drown; peor instante 0.40 s). Es un pataleo de pie con rodillas altas: las rodillas doblan bien (no hay rodilla al revés) y los muslos hacia atrás son la patada. Lo que falla es que las dagas siguen en las manos y en 0.40-0.57 s y 1.28-1.92 s la hoja de la daga izquierda cruza la cara y el gorro en ambas vistas. Además, con los pies en el suelo se lee más como baile que como ahogarse. Arreglo: Abrir los brazos (más separación de la cabeza) o esconder las dagas durante el ahogamiento; hundir la raíz si el juego no la baja ya. Pablo: «Cuando se ahogue quitale las dagas.» (Necesita cambios).
- **goblin_base · chop** (talar; peor instante 2.20 s). Sin hacha visible: a 1.77 s sube los dos brazos tras la cabeza y las manos se meten en el gorro/pelo (vista de lado), y a 2.20 s se dobla tanto que la cabeza baja hasta las rodillas y el gorro mira al suelo; parece una reverencia o un vómito más que un hachazo. Arreglo: Limitar la flexión de columna en el golpe (cabeza a la altura de la cadera como mucho, doblando más las rodillas) y separar las manos del gorro en el alzado de 1.77 s.
- **goblin_warrior_chibi · Drowning** (drown; peor instante 1.92 s). Mismo pataleo que el asesino. Las piernas están bien, pero sigue con maza y escudo: el escudo tapa la cara a 0.40 s y la maza pasa pegada o dentro de la cabeza y el pelo de 0.64 a 1.92 s (vista de lado) y a 2.56-3.19 s (vista 3/4). Arreglo: Separar los brazos de la cabeza o soltar/ocultar la maza y el escudo al ahogarse.
- **goblin_warrior_chibi · Empujado** (empujado; peor instante 0.03 s). El primer fotograma (encorvado) y el de 0,03 s (erguido y en el aire) no casan: la cadera salta 0,44 alturas en un fotograma. Acabar tumbado es lo previsto (luego va «levantarse»). Arreglo: Quitar el primer fotograma del clip construido (Pj3D._construir_clip) o empezar desde 0,03 s; la mezcla de entrada tapará el resto.
- **goblin_warrior_chibi · SlapReaction** (hit; peor instante 1.93 s). La reacción es natural (cabeza girada por la bofetada, recupera la guardia), pero dura 4.83 s y da casi media vuelta (de espaldas a 1.93 s). Para el rol [hit] es demasiado larga: deja al enemigo aturdido mucho tiempo. Arreglo: Usar solo el primer tramo (~0-1.2 s) para el impacto y mezclar a la guardia, o reservar el clip para un aturdimiento.
- **grandmaster · walking** (walk; peor instante 0.73 s). A 0.73 s (vista 3/4) la pierna derecha cruza por delante de la izquierda, como si anduviera sobre una cuerda. En la vista de lado (0.21-0.42 s) las piernas atraviesan la túnica y asoman trozos oscuros por detrás. Arreglo: Abrir un poco la base de apoyo para que no se crucen las piernas; revisar los pesos o la física de la túnica para que no se atraviese.
- **inquisidor · Double_Combo_Attack** (attack; peor instante 1.50 s). El combo con giro se lee. Pero a 1.50 s se queda sobre una pierna con la otra echada atrás, la cabeza muy inclinada hacia atrás y el brazo derecho doblado encima de la cabeza (vista de lado): parece que va a caerse de espaldas, sin equilibrio. A 0.83 s la capa tapa las piernas en el giro, que es normal. Arreglo: Adelantar el tronco y la cabeza a 1.50 s para que el centro de masas caiga sobre el pie de apoyo.
- **jugadora_intermedia · Walking** (walk; peor instante 0.21 s). Paso bueno y bucle limpio, pero al bracear, la mano derecha pasa por dentro del libro de la cadera (0.21 s y 0.62 s, vista 3/4 y de lado). Los pies se cruzan un poco en la línea, normal en un paso femenino. Arreglo: Abrir un poco el brazo derecho hacia fuera, o mover el libro algo más atrás en la cadera.
- **moura_viajera · Idle** (idle; peor instante 2.40 s). Es un idle de «mirar alrededor» en el que gira todo el cuerpo y los pies: de 0.00 a 2.40 s pasa de dar la espalda a mirar casi de frente a la cámara de lado y luego vuelve. En el juego se verá como si el personaje cambiara de dirección sin moverse. Arreglo: Limitar el giro a cabeza y hombros (máximo 30-40°) dejando cadera y pies fijos, o usar este clip solo como variante ocasional.
- **moura_viajera · Running** (run; peor instante 0.43 s). Carrera viva, pero la pierna de atrás sube tanto (talón a la altura de la cadera, 0.10 y 0.43 s) que la bota atraviesa la falda y asoma por detrás. A 0.51-0.57 s las piernas se cruzan por delante. Arreglo: Reducir la flexión de rodilla y el muslo hacia atrás en la fase aérea, para una zancada más corta que encaje con el vestido, y abrir un poco los apoyos.
- **moura_viajera · Talk_with_Left_Hand_Raised** (talk; peor instante 4.63 s). El gesto se ve natural, con la mano derecha en la cadera y la izquierda gesticulando. Al cerrar el bucle el brazo izquierdo salta: a 4.62-4.63 s el codo está abierto hacia fuera a la altura del hombro (vista de lado) y a 0.00 s vuelve pegado al pecho. Arreglo: Fundir el final con el inicio (unos 0.2 s de mezcla) o recortar donde coincidan.
- **pedro_chosco · Running** (run; peor instante 0.27 s). Carrera de velocista con el talón hasta el glúteo (rodillas cerradas del todo a 0.27 y 0.53 s). La pierna atraviesa la túnica larga y asoma la espinilla por delante (0.25-0.27 s). Además no le pega a un anciano. Arreglo: Bajar la flexión de rodilla y la altura del talón (zancada más corta y pesada) para que las piernas queden dentro de la túnica.
- **ranger_human · Idle** (idle; peor instante 3.57 s). Los brazos se quedan abiertos y separados del cuerpo en pose casi de A todo el clip, como un maniquí. A 3.20-3.57 s el brazo izquierdo atraviesa la piel de lobo del hombro (vista 3/4). Arreglo: Bajar los brazos más pegados al cuerpo y evitar que el izquierdo entre en la piel de lobo en 3.2-3.6 s.
- **santa_compana_cruz · CollectObject** (pick_up, cast_recoger; peor instante 2.20 s). La cruz de pie en las fotos es por diseño: en el juego la recoge del suelo una ánima de VELA (sin cruz en la mano) y el clip se recorta de 0,5 a 4,7 s (AnimaCompana3D.recoger_cruz). Lo que sí se ve es que al agacharse la capa queda hecha un montón (2,2 s), rodillas cerradas del todo. Arreglo: Bajar menos la cadera (rodillas a unos 120°) o cambiar el clip por uno de recoger inclinándose, sin ponerse en cuclillas.

## Fuera del catálogo

- elemental_bosque · attack: Pablo: Validada
- elemental_bosque · walking: Pablo: Validada
- goblin_asesino · AtaqueDoble: se ve bien
- goblin_asesino · paso_lado: se ve bien
- goblin_chaman · Running: Pablo: Descartada
- goblin_chaman · trazar: Pablo: Descartada
- goblin_warrior_chibi · LeftSlash: se ve bien
- golem_piedra · hit: Pablo: Validada
- jugadora_intermedia · agacharse: Pablo: Validada
- jugadora_intermedia · CastOneHandUp: Pablo: Validada
- jugadora_intermedia · Dead: Pablo: Validada
- jugadora_intermedia · MageSoellCast003: Pablo: Validada
- jugadora_intermedia · saludo: Pablo: Validada
- jugadora_intermedia · Walk002: Pablo: Validada
- santa_compana_cruz · RollDodge: No se usa en el juego: solo la jugadora rueda (el rol «roll» lo pide jugador_3d). Si algún día la Santa Compaña esquiva, mejor un deslizamiento fantasmal que esta voltereta.
- elemental_bosque · cast: Pablo: Validada
- goblin_archer_chibi · ArcheryShot: Pablo: Descartada
- goblin_chaman · Scheming_Hand_Rub: Pablo: Descartada
- goblin_warrior_chibi · Levantarse: Pablo: Validada
- goblin_warrior_chibi · Walk002: Pablo: Validada
- golem_piedra · levantarse: Pablo: Validada
- jugadora_intermedia · cargar_idle: Pablo: Validada
- jugadora_intermedia · ChargedSpellCast001: Pablo: Validada
- jugadora_intermedia · Idle: se ve bien
- jugadora_intermedia · Mixamo_Voltereta: se ve bien
- jugadora_intermedia · SwimForward: Pablo: Validada
- santa_compana_cruz · Running: Artefacto de las fotos: la cruz (PiezaApoyada3D) sigue a la mano con suavizado y en fotos sueltas no le da tiempo. Grabada en marcha de verdad, la cruz va con la mano.
- elemental_bosque · hit_fire: Pablo: Validada
- goblin_archer_chibi · Dead: se ve bien
- goblin_asesino · guardia: se ve bien
- goblin_asesino · run: se ve bien
- goblin_base · dig: se ve bien
- goblin_chaman · Talk_with_Left_Hand_on_Hip: se ve bien
- golem_piedra · attack: Pablo: Descartada
- inquisidor · Running: se ve bien
- jugadora_intermedia · CastOneHandGround: Pablo: Validada
- jugadora_intermedia · coger_lanzar: Pablo: Validada
- jugadora_intermedia · MageSoellCast002: Pablo: Validada
- jugadora_intermedia · Running: Pablo: Validada
- jugadora_intermedia · UAL_Romper: Pablo: Validada
- moura_viajera · Walking_Woman: se ve bien
- santa_compana_cruz · Walking: se ve bien
- jugadora_intermedia · CastOneHandFront: Pablo: Validada
