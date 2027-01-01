# Daño y tinta por potencia

> Puesto al día el 01/01/2027 contra el código y DECISIONES_VIGENTES: E del agua (R3), vida de los enemigos, y §7 con el daño medido. Las tablas de §1 a §3 son
> cuentas de la fórmula, no medidas.

Decisión de Pablo del 29/10 con sus ajustes posteriores. Todo el cálculo vive en `nucleo/dano.gd` (`class_name Dano`);
prueba: `herramientas/prueba_dano_tinta.gd`.

La **tinta** sale de cuántos glifos lleva la receta en total y el **daño** de cuántos de ellos son ofensivos.

---

## 1. Potencia

Hay **dos recuentos** de glifos (el elemento no cuenta, ni los glifos aparcados):

- **Potencia de la tinta = nº total de glifos** (`Hechizo.n_glifos`, `nivel_potencia`).

| Glifos (total) | Potencia (tinta) |
|---|---|
| 0–1 | ligera |
| 2–3 | media |
| ≥ 4 | alta (un hechizo admite 6: `Hechizo.MAX_GLIFOS`) |

- **Nivel de daño = nº de glifos ofensivos** (`Hechizo.n_glifos_dano`, `nivel_dano`), según `Sigils.cuenta_dano`:
  - **cuentan**: pulso (`raido`), perforar, vuelve (`retorno`), suelo y carga (`retardo`, que cuenta por 2);
  - **no cuentan**: haz, muro, altura, flecha, repetición, rebote, crecer (`pulso`), permanencia, buscar y posición.

| Glifos ofensivos | Nivel de daño |
|---|---|
| 0–2 | ligera |
| 3–4 | media |
| 5–6 | alta |

Constantes: `Dano.GLIFOS_MEDIA = 2`, `GLIFOS_ALTA = 4`, `GLIFOS_MEDIA_DANO = 3`, `GLIFOS_ALTA_DANO = 5`.

| Nivel | Daño base B (nivel de daño) | Tinta base T_base (potencia) |
|---|---|---|
| Ligera | 12 | 8 |
| Media | 24 | 18 |
| Alta | 40 | 34 |

El **toque básico** (fuego o agua sin glifos) cuesta `Dano.TINTA_TOQUE = 4`.

**Multiplicador elemental E** (`Dano.MULT_ELEMENTO`): fuego ×1,10 · agua ×1,10 · tierra ×1,15 · viento ×0,80 ·
rayo ×1,00 · hielo ×0,90. (El agua vale ×0,80 en `Dano.MULT_ELEMENTO`, pero desde el 30/12 manda `Balance.AGUA_E` = 1,10 con `AGUA_VALE`.)

La regla de Pablo es que ningún elemento supere a otro en más del 15 % a igual potencia (`Dano.DESVIO_ELEMENTOS_MAX`).
Con estos valores de partida no se cumple; `prueba_dano_tinta` lo imprime como AVISO.

| B × E | Ligera | Media | Alta |
|---|---|---|---|
| Fuego | 13,2 | 26,4 | 44 |
| Agua | 13,2 | 26,4 | 44 |
| Tierra | 13,8 | 27,6 | 46 |
| Viento | 9,6 | 19,2 | 32 |
| Rayo | 12 | 24 | 40 |
| Hielo | 10,8 | 21,6 | 36 |

---

## 2. Fórmulas

### Daño por impacto

```
D = ( B × E × G × X + suma_X ) × R          (antes de la defensa)
D_final = máx( SUELO_DEF · D ,  D − DEF )     SUELO_DEF = 0,2
```

