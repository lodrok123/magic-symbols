# Diseño futuro — lo que se quiere, no lo que hay

> Puesto al día el 27/12/2026 contra el código y DECISIONES_VIGENTES.

`ARQUITECTURA.md` cuenta lo que el código hace hoy. Este archivo guarda las ideas que siguen abiertas. Lo decidido está
en `docs/DECISIONES_VIGENTES.md`, que manda.

Prioridades: P0 muy alta · P1 alta · P2 media · P3 baja.

> **El criterio que manda sobre todo lo demás: solo se añade lo que da opciones nuevas al jugador.** Un sistema que no
> abre jugadas nuevas no entra, aunque sea bonito. Si los elementos y los glifos están bien elegidos, **los puzles se
> hacen solos**: salen de combinar lo que ya hay, no de escribir una regla para cada sala.

> **Los números no se han corrido.** Los apartados que faltan (§0, §0b, §2, §3, §5, §6, §8) están hechos, descartados o
> recogidos en DECISIONES_VIGENTES. Algunos comentarios del código los siguen citando; el texto está en el historial de git.

---

## 1. Elementos combinables (P2): lo que queda

Las parejas ya funcionan (`nucleo/combos_sellos.gd`): fuego + tierra = magma, agua + tierra = naturaleza, agua + viento =
hielo, fuego + viento = rayo; fuego + agua y tierra + viento se anulan. Magma, naturaleza, viento, hielo y rayo no entran
en la demo.

**Qué falta decidir.**

- **Dos sellos iguales** no reaccionan: se lanza el primero. ¿Deben amplificar?
- **Rayo o hielo con otro sello** tampoco reaccionan. ¿Hace falta una segunda capa de combinaciones? (Idea apuntada: rayo +
  viento = tormenta, con nubes de tormenta estáticas, por probar.)
- **Trabajo exclusivo de magma y naturaleza**: cada derivado tiene que hacer algo que solo él haga.

## 4. Enemigos: el elemento adecuado te apoya (P1)

**Qué.** Usar el elemento adecuado ayuda a derrotar al enemigo. El escudo del goblin, que solo desgasta el fuego, es el
ejemplo hecho (`Escudo3D`).

**Ideas abiertas.** Más componentes de enemigo descritos como «base + lista de componentes»: armadura (resiste tierra,
el rayo la atraviesa), montura (velocidad; el hielo la frena)… Cada uno solo entra si abre una jugada nueva.

## 7. Síntesis: de dónde sale cada mejora

La síntesis existe (`nucleo/sintesis.gd`, recetas en `nucleo/datos/recetas.tsv`). Se mantiene de la decisión del 24/10:

- **La ropa no sale de recetas:** se consigue ya hecha, en cofres o como recompensa de misiones.
- **Los glifos tampoco.**
