# Consumibles (diseño del 10/11 y lo que está hecho)

> Puesto al día el 27/12/2026 contra el código y DECISIONES_VIGENTES.

Las seis familias que pidió Pablo: pociones en tres calidades, antídotos de estado, pigmentos, elixires mixtos, oro y objetos lanzables. La primera tanda está implementada (§12). Las cifras vigentes son las de `nucleo/datos/objetos.tsv` y `recetas.tsv`.

## 1. Tres reglas para que todo encaje

1. **Un consumible no hace lo que hace un hechizo.** O hace algo que la magia no hace (curar, proteger, iluminar, distraer), o hace poco y barato lo que haría un hechizo, sin gastar tinta.
2. **Cada calidad es su propia receta** (decidido el 10/11, Pablo). No hay cálculo de potencia: lo que se ve en la lista de recetas es lo que sale.
3. **Todo cabe en las tablas.** Cada consumible es una fila de `objetos.tsv` con su `uso` y su `efecto` en pares clave=valor, que lee `Consumibles`.

## 2. Tres maneras de usar un consumible

| Uso | Tecla | Qué hace |
|---|---|---|
| **Beber** | Q usa, R cambia | se gasta y hace efecto en la jugadora |
| **Lanzar** | G lanza el elegido | cae y hace efecto donde aterriza |
| **Cargar** (pigmentos) | desde la mochila | tiñe la tinta y potencia el siguiente hechizo |

### Rueda de lanzables (diseño decidido el 10/11)

La lógica está hecha (`Estado.rueda`, `rueda_elegido`, guardado con la partida); **la rueda en pantalla y la acción «Poner en la rueda» de la mochila no existen todavía**.

- **Seis huecos, uno por dirección**, en una rueda hexagonal.
- **Alt mantenido la abre**; se elige con la dirección del ratón en sectores de 60° y al soltar queda elegido. Mientras está abierta, el tiempo va a un cuarto de velocidad.
- Lo que va en cada hueco se elige en la mochila. Un objeto solo está en un hueco; ponerlo en uno ocupado los intercambia.
- El hueco recuerda el objeto aunque se acabe (sale apagado con un 0).
- Un lanzable nuevo entra solo si hay un hueco vacío.

## 3. Pociones de vida: tres calidades

| Objeto | Pide | Dónde | Cura | Extra |
|---|---|---|---|---|
| Poción de vida (`pocion`) | vital ≥ 3 | hoguera y alquimista | 40 | - |
| Poción grande (`pocion_grande`) | vital ≥ 6, agua ≥ 2 | alquimista | 80 | - |
| Poción mayor (`pocion_mayor`) | vital ≥ 10, agua ≥ 3, tinta ≥ 2 | alquimista | 120 | regenera 2/s durante 10 s |

- El tiempo de beber es el mismo en las tres.
- La mejora «Poción más dulce» suma +10.
- La infusión de brezo es curación lenta (3/s durante 12 s) y no corta el combate.

## 4. Antídotos de estado

Cada antídoto **quita el estado y da inmunidad 90 s**. Tienen una sola calidad.

| Antídoto | Contra | Receta |
|---|---|---|
| Antídoto (`antidoto`) | veneno, nubes y flechas del chamán | tóxico ≥ 2, vital ≥ 2 |
| Brasa embotellada (`abrigo`) | frío | calor ≥ 3, vital ≥ 1 |
| Frasco de frescor (`frescor`) | quemada y calor | frío ≥ 3, agua ≥ 1 |
| Savia aislante (`savia_aislante`) | rayo y tormenta | protección ≥ 2, tierra ≥ 2 |

## 5. Elixires mixtos

Protegen de dos estados a la vez, durante menos tiempo que los antídotos (60 s), y **no quitan el estado**: solo previenen. Hechos: elixir del filtro (veneno y rayo) y elixir templado (frío y calor).

Ideas sin hacer: elixires del pantano (veneno y frío), de la ceniza (veneno y calor), de la ventisca (frío y rayo), del horno (calor y rayo) y una panacea épica contra los cuatro.

## 6. Pigmentos: el siguiente hechizo, ×1,5