| Símbolo | Qué es | Valor |
|---|---|---|
| B | daño base del nivel de daño | 12 / 24 / 40 |
| E | multiplicador del elemento | tabla de arriba |
| G | `Hechizo.potencia` | 1,0 salvo la carga (`retardo`) y la sobrecarga de página (×1,5, `G_SOBRECARGA`; la tinta cuesta ×2) |
| X | la reacción | rayo sobre mojado ×1,5 · hielo sobre mojado ×1,5 · romper un congelado (tierra, viento, rayo o golpe F) ×2 · romper la costra (solo tierra o golpe F) ×2 |
| suma_X | lo que suma la reacción | hoy nada |
| R | lo que le pasa a ese enemigo con ese elemento | débil ×1,5 · resiste ×0,75 · normal ×1 · gólem de pie 0 · gólem con el núcleo expuesto ×1,5 |
| DEF | defensa plana del enemigo | §3 |

La defensa resta, pero nunca deja menos del 20 % del golpe. El golpe cuerpo a cuerpo F (daño 5, `GolpeCuerpo.DANO`)
también pasa por ella: goblin → 3 · guerrero con escudo → 1 · gólem expuesto 1,5.

El **daño continuo** (quemadura, veneno, pulsos de zona) pasa por R, no por DEF (`Dano.continuo`).

### Tinta

```
T       = T_base(potencia) + Σ aporte_glifo
T_final = T × ( 1 + recargo_instancias + recargo_periodico )
```

Sale del `Hechizo` construido: `Dano.tinta_de(h)` (lo que cobra el juego) y `Dano.desglose_tinta(h)` para el
laboratorio y las pruebas. La rebaja del pigmento (`Tinta.coste_efectivo`) se aplica encima.

| Término | De dónde sale |
|---|---|
| `aporte_glifo` | dato `"tinta": {"por_glifo", "tope"}` en `Sigils.GLIFOS` (tabla de abajo) |
| `recargo_instancias` | `Dano.K_COPIA` 0,15 × (copias − 1) + `Dano.K_HIJO` 0,10 × hijos previstos |
| `recargo_periodico` | +0,25 (`Sigils.COSTE_CONTINUO_V2`) si el glifo pulso está en un volumen que se queda sin viajar (`Dano.es_continuo`); `K_PERIODICO` está en 0 |

| Glifo | Por glifo (tope) | Glifo | Por glifo (tope) |
|---|---|---|---|
| flecha | 2 (8) | pulso (`raido`) | 4 (12) |
| repetición | 3 (9) | permanencia | 3 (9) |
| rebote | 2 (6) | suelo | 3 (3) |
| crecer (`pulso`) | 2 (6) | posición | 4 (4) |

Haz, muro, altura, perforar, vuelve, buscar y carga no tienen aporte propio. El **haz sostenido** sigue gastando
tinta mientras se mantiene (`Hechizo.HAZ_SOSTENIDO_*`).

Ejemplos (antes de la rebaja del pigmento):

| Receta | Tinta | Nivel de daño |
|---|---|---|
| flecha | 8 + 2 = 10 | ligera |
| flecha + rebote | 18 + 2 + 2 = 22 | ligera |
| flecha + pulso | 18 + 2 + 4 = 24 | ligera |

`Dano.CONTINUO_POR_HECHIZO` sigue en `false`.

La barra empieza en 100 (`Tinta.MAXIMA_INICIAL`) y cada reacción devuelve 20 (`Tinta.TINTA_POR_REACCION`).

---

## 3. Vida y defensa por enemigo

| Enemigo | Vida | DEF | Dónde |
|---|---|---|---|
| Goblin guerrero / arquero / asesino / loberno | 50 | 2 | `Combate3D.VIDA_MAXIMA`, `Dano.DEF_GOBLIN` |
| Guerrero con escudo | 50 | 5 | `Escudo3D.equipar` sube la DEF a `Dano.DEF_ESCUDO` |
| Limo | 30 | 0 | `Limo3D.VIDA` |
| Chamán | 30 | 0 | `Chaman3D.VIDA` |
| Gólem de piedra | 70 | 10 | `Golem3D.VIDA`, `Dano.DEF_GOLEM` |
| Elemental del bosque | 500 | 6 | `Combate3D.ELEM_VIDA`, `Dano.DEF_ELEMENTAL` |
| Gatopedro | 45 | 0 | `Gatopedro3D.VIDA` (no muere: se captura) |
| Goblin hondero | 75 | 2 | `HonderoIA.VIDA` |
| Druida | 30 | 0 | `Druida3D.VIDA_DRUIDA` |
| Jabalí (verraco) | 90 | — | `Verraco3D.VIDA`; con la barda puesta no hay daño |
| Mouro espectro | 45 | 1 | `MouroEspectro3D.VIDA` |
| Ánima de la Santa Compaña | 25 | 0 | `AnimaCompana3D.VIDA` |
| Coca | 150 | — | `Coca3D.VIDA` |
| Canouro de la ruta | 160 | — | `pt_canouro_jefe.gd` (`VIDA`); cambia de fase al 70 % y al 35 % |

