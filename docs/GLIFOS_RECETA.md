# La receta de glifos: forma + propiedades + elemento

> Puesto al día el 27/12/2026 contra el código y DECISIONES_VIGENTES.

Idea de Pablo (17/10): sin glifos es una esfera de radio r; hay glifos que dan forma y glifos que añaden una propiedad de
forma aditiva; cualquier combinación se produce sola, sin escribirla; y el elemento da su etiqueta, características y
estado de la materia. La tabla viva es `Sigils.GLIFOS` (`nucleo/sigils.gd`); los campos, en `ESPEC_HECHIZO.md`.

## 2. El modelo

Una receta es tres cosas independientes que se combinan sin conocerse:

```
VOLUMEN  (glifos de forma)   ×   PROPIEDADES  (glifos aditivos)   ×   ELEMENTO  (estado + etiquetas)
qué espacio ocupa                qué hace con él en el tiempo          de qué está hecho ese espacio
```

### 2.1 Volumen: tres ejes

Sin glifos: **esfera de radio 0,10 casillas**. Cada glifo de eje suma en su eje; el volumen es un elipsoide con
semiejes (X, Y, Z), orientado a la mirada (Z = hacia delante, X = de lado, Y = arriba).

| eje | glifo | cada glifo añade | tope |
|---|---|---|---|
| X · horizontal | **Haz** (`linea_x`, raya horizontal) | el primero 0,50 y cada siguiente 0,25 | 3,0 |
| Z · profundidad | **Muro** (`linea_z`, raya vertical) | igual | 3,0 |
| Y · altura | Altura (`altura`) | 0,30 y cada siguiente ×0,85 | 6,0 (solo seguridad) |

Haz y Muro son dos glifos y no caben los dos en una página. La orientación de la raya se lee respecto a la página, no
al hueco. Sin flecha, el Haz es un chorro recto de 4 casillas que se traza como recorrido (no como elipsoide) y el Muro
es una fila delante de la jugadora (`ESPEC_HECHIZO.md` §3b). Altura queda fuera de la demo.

El cast point sale de las medidas: con Z dominante o viajando, la mano al frente; con Y dominante, manos arriba; plano y
quieto, hacia abajo.

### 2.2 Propiedades: aditivas, una por glifo

Cada glifo de propiedad declara un parámetro, cuánto suma por glifo y un tope. Ninguno sabe qué otros hay.

| glifo | parámetro | por glifo | tope | qué significa |
|---|---|---|---|---|
| Flecha | `velocidad`, `distancia_max` | 4 casillas la primera, +1 cada otra | 8 | el volumen se desplaza hacia delante |
| Repetición | `copias` | +1 | 4 | varios volúmenes |
| Rebote | `rebotes` | +1 | 3 | al chocar cambia de dirección y reinicia el vuelo |
| Crecer (`pulso`) | `crece` + semiejes | +0,6 y ×1,30 | 1,8 | nace pequeño y crece hasta un tamaño mayor |
| Permanencia | `permanencia` | +2 s | 25 s | se queda |
| Pulso (`raido`) | `resuena` | +4 | 12 | suelta un pulso elemental por los conductores (§2.4 bis) |
| Perforar | `perfora` | +1 | 3 | atraviesa enemigos; sin flecha, el haz atraviesa casillas sólidas |
| Vuelve (`retorno`) | `retorna` | fija | — | al acabar la ida vuelve y golpea otra vez |
| Buscar | `busca` | +1 | 3 | imanta hacia el enemigo; no alarga el vuelo |
| Carga (`retardo`) | `retardo`, semiejes, `potencia` | +1 s, ×1,69, ×1,5 | 3 | más potente a cambio de esperar |
| Suelo | `suelo` | fija | — | se planta en una casilla en vez de salir de la mano |
| Posición | `en_punto` | fija | — | nace en la casilla apuntada (también a los pies) |

`barrera` está retirada del juego (8/12). Atracción, espejo y amplificar siguen aparcados.

### 2.3 Elemento: estado + características

