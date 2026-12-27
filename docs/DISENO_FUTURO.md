# Diseño futuro — lo que se quiere, no lo que hay

> Puesto al día el 27/12/2026 contra el código y DECISIONES_VIGENTES.

`ARQUITECTURA.md` cuenta lo que el código hace hoy. Este archivo guarda las ideas que siguen abiertas. Lo decidido está
en `docs/DECISIONES_VIGENTES.md`, que manda.

Prioridades: P0 muy alta · P1 alta · P2 media · P3 baja.

> **El criterio que manda sobre todo lo demás: solo se añade lo que da opciones nuevas al jugador.** Un sistema que no
> abre jugadas nuevas no entra, aunque sea bonito. Si los elementos y los glifos están bien elegidos, **los puzles se
> hacen solos**: salen de combinar lo que ya hay, no de escribir una regla para cada sala.

---

## 1. Elementos combinables en el núcleo (P2)

**Qué.** A partir de cierto punto de la progresión, dibujar un **segundo elemento en el núcleo**, y que la pareja dé un
elemento derivado.

| pareja | derivado |
|---|---|
| fuego + tierra | magma |
| fuego + viento | por pensar |
| fuego + agua | vapor |
| agua + viento | hielo |
| agua + tierra | naturaleza |
| viento + tierra | arena / polvo |
| rayo + tierra | por pensar |
| rayo + viento | tormenta (nubes de tormenta estáticas, por probar) |

**Por qué.** El núcleo también sería un lenguaje, no un menú, y daría una curva de progresión (se empieza con los
elementos base y la mezcla se desbloquea).

**Qué decidir antes de empezar.** Cada derivado necesita **algo que solo él haga**. Para dos elementos iguales, la
propuesta es que no produzcan nada en la primera versión. Magma, naturaleza, viento, hielo y rayo no entran en la demo.

## 4. Enemigos: el elemento adecuado te apoya (P1)

**Qué.** Usar el elemento adecuado ayuda a derrotar al enemigo. El escudo del goblin, que solo desgasta el fuego, es el
ejemplo hecho (`Escudo3D`).

**Ideas abiertas.** Más componentes de enemigo descritos como «base + lista de componentes»: armadura (resiste tierra,
el rayo la atraviesa), montura (velocidad; el hielo la frena)… Cada uno solo entra si abre una jugada nueva.

## 7. Síntesis: de dónde sale cada mejora

La síntesis existe (`nucleo/sintesis.gd`, recetas en `nucleo/datos/recetas.tsv`). Se mantiene de la decisión del 24/10:

- **La ropa no sale de recetas:** se consigue ya hecha, en cofres o como recompensa de misiones.
- **Los glifos tampoco.**
