# Activadores legibles de las ruinas (Meshy, 3/12/2026)

Pablo los generó en Meshy con los prompts de `../PROMPTS_ACTIVADORES.md` y mandó sus referencias (`conceptos/`): «es muy posible que haya que
hacer ajustes: revisa cada modelo y ajústalo si hiciera falta». `originales/` guarda lo que salió de Meshy, sin tocar.

| Pieza (`piezas/`) | De | Qué se cambió | En el juego |
|---|---|---|---|
| `campana_portico` | `campana_meshy` | Nada en la forma (ya era la referencia). La campana, con su cadena y su badajo, va en un nodo aparte (`campana`) con el origen en el gancho, para que se balancee. | Pulsador `modo=magia` en las ruinas: al acertar, la campana se balancea; un golpe que no vale la mueve un poco. |
| `losa_peso` | `losas_meshy` (la grande) | Separada de la pequeña. Algunas caras casi negras se repintan con la piedra de al lado. | Placa de PESO (`peso_min`) en las ruinas. |
| `losa_pisar` | `losas_meshy` (la pequeña) | Igual. Junto al talón derecho quedan unas manchitas oscuras (geometría de Meshy); desde la cámara del juego apenas se ven. | Placa de presencia en las ruinas. |
| `torno` | `torno_meshy` | Nada (ya era la referencia). | La `cuerda` en las ruinas: la cuerda sale del tambor y sube; quemada, cae al pie del torno. |
| `brasero_muescas_1/2/3` | `braseros_meshy` | El tercero salió con DOS muescas: se le talla la tercera (booleana, mismo hondo y color de fondo). La piedra salía casi blanca: se tiñe hacia el gris lila de las ruinas (solo los píxeles claros). | `secuencia … muescas=si`: el brasero de cada turno lleva sus muescas en el pie (el orden a la vista). |

Las piezas en el juego **no llevan rótulo** («CUALQUIER MAGIA», «PÍSAME», «PESO 2»): la forma dice lo que piden. Un `etiqueta=` puesto a mano o
una `pista` sí se siguen escribiendo. Escala: la de Meshy (1 u de ancho). El juego las encaja con escala uniforme (`Pulsador3D.encajar`) y nunca las
estira. Sin estos GLB, todo vuelve a lo de antes.

Falta: la pila de agua (`pila_agua_ruinas`) y sus versiones de bosque y cueva (la referencia está en `conceptos/pilas.webp`). El pulsador de agua de
las ruinas sigue siendo la pila de ofrenda con su lámina.

## Repetirlo
Blender 5.2, sin interfaz:

    blender --background --factory-startup --python scripts/arreglar_activadores.py -- <esta carpeta> [<carpeta de renders>]
