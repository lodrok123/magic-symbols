# preparar_vfx_curso.py - saca de Textures.zip (material del curso comprado por Pablo) las texturas
# útiles para VFX y las deja en arte/vfx_curso/ como placeholders (10/12/2026).
#
# Uso, desde la raíz del repo:   python tools/preparar_vfx_curso.py [ruta a Textures.zip]
# Sin ruta usa %USERPROFILE%\Downloads\Textures.zip.
#
# Nada de lo que genera va a git (ver arte/vfx_curso/LEEME.md): son placeholders; si un efecto
# necesita algo mejor, se genera una textura propia y se sustituye.
# Si Pillow está instalado, también hace una hoja de contacto por carpeta (arte/vfx_curso/_hojas/).

import os
import re
import sys
import zipfile

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DESTINO = os.path.join(RAIZ, "arte", "vfx_curso")

# (prefijo dentro del zip, carpeta de destino, ¿conservar subcarpeta?)
# Lo que no está aquí se descarta: Kenney Prototype (cuadrículas de maqueta), sprites con fondo negro
# (repetidos), el plugin de Unreal VFExtra (uasset) y los zip/rar anidados de ToBeSorted (repetidos).
SELECCION = [
    ("Textures/Noises/sbs_-_noise_texture_pack_-_512x512/512x512/", "ruidos/sbs", True),
    ("Textures/Noises/Noise-Textures (1)/Noise_Textures/", "ruidos/basicos", False),
    ("Textures/Noises/Luos_FreeGiveAway (1)/Luos_FreeGiveAway/Noise_Gradients/", "ruidos/luos_degradados", False),
    ("Textures/Noises/Luos_FreeGiveAway (1)/Luos_FreeGiveAway/Noise_Masks_Merged/", "ruidos/luos_mascaras", False),
    ("Textures/Noises/Luos_FreeGiveAway (1)/Luos_FreeGiveAway/Noise_Normals/", "ruidos/luos_normales", False),
    ("Textures/VFExtraTextures/", "formas", False),
    ("Textures/vfx_patterns_01/", "patrones", False),
    ("Textures/Particles + Sprites/PNG (Transparent)/", "sprites", True),
    ("Textures/Hand Drawn/Lightning/", "rayos", True),
]
EXTENSIONES = (".png", ".tga", ".jpg")


def limpiar(nombre):
    """'Perlin 10 - 512x512.png' -> 'perlin_10.png'; 'T_Flare001.TGA' -> 't_flare001.tga'."""
    base, ext = os.path.splitext(nombre)
    base = re.sub(r"\s*-\s*512x512$", "", base)
    base = re.sub(r"[^0-9A-Za-z]+", "_", base).strip("_").lower()
    return base + ext.lower()


def sacar(ruta_zip):
    copiados = {}
    with zipfile.ZipFile(ruta_zip) as z:
        for entrada in z.namelist():
            if not entrada.lower().endswith(EXTENSIONES):
                continue
            for prefijo, carpeta, subcarpetas in SELECCION:
                if not entrada.startswith(prefijo):
                    continue
                resto = entrada[len(prefijo):].split("/")
                partes = [limpiar(p) for p in resto[:-1]] if subcarpetas else []
                destino = os.path.join(DESTINO, carpeta, *partes, limpiar(resto[-1]))
                os.makedirs(os.path.dirname(destino), exist_ok=True)
                with z.open(entrada) as o, open(destino, "wb") as d:
                    d.write(o.read())
                clave = os.path.dirname(os.path.relpath(destino, DESTINO))
                copiados[clave] = copiados.get(clave, 0) + 1
                break
    return copiados


def hojas_de_contacto():
    try:
        from PIL import Image, ImageDraw
    except ImportError:
        print("(Sin Pillow: no hago hojas de contacto. pip install pillow si las quieres.)")
        return
    salida = os.path.join(DESTINO, "_hojas")
    os.makedirs(salida, exist_ok=True)
    celda, cols = 160, 8
    for raiz, _, archivos in os.walk(DESTINO):
        if raiz.startswith(salida):
            continue
        imgs = sorted(a for a in archivos if a.lower().endswith(EXTENSIONES))
        if not imgs:
            continue
        filas = (len(imgs) + cols - 1) // cols
        hoja = Image.new("RGB", (cols * celda, filas * (celda + 16)), (40, 40, 44))
        dib = ImageDraw.Draw(hoja)
        for i, a in enumerate(imgs):
            im = Image.open(os.path.join(raiz, a))
            # Lo transparente se pinta sobre gris para que se vea la forma.
            fondo = Image.new("RGBA", im.size, (40, 40, 44, 255))
            im = Image.alpha_composite(fondo, im.convert("RGBA")).convert("RGB")
            im.thumbnail((celda - 8, celda - 8))
            x, y = (i % cols) * celda, (i // cols) * (celda + 16)
            hoja.paste(im, (x + 4, y + 4))
            dib.text((x + 4, y + celda - 2), a[:24], fill=(220, 220, 220))
        nombre = os.path.relpath(raiz, DESTINO).replace(os.sep, "__") + ".jpg"
        hoja.save(os.path.join(salida, nombre), quality=85)
    print("Hojas de contacto en", salida)


def main():
    ruta = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.expanduser("~"), "Downloads", "Textures.zip")
    if not os.path.isfile(ruta):
        print("No encuentro el zip:", ruta)
        print("Pasa su ruta:  python tools/preparar_vfx_curso.py \"C:\\ruta\\Textures.zip\"")
        sys.exit(1)
    copiados = sacar(ruta)
    total = sum(copiados.values())
    for carpeta in sorted(copiados):
        print(f"  {carpeta}: {copiados[carpeta]}")
    print(f"{total} texturas en {DESTINO}")
    hojas_de_contacto()


if __name__ == "__main__":
    main()
