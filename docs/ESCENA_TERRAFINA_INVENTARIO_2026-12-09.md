# Cueva de Terra Fina: ¿podemos montar una escena con todo? (9/12/2026)

Pablo: «revisa todos los elementos usados para ver si podemos montar una escena con terrafina».

**Respuesta corta: sí.** Ya existen todas las piezas: un nivel jugable con los puzles aceptados, un suelo aceptado, un aspecto de arte
aceptado y una identidad propia. Pero viven en **cinco escenas distintas**, sobre **dos mapas distintos**, y cada capa se hizo para su
escena de prueba. Montarlas juntas es trabajo de integración, no de crear cosas nuevas. Cargan sin errores el nivel real
(`PruebaCueva_Terrafina`) y el piloto V5, tras refrescar la caché de clases con `--import`.

## 1. Qué hay y en qué estado

| Pieza | Dónde vive | Mapa | Estado |
|---|---|---|---|
| **Nivel jugable rehecho**: pasillo con ramales, 8 puzles, 4 gatopedros | `escenas/PruebaCueva_Terrafina.tscn` | `Cueva_Terrafina` (83 × 53; salas rectangulares y pasillos de 1 casilla) | Los 8 puzles, aceptados en playtest. El nivel, sin jugar entero. Es el de la ruta. |
| **Suelo** (prueba 59: tierra 43 + pie de pared, contactos, zonas, orilla suave, musgo en lugares concretos, lajas, rampas) | `escenas/cueva_suelo_lab.gd` + `suelo_lab_cueva.gdshader`, en `PruebaCuevaTerrafinaLuz` | `CuevaTerrafinaLuz` (el mapa antiguo, copiado) | **Aceptado** (MS-298: «Sí, llevarlo al nivel»). Tarjeta en «Por hacer». |
| **Muros homogéneos** (una roca de Lost Cave a escala 1; lajas finas en tabiques) | `presentacion/paredes_lostcave.gd`, modo `homogeneo` | cualquiera | Pedido por Pablo, sin veredicto propio. El nivel real sigue con el kit de Tripo. |
| **Luz** (tenue: techo, relleno frío y antorchas) | `escenas/cueva_terrafina_luz.gd` (fila 1 de `LUCES`) | cualquiera | Pedida por Pablo; falta confirmarla jugando (MS-297). |
| **Aspecto de arte, piloto V1–V5** (luz por sala, afloramientos, zócalo, masas, musgo plano, hitos, recorrido, oclusión, 4 sombras) | `laboratorios/piloto_cueva/` (cada versión hereda de la anterior) | `CuevaTerrafinaLuzV3` | **V5 aceptada** («así está bien», 7/12). |
| **Identidad** (camino = obra moura, rostro de Giamonios con cascada, savia, piedra cálida) | `laboratorios/identidad_cueva/MuestraIdentidadCueva.tscn` (una sala) | el del nivel real | En playtest, sin jugar. Pregunta abierta: el color de la savia. La piedra cálida ya está en el nivel real. |
| **Puzles de línea** (fila que se apaga, raíces que rebrotan) | nivel `PtLineaCueva` | propio | Playtest hecho: **«a cambiar»**. Faltan los ajustes; luego van a la sala de la salida. |
| **Arena del elemental** (jefe, columnas que caen) | nivel `PtJefeElemental` | propio | Pendiente de meterla en la ruta (MS-211). |
| **Pasadizo de Terra Fina** (concepto con guion: oasis, losa de ruina, elemental al final) | `escenas/PruebaPasadizoTerraFina.tscn` | `PasadizoTerraFina` | Sin jugar. Usaba la **barrera**, retirada el 8/12. |
| **Paredes de altura, acabado C** | `laboratorios/lab_alturas/` | propio | Decidido el C; montado solo en el laboratorio, en «Para revisar». |
| **Agua** (acabado C, flotantes) | global | — | En todo el juego. **El nivel rehecho no tiene agua «~».** Solo hay agua en la cascada de la muestra de identidad. |

## 2. Qué se puede llevar tal cual y qué hay que adaptar

**Se puede llevar a cualquier mapa** (lee el mapa y se adapta solo):
- el material de suelo y sus máscaras (distancia a pared y agua, densidad de rincón, vegetación);
- los muros homogéneos;
- las antorchas `; antorcha`;
- las sombras de contacto, las piedrecitas al pie y las rocas hundidas;
- la orilla suave y las rampas;
- la luz tenue.

**Hay que rehacerlo para el mapa nuevo**, porque lleva casillas fijas del mapa de prueba:
- **Suelo:** las 2 lajas fijas, las 3 zonas húmedas y el tramo de la rampa (7 casillas).
- **Piloto V3:** afloramientos y luz por sala (28 casillas).
- **Piloto V5:** hitos (10 casillas).
- **Reglas de la prueba:** las salas a las que se salta (14 casillas).

Aquí ayuda mucho que el nivel rehecho ya tenga **sus salas con nombre** (`; zona … nombre=pz_vagoneta_pista`, etc.). La luz por sala, los
hitos y las zonas húmedas se pueden atar a esos nombres en vez de a casillas.

