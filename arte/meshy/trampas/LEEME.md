# Trampas y mecanismos de piedra (Meshy, 3/12/2026)

Tres sets que Pablo generó en Meshy con sus conceptos (`conceptos/`). Pablo: «no vale tal cual está; te paso los conceptos como
referencia: si no están parecidos, altera los glb para que se parezcan».

| Archivo | Qué lleva | Qué se cambió respecto a Meshy |
|---|---|---|
| `trampas_set.glb` | placa de pinchos, pincho, balsa | **Placa**: el interior eran esquirlas y ~10 aros torcidos y montados; ahora es una losa limpia (piedra con marco, de la textura de las reliquias) con 9 agujeros con aro de hierro en cuadrícula 3 × 3, copias del mejor aro, y un fondo negro dentro. **Pincho**: misma forma, oscurecido a hierro (y apartado: venía montado sobre la esquina de la losa). **Balsa**: 4 tablones en cuadrícula → 6 tablones paralelos que cruzan los dos troncos (copias de uno suyo). |
| `reliquias_piedra.glb` | pilar con guía, bloque con cinchos y orejetas, poste de madera | **Bloque**: venía girado 35°; enderezado por sus caras planas y asentado en el suelo. **Poste**: eran 4 tambores sueltos; ahora un cilindro de una pieza (madera limpia de la textura, musgo al pie) bajo el collar de hierro, con 4 muescas de hierro en diagonal. El pilar, igual. |
| `polipasto_piedra.glb` | poste con brazo, mango con horquilla, bloque con encaje | Nada: ya se parecía al concepto. |

`originales/` guarda lo que salió de Meshy, sin tocar.

## En el juego (3/12, Pablo: «Sí, móntalas»)
`piezas/`: cada pieza en su GLB, con el origen en el centro de su base (`scripts/separar_piezas.py`, textura en JPG). Las usan:

| Trampa | Piezas | Dónde |
|---|---|---|
| pinchos (`; pieza … mecanismo … tipo=pinchos`) | `placa_pinchos` + 9 × `pincho`, que SUBEN por los agujeros (no se estiran): escondidos, asoman las puntas en el aviso, enteros en el golpe | `objetos/trampa_mecanica_ruinas.gd` |
| prensa (`tipo=prensa`) | 2 × `pilar_guia` con la guía hacia dentro + `bloque_prensa`, que baja entre ellos | ídem |
| mazo (`tipo=pendulo`) | `poste_brazo` (detrás, al norte), `mango_horquilla` colgado de su pasador y `bloque_encaje` de cabeza | ídem |
| balsa (`; pieza … balsa`) | `balsa` | `objetos/balsa_3d.gd` |

`poste_muescas` aún no lo usa nada. Sin estos GLB, cada trampa vuelve a sus cajas y conos de antes.

## Repetirlo
Blender 5.2, sin interfaz (`scripts/`):

    blender --background --factory-startup --python scripts/piezas.py -- originales/reliquias_piedra_meshy.glb <carpeta>/Ancient_Stone_Relics
    blender --background --factory-startup --python scripts/arreglar_trampas.py -- originales/trampas_set_meshy.glb <carpeta>/Ancient_Stone_Relics_textura.png trampas_set.glb <carpeta>/T
    blender --background --factory-startup --python scripts/arreglar_reliquias.py -- originales/reliquias_piedra_meshy.glb reliquias_piedra.glb <carpeta>/R

El primero saca la textura de las reliquias (la losa nueva usa su panel de piedra); los otros dejan también renders en `<carpeta>`.
