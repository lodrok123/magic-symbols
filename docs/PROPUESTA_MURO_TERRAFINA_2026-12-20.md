# El Muro en la Cueva de Terra Fina: qué puzles añadir (propuesta, 20/12/2026)

**Decisión de Pablo (chat, 20/12):** el Brazal del Resguardo se gana en la cabaña del guardabosques, antes de la pelea con el Canouro. El Muro se gana en la Cueva de Terra Fina, para que el combate del Xigantón tenga más riqueza visual. Por eso la cueva necesita puzles de muro.

Esta propuesta parte del recorrido del guion de Pablo (receta `cueva_terrafina_v3`, nivel `CuevaTerrafinaPrototipo01`). La cueva de la ruta (`Cueva_Terrafina`) todavía es la generada el 11/12 y no tiene la sala del rostro.

## Lo que ya hay

- **El Xigantón ya usa el muro** (`enemigos/elemental_jefe.gd`):
  - un muro de fuego que le toca lo prende y lo deja aturdido (con 4 s de recarga);
  - un muro sobre la charca, o entre él y la charca, no le deja beber para curarse;
  - el muro quema las enredaderas que cubre, que paran las flechas.

  Hoy nadie llega a la pelea con el muro, así que todo eso no se ve.
- **Plantillas de muro aceptadas**, todas del bosque y de **3 casillas**: `b1_cortina_zarzas` (la cortina de zarzas) y `b1_tres_braseros` (épico de tinta). `muro_fuego_raices` (las raíces que rebrotan, de cueva) está en «ajustes»: el 8/12 Pablo no podía pasarla. La cortina es esa misma idea, arreglada con el muro pegado a la mano y una marca en el suelo.
- **Lo que deja libre el Brazal:**
  - el cofre legendario del nicho alto de la sala del rostro;
  - la sala `tf_guardia_limos`, que solo tenía sentido con la guardia.

## El problema que hay que resolver primero

**En la cueva solo hay 2 huecos por página** (`HUECOS_RUTA_DEMO = 2`). El tercero lo da el cofre del Xigantón, después de la pelea. **Corrección (medido el mismo 20/12):** hoy el muro solo da anchos impares (1 raya = 1 casilla, 2 rayas = 1 casilla, 3 rayas = 3 casillas). Pablo decidió usar muros de 2 glifos y reducir los puzles a 2 piezas, así que hay que hacer que **2 rayas cubran 2 casillas**. Las plantillas de muro aceptadas piden 3 rayas, y las pruebas del jefe (`prueba_elemental_jefe.gd`) lanzan un muro de 3. Hay que pasarlas a 2 casillas y comprobar que el aturdimiento y lo de la charca siguen funcionando con un muro de 2.

## Propuesta: enseñar, practicar y examinar antes del jefe

Recorrido actual: boca → grieta → galería → raíces dormidas → puente → **rostro** → guardia y limos → sala central (1.ª visita) → galería minera → vena recta (haz) → fila → sala central (2.ª visita) → Xigantón.

| # | Dónde | Puzle | Qué enseña | Coste |
|---|---|---|---|---|
| 1 | Sala del rostro | El cofre del nicho alto da **el Muro** en lugar del Brazal | — | Muy bajo: cambiar el `da` del cofre |
| 2 | Camino principal, en el sitio de `tf_guardia_limos` | **Las raíces que rebrotan, de 2 casillas.** Dos raíces cierran un paso de 2; con flecha rebrotan; un muro de 2 pegado a ellas las tumba a la vez. Lleva la marca en el suelo de la cortina | **Enseñar**: no se sigue sin el muro | Bajo: la plantilla existe, solo cambian el ancho y la marca |
| 3 | Ramal, cofre común | **Los dos braseros que se apagan.** `b1_tres_braseros` pasado a cueva con dos braseros de pie (se apagan a los 1,5 s) y un tótem. Con flechas no da tiempo; el haz lo cortan los braseros de pie | **Practicar** con premio | Bajo: copia de una plantilla aceptada |
| 4 | Camino principal, antes de la sala central (o en la galería minera) | **El brasero tras las enredaderas.** Dos enredaderas como las del jefe protegen un brasero. La flecha choca contra ellas («¡Enredadera!»); el muro las quema y luego una flecha enciende el brasero | **Examinar** y ensayar la regla del jefe: *la flecha se para en la enredadera, el muro la quema* | Medio: hay que poner `Enredadera3D` como pieza de puzle |
| 5 | Sala central, 2.ª visita (opcional) | La reja hacia el Xigantón pide **haz y muro**: la mecha de resina con el haz, como hoy, y dos raíces que rebrotan con el muro | Combinar las dos páginas (Haz y Muro no caben en la misma) | Medio: retocar el lugar a mano |
| 6 | Ramal de combate (idea, sin medir) | **Cortar el paso**: gatopedros que cargan por un pasillo de 2 casillas; el muro los frena y los quema | Ensayar el muro como defensa, igual que en la pelea | Por medir: no sé si los gatopedros se paran ante un muro de fuego (el jabalí del Bosque 02 sí) |

**Mi recomendación:** hacer 1, 2, 3 y 4. Con eso la cueva cumple enseñar → practicar → examinar, y el 4 deja a la jugadora entrando en la arena sabiendo ya qué hacer con las enredaderas. El 5 depende de que la sala central no quede demasiado cargada. El 6, solo si al medir los gatopedros respetan el muro.

## Lo que arrastra el cambio

- **Bosque 01:** deja de dar el muro. Sobra `b1_piedra_muro`, la piedra del muro de `Bosque01Prototipo01`. La cortina de zarzas y los tres braseros se quedan como **examen del muro de 3**, ya con el tercer hueco. El Bosque 01 se queda con el rebote a mitad.
- **Cabaña del guardabosques:** gana el cofre del Brazal y la primera prueba de la guardia (las 3 rachas de MS-532, que estaban pensadas para la sala del rostro). Hay que pensar quién lanza esas rachas en la cabaña.
- **Código:**
  - `Niveles.HECHIZOS_RUTA` y la cueva: el muro entra desde la sala del rostro;
  - la guardia empieza apagada hasta la cabaña (MS-527);
  - `SalaCaraGiamonios.txt`: el cofre pasa de `da=brazal_resguardo:1` a `glifo=muro`.
- Los puzles 2, 3 y 4 se validan antes en el laboratorio de conceptos, como una tanda `docs/conceptos/terrafina_muro`.