`Combate3D.defensa` es un `@export` por instancia.

**Debilidades:** los goblins no tienen debilidad ni resistencia de serie (`Combate3D.DEBILIDAD_GOBLIN_POR_NIVEL` está
vacía). La pieza `; pieza <id> vigia <x> <y> de=<casillas> debil=<elemento> resiste=<elemento>` las fija por enemigo.

### Golpes para matar (R = 1; el gólem, con el núcleo expuesto: R = 1,5 y DEF 10)

Las columnas son el nivel de **daño** (glifos ofensivos).

| Enemigo | Elemento | Ligera (0–2) | Media (3–4) | Alta (5–6) |
|---|---|---|---|---|
| **Goblin** (50, DEF 2) | fuego | 11,2 → **5** | 24,4 → **3** | 42 → **2** |
| | agua | 11,2 → 5 | 24,4 → 3 | 42 → 2 |
| | viento | 7,6 → 7 | 17,2 → 3 | 30 → 2 |
| | tierra | 11,8 → 5 | 25,6 → **2** | 44 → 2 |
| **Goblin con escudo** (50, DEF 5) | fuego | 8,2 → 7 | 21,4 → 3 | 39 → 2 |
| | agua | 8,2 → 7 | 21,4 → 3 | 39 → 2 |
| | viento | 4,6 → 11 | 14,2 → 4 | 27 → 2 |
| | tierra | 8,8 → 6 | 22,6 → 3 | 41 → 2 |
| **Limo** y **chamán** (30, DEF 0) | fuego | 13,2 → 3 | 26,4 → 2 | 44 → 1 |
| | agua | 13,2 → 3 | 26,4 → 2 | 44 → 1 |
| | viento | 9,6 → 4 | 19,2 → 2 | 32 → 1 |
| | tierra | 13,8 → 3 | 27,6 → 2 | 46 → 1 |
| **Gólem expuesto** (70, DEF 10, R 1,5) | fuego | 9,8 → 8 | 29,6 → 3 | 56 → 2 |
| | agua | 9,8 → 8 | 29,6 → 3 | 56 → 2 |
| | viento | 4,4 → 16 | 18,8 → 4 | 38 → 2 |
| | tierra | 10,7 → 7 | 31,4 → 3 | 59 → 2 |

(El limo no recibe daño de su propio elemento. El gólem de pie no recibe nada.)

---

## 4. Por qué la defensa plana da sentido a la potencia alta

Sin defensa, daño/tinta sería casi plano (1,5 / 1,33 / 1,18) y lo óptimo sería siempre ligera. Con una defensa plana
cada golpe pierde `DEF` puntos: la ligera (13) pierde un 15 % contra DEF 2 y casi la mitad contra DEF 6 (el elemental);
la alta (44) apenas nota ese 2 y solo pierde un 14 % contra DEF 6. Contra el gólem (DEF 10, núcleo ×1,5) una ligera de
viento hace 4,4 y una alta 38. Así la potencia deja de ser «más caro y más grande» y pasa a ser «lo que hace falta contra
lo blindado». El suelo del 20 % evita que un hechizo útil quede en 0.

---

## 5. Hielo y rayo

