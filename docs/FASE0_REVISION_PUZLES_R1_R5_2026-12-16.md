# Fase 0: los 44 puzles aceptados frente a R1–R5 (16/12/2026)

Decisión de Pablo (16/12): se adoptan los principios de `PRINCIPIOS_PUZLES_2026-12-16.md` y se empieza por esta revisión. **No se ha cambiado nada**: es la lista de lo que rompe cada regla y una propuesta.

Fuente: las 44 plantillas con `; validacion aceptado` de `herramientas/generador_mapas/catalogo/`, leídas regla a regla, y el código de las piezas que usan (`pulsador_3d.gd`, `receptor_pulso_3d.gd`, `conexiones_puzle_3d.gd`, `puzle.gd`).

Recordatorio de las reglas:
- **R1:** el hechizo no habla con el puzle.
- **R2:** el sensor lee un estado.
- **R3:** la lógica se ve.
- **R4:** cada pieza enseña qué pide, qué mueve y cómo va.
- **R5:** el ciclo se cierra.

## Resumen

| | Puzles |
|---|---|
| Cumplen todo | 14 |
| Rompen alguna regla | 21 |
| Salas de combate (cofre que aparece al limpiar) | 9, aparte |

**Casi todo se arregla por pieza, no por puzle.** Estos cambios cubren 19 de los 21; los otros 2 esperan la pregunta del receptor de pulso:

1. **Pila de agua que lea agua del mundo (R1).** Afecta a 7 puzles.
2. **Botón de cualquier magia → palanca (R1).** Afecta a 2.
3. **Y escrita como dos reglas espejo → pieza `logica` (R3).** Afecta a 5.
4. **Cofre que aparece por una flag → cofre a la vista con cerrojo y surco (R3/R4).** Afecta a 7.
5. **Relojes, pesos y contadores que no se ven (R4).** Afecta a 9.

Algunos puzles caen en más de un grupo.

---

## 1. R1 · El hechizo habla con el puzle

### 1a. Pila de agua (`pulsador modo=agua`): 7 puzles
Hoy solo la activa **el golpe de un hechizo de agua** (`on_spell_hit`). El agua de una tinaja que vuelca, un chorro, un charco o un río no la llena, y el embudo, por su forma, promete justo lo contrario: «échame agua».

Afectados:
- `cb_fuego_y_agua`
- `cb_grieta_pila_placa`
- `cb_reja_que_se_seca`
- `cofre_balsa`
- `dos_riegos`
- `puente_cuerda`
- `riega_pulsador`

En `cb_fuego_y_agua` dejaste esta nota: «repensar la pila para que sea un dispositivo… que se lea que se activa con agua». En `riega_pulsador` y `puente_cuerda` dijiste lo mismo con otras palabras.

**Propuesta:** el embudo mide **cuánta agua tiene dentro**. Cuenta el agua que entra, venga de un hechizo, del simulador de agua o de una tinaja, y se va vaciando por el caño. Se activa al llenarse y se suelta al vaciarse. El `rearme` deja de ser un número oculto y pasa a ser lo que tarda en vaciarse, que ya se ve en la columna con flotador. Las soluciones de hoy siguen valiendo (la flecha de agua sigue llenándolo) y se abren otras nuevas.

### 1b. Botón de cualquier magia (`modo=magia`): 2 puzles
Afectados: `vagoneta_aguja` y `vagoneta_boton`. El botón se lanza con cualquier hechizo: no pide nada del mundo.

En `vagoneta_aguja` ya dijiste «cambiar la aguja con E, no con un hechizo» y «palanca con un asset del pack».

**Propuesta:** el lanzamiento de la vagoneta pasa a una **palanca que se acciona con E**, como la aguja. El reto de los dos puzles está en el recorrido y en el muro, no en el botón.

### 1c. Receptor de pulso: 2 puzles
Afectados: `cb_eco_brasero_prensa` y `cristal_receptor` (este solo con pulso de fuego). El receptor escucha el hechizo de pulso.

**Pendiente de tu respuesta** en «Decide Pablo» («¿los sensores leen solo estados del mundo, también el receptor de pulso?»). No se toca hasta entonces.

