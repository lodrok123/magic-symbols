# Diseño futuro: lo que se quiere, no lo que hay

`ARQUITECTURA.md` cuenta **lo que el código hace hoy**; este archivo, **lo que se quiere que haga**. Cuando una idea se implementa, pasa allí en presente y aquí se borra. Las tareas concretas se llevan en el tablero, no aquí.

| prioridad | significa |
|---|---|
| P0 | implementar primero |
| P1 | alta |
| P2 | media: solo si requiere poco código y no rompe nada |
| P3 | baja |

> **El criterio que manda sobre todo lo demás: solo se añade lo que da opciones nuevas al jugador.** Un sistema que no abre jugadas nuevas no entra, aunque sea bonito. Si los elementos y los glifos están bien elegidos, **los puzles se hacen solos**: salen de combinar lo que ya hay, no de escribir una regla para cada sala.

Cada idea lleva: qué, por qué, cómo encaja, qué cuesta y qué hay que decidir antes de empezar.

> **Apartados retirados** por estar ya hechos o descartados: §0 (decidir el paso a 3D), §0b (reglas del Test 3), §3 y §3b (glifos como geometría), §5 (validar clips) y §6 (sprite bajo las partículas). Algunos comentarios del código los siguen citando; el texto está en el historial de git. Por eso los números no se han corrido.

---

## 1. Elementos combinables (P2): lo que queda

Las parejas ya funcionan (`nucleo/combos_sellos.gd`): fuego + tierra = magma, agua + tierra = naturaleza, agua + viento = hielo, fuego + viento = rayo; fuego + agua y tierra + viento se anulan. Falta decidir:

- **Dos sellos iguales** no hacen nada. ¿Deben amplificar?
- **Rayo o hielo con otro sello** no reaccionan. ¿Hace falta una segunda capa de combinaciones?
- **Trabajo exclusivo de magma y naturaleza**: cada derivado tiene que hacer algo que solo él haga.

---

## 2. Intención de diseño por elemento (P2)

Lo que cada elemento *debería* significar, más allá de lo que hace hoy.

| elemento | intención | qué falta |
|---|---|---|
| fuego | quemar; útil sobre todo contra lo que lleva madera | que se note en más enemigos y piezas |
| agua | apagar, hacer crecer la hierba, rellenar espacios | más puzles de nivel de agua |
| tierra | bloques; abrir y cerrar paso; peso | algo más que solo haga ella |
| rayo | conducir por agua y metal; aturdir | más metal que conduzca, además de las piezas de puzle |
| hielo | congelar acciones; en general es sólido | un «spray» de congelación para casos concretos |
| viento | mover lo ligero, llevar llamas, empujar | nubes de esporas, apagar velas a distancia |

---

## 4. Enemigos: el elemento adecuado te apoya (P1)

Usar el elemento adecuado ayuda a derrotar al enemigo. Hoy hay debilidades, resistencias, combos de estado y escudos (`enemigos/escudo_3d.gd`, `escudo_naturaleza_3d.gd`, `coraza_elemento_3d.gd`).

**Hacia dónde va:** que cada enemigo nuevo se describa como «base + lista de componentes», siguiendo el patrón del escudo: nodo hijo y una consulta. Ni el goblin ni el fuego se enteran.

**Qué decidir:** qué componentes merecen existir. Candidatos: armadura (resiste tierra, el rayo la atraviesa) y montura (velocidad, el hielo la frena). Cada uno entra solo si abre una jugada nueva.

---

## 7. Síntesis: reglas decididas

El sistema ya existe (`nucleo/sintesis.gd`, `presentacion/ui/sintesis_ui.gd`). Lo que Pablo decidió el 24/10 y lo que se añada debe respetar:

- **Vida, tinta y pigmentos dependen de recetas**, con ingredientes comunes y épicos (`MATERIALES_CUEVA.md` y los de cada zona). No se compran ni se encuentran hechos.
- **La ropa no sale de recetas:** se consigue en cofres o como recompensa de misiones.
- **Los glifos tampoco:** salen de cofres legendarios (`PLAN_PULSO_RESONANTE.md` §7).

---

## 8. Ideas sueltas

- **Objeto que reaccione al vapor**, como una rueda (P3). El molino actual gira con la corriente de agua o con un hechizo de agua.
- **Dónde habla la maga** (P2). Los NPC tienen caja de diálogo; la protagonista no tiene voz propia en pantalla. La anotación en el propio grimorio sigue pareciendo la mejor opción. Falta decidir si lleva un retrato para las emociones.
