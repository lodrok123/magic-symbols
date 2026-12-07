# Los dos puzles de línea de la cueva (7/12/2026)

Pablo (chat, 7/12), a la pregunta «¿Diseño ya los dos puzles de línea para la sala de la salida?»: «Sí, diséñalos».

Son las dos ideas del `docs/MAPA CONCEPTUAL DEMO.xlsx` que Pablo aceptó como idea y que quedaron sin diseñar al rehacer la Cueva de Terra Fina (`docs/CUEVA_TERRAFINA_2026-12-07.md`). Las dos usan la **línea**, el glifo que da el cofre legendario del final de la cueva.

- **Para jugarlos:** `tools\probar_ptlineacueva.cmd` (nivel de playtest `PtLineaCueva`, estilo cueva, kit con fuego, flecha y línea). Alt+1 lleva a las raíces y Alt+2 a la fila.
- **Fotos:** `docs/capturas/linea_cueva_2026-12-07/hoja.jpg` (antes, durante y después de cada solución, lanzada de verdad). Las hace `herramientas/captura_pt_linea_cueva.gd`.
- **Estado:** las dos plantillas tienen `; validacion pendiente`. **No están puestas en `Cueva_Terrafina`** hasta que Pablo las acepte.

## 1. «La fila que se apaga» (`haz_fila_braseros`)

Del Excel: cuatro braseros seguidos que se apagan solos a los pocos segundos. Uno a uno con la flecha no da tiempo; el haz los enciende todos de una pasada. Nota de Pablo: «debe quedar justo después de obtener línea al final de la cueva».

- Son **cuatro antorchas de pared** (el mismo brasero, `modelo=pared`) en fila a lo largo de un muro. Cada una se apaga sola a los **3 s** (`dura=3`). Un tótem cuenta las cuatro y da la señal (`luces.todos`) cuando arden a la vez. Es de tipo `salida`: abre la puerta o el puente al que se enlace.
- **Solución:** fuego + línea horizontal ×3 (haz de 6 casillas), lanzado desde el extremo de la fila y a lo largo de la pared.
- **Por qué antorchas de pared y no braseros de pie:** el haz se para en la primera casilla bloqueada, y un brasero de pie bloquea la suya. Medido: con braseros de pie el haz solo prendía el primero. La antorcha de pared deja libre su casilla.

## 2. «Las raíces que rebrotan» (`muro_fuego_raices`)

Del Excel: una fila de raíces secas cierra un pasillo ancho y rebrota si solo se quema una parte; el muro de fuego la quema entera a la vez. Nota de Pablo: «puede ser el bloqueo de la salida de la cueva» (sin cofre: el muro de fuego es la puerta).

- Tres raíces (`seto … rebrota=$ID`) cierran una boca de tres casillas. Es de tipo `paso`: el puzle es la barrera.
- Las raíces no se pasan la llama. Cuando una acaba de arder, solo se consume si **las tres prendieron a la vez** (con menos de 1 s de diferencia). Si no, **rebrota**: vuelve a estar sana y sin chamuscar.
- **Solución:** acercarse a las raíces y lanzar fuego + línea vertical ×3 (muro de fuego de 3 casillas de ancho). Prenden las tres juntas y caen.
- **Medido:** el muro de fuego nace pegado a la jugadora. Lanzado a dos casillas de la fila, no la alcanza.

## Pieza nueva y retoques de código

1. **`rebrota`** (`escenas/puzle.gd` y `Reactivo3D` en `objetos/objetos_3d.gd`). Los setos con el mismo valor forman una familia: no pasan la llama y rebrotan si la familia no arde entera a la vez (`REBROTE_VENTANA` = 1 s). Además, el seto tiene una condición nueva, `consumido`.
2. **Haz y antorchas de pared** (`magia/hechizo_vivo.gd`, `_haz_antorchas_pared`). La antorcha de pared cuelga del muro, fuera de la recta del haz, pero su casilla del mapa es la de suelo de delante. Ahora el haz que recorre esa casilla también la golpea. Solo afecta a las antorchas de pared.
3. **Antorchas de pared en la cueva** (`objetos/brasero_pack.gd`, `PARED_CUEVA`). En estilo cueva la roca llena toda la casilla de muro, y la antorcha quedaba enterrada: no se veía ni encendida. Ahora se cuelga en la cara de la roca. En ruinas no cambia nada.

## Comprobado

Con el comprobador de plantillas (`herramientas/comprobar_puzles_agua.gd -- haz_fila_braseros muro_fuego_raices`): **9 de 9 OK**.

| Plantilla | Prueba | Resultado |
|---|---|---|
| fila | solución: haz de fuego ×3 | las cuatro arden a la vez a los 0,3 s |
| fila | 4 flechas, una cada 1,3 s | no resuelve: la primera ya se ha apagado |
| fila | nada | no resuelve |
| fila | una flecha | prende una y se apaga sola a los 3 s |
| raíces | solución: muro de fuego ×3 | las tres caen a los 3,6 s y se cruza andando |
| raíces | 3 flechas, una cada 1,3 s | ninguna cae |
| raíces | una flecha al centro | no cae ninguna (una flecha prende como mucho dos vecinas) |
| raíces | nada | no resuelve |
| raíces | una flecha y esperar | la raíz rebrota y se puede volver a prender |

También pasan sin cambios las plantillas que ya usaban el haz y los braseros: `dos_riegos`, `rv14_setas_veneno`, `rv18_gotera_brasero`, `rv28_rele_gotera` y `t3_braseros_reja` (15 de 15 OK).

En el nivel `PtLineaCueva`, con el juego entero cargado, la captura afirma lo mismo: 14 de 14 OK, incluido cruzar andando la boca que cerraban las raíces.

## Lo que no está hecho

1. **Sin jugar a mano.** El comprobador lanza los hechizos sin el tiempo de trazar los glifos. El margen real contra la flecha es mayor que el medido (1,3 s entre flechas es más rápido de lo que se puede trazar), pero falta que Pablo lo juegue.
2. **Orden en el nivel Pt:** el generador ha puesto las raíces antes que la fila. En la cueva irían al revés: la fila nada más coger la línea y las raíces cerrando la salida.
3. **Aspecto de las raíces:** son los setos secos del juego. Se leen como matorral seco, no como raíces que salen de la roca.
4. **Meterlos en `Cueva_Terrafina`**, en la Sala de la salida, cuando Pablo los acepte.