---

## 2. R2 · El sensor lee un golpe

Todo lo que rompe R2 son las mismas piezas de R1: la pila y el botón reaccionan a un impacto. Las demás ya leen un estado:
- brasero (`is_lit`);
- placa (peso encima);
- molino (caudal);
- puerta (abierta);
- contador (n encendidos).

Con 1a y 1b, R2 queda cumplida en los aceptados. El receptor depende de 1c.

---

## 3. R3 · Lógica que no se ve

### 3a. Y escrita como dos reglas espejo: 5 puzles

| Puzle | Y entre | Lo que abre | ¿Se ve hoy? |
|---|---|---|---|
| `cb_brasa_placa_pinchos` | brasero apagado + placa | reja | Sí: un cerrojo por condición |
| `cb_eco_brasero_prensa` | receptor + brasero | reja | Sí |
| `cb_fuego_y_agua` | brasero + pila | reja | Sí |
| `cb_grieta_pila_placa` | pila + placa | reja | Sí |
| `dos_riegos` | dos pilas a la vez | flag → cofre | **No** |

Las cuatro con reja ya cumplen R3 de cara a la jugadora, porque el surco y los cerrojos se ven; solo el texto está duplicado. **Propuesta:** pasarlas a la pieza `logica` cuando exista (fase 1), sin cambiar lo que se ve. `dos_riegos` necesita además 4a.

### 3b. Memoria con flag invisible
- `contrafuego`: el barril explota → flag → abre la puerta. La memoria no se ve, pero la puerta abierta ya es la memoria. **Propuesta:** quitar la flag intermedia; la puerta se abre directamente.
- `puente_cuerda`: el puente vuelve a tenderse al cargar la partida por una flag. Es correcto: es guardado de partida, no lógica del puzle. **Se queda.**

### 3c. Incoherencia: `pista_dos_piedras`
La verja se abre con **una** placa (`pa`) y el cofre necesita **las dos**. Las dos piedras no se ven unidas a nada. **Propuesta:** una sola condición visible. O las dos placas abren la verja, cada una con su cerrojo, y el cofre queda detrás; o cada placa con su cosa. Antes de tocarlo, conviene que me digas qué querías que pasara.

---

## 4. R4 · Lo que no enseña qué mueve o cómo va

### 4a. Cofre que aparece por una flag: 7 puzles (no de combate)
Afectados:
- `braseros_premio`
- `buscar_farol_movil`
- `contrafuego`
- `dos_riegos`
- `lava_roca_peso`
- `piedra_premio`
- `pista_dos_piedras`

El cofre no está, y aparece cuando se cumple algo, sin nada que una la causa con el cofre: no enseña «qué mueve».

**Propuesta:** el cofre está **a la vista desde el principio, cerrado con un cerrojo por condición**, y el surco va del activador al cofre. Hay que ampliar `conexiones_puzle_3d.gd`, que hoy solo llega a puertas y compuertas (fase 1/4). Así se ve el premio y se ve qué lo abre, que es el ejemplo de Zelda.

**Salas de combate** (9: `arena_reactiva`, `arqueros_a_cubierto`, `brasa_y_agua`, `coraza_en_el_charco`, `guardia_del_cofre`, `limos_entre_columnas`, `manada_al_salto`, `mojados_y_debiles`, `verraco_entre_columnas`): que el cofre aparezca al limpiar la sala es una convención que se entiende sola. **Propuesta:** se quedan como están.

### 4b. Relojes que no se ven

| Puzle | Reloj |
|---|---|
| `rele_braseros` | el último brasero se apaga a los 6 s (`dura=6`) |
| `rio_lava` | la lava vuelve a los 10 s (`vuelve=10`) |
| `lava_roca_peso` | la lava vuelve a los 22 s (`vuelve=22`) |
| `puente_aliviadero` | la compuerta tarda 8 s (`tarda=8`) |

Los relojes de la pila ya se ven (la columna gotea). **Propuesta (fase 4):** que la llama mengüe, que la costra de la lava se agriete y que la compuerta suelte un hilo que crece antes de abrir. Es la regla 2 del temporizador del 21/11: «avisa antes de acabar».

