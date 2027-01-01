# Análisis del combate y propuestas de balance (27/12/2026)

Pedido de Pablo: analizar el combate y sus variantes, revisar los datos y proponer cambios. **Nada de esto está montado**: son propuestas, cada una con su número y su sitio en el código.

> **Corregido el mismo 27/12** en `REPASO_ENEMIGOS_Y_DANO_2026-12-27.md`: una sola flecha de fuego mata a un guerrero, y es por la llama del suelo. Lo de «unas cuatro veces lo que el agua» (2.5 y P7) es falso, y P3 no serviría porque cada golpe tumba 2,7 s. Los sustituyen R1 y R2.

## 1. Qué datos hay y cuánto valen

- **Registros de partida en este portátil:** 1.929 archivos (26–29/10 y 24–27/12). Casi todos son pruebas automáticas. Partidas de Pablo con combate hay ocho, 25 minutos en total. Los registros de noviembre y del 5–8/12 no están en esta máquina.
- **La única pelea larga jugada:** Bosque 03 → Canouro, 25/12 (`run_2026-12-25T00-00-05.jsonl`, 640 s; la pelea dura 167 s).
- **Hoy, 27/12:** `SalaDruida`, 84 s, dos guerreros y un druida.
- **Mediciones ya anotadas:** 12 partidas del 14/11 al 5/12 (tarjeta MS-53), auditoría de gamefeel del 6/12 (27 partidas) y las tarjetas MS-1043 (fuego frente a agua y tierra) e «IA de antes de los goblins».
- **Código:** leídas las tablas de `enemigos/combate/combate_datos.gd`, `nucleo/dano.gd`, `nucleo/tinta.gd`, `jugador/guardia.gd` y los enemigos con archivo propio.

Con una sola pelea larga, las propuestas sobre el Canouro son indicios, no medidas. Las de los goblins salen del código y coinciden con todas las partidas que hay.

## 2. Lo que dicen los números

### 2.1 El guerrero no llega nunca (fallo, no balance)

- Persigue a **0,31 u/s**. `enemigos/combate_3d.gd:335` cambia su avance al del clip `walk02` («aproximación andando elegida en la revisión»). La decisión del 5/12 era 2,6 u/s.
- La jugadora anda a 1,12 y corre a 3,0.
- Desde que la ve (5,75 u) hasta poder pegar (1,2 u) tarda **14,7 s**. A 2,6 u/s serían 1,75 s.
- Cada flecha de fuego lo empuja 0,8 u: deshace 2,6 s de su avance. Con una flecha cada 2,6 s no avanza nada.
- En `SalaDruida` (27/12): dos guerreros muertos con dos hechizos separados 10 s, sin recibir un golpe.

Todo lo demás del combate de goblins (guardia, golpe F, fichas de ataque, embestida) se está probando contra un guerrero que no llega.

### 2.2 Aunque corriera, uno solo sigue sin llegar

- Un goblin tiene 50 de vida y defensa 2. La flecha de fuego le quita 11,2 y lo deja ardiendo (18 en 3 s, sin defensa).
- Tres páginas con el mismo hechizo recargan por separado (1,0 s cada una) y el lanzamiento compromete 0,35 s (0,25 de salida + 0,10 de cola). Sale una flecha cada 0,45 s.
- Cuatro flechas y la quemadura lo matan en unos **1,4 s**; tres flechas, en 2,7 s. Coste: 30–40 de tinta.
- Cada impacto le quita 0,6 s de ataque (`INTERRUPCION_GOLPE`) y lo empuja. Con una flecha cada 0,45 s no ataca nunca.
- La embestida nueva (apagada) llega en 1,1 s desde 4,8 u, pero un golpe durante su aviso de 0,6 s la corta.

Es la situación del 5/12, «lo veo y le ataco antes de que responda», y sigue en pie por tres causas que se suman: velocidad, interrupción en cadena y aviso que se corta.

### 2.3 La tinta no limita

