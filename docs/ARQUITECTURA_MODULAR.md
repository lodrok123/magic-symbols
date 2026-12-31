# Arquitectura modular: capas, contratos y reglas

Completa `ARQUITECTURA.md` con la parte de código: qué carpeta puede depender de cuál y por dónde se hablan. Nació el 13/10/2026, cuando añadir agua obligó a tocar los hechizos porque `Lanzador3D` era a la vez la magia y la API del mundo. La medición más detallada de los módulos está en `docs/ESTRUCTURA_CODIGO_2026-10-30.md`.

## 0. La regla en una frase

> **Las dependencias solo apuntan hacia abajo:** Presentación → Juego (magia, jugador, enemigos, objetos) → Mundo → Núcleo.
> Y **el mundo no sabe quién lo cambia**: recibe «calor en la casilla (3,26)» o «1 u³ de agua en el punto P», nunca «el hechizo de fuego del jugador».

Cuando se cumple, añadir un material nuevo del mundo es tocar `mundo/` y nada más.

## 2. Las capas

| capa | carpeta | qué contiene | puede depender de |
|---|---|---|---|
| Datos | `nucleo/` | runas, glifos, `Hechizo`, daño, tinta, repertorio, estado de la partida, guardado, gestos, sonido | nada (solo Godot) |
| Mundo | `mundo/` | `Mundo3D` (fachada y señales), `Terreno3D`, `AguaSim3D`, `EstadosSuelo3D`, reacciones, caminos, horneado y mapas | `nucleo/` |
| Objetos | `objetos/` | `Reactivo3D` y las piezas de puzle | `mundo/`, `nucleo/` |
| Juego | `magia/`, `jugador/`, `enemigos/`, `escenas/` | `Lanzador3D`, `HechizoVivo`, `Jugador3D`, `Combate3D`, reglas por nivel y motor de puzles | `objetos/`, `mundo/`, `nucleo/` |
| Presentación | `presentacion/` | la maqueta, VFX, agua dibujada, hierba, interfaz | todo lo anterior, por señales; nadie depende de ella |

`laboratorios/` y `herramientas/` (pruebas, escenarios, capturas y generadores) quedan fuera de las capas.

## 3. Contratos

Las firmas son estables: cambiarlas exige una entrada en `docs/DIARIO.md`.

### 3.1 `Mundo3D` (fachada, un `Node3D`)

`terreno`, `agua` y `estados`, más cuatro señales:

| señal | para qué |
|---|---|
| `casilla_cambio(c, que)` | una casilla cambió (agua, hielo, fuego, bloqueo, altura, letra…) |
| `impacto(punto, elemento, radio)` | VFX y sonido: dónde y de qué, nunca quién |
| `reaccion(nombre, punto, nodo)` | una reacción del catálogo cerrado `Mundo3D.REACCIONES` |
| `logro(nombre, punto, nodo)` | respuesta positiva a la jugadora |

### 3.2 `Terreno3D` (sin nodos)

Responde «¿qué hay en esta casilla?»: `celda_de`, `centro_de`, `letra_de`, `altura_en`, `y_pies`, `es_agua`, `pisable`, `bloquear_celda`, `linea_libre`… No conoce los hechizos y se prueba sin ventana.

### 3.3 Cómo cambia el mundo: `AccionElemental`

Datos puros (`mundo/accion_elemental.gd`): `elemento`, `punto`, `radio`, `cantidad`, `duracion`, `direccion`, `origen`, `toca_suelo` y `factor_sintesis`. `Mundo3D.aplicar` la reparte al agua y al suelo. Un hechizo, una tinaja que vierte o un brasero que arde generan la misma acción.

### 3.4 Presentación: solo escucha

Se conecta a las señales del mundo y decide qué dibujar. La magia no llama a un efecto concreto: emite `impacto` o `reaccion`, y la presentación elige.

## 4. Estado de la migración

La técnica es siempre la misma: mover funciones, dejar un reenvío de una línea en el sitio viejo y retirarlo cuando nadie lo llame. Nunca se reescribe un archivo desde una copia.

| paso | qué | estado |
|---|---|---|
| M1 | sacar `Terreno3D` de `Lanzador3D` | hecho; quedan reenvíos marcados `REENVÍO M1` en `magia/lanzador_3d.gd` |
| M2 | `Mundo3D` con señales y `EstadosSuelo3D` como dueño | hecho |
| M3 | `AccionElemental` | hecho |
| M4 | cortar el 2D: `Lanzador3D` → `Grimorio` → `Node3D` | hecho; `magia/spellcaster.gd` queda como código muerto que solo cargan dos herramientas |
| M5 | partir la maqueta (`presentacion/prueba_test2.gd`) en cargador, dibujo y vitrina | **sin hacer**: el archivo pasó de 183 KB a unas 9 000 líneas |

## 5. Reglas de trabajo

1. **Un dato, un dueño.** «¿Hay agua aquí?» lo responde `Mundo3D.agua`. Quien necesite una copia la deriva al recibir `casilla_cambio`; nunca la mantiene a mano.
2. **Ningún `get("_x")` ni `call("_x")` entre contextos.** Si falta un dato, se añade un método público a la fachada y se anota en el diario. Es una regla que hoy se incumple en muchos sitios: lo nuevo no debe sumar más.
3. **El mundo no recibe hechizos; recibe acciones elementales.**
4. **Cada módulo nace con su prueba sin ventana** en `herramientas/prueba_<modulo>.gd`.
5. **Los archivos se mueven con el editor de Godot**, o con `git mv` y las rutas `res://` corregidas y comprobadas.
6. **Tamaño:** un archivo que pasa de unos 40 KB se parte por responsabilidad, no por línea.
