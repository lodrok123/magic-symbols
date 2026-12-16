# Principios de diseño de puzles y plan de desarrollo (16/12/2026)

Propuesta de Pablo (chat, 16/12): tres líneas maestras y un grafo de cuatro capas.

1. **Los hechizos modifican el mundo.**
2. **Los sensores observan el mundo.**
3. **Los puzles combinan las observaciones.**

Y una regla de legibilidad que atraviesa las cuatro capas: *cada elemento propone a simple vista lo que va a hacer para que la interacción funcione.*

```
Hechizos ──► Mundo elemental (fuego, agua, tierra · hielo, rayo, viento)
                 │  (el mundo cambia: arde, se moja, pesa, conduce…)
                 ▼
             Sensores (presión, corriente, temperatura, estado físico, área)
                 ▼
             Lógica (memoria, Y/O/NO, temporizador, secuencia)
                 ▼
             Mecanismos (puente, puerta, plataforma, ascensor, victoria)
                 └──► vuelven a cambiar el mundo (y el ciclo sigue)
```

---

## 1. Las reglas, concretadas para Magic Symbols

**R1 · El hechizo nunca habla con el puzle.** Un hechizo solo cambia el mundo: enciende, moja, hiela, pesa, electrifica, empuja. El puzle no sabe qué hechizo se lanzó; solo ve el resultado. Consecuencia: cualquier forma de llegar al mismo estado vale (flecha, pulso, rebote, una tinaja que vuelca, un goblin que pisa). Eso es lo que da soluciones emergentes, como pide `DISENO_FUTURO.md` («los puzles deben salir de combinar, no de una regla por sala»).

**R2 · El sensor lee un estado, no un golpe.** Un sensor pregunta «¿cómo está esto ahora?» (encendido, lleno, con peso, mojado, con corriente), no «¿le ha dado algo?». Así el sensor puede apagarse solo cuando el estado caduca y el puzle reacciona a ello.

**R3 · La lógica es una pieza del mundo, no una línea de texto.** Si hay Y, O, memoria, reloj u orden, se ve un objeto que lo hace: cerrojos, contrapesos, clepsidra, muescas. Nada de lógica invisible en `si=`.

**R4 · Cada pieza enseña tres cosas sin rótulo:**
- **qué pide** (por su forma: arde, se llena, se hunde, se golpea, conduce);
- **qué mueve** (unida físicamente a lo que acciona: surco, cadena, tubo, veta);
- **cómo va** (su estado se ve: llama, nivel de agua, cerrojo echado o abierto, arena que cae).

Las dos primeras ya son decisión tuya (3/12 activadores sin cartel; 7/12 surco + un cerrojo por condición). La tercera, «cómo va», es la que más falta.

**R5 · Ciclo cerrado.** Lo que mueve un mecanismo vuelve al mundo: una compuerta suelta agua que moja, un puente deja pasar una roca a una placa. Los mejores puzles encadenan dos vueltas del ciclo.

### El ejemplo de Zelda traducido a nuestras piezas

| Grafo | Zelda | Magic Symbols hoy |
|---|---|---|
| Objeto del mundo | Esfera | Roca empujable o piedra de tierra (grupo `peso`) |
| Sensor de área | Hueco que detecta la esfera | `pulsador modo=presencia` (losa de peso) — solo detecta **peso**, no «este objeto concreto» |
| Interruptor | Se activa | Señal `activado` del pulsador |
| Estado guardado | El puzle recuerda que ya se resolvió | `flag.<nombre>` |
| AND | Esfera colocada **y** no resuelto antes | `si=` con `+` |
| Verja | Se abre | `puerta modelo=reja` |
| Memoria | Queda abierto para siempre | `flag.poner` |

Se puede montar hoy, pero la Y y la memoria son líneas de texto (rompen R3), y la losa no dice «aquí va la esfera» sino «aquí va peso».

---

## 2. Qué tenemos y qué no

Inventario hecho el 16/12 sobre `escenas/puzle.gd`, el catálogo del generador (253 plantillas, 232 reglas `; puzle`) y `objetos/`.

### Conexiones (el «cableado»)
**Tenemos** un bus genérico: `; pieza` con id, `; puzle cuando=<id>.<señal> si=<expr> hace=<id>.<acción>`, flags persistentes y el pincel «enlazar» del generador. No hay puzles escritos a mano en código: todo se declara.
**Falta:** que la lógica deje de vivir en la línea `si=` (ver Lógica).

