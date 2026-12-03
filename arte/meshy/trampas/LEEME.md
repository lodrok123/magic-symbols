# Trampas y mecanismos de piedra (Meshy, 3/12/2026)

Tres sets que Pablo generó en Meshy con sus conceptos (`conceptos/`). Pablo: «no vale tal cual está; te paso los conceptos como
referencia: si no están parecidos, altera los glb para que se parezcan».

| Archivo | Qué lleva | Qué se cambió respecto a Meshy |
|---|---|---|
| `trampas_set.glb` | placa de pinchos, pincho, balsa | **Placa**: el interior eran esquirlas y ~10 aros torcidos y montados; ahora es una losa limpia (piedra con marco, de la textura de las reliquias) con 9 agujeros con aro de hierro en cuadrícula 3 × 3, copias del mejor aro, y un fondo negro dentro. **Pincho**: misma forma, oscurecido a hierro (y apartado: venía montado sobre la esquina de la losa). **Balsa**: 4 tablones en cuadrícula → 6 tablones paralelos que cruzan los dos troncos (copias de uno suyo). |
| `reliquias_piedra.glb` | pilar con guía, bloque con cinchos y orejetas, poste de madera | **Bloque**: venía girado 35°; enderezado por sus caras planas y asentado en el suelo. **Poste**: eran 4 tambores sueltos; ahora un cilindro de una pieza (madera limpia de la textura, musgo al pie) bajo el collar de hierro, con 4 muescas de hierro en diagonal. El pilar, igual. |
| `polipasto_piedra.glb` | poste con brazo, mango con horquilla, bloque con encaje | Nada: ya se parecía al concepto. |

`originales/` guarda lo que salió de Meshy, sin tocar. Los tres GLB llevan aún las piezas de cada set juntas en un solo objeto (como Meshy):
para el juego habrá que separarlas.

## Repetirlo
Blender 5.2, sin interfaz (`scripts/`):

    blender --background --factory-startup --python scripts/piezas.py -- originales/reliquias_piedra_meshy.glb <carpeta>/Ancient_Stone_Relics
    blender --background --factory-startup --python scripts/arreglar_trampas.py -- originales/trampas_set_meshy.glb <carpeta>/Ancient_Stone_Relics_textura.png trampas_set.glb <carpeta>/T
    blender --background --factory-startup --python scripts/arreglar_reliquias.py -- originales/reliquias_piedra_meshy.glb reliquias_piedra.glb <carpeta>/R

El primero saca la textura de las reliquias (la losa nueva usa su panel de piedra); los otros dejan también renders en `<carpeta>`.
