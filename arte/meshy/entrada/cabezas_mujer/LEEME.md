# Cabezas de recambio de las vecinas

`lamina_cabezas_mujer_v1.png`: la lámina de Pablo (1/1/2027), doce caras de mujer en rejilla de 4 × 3, de frente, con el cuello entero.
Se leen por filas: jóvenes (01 a 04), adultas (05 a 08) y mayores de pelo cano (09 a 12). Gruesas: 02, 07 y 10.

## Estado (1/1/2027, noche)

- **El cuerpo ya las admite.** La vecina carga con la cabeza en su propia superficie (`piel_cabeza`, `jugador/cabeza_aparte.gd`), así que
  una cabeza de recambio la puede apagar como en el varón. Anillo del cuello de ella: 1,27 m.
- **El modelo de las doce cabezas FALTA.** Una generación por la API con `meshy-t2.5` (15 créditos) las dio separadas pero PLANAS, un
  relieve de 4 cm de fondo: `lote_12/descartado_t25_relieve_plano.png` (frente, tres cuartos, perfil y desde arriba). No sirve.
  El modelo de Pablo de las doce del varón (web, «smart topology y 25k») es de caras cuadradas y tiene 27 cm de fondo: eso es `meshy-t3`.
  Lo que toca: `python3 herramientas/rig/meshy_generar.py arte/meshy/entrada/cabezas_mujer/lote_12/doce_cabezas_mujer_meshy.glb
  arte/meshy/entrada/cabezas_mujer/lamina_cabezas_mujer_v1.png --inteligente 25000` (20 créditos), o generarlo Pablo en la web como
  el del varón y dejarlo en `lote_12/`.

## Cuando llegue el modelo

Lo mismo que con las del varón (`../cabezas_varon/LEEME.md`): `arte/meshy/partir_rejilla.py` (4 columnas, 3 filas),
`herramientas/rig/colocar_kit.py` en modo `cabeza` con un `kit_cabezas_mujer.json` (`anillo` 1,27), `instalar_prenda.sh` sin `CUERPO`
(sobre jugadora_intermedia), y el alta en `ropa.json` (`oculta`: `piel_cabeza` y todas las `pelo_fuera_…` de
`arte/modelos/jugadora_intermedia_zonas.json`) y en `nucleo/datos/vecinos.json` (`"cuerpo": "mujer"`).
Por mirar entonces: el cuello de ella es muy corto (2 cm limpios entre la camisa y la melena) y las melenas largas (03, 08, 12) caen
sobre los hombros y la ropa.