Cada `.tres` de runa aporta datos (valores en `ESPEC_HECHIZO.md` §2):

| campo | fuego | agua | tierra | hielo | rayo | viento | tiempo |
|---|---|---|---|---|---|---|---|
| `estado` | plasma | líquido | sólido | sólido | energía | gas | campo |
| `persiste` (s) | 3 | 0 (la simulación) | 8 | 6 | 0,2 | 1,5 | 4 |
| `pisable` | no | no | sí | sí | no | no | no |
| `deja` | quemado | mojado | — | helado | electrificado | — | — |

**El estado decide qué es el volumen**, una sola vez por estado y no por forma:

- **sólido** → un cuerpo con colisión en las casillas; bloquea; se puede pisar si es `pisable`.
- **líquido** → mete agua en `AguaSim3D` en esas casillas.
- **plasma** → zona de daño y deja `quemado`; prende lo que arda.
- **energía** → descarga que conduce por agua y conductores.
- **gas** → campo que empuja.
- **campo** → ralentiza lo que esté dentro.

### 2.4 Por qué las combinaciones salen solas

La receta se interpreta en un orden fijo y cada paso lee solo números:

1. **Volumen** → casillas.
2. **Copias** → cuántos volúmenes y dónde.
3. **Vida**: `retardo` → nace → `crece` → se desplaza si viaja (rebota, perfora, vuelve) → dura.
4. **Materia**: el estado del elemento llena las casillas que ocupe en cada momento.
5. **Daño y empuje**, más las reacciones por etiqueta.

Ningún paso pregunta «¿hay rebote y repetición?». El nombre solo se deriva al final, para elegir animación, cast point y
VFX.
### 2.4 bis Momento de ejecución (23/10, Pulso resonante fase 2)

La línea de tiempo del paso 3 («nace → crece → viaja → dura») tiene tres puntos donde una propiedad puede **hacer algo**, y cada glifo declara en cuál. Es un **dato del glifo** (en `Sigils.GLIFOS`, como `por_glifo` y `tope`),
no lo elige el jugador ni depende del orden en que dibujó los glifos:

| clave | qué dice |
|---|---|
| `momento` | `"inicio"` (al nacer el volumen, una vez) · `"continuo"` (mientras vive, cada `PERIODO_MIN_CONTINUO_S` como mínimo) · `"final"` (al chocar o acabarse, una vez). Sin él, `MOMENTO_DEFECTO` = inicio. «final» admite además tres valores finos, ver «Los tres finales» |
| `momento_si` | reglas `{cuando, es}` en orden: la primera cuyo `cuando` se cumple cambia el momento. `cuando` ∈ `Hechizo.CONDICIONES_MOMENTO`: `viaja` (es un proyectil) · `persistente` (el volumen se queda: solidez, permanencia o elemento sólido, y no es un haz) |
| `paso` | el paso de §2.4 al que pertenece (1 volumen · 2 copias · 3 vida · 4 materia · 5 daño y efectos): ordena los glifos **dentro de un mismo momento** |
| `accion` | lo que hace en su momento, del catálogo cerrado `Hechizo.ACCIONES` (el mismo de los eventos; hoy `emitir_pulso`). Sin `accion` el glifo no dispara nada: su efecto ya va dentro del ciclo de vida |

- **Orden fijo:** `Hechizo.acciones_en(momento)` devuelve las acciones por `paso` y, a igualdad, por el orden de la tabla (`Hechizo.ordenar_acciones`). El orden de dibujo no existe (la receta es un multiconjunto).
- **Un despachador, un catálogo, un orden (H2, 29/10):** los momentos de los glifos y los eventos de `Hechizo.eventos` pasan por el mismo `HechizoVivo._accion` y el mismo catálogo `Hechizo.ACCIONES`
  (`danar_area`, `crear_hijo`, `estado_suelo`, `sonido`, `vfx`, `emitir_pulso`; una acción desconocida se ignora). Las acciones de un evento se ordenan con `Hechizo.ordenar_acciones`: cada acción añadida por un
  glifo (`op: "anade"`) guarda el `paso` y el `orden` de tabla de ese glifo; las que no vienen de un glifo (laboratorio, elemento) valen paso 1 y orden 0, y a igualdad manda el orden en que se añadieron. La
  explosión de `radio_explosion` se añade después de todas. (`al_viajar`, que es periódico, conserva el orden de su lista.)
