# Repaso de enemigos y daño de los hechizos (27/12/2026)

Pedido de Pablo: «dime de todos los enemigos que tenemos si la forma de derrotarlos es la óptima. También revisaría el daño de los hechizos para el balanceo».

**Nada de esto está montado.** Continúa `ANALISIS_COMBATE_2026-12-27.md` y corrige dos cosas de allí (apartado 1.3). Los escudos de los goblins los lleva otra sesión: aquí solo se anota lo visto.

De dónde sale cada dato:
- **Medido:** simulación sin pantalla, un hechizo contra un guerrero que se mueve, 6 s por ensayo.
- **Leído:** está en el código, sin ejecutar.
- **Cuenta:** calculado con las constantes.
- Jugado, solo la pelea del Canouro del 25/12 y `SalaDruida` del 27/12.

## 1. El daño de los hechizos

### 1.1 Lo que quita un solo lanzamiento (medido; el guerrero tiene 50 de vida)

| Hechizo | Tinta | Fuego | Agua | Tierra |
|---|---|---|---|---|
| Toque (sin glifos) | 4 | **139** | 7,6 | 0 en 6 s (es la piedra que levita) |
| Flecha | 10 | **139** | 7,6 | 11,8 |
| Haz | 8 | 29 | 7,6 | 11,8 |
| Muro | 8 | 0 (lo rodea) | 0 | sin medir |
| Haz + Carga | 18 | 36 | 12,4 | sin medir |
| Flecha + Carga | 20 | 146 | sin medir | sin medir |
| Flecha + flecha | 22 | 139 | sin medir | sin medir |

Son medianas. Con el guerrero lento de serie, la flecha de fuego quita entre 29 y 139: mata en 7 de 10 ensayos. Con el guerrero que corre, en 10 de 10, a los 2,2 s.

- **Una flecha de fuego mata sola a un goblin.** El impacto quita 11, la quemadura 18 y la llama que queda en el suelo 110.
- **El toque de fuego hace lo mismo por 4 de tinta.**
- **El agua necesita 7 lanzamientos** (70 de tinta en flechas) para lo que el fuego hace con uno.
- **Más glifos no compensan:** flecha + Carga quita 7 más por el doble de tinta.
- **El haz no puede competir** mientras la flecha deje esa llama, tampoco el haz corto con daño sostenido.

### 1.2 Por qué la llama mata

El goblin debería huir del fuego, y huye 0 s. Dos causas lo retienen, y basta con una:

1. **El derribo.** Cualquier golpe con daño, de cualquier elemento, lo tumba 2,7 s (cae y se levanta). La llama dura 3 s.
2. **Los pulsos de la llama le cortan la acción.** Cada 0,25 s le ponen 0,3 s de interrupción. Contradice la decisión del 5/12 (el daño continuo no interrumpe): falta la marca en `magia/hechizo_vivo.gd:2508`.

| Prueba (flecha de fuego, guerrero que corre) | Daño | Huye |
|---|---|---|
| Como está | 139 | 0 s |
| Sin el corte de los pulsos | 139 | 0 s |
| Sin el derribo | 139 | 0 s |
| Sin ninguna de las dos | 109 | 1,0 s |
| Sin ninguna y la llama a la mitad (20/s) | 69 | 1,0 s |
| Con las dos y la llama a la mitad | 84 | 0 s |

Arreglar las causas no basta: aun huyendo, muere. Hay que poner límite a la llama.

**El derribo es además un problema propio:** un goblin alcanzado no hace nada durante 2,7 s. Con una flecha cada 2,7 s, uno solo no actúa nunca, y eso cuesta 3,7 de tinta por segundo cuando se recuperan 3.

### 1.3 Lo que corrijo del análisis anterior

- Decía que la zona de llamas apenas cuenta contra goblins que se mueven y que el fuego rinde unas 4 veces lo que el agua. **Es falso:** un lanzamiento rinde unas 18 veces más y casi todo es la llama. En partida parecía 4 porque el goblin muere y el daño sobrante no se cuenta.
- P3 bajaba la interrupción de 0,6 a 0,45 s. **No serviría de nada**, porque el derribo dura 2,7 s. La sustituye R2.
- P7 («no tocar la zona todavía») queda sustituida por R1.