### Sensores

| Sensor | Estado | Qué hay |
|---|---|---|
| Presión / peso | ✅ | Losa de pisar y de peso (`pulsador`), balanza y cesta (`colgante`), mecanismo atascable |
| Corriente (rayo) | ✅ | `emisor`, `nexo`, `cable`, tótem, `receptor elemento=rayo` |
| Corriente (agua) | ✅ | `molino` (umbral de caudal), `nivel`, embudo + flotador, `balsa`, `puente_tablas` |
| Fuego encendido | ✅ | `brasero`, `contador` (n de m), seto, cuerda, barril |
| Pulso / haz | ✅ | `receptor`, estatuas, geoda, estalagmita, pared hueca, raíces que rebrotan |
| Estado físico (mojado, helado, quemado, electrificado) | ⚠️ | Existe solo como **condición** `casilla(x,y).mojada`; no dispara nada por sí mismo y no se reevalúa. Sin pieza que lo enseñe |
| Temperatura | ⚠️ | El motor ya calcula temperatura (`estado_material.gd`, `red_ambiental.gd`), pero solo en laboratorios. En puzles, solo `muro termica=si` |
| Área («este objeto está dentro») | ⚠️ | Solo para jugadora y enemigos (`vigia`, `cerrojo sala=`). No hay zona que detecte una roca, un bloque de hielo o un elemento |

### Lógica

| Pieza | Estado | Qué hay |
|---|---|---|
| Y / O / NO | ⚠️ | Genérico en `si=` (`+`, `|`, `!`), pero se evalúa solo cuando salta un `cuando=`: una Y de tres entradas pide tres reglas casi iguales. En el catálogo: 0 usos de O, 1 de NO |
| Circuito de placas | ⚠️ | `logica_sala.gd` (15/12): `minimo=` (O/Y), `memoria=`, `demora=`. Solo entradas pulsador y salida compuerta. **Ninguna plantilla lo usa** |
| Memoria | ⚠️ | Flags y piezas que se quedan activas cada una a su manera. No hay pieza de memoria |
| Temporizador | ⚠️ | Relojes sueltos por pieza (`rearme`, `dura`, `demora`…). El concepto de temporizador (21/11, 7 reglas) y `CuentaAtras3D` no están hechos; la mayoría de relojes no se ven |
| Secuencia | ⚠️ | Solo braseros (con muescas) y estatuas (pulsos). No hay secuencia de cualquier señal |

### Mecanismos

| Mecanismo | Estado | Qué hay |
|---|---|---|
| Puerta / verja | ✅ | `puerta` (losa, reja, llave), `compuerta`, `cerrojo` |
| Puente | ✅ | Losas, raíces, zarcillos, tablas que flotan, columna-puente |
| Victoria | ✅ | Cofre (`aparece_si`/`abre_si`), salida, flag |
| Plataforma móvil / ascensor | ❌ | En el plan desde el 22/11 (P6); el ascensor flotante está pedido en MS-522 |
| Contrapeso, balanza, tubería, viaducto | ⚠️ | Hechos en `objetos/mecanismos/`, pero solo en laboratorio; no se pueden poner desde una plantilla (salvo `colgante`) |

### Legibilidad (R4)
- **Qué pide:** bien encaminado (losas, campana, torno, braseros con muescas, embudo + flotador). Pendientes: peso que pide una placa, pila de agua por bioma, MS-477.
- **Qué mueve:** el surco con cerrojos existe (`conexiones_puzle_3d.gd`) pero solo dibuja **Y → puerta/compuerta**, hasta 10 casillas; no cubre O, NO, relojes, ni puentes, cofres o plataformas.
- **Cómo va:** es el gran hueco. Relojes invisibles salvo la tierra y la mecha del barril; el contador no dice cuántos faltan; nada indica una condición cumplida a medias (el problema de MS-492).

---

## 3. Plan de desarrollo

Cada fase acaba en algo que se valida en el laboratorio de conceptos (regla del 8/12) y, si se acepta, en una sala Pt* jugable.