- **Los tres finales (H2):** el «final» del hechizo son tres eventos y un hechizo dispara UNO por tramo (`HechizoVivo._disparar_final`; `finales_vistos`):

  | evento | cuándo | `momento` fino del glifo |
  |---|---|---|
  | `al_impactar` | un proyectil se para por **golpe** (`motivo_fin` = golpe); salta después del `al_golpear` del objeto | `"impacto"` |
  | `al_detenerse` | un proyectil se para **sin golpear**: muro, suelo, alcance, tiempo, frenado o retorno | `"detencion"` |
  | `al_expirar` | **extinción**: acaba la vida de lo que nace quieto (persiste + permanencia, o el haz). Un proyectil ya no lo dispara | `"extincion"` |

  Un glifo con `momento: "final"` actúa en los tres (ᚱ no cambia); uno con un valor fino, solo en el suyo (`Hechizo.acciones_en_fin(causa)` resuelve fino + grueso; `acciones_en("final")` sigue devolviendo solo los
  de «final»). El momento «final» de los glifos sale UNA vez, justo antes del evento, con `celdas_de_contacto` (proyectil) o las casillas del volumen (extinción); con `motivo_fin` = «retorno» no sale (el pulso no
  sale al recoger el proyectil). `al_impactar` y `al_detenerse` saltan en el instante de pararse (antes `al_expirar` esperaba la `permanencia`). **Retorna:** la ida y la vuelta son dos tramos pero el final de la
  ida no dispara nada (el proyectil da la vuelta en `_fin_de_ida`); solo cuenta el de la vuelta, así que sigue habiendo un único final por hechizo.
- **Sin reentradas:** «inicio» y «final» disparan una vez por hechizo; mientras corren las acciones de un momento ningún otro momento del mismo hechizo puede dispararse (`HechizoVivo._en_momento`); un hijo de `crear_hijo` no repite los efectos de su padre.
- **Continuo:** el primer disparo es al nacer; luego cada `max(intervalo, PERIODO_MIN_CONTINUO_S)` (1,5 s) hasta que acaba la vida, con tope `MAX_DISPAROS_CONTINUOS` (8). **Cuesta tinta** (§2.5): ×(1 + `COSTE_CONTINUO_V2`) = +25 % si la receta lleva el glifo pulso (`raido`),
  no viaja y tiene solidez o permanencia (`Dano.es_continuo`). **Límite conocido:** el coste en tinta solo ve las propiedades de la receta, no el elemento; un ᚱ con un elemento sólido
  (tierra, hielo) sin solidez ni permanencia en la receta también late, pero sin recargo.
- **Lo que ya existía** conserva su comportamiento y declara el momento que ya tiene de hecho (solo descriptivo): flecha *continuo* (se desplaza mientras vive) · repetición *inicio* · rebote *final* · ᚷ crecer *continuo* · permanencia *final*; Haz, Muro y altura, *inicio*.
- **Ejemplos que salen sin escribirse:** ᚱ solo → pulso en el sitio donde nace; flecha + ᚱ → el pulso sale **donde choca la flecha**; muro + permanencia + ᚱ → el muro **late**; ᚱᚱ (alcance 8) + prisma → llega más lejos.

### 2.5 Equilibrio sin tablas

- **Tinta**: sale del número de glifos y del aporte propio de cada uno (`docs/DANO_Y_TINTA.md`).
- **Recarga**: `Sigils.cooldown_v2`, a partir del `cooldown` de cada glifo.
- **Topes** por eje y por propiedad: los de las tablas. Máximo 6 glifos por hechizo.