- La tinta se recupera a 3/s. Solo baja a 1/s durante los 6 s siguientes a **recibir** un golpe (`jugador_3d.gd:278` y `:1315`), no por tener enemigos encima.
- En las 12 partidas del 5/12, el 61 % de los combates acabó sin recibir daño: en esos, la tinta se recuperó a ritmo de paseo.
- Tres frascos rellenan la barra solos al quedarse corta (`tinta.gd:344-364`). Son 400 de tinta por vida, 40 flechas.
- Contra el Canouro se gastaron dos frascos sin que la jugadora lo decidiera (la tinta pasa de 5,9 a 80,2 y de 6,3 a 78,0).

### 2.4 Todos los hechizos pegan lo mismo y el de dos glifos cuesta el doble

- El daño sube con los glifos «ofensivos»: 12 hasta dos, 24 con tres o cuatro, 40 con cinco o más. Flecha, haz, muro, rebote y buscar **no cuentan**.
- La tabla se pensó para 6 huecos. La ruta va con 2 o 3 por página: hasta tener Carga, todo hechizo de fuego pega 13,2. El nivel alto no se alcanza en la demo.
- La tinta sí sube con cualquier glifo: flecha = 10; flecha + flecha = 22; flecha + rebote = 22. Mismo daño, más del doble de tinta.
- Recarga: flecha 1,0 s; haz y muro 2,0 s.
- Resultado medido: 52 % de fuego + flecha el 5/12. Contra el Canouro, 25 de 32 lanzamientos llevan flecha (78 %).

### 2.5 El fuego gana por lo que deja, no por el impacto

- La zona de llamas que queda donde para la flecha hace 40 por segundo durante 3 s y no pasa por la defensa. El impacto son 13,2.
- Contra el Canouro (no huye ni se le empuja) casi todo el daño es esa zona: el primer impacto le quita 4 de vida, y la zona y la quemadura, unos 32 más en los 3 s siguientes.
- Contra goblins que se mueven, lo estable es la quemadura (18). En `SalaDruida` el haz hizo 11,2 + 18 y ninguna zona. En partida, el fuego rinde unas cuatro veces lo que el agua por lanzamiento, no diez (MS-1043 se midió con enemigos quietos).
- Con fuego y agua juntos (Gondemunde), mezclarlos resta: el agua apaga la quemadura, y el fuego sobre un enemigo mojado no lo prende: levanta vapor, sin daño de más ni premio de tinta.

### 2.6 La defensa apenas se usa

- Voltereta: gratis, 0,5 s sin daño entero, recarga 1,5 s. Rodar a tiempo da 2 s reales de tiempo lento e invulnerable.
- Guardia: aguante 60 (tres golpes de guerrero), perfecta en 0,20 s. En la ruta llega **después** del Canouro (opción A, jugada el 25/12): hasta Gondemunde todo aviso naranja significa lo mismo que el morado, rodar.
- Golpe F: 5 de daño (3 tras la defensa), +5 de tinta. Cero usos en todas las partidas medidas.
- Sobrecarga (mantener la página 0,8 s: daño ×1,5, tinta ×2): ningún uso en partida.

### 2.7 La pelea del Canouro, fase a fase (25/12)

| Fase | Duración | Vida del jefe | Daño recibido | Qué pasó |
|---|---|---|---|---|
| I. Arrogancia | 26 s | 160 → 112 | 48 (4 zarpazos) | Los 4 golpes caen en los primeros 8,5 s, uno cada 1,6 s. El primero llega 13 s después de cargar el nivel, antes de que el registro marque el inicio del combate. |
| II. Acecho | 94 s | 112 → 56 | 28 (2 caídas) | Siete saltos; solo en dos se encendió la antorcha a tiempo. Con esos dos bastó. Los otros cinco ciclos, de unos 10 s, no movieron nada. El primer acierto llega a los 38,7 s; la pista tardía sale a los 40. |
| III. Desesperación | 47 s | 56 → 0 | 0 | Tres cargas; dos paradas con muro de fuego. Funciona como está pensada. |

- Total: 76 de daño sobre 100 de vida, una poción de dos, mínimo de 38 de vida, sin morir. 11 volteretas, 3 perfectas.
- 32 lanzamientos y 8 impactos: tres de cada cuatro hechizos no hicieron nada (velo en la fase I, jefe fuera de alcance en la II).
- El jefe corre a 3,6 u/s y ella a 3,0: no se le puede dejar atrás, solo rodar.

## 3. Las variantes, una por una