### Fase 0 · Reglas y revisión de lo montado (papel, corto)
- Fijar R1–R5 como criterio oficial (este documento).
- Pasar los 44 puzles aceptados por R1–R5 y marcar los que la rompen: hechizo que habla con el puzle (p. ej. receptores que solo escuchan un hechizo concreto), lógica invisible en `si=`, relojes que no se ven. Sale una lista; no se rehace nada sin tu visto bueno.

### Fase 1 · La capa de lógica como piezas (lo más importante)
Generalizar `logica_sala.gd` en una sola pieza `logica` con modos, que escuche **cualquier condición** y mueva **cualquier acción**, evaluada de forma continua (por estado, no por golpe):
- `logica modo=y|o entradas=a,b,c minimo=n` → la Y/O.
- `logica modo=no` → la negación (p. ej. «la reja abre mientras el brasero esté apagado»).
- `logica memoria=si` → se queda en 1 (con `flag=` para que dure entre partidas).
- `logica modo=reloj dura=s` → el temporizador, con las 7 reglas del concepto del 21/11 (se ve, avisa antes, se rearma, no mata).
- `logica modo=orden entradas=a,b,c` → secuencia de cualquier señal; fallar reinicia y se ve.

Cada modo con su objeto del mundo (R3). Propuesta de partida, a validar en lámina:
- **Y:** el marco con un cerrojo por entrada (ya decidido).
- **O:** dos surcos que se juntan en un único cerrojo.
- **NO:** cerrojo con contrapeso: está echado mientras la entrada está activa y cae al apagarse.
- **Memoria:** el cerrojo se queda clavado con un pasador (se oye el «clac»).
- **Reloj:** clepsidra o vela junto a lo que se cierra; se vacía a la vista.
- **Orden:** muescas numeradas en el marco, que se llenan por turno.

Y que el surco (`conexiones_puzle_3d.gd`) dibuje estos casos y llegue también a puentes, cofres y plataformas.

### Fase 2 · Sensores que faltan
- **Sensor de estado:** `cuando=` sobre el estado de una casilla u objeto (mojado, helado, ardiendo, electrificado), reevaluado solo al cambiar. Pieza que lo enseñe: una losa o pila que cambia con el estado (musgo que se empapa, escarcha, brasa, chispas).
- **Sensor de temperatura:** sacar la temperatura del laboratorio a una pieza: bloque de hielo que se funde y suelta su peso, campana de cera, vasija que hierve. Mide calor acumulado, no un golpe.
- **Sensor de área:** zona que detecta un objeto o un tipo (roca, bloque de hielo, barril, agua). Con su marca en el suelo dibujando la silueta de lo que pide (el hueco de la esfera de Zelda).

### Fase 3 · Mecanismos que faltan
- **Plataforma móvil y ascensor** (P6, MS-522): sube y baja por estado (flotador, contrapeso, peso).
- **Enganchar al parser** contrapeso, balanza y tubería de `objetos/mecanismos/`.

### Fase 4 · «Cómo va»: respuesta visible a medias
Cerrojos que se abren uno a uno, contador que enseña cuántos faltan, relojes visibles, peso pedido en la placa. Cierra MS-492 y parte de MS-477.

### Fase 5 · Tanda de puzles en el laboratorio
Una tanda `docs/conceptos/principios/` con 8–10 puzles, uno por pieza nueva y siguiendo el ritmo `; papel` (enseña → practica → combina → examina). El primero, el de Zelda traducido: roca en su hueco + memoria → reja.

### Orden recomendado
Fase 0 → Fase 1 (Y/O/NO + memoria primero, reloj y orden después) → Fase 4 en paralelo con la 1 (son las mismas piezas) → Fase 2 → Fase 3 → Fase 5 por tandas a medida que salen piezas.

### Lo que queda fuera
Elementos fuera de la demo (hielo, rayo, viento): las piezas se diseñan genéricas, pero los puzles de la demo usan solo fuego, agua y tierra (decisión del 18/11).

---

## 4. Preguntas abiertas para Pablo
1. ¿Vale R1 aunque obligue a revisar los receptores que hoy escuchan un hechizo concreto (el pulso)? Recomendación: sí, el receptor pasa a leer un estado («vibra») que puede venir de cualquier fuente.
2. ¿Vale la propuesta de objetos para O, NO, memoria, reloj y orden, o prefieres verlos primero en lámina? Recomendación: lámina en el laboratorio antes de modelar nada.