**Lo que no encaja sin una decisión o sin trabajo:**
1. **El vestido del mapa.** Mi generador (`tools/mapa_cueva_terrafina_luz.py`) escribe el atrezo en una copia del mapa. El mapa real lo
   reescribe el generador de mapas (lleva la cabecera GENERADO), así que el vestido iría en un archivo aparte, por ejemplo
   `Cueva_Terrafina_vestido.txt`, leído por la escena. Además, el juego normal no lee `; atrezo`, `; antorcha` ni `; techo` en estilo cueva;
   hoy lo hace el nodo de reglas de la prueba.
2. **Muros de 2 casillas.** Mi generador los pasaba a tabique cambiando la rejilla. En el nivel real no se puede, porque movería los
   puzles. Los tabiques que ya tiene (las filas de pasillos paralelos) sí salen finos.
3. **Pasillos de 1 casilla entre rocas de 2,8 u.** Con la cámara a 30° pueden tapar a la jugadora. La oclusión por rayos del V5 lo cubre,
   pero hay que comprobarlo en estos pasillos.
4. **Los braseros del mapa son de puzle y empiezan apagados.** No pueden ser la luz de la sala. Las antorchas tienen que ir aparte y no
   desvelar los puzles de fuego (relé, dos braseros, tres braseros).
5. **Sin agua.** Orilla, rampas y flotantes no tienen dónde ir, salvo que se añada alguna charca fuera del camino de los puzles.
6. **Coste.** La escena de prueba ya no llegaba a 60 fps con la cámara A (tarjeta en «Por hacer»). El V3 lo resolvió dejando sombra solo
   a las 4 luces más cercanas: hay que traerlo y medir.
7. **Licencias.** Queda una pieza del pack Fantasy Environment (licencia sin confirmar) en la paleta de la mina: `fe_woodenplanks01`. Las de
   Pure Nature que se usen deben tener la cara de arriba gris, no verde (trampa del V4).

## 3. Propuesta

Una escena nueva, `escenas/CuevaTerraFina.tscn`, sobre el **mapa real rehecho**, sin tocarlo: los puzles, las salidas y la ruta siguen
siendo los suyos. Por capas, cada una con capturas antes y después:
1. **Base:** el nivel real con paredes Lost Cave homogéneas y el suelo de la prueba 59 (lo aceptado).
2. **Luz:** la tenue con antorchas puestas por sala (atadas a los nombres de sala), luz por sala del V3 y 4 sombras. Medir el coste.
3. **Vestido:** el del V5 (zócalo, masas, musgo plano, raíces, hitos), regenerado para este mapa en un archivo aparte.
4. **Identidad:** el camino principal con obra moura y la sala del cofre de la línea con el rostro (lo de la muestra), si Pablo la aprueba
   jugándola.
5. **Más adelante**, cuando se decidan: los puzles de línea ajustados, la arena del elemental al final y el acabado C de las paredes.

**Lo que hace falta de Pablo antes de empezar** (tarjeta en «Decide Pablo»): confirmar que la escena va sobre el nivel rehecho
(`Cueva_Terrafina`) y no sobre el pasadizo. Mi recomendación es el rehecho: sus puzles están aceptados y el pasadizo dependía de la barrera.
Para la identidad y la luz no hace falta esperar: entran como capas y se pueden quitar.

## Entrega: escena completa CuevaTerraFina (9/12/2026, capas 1 a 3)

Pablo eligió el nivel rehecho («Sí, el rehecho»). La escena nueva es \escenas/CuevaTerraFina.tscn\ con su script \escenas/cueva_terra_fina.gd\. No toca el mapa \Cueva_Terrafina.txt\ ni \PruebaCueva_Terrafina.tscn\.

- **Capa 1.** Muros Lost Cave homogéneos y suelo de la prueba 59. Las zonas húmedas y las lajas son propias de este mapa (\SUELO_TF\).
- **Capa 2.** Luz «Cueva tenue» del piloto. Cada sala tiene una antorcha de pie junto a la pared y lejos de las piezas de puzle (\SALAS_TF\); las sombras siguen el reparto de V3, con un pozo de luz en la galería de los gatopedros. Las zonas del mapa ya no cambian la luz, porque ponían la luz azul «cueva» encima de la del piloto; conservan su nombre y su rótulo.
- **Capa 3.** El vestido del V5, regenerado para este mapa con \	ools/vestido_cueva_terra_fina.py\ y guardado en \Cueva_Terrafina_vestido.txt\: 216 piezas y 7 antorchas de pared. No se ponen piezas en las casillas de puzle ni en los pasillos de una casilla.
- **Ganchos en los pilotos.** V1, V3, V4 y V5 leen salas, hitos, recorrido y pozos con \_pc_*()\, así que la escena nueva los cambia sin copiar código. Los pilotos se ven igual que antes.
- **Cámara.** Arranca en la cámara A de los pilotos (MS-309, aún sin decidir). Pulsando Ins dos veces se pasa a la del juego.
- **Comprobado.**
  - \herramientas/prueba_cueva_terra_fina_escena.gd\: 24 OK y solo el fallo conocido de las salidas (MS-262). Se llega andando a todas las salas.
  - Coste medido con \herramientas/captura_cueva_terra_fina.gd\: de 7 a 15 ms de GPU por sala a 1280×720; el nivel real cuesta unos 4 ms.
  - Lámina en \Documents/magic-symbols/revision_cueva_terra_fina_2026-12-09/\, hecha con \	ools/laminas_cueva_terra_fina.py\.
- **Falta.**
  - Capa 4, la identidad.
  - Los hitos de la raíz de la entrada y de los cristales, que no encuentran sitio en estas salas.
  - Jugarla entera con enemigos.