Siguen la misma tabla de B que los demás (rayo 12 / 24 / 40, hielo 10,8 / 21,6 / 36); el `damage` de sus `.tres` lo
sobrescribe `Hechizo.construir`. Sobre un enemigo mojado, los dos multiplican ×1,5. El aturdimiento y el salto en arco
del rayo y la congelación del hielo son su valor extra, como la quemadura del fuego. Están fuera de la demo.

---

## 6. Dónde está cada cosa

| Qué | Dónde |
|---|---|
| Tablas, fórmulas, cortes, tinta, DEF por tipo | `nucleo/dano.gd` |
| Daño base de un hechizo, `n_glifos`, `nivel_potencia`, `coste_tinta` | `nucleo/hechizo.gd` (`construir`, `_derivar`) |
| Aportes de tinta por glifo | `Sigils.GLIFOS[...]["tinta"]` (`nucleo/sigils.gd`) |
| Tinta antes de construir el hechizo | `Lanzador3D.Receta3D` (`magia/lanzador/lanzador_clases.gd`) |
| Pigmento de daño y sobrecarga | `magia/lanzador/lanzador_disparo.gd` (`hechizo_de`), `lanzador_haz.gd` |
| La decisión del golpe: G, X, R, DEF | `Combate3D.decidir_golpe` (`enemigos/combate/combate_danio.gd`) |
| Gólem y limo | `Golem3D.decidir_golpe`, `Limo3D.decidir_golpe` |
| Golpe F | `Combate3D.recibir_golpe_cuerpo`, `GolpeCuerpo` |
| Previsión del indicador | `PrevisionHechizo.prever` |
| Pruebas | `herramientas/prueba_dano_tinta.gd` |

---

## 7. Daño medido contra enemigos que se mueven (01/01/2027)

Con `herramientas/medir_dano_vivos.gd` en `PruebaArenaCombate`, sin ventana, 6 repeticiones por receta, enemigo y modo, ventana de 6 s, con lo encendido
de serie ese día (haz de 2 casillas, suelo que avanza, balance R1–R5). Es la media de lo que pierde el enemigo: incluye las quemaduras y la llama, no solo el
impacto. Modo «vivo» (la IA sigue). «Tres» = tres guerreros juntos, daño sumado. El guerrero tiene 50 de vida.

| Receta | Tinta | Fuego · guerrero | Fuego · arquero | Fuego · tres | Agua · guerrero |
|---|---|---|---|---|---|
| Toque | 4 | 39,2 | 0 (no llega) | 73,5 | 11,2 |
| Flecha | 10 | 38,9 | 41,2 | 36,9 | 11,2 |
| Haz | 8 | 29,2 | 0 (no llega) | 29,2 | 11,2 |
| Muro | 8 | 6,7 (le da 2 de 6) | 0 | 34,2 | 5,6 |
| Suelo | 11 | 25,7 | 0 | 68,5 | 11,2 |
| Flecha + Carga | 20 | 43,5 | 39,8 | 43,1 | 17,8 |
| Haz + Carga | 18 | 35,8 | 0 (no llega) | 35,8 | 17,8 |
| Suelo + Flecha | 23 | 29,2 | 19,5 (4 de 6) | 87,6 | 11,2 |

Con el enemigo ya encima de un Muro o un Suelo (modo «dentro»): fuego 29,2; agua 11,2.

- Ningún lanzamiento ligero mata a un guerrero: con fuego hacen falta 2 flechas, toques o haces; con agua, 5.
- El haz corto no alcanza al arquero, que se planta a unas 2,6 casillas.
- **Ya no vale** la tabla del §1.1 de `REPASO_ENEMIGOS_Y_DANO_2026-12-27.md` (flecha de fuego 139): es de antes del tope de la llama (R1).
- **Sin medir:** tierra, haz que gira mientras se sostiene, combinaciones con Rebote o Buscar, escudos, y el Canouro (`medir_canouro_formas.gd` no se ha pasado).