### 4c. Placas de peso que no dicen cuánto
Afectados: `piedra_premio`, `pista_dos_piedras`, `vagoneta_aguja` y `vagoneta_pista`, todos con `peso=3`. La jugadora sola no la hunde, y nada lo dice.

**Propuesta:** la losa grande con argolla y la huella del bloque (ya modelada el 3/12) en todas las placas con `peso>1`. Se cruza con MS-404 («placa de peso: que pese con cualquier tierra»).

### 4d. Contador que no dice cuántos faltan
Afectados: `braseros_premio`, `braseros_puerta` y `rele_braseros`.

**Propuesta:** un tótem con una cuenca por brasero que se enciende con cada uno (punto 4 de la propuesta de objetos poco claros del 7/12).

### 4e. Ya anotado por ti
Ya están en MS-477:
- `coraza_en_el_charco`: la textura de la coraza;
- `riega_pulsador`: la placa;
- `puente_cuerda`: los assets.

---

## 5. R5 · El ciclo se cierra (lo que ya hacemos bien)

Estos aceptados ya dan **dos vueltas** de hechizo → mundo → mecanismo → mundo. Son el modelo a seguir en la tanda de la fase 5:

| Puzle | Las dos vueltas |
|---|---|
| `cofre_balsa` | el agua llena el foso → la balsa flota y trae el cofre; el fuego abre el tapón y lo vacía |
| `lava_roca_peso` | el agua enfría la lava → se puede empujar la roca → la placa |
| `puente_aliviadero` | el fuego quema la compuerta → baja el agua → la cuerda y el puente |
| `lf_eje_resina` | el fuego quema la resina → el agua mueve el molino |
| `hielo_pista` y `vagoneta_boton` | un objeto del mundo hace el trabajo |

Los de una sola vuelta (`escondite_muro`, `barril_muro`, `riega_pulsador`, `lm_*`, `rio_lava`) **están bien como «enseña»**: no hay que cambiarlos.

---

## 6. Los que cumplen todo (14)
1. `barril_muro`
2. `cb_contrapeso_mazo`
3. `cb_grieta_brasero`
4. `escondite_muro`
5. `escudo_flechas`
6. `hielo_pista`
7. `lf_eje_resina`
8. `lm_escalones_tierra`
9. `lm_escudo_en_marcha`
10. `lm_puente_moldeado`
11. `pared_hueca_nicho`
12. `puente_raices`
13. `cb_brasa_placa_pinchos` (solo el texto duplicado de 3a)
14. `buscar_farol_movil` (solo el cofre de 4a)

Un matiz: en `cb_contrapeso_mazo` el surco no llega al mazo, porque las conexiones no cubren `mecanismo`. Y en todos los de tipo «salida» (la puerta está en el mapa, no en la plantilla) el surco solo se dibuja si esa puerta queda a 10 casillas o menos. Se resuelve en la fase 4 al ampliar las conexiones.

---

## 7. Orden propuesto de arreglos

| # | Arreglo | Puzles | Fase | Tamaño |
|---|---|---|---|---|
| 1 | Pila que lee el agua del mundo | 7 | ahora (sensor) | medio: `pulsador_3d.gd` + simulador de agua; las pruebas de los 7 deben seguir pasando |
| 2 | Palanca con E en las vagonetas | 2 | ahora | pequeño |
| 3 | `contrafuego` sin flag y `pista_dos_piedras` coherente | 2 | ahora | pequeño (este, tras tu respuesta) |
| 4 | Pieza `logica` y paso de las 5 Y espejo | 5 | fase 1 | grande |
| 5 | Cofre a la vista con cerrojo y surco | 7 | fase 1/4 | medio |
| 6 | Relojes, peso y contador visibles | 9 | fase 4 | medio, necesita assets |

Cada cambio en un puzle aceptado pasa por su prueba automática (`; prueba` en `comprobar_puzles_agua`) y, como cambia lo que ves, vuelve al laboratorio de conceptos (nivel 2, en el juego) para que lo valides.