| Variante | Estado de serie | Qué cambia en el balance | Datos de partida |
|---|---|---|---|
| IA de goblins, primera tanda (Alt+F8, `PtIaGoblins`) | Apagada (7 interruptores) | Embestida: 16 de daño, aviso 0,6 s, 8 u/s, recarga 5 s. Arquero: brinco, huida y tiro adelantado; mismo daño (12). | Sin jugar. Solo pruebas automáticas. |
| Guerrero «de antes» | Encendido | Persigue a 0,31 u/s (2.1). | Cero daño en `SalaDruida`. |
| Canouro pulido (Alt+F7), mordisco y cojera | Encendido | Nada: solo animación. | — |
| Canouro a 1,9 (Alt+F9) | Encendido | El cuerpo crece; colisión (0,88 u), ancho del zarpazo y radio de la carga no. Se verá más grande de lo que golpea y de lo que recibe. | Sin jugar a 1,9; la pelea del 25/12 fue a 1,7. |
| Regla «aprende» del Canouro | Apagada | Ninguno aunque se encienda: el factor devuelve siempre 1. | — |
| Chamán de apoyo | Encendido | No ataca: cura 20 o escuda 25 cada 8 s; cualquier golpe le corta el ritual. | Sin jugar. |
| Druida | Encendido | Flecha 4 y bola 6 más veneno (pilas de 30 s, 2 por segundo y pila, no mata). 30 de vida. | 27/12: muere con dos haces; ni un golpe suyo recibido. |
| Loberno con salto | Encendido | 16 de daño, aviso 0,55 s, vendido 1,2 s. | Sin partida aquí. |
| Asesino con sigilo | Encendido | Mismo daño (20) y vida (50); solo se ve con luz o al atacar. | Sin partida aquí. |
| Xigantón | Encendido | Puñetazo 45 que la guardia no para (aviso 1,4 s); muere con tres heridas de núcleo. | Sin partida aquí. |

## 4. Propuestas, por orden

Cada una con interruptor, para comparar como en `PtIaGoblins`.

### P1 · Que el guerrero corra al perseguir (arreglo)
- **Qué:** quitar el caso de `combate_3d.gd:335` al perseguir: avance de `run` (2,6 u/s) con su clip de correr. `walk02` queda para rodear cuando espera turno.
- **Por qué primero:** sin esto no se puede juzgar nada más, ni la tanda nueva (Alt+F8 compara contra un guerrero que no llega).
- **Efecto esperado:** llega en 1,75 s en vez de 14,7. Uno solo sigue cayendo antes de pegar (2.2); dos ya obligan a moverse.
- Es la opción B de la tarjeta «IA de antes de los goblins».

### P2 · Que una flecha ligera no corte la embestida
- **Qué:** durante el aviso y la carrera, solo la cortan un muro, un aturdimiento o un golpe de nivel medio. El daño entra igual.
- **Por qué:** con una flecha cada 0,45 s, el aviso de 0,6 s se corta siempre y la embestida no llega a existir.
- **Dónde:** `enemigos/goblin_embestida.gd` (hoy `EMB_CD_CORTADO` 1,5 s).
- **Qué pide a la jugadora:** rodar de lado o levantar un muro, que es lo que la tanda quería enseñar.

### P3 · Un respiro contra la interrupción en cadena
- **Qué:** tras ser interrumpido, el enemigo no puede volver a serlo durante 1,0 s. `INTERRUPCION_GOLPE` de 0,6 a 0,45 s. Daño y empuje, como hoy.
- **Por qué:** tres páginas iguales dan un impacto cada 0,45 s y la interrupción dura 0,6: el enemigo no actúa nunca.
- **No es la barra de postura** que aparcaste el 22/11: no hay barra ni estado nuevo.
- **Dónde:** `enemigos/combate/combate_datos.gd` (`INTERRUPCION_GOLPE`) y donde se aplica `interrupcion`.

### P4 · La tinta se frena por tener enemigos encima
- **Qué:** la recuperación lenta (1/s) vale mientras haya enemigos persiguiéndola (`Sensacion3D.enemigos_en_combate`, que ya existe), no solo tras recibir un golpe.
- **Por qué:** hoy, quien no recibe daño recupera a 3/s en plena pelea.
- **Efecto esperado:** una barra da para unos cuatro goblins. Las gotas al matar (8), el golpe F (+5) y la guardia perfecta (+10) empiezan a importar. Los frascos siguen de red.
- **Dónde:** `jugador/jugador_3d.gd:1315`.

