# La clase `Hechizo`: un solo sitio donde se construye un hechizo

> Puesto al día el 27/12/2026 contra el código y DECISIONES_VIGENTES.

Pablo (18/10): una clase principal `Hechizo` que reciba los parámetros del elemento y de los glifos y desde la que se
construya el hechizo. Nombres en español (regla del proyecto).

## 2. Diseño

### 2.1 Tres piezas

1. **`Hechizo`** (`nucleo/hechizo.gd`, `RefCounted`, datos puros): todos los campos con su valor por defecto. Se
   construye con `Hechizo.construir(elemento_rune, contadores, calidad_trazo, permitir_cinematico, orden)`, en un orden
   fijo: valores por defecto → elemento → glifos (primero sumas, después multiplicaciones) → topes → derivados.
   `copiar()`, `con(cambios)`, `a_diccionario()` y `describir()`.
2. **Modificadores, el mismo idioma para glifos y elementos:** `{campo, op, valor, tope, desde}`.
   - Los glifos los declaran en `Sigils.GLIFOS`; los elementos, en `modificadores` de su `.tres`.
   - **Un glifo o elemento nuevo es solo datos.**
3. **`HechizoVivo`** (`magia/hechizo_vivo.gd` y sus capas en `magia/hechizo_vivo/`, `Node3D`): ejecuta un `Hechizo`.
   - Nace, crece, se mueve (rebotes, retorno, buscar), ocupa casillas según el estado de la materia y choca.
   - Aplica el golpe con los campos del hechizo y dispara los eventos.
   - **Su estado en marcha** vive aquí, no en la definición.
   - El `Lanzador3D` solo conjura y lo crea: `HechizoVivo.crear(hechizo, origen, dir, lanzador)`.
   - `Combate3D.decidir_golpe` recibe el `Hechizo`.

### 2.2 Campos

La lista viva es `Hechizo.CAMPOS`; la tabla con valores y quién cambia cada uno está en `ESPEC_HECHIZO.md` §1.
Los derivados (forma, cast point, coste, tinta, recarga, niveles de potencia…) no se tocan a mano
(`Hechizo.DERIVADOS`). Cada campo recuerda de dónde viene (`origen`).

### 2.3 Eventos

`Hechizo.EVENTOS`: `al_nacer`, `al_golpear`, `al_matar`, `al_impactar`, `al_detenerse`, `al_expirar`, `al_rebotar`,
`al_viajar`. Cada uno es una **lista de acciones de un catálogo fijo y pequeño** (`Hechizo.ACCIONES`), en datos y nunca
en código por combinación:

| acción | da |
|---|---|
| `danar_area` | explosión, salpicadura |
| `crear_hijo` | dividirse, encadenar, metralla |
| `estado_suelo` | rastro, charco |
| `sonido`, `vfx` | |
| `emitir_pulso` | pulso elemental por los conductores |

**Límites:** profundidad de hijos ≤ 2 (`MAX_PROFUNDIDAD`) · ≤ 32 hechizos vivos (`MAX_VIVOS`).

Cuándo dispara cada glifo su acción: `GLIFOS_RECETA.md` §2.4 bis.

Pruebas: `herramientas/prueba_hechizo.gd`, `herramientas/prueba_hechizo_vivo.gd`.