## 2. Enemigo por enemigo

La forma de derrotarlo es buena si usa su propia idea, hay más de una vía, la flecha de fuego no se la salta y el juego la enseña.

### 2.1 En la ruta de la demo

| Enemigo | Cómo cae hoy | ¿Óptima? | Qué haría |
|---|---|---|---|
| Gatipedro | Se captura: dormido, con sal, acorralado o en jaula | **Sí** | Nada |
| Xigantón | Quemar 3 raíces y flecha al núcleo, tres veces. También sus columnas | **Sí** | Solo el aviso del barrido: sale naranja y la guardia no lo para. Debe ser morado |
| Limos de agua y de tierra | Una flecha de fuego y un tic de quemadura | **Sí**, como primer enemigo con debilidad | Nada |
| Canouro | Luz de antorcha, encender a tiempo, muro en la carga | **Sí** en las fases I y III; la II se entiende tarde | P6, ya propuesta |
| Limo de fuego (Prisión) | Con agua: el fuego lo cura | **Sí** en la idea; lento, 4 flechas | R3: agua ×2 contra él, 2 flechas |
| Guerrero ardiendo (Prisión) | El agua lo apaga y lo ciega; o 5 impactos | **Sí**, es una elección de verdad | Nada |
| Guerrero | Una flecha de fuego | **No** | P1 + R1 + R2 |
| Arquero | Una flecha de fuego | **No** cuando está solo; en grupo sí obliga a moverse | R1 + R2, y jugar su táctica (Alt+F8) |
| Asesino | Una flecha de fuego, aunque siga oculto | **No:** revelarlo no sirve de nada | R5 |
| Loberno | Una flecha de fuego, también en pleno salto | **No:** el salto y su hueco de 1,2 s sobran | R5 |
| Jabalí de madera | 2 flechas a la barda y 7 más, desde lejos | **No:** la gracia es que choque, y no hace falta | R4 |
| Escudo de madera (Ladera) | Una flecha, esperar 4 s, otra | La idea sí. **Pero los dos de la Ladera están quietos y no atacan** (`quieto=si`) | Lo lleva la otra sesión |

De los 34 enemigos comunes de la ruta, **32 caen solo con la flecha de fuego**. Los otros dos son los limos de fuego. Después de conseguir la tierra, ningún enemigo la pide: los cuatro guerreros del Tránsito al pantano son los mismos del primer bosque.

### 2.2 Fuera de la ruta

| Enemigo | Cómo cae hoy | ¿Óptima? | Qué haría |
|---|---|---|---|
| Chamán | Ir a por él primero; un golpe le corta el ritual | **Sí**, sin jugar | Nada hasta jugarlo |
| Druida | Muere con dos haces y no llega a dar | **Sin decidir:** solo una pelea | Volver a jugarlo con R1 y R2 |
| Víbora | Atacar cuando asoma o sacarla | **Sí**. La llama tiene tope por salida: es el modelo de R1 | Nada |
| Mouro | Tapar la tumba o vuelve siempre | **Sí** | Colocarlo solo donde ya haya agua o tierra: con fuego no hay forma de tapar |
| Gólem | Esperar su mazazo y pegar al núcleo | La idea **sí**, pero la llama no pasa por su defensa: lo mataría en 1,25 s de una ventana (cuenta) | R1 lo arregla. Es el candidato para que la tierra tenga enemigo |
| Santa Compaña | Matar a las tres en 2,5 s | La idea **sí** (el haz a lo largo de la fila), pero nada la explica y el toque no avisa | Un aviso en el toque y una pista al reponerse la primera |
| Coca | 12 flechas en la runa encendida; el resto de vías no quita vida | **No:** se gana solo con flecha y casi todo es esperar | Aparcada por ti; no la toco |
| Dragón | Encender 3 cristales y pegar al núcleo | **Sí** para una maqueta; pegarle al cuerpo no explica nada | Nada todavía |
| Escudo de metal | Haz sostenido hasta que lo suelta, o la espalda | **Sí:** la flecha de frente no vale | Lo lleva la otra sesión |