### P5 · Que el segundo glifo no cueste el doble por el mismo daño
- **Qué (opción a, recomendada):** tinta base de dos o tres glifos de 18 a 13. Flecha + flecha pasa de 22 a 17; flecha + rebote, igual.
- **Qué (opción b):** bajar los cortes de daño a la medida de 3 huecos (medio con 2 ofensivos, alto con 3).
- **Por qué:** hoy la flecha sola es la mejor respuesta en daño por tinta y en recarga a la vez, y eso empuja al 52–78 % de flecha medido.
- **Ojo:** la tabla es una decisión tuya del 29/10, hecha para 6 huecos. Lo que cambia es el número de huecos.
- **Dónde:** `nucleo/dano.gd` (`TINTA_BASE`, `GLIFOS_MEDIA_DANO`, `GLIFOS_ALTA_DANO`).

### P6 · Canouro: la entrada y la pista de la fase II
- **Entrada:** que no pegue hasta que acabe el título de la fase (2 s) y que su primera serie avise 0,9 s en vez de 0,55. Solo la primera.
  - Dato: 48 de vida perdidos en 8,5 s, antes de entender nada.
- **Pista de la fase II:** que salga al segundo salto fallado, no a los 40 s.
  - Dato: cinco de siete ciclos perdidos y la pista llegó después del primer acierto.
- **No tocar:** vida (160), umbrales ni la fase III.
- **Dónde:** `escenas/canouro_ruta.gd` (`T_PISTA_TARDE_S`) y `escenas/canouro_fase_1.gd` (aviso del zarpazo).

### P7 · Fuego: no tocar la zona todavía (MS-1043)
- **Recomendación:** la opción A de la tarjeta, medir otra vez con P1 hecho.
- **Dato nuevo:** con goblins que se mueven la ventaja real es de unas 4 veces, y sale de la quemadura, no de la zona.
- **Si después hace falta bajar algo:** la zona de 40 a 24 por segundo. Afecta sobre todo a los jefes que no huyen, y ahí el Canouro ya tiene su factor propio.
- **Para Gondemunde:** dar premio al vapor (fuego sobre mojado) como reacción, +20 de tinta, igual que «apagado». Hoy mezclar fuego y agua solo resta.

### P8 · Golpe F y guardia: esperar a P1
- Con guerreros que llegan, el golpe F (empuja 2,2 casillas y corta el ataque) y la guardia tendrán por fin a quién usarse. Medir sus usos antes de tocarlos.
- Si el golpe F sigue a cero: subir su tinta de 5 a 10, para que sea la forma de recargar cuerpo a cuerpo.
- La primera pelea con guardia será la nave del aljibe de la Prisión Moura (dos guerreros y un arquero). Conviene que el arquero quede a tiro de una guardia perfecta, que le devuelve la flecha.

### Sin datos: no propongo números
- **Xigantón:** el puñetazo de 45 es casi media vida en el primer jefe de la demo. No hay ninguna partida suya en este portátil.
- **Loberno, asesino, jabalí, limos, chamán:** solo pruebas automáticas.

## 5. Orden y cómo comprobarlo

1. P1, sola. Medir en `PtIaGoblins` y `SalaDruida`: daño recibido por combate y combates sin daño (hoy 61 %).
2. P2 y P3, con la tanda de IA encendida, en `PtIaGoblins`.
3. P4 y P5, en una sala con tres o más goblins: tinta gastada por combate y reparto de formas (hoy 52–78 % flecha).
4. P6, en `CuevaCanouro`: daño en los primeros 10 s y saltos fallados de la fase II.
5. P7 y P8, después de volver a medir.

Meta para saber si ha funcionado: que los combates sin recibir daño bajen del 61 % a un 30–40 % y que la flecha de fuego baje del 50 % de los lanzamientos, sin que suban las muertes.

## 6. Visto de paso, sin comprobar

- La mejora «velocidad» escribe `Estado.vel_extra`, y no he encontrado quien lo lea: puede que no haga nada.
- El barrido de ramas del Xigantón no se puede parar, pero su aviso sale naranja, no morado.