- **Se carga uno y se gasta en el siguiente hechizo** de su elemento.
- Ese hechizo sale con daño ×1,5; el diseño pide también geometría ×1,5 (alcance, semiejes y radio), **que todavía no se aplica al hechizo**.
- Si lanzas otro elemento, el pigmento sigue cargado.
- **Solo uno cargado.** Cargar otro devuelve el anterior a la mochila.

Cada pigmento solo potencia hechizos de su elemento (decidido el 10/11): resina carmesí (fuego), azul de rocío (agua), ocre del túmulo (tierra), blanco de escarcha (hielo), ámbar volcánico (rayo), verde de musgo (viento) y azul de eco (pulso).

## 7. El oro y las tiendas

**Decidido (10/11, Pablo): se mantiene el oro, para comprar materiales y objetos en tiendas.** Las tiendas son datos (`nucleo/datos/tiendas.tsv`, `nucleo/tiendas.gd`: oferta, compra, existencias guardadas y desbloqueo por flag) y la pantalla de compra es `presentacion/ui/tienda_ui.gd`.

## 8. Objetos lanzables

Se lanzan en arco, como un hechizo sin glifos. Al caer hacen su efecto y usan el mismo contrato que los hechizos para hablar con el mundo (`on_spell_hit`, `Materia`). Hacen sobre todo lo que la magia **no** hace (luz, humo, frenar y atraer); los elementales son débiles y baratos. Se limitan con la pila de 5.

| Lanzable | Qué hace | Límite |
|---|---|---|
| Bulbo de luz | ilumina un punto | 60 s |
| Bomba de humo | corta la visión | los enemigos van a investigar |
| Tarro de baba | ralentiza una zona pequeña | 6 s |
| Cebo de miel | atrae fauna compatible | solo lobernos y canouros |
| Bomba de resina | prende lo inflamable | poco daño y área pequeña |
| Bola helada | congela una superficie pequeña | breve |
| Fruto chispa | activa o electrifica un punto | también daña a la jugadora |

`recetas.tsv` tiene además otros lanzables del 30/11 (odre de rocío, piedra de repique, ovillo de raíces, saquito de vendaval, semilla imantada) marcados como **lanzamiento pendiente**.

## 9. Cómo queda en los datos

`objetos.tsv`: el `uso` y la columna `efecto` (`cura`, `dura`, `tasa`, `regen`, `cura_estado`, `inmune`, `resiste`, `frascos`, `lanza`…). `recetas.tsv`: cada calidad es una fila con sus etiquetas y su `da`.

## 11. Pendiente de decidir

**Lanzables: ¿pila de 5 o tarros** (cada lanzable gasta un tarro vacío que vuelve al lanzarlo, como las vasijas de Elden Ring)? Hoy funciona la pila de 5.

## 12. Implementado

Probado con `herramientas/escenario_consumibles_tanda.gd`.

| Parte | Dónde | Estado |
|---|---|---|
| Objetos y recetas | `nucleo/datos/objetos.tsv`, `recetas.tsv`, `fuentes.tsv` | hecho |
| Pociones (la mayor regenera), antídotos y elixires | `nucleo/consumibles.gd`, `jugador/jugador_3d.gd` | hecho |
| Pigmentos de una carga | `nucleo/tinta.gd`, `nucleo/sintesis.gd` | hecho el daño ×1,5; falta la geometría |
| Rueda de 6 huecos | `Estado.rueda`, `poner_en_rueda`, `quitar_de_rueda`, `elegir_hueco` | hecha la lógica; falta la rueda en pantalla |
| Lanzar con G | acción `lanzar_objeto` (`nucleo/controles.gd`), `Jugador3D.lanzar_objeto` | hecho |
| Lanzables | `nucleo/lanzables.gd`, `objetos/lanzable_3d.gd` | hechos los siete de la tabla de §8 |
| Tiendas | `nucleo/tiendas.gd`, `presentacion/ui/tienda_ui.gd` | hecho |

Falta además en la interfaz la fila de frascos de pigmento y el tinte de la barra de tinta mientras hay uno cargado.