## 3. Propuestas

Cada una con interruptor. Los resultados esperados son **cuentas**, sin medir.

### R1 · Tope a la llama (la primera)
- **Qué:** cada llama quita como mucho 12 a cada enemigo común. Los jefes quedan fuera: al Canouro casi todo el daño le llega por ahí.
- **Resultado:** flecha de fuego 41 en vez de 139. Un guerrero pide 2 flechas (20 de tinta).
- **No cambia:** la llama se ve igual, dura igual y sigue sirviendo para puzles.
- **Dónde:** `HechizoVivo.pulso_plasma` (`magia/hechizo_vivo.gd:2508`).

### R2 · Que un golpe ligero no lo tumbe siempre
- **Qué:** el primer golpe tumba como hoy. Al levantarse, los golpes ligeros solo lo empujan durante 5 s. El golpe F, la guardia perfecta, chocar contra una pared y los hechizos de nivel medio tumban siempre.
- **Y el arreglo:** marcar los pulsos de la llama como daño continuo, para que huya del fuego.
- **Resultado:** el segundo goblin ya puede llegar, y el golpe F gana un uso.
- **Dónde:** `_empezar_empujado` (`enemigos/combate/combate_empuje.gd:686`).

### R3 · Que el agua valga y sume con el fuego
- **Daño del agua:** de ×0,80 a ×1,10, como el fuego. La flecha pasa de 7,6 a 11,2: 5 flechas por guerrero en vez de 7.
- **Vapor:** fuego sobre mojado, o agua sobre quien arde, hace 12 de daño. Hoy mezclar los dos resta. La tapadera de metal ya usa esa cifra.
- **Limo de fuego:** agua ×2, igual que los de agua y tierra con el fuego. Ahí ya se puede elegir elemento.
- **Resultado:** agua + fuego quitan 34 entre los dos. El fuego solo sigue siendo mejor en daño; el agua apaga, ciega y empuja.
- **Ojo:** la tabla de elementos es decisión tuya del 29/10.

### R4 · Jabalí: que chocar sea lo mejor
- **Qué:** un muro levantado durante su aviso ya no lo frena: choca con él. Hoy solo cuenta el que sale cuando ya ha arrancado, a 9 u/s.
- **Y:** la barda aguanta 4 flechas de fuego en vez de 2.
- **Resultado:** dos muros la tiran y lo dejan aturdido con daño ×1,5. La flecha sigue valiendo, más lenta. Todo se puede hacer solo con fuego.
- **Dónde:** `enemigos/verraco_3d.gd` (`_pose`, `GOLPES_DEBILIDAD`).

### R5 · Asesino y loberno: premio por leerlos
- **Asesino:** revelarlo con luz o fuego le corta el ataque y lo deja 1 s sorprendido, con daño ×1,5. Oculto, recibe la mitad.
- **Loberno:** una flecha ligera no le corta el salto. Vendido tras caer (1,2 s), recibe ×1,5. Lo paran el muro, la guardia o rodar.
- **Dónde:** `enemigos/asesino_sigilo.gd`, `enemigos/loberno_salto.gd`.

### R6 · Avisos
- El barrido del Xigantón, en morado (`enemigos/elemental_jefe.gd:2234`).
- El toque de las ánimas, con aviso.

### Orden
1. **P1 + R1 + R2**, juntas y en una sala: el guerrero que corre, la llama con tope y sin derribo en cadena. Por separado engañan: con P1 sola el goblin corre hacia la llama y muere antes.
2. R3, antes de Gondemunde.
3. R4 y R5, enemigo a enemigo.
4. Volver a mirar el haz corto: con la flecha en 41, los 12 por segundo del haz sí cuentan.

**Cómo saber si ha funcionado:** un guerrero pide 2 o 3 lanzamientos y llega a atacar al menos una vez; dos guerreros obligan a moverse.

## 4. Sin comprobar

- Todo lo de Xigantón, jabalí, loberno, asesino, limos, gólem y Compaña es lectura de código. No hay partidas suyas en este portátil.
- La medida es contra un solo guerrero y sin nadie jugando.
- Faltan por medir el muro y la Carga de tierra, y la flecha con Carga de agua.
