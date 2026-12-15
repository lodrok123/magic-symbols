# -*- coding: utf-8 -*-
"""15/12/2026: monta los GIF de los clips de marcha integrados en el juego y escribe la hoja para verlos.
    python herramientas/montar_marcha_clips.py
Entradas: output/revision_anim/marcha/<maniobra>_<con|sin>/NNN.png (herramientas/medir_marcha_clips.gd con ventana) y
output/revision_anim/frames/<completo|clip>_<rumbo>_NN.png (herramientas/captura_revision_animacion.gd).
Salida: output/revision_anim/marcha/*.gif y MARCHA.html. Cada GIF: a la izquierda con los clips nuevos, a la derecha como estaba."""
import io, os
from PIL import Image, ImageDraw, ImageFont

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "output", "revision_anim")
MARCHA = os.path.join(RAIZ, "marcha")
FRAMES = os.path.join(RAIZ, "frames")
MANIOBRAS = [("frenar_andar", "Frenada andando"), ("frenar_correr", "Frenada corriendo"), ("vuelta_andar", "Media vuelta andando"),
             ("vuelta_correr", "Media vuelta corriendo"), ("arrancar_andar", "Arranque andando"), ("arrancar_correr", "Arranque corriendo")]
RUMBOS = [(90, "lateral_a", "Paso lateral (un lado)"), (270, "lateral_b", "Paso lateral (el otro lado)"), (180, "retroceso", "Retroceso")]
RECORTE = 480          # lado del recuadro que se recorta del centro de la pantalla del juego


def fuente(t):
    for f in ("segoeuib.ttf", "arialbd.ttf"):
        try:
            return ImageFont.truetype(f, t)
        except OSError:
            pass
    return ImageFont.load_default()


def par(izq, der, f):
    an, al = izq.size
    hoja = Image.new("RGB", (an * 2 + 4, al), (20, 20, 20))
    hoja.paste(izq, (0, 0))
    hoja.paste(der, (an + 4, 0))
    d = ImageDraw.Draw(hoja)
    for k, t in enumerate(("CON LOS CLIPS NUEVOS", "COMO ESTABA")):
        d.rectangle([k * (an + 4), 0, k * (an + 4) + an, 28], fill=(20, 20, 20))
        d.text((k * (an + 4) + 8, 3), t, font=f, fill=(255, 255, 255))
    return hoja.quantize(colors=128, method=Image.Quantize.MEDIANCUT)


def centro(img):
    an, al = img.size
    lado = min(RECORTE, an, al)
    x = (an - lado) // 2
    y = (al - lado) // 2
    return img.crop((x, y, x + lado, y + lado))


def guardar(cuadros, nombre):
    for sufijo, ms in (("", 33), ("_lento", 133)):
        cuadros[0].save(os.path.join(MARCHA, nombre + sufijo + ".gif"), save_all=True, append_images=cuadros[1:], duration=[ms] * (len(cuadros) - 1) + [700], loop=0)


def main():
    f = fuente(18)
    hechos = []
    for clave, titulo in MANIOBRAS:
        con = os.path.join(MARCHA, clave + "_con")
        sin = os.path.join(MARCHA, clave + "_sin")
        if not os.path.isdir(con) or not os.path.isdir(sin):
            continue
        n = 0
        while os.path.exists(os.path.join(con, "%03d.png" % n)) and os.path.exists(os.path.join(sin, "%03d.png" % n)):
            n += 1
        cuadros = [par(centro(Image.open(os.path.join(con, "%03d.png" % i)).convert("RGB")), centro(Image.open(os.path.join(sin, "%03d.png" % i)).convert("RGB")), f) for i in range(n)]
        if cuadros:
            guardar(cuadros, clave)
            hechos.append((clave, titulo))
    for grados, clave, titulo in RUMBOS:
        cuadros = []
        i = 0
        while os.path.exists(os.path.join(FRAMES, "clip_%03d_%02d.png" % (grados, i))) and os.path.exists(os.path.join(FRAMES, "completo_%03d_%02d.png" % (grados, i))):
            cuadros.append(par(Image.open(os.path.join(FRAMES, "clip_%03d_%02d.png" % (grados, i))).convert("RGB"), Image.open(os.path.join(FRAMES, "completo_%03d_%02d.png" % (grados, i))).convert("RGB"), f))
            i += 1
        if cuadros:
            guardar(cuadros, "apuntar_" + clave)
            hechos.append(("apuntar_" + clave, titulo + " apuntando"))
    h = ["<!doctype html><meta charset='utf-8'><title>Clips de marcha en el juego</title>",
         "<style>body{font-family:sans-serif;background:#222;color:#eee;margin:20px}.c{background:#333;padding:8px;border-radius:6px;margin:0 0 18px;display:inline-block}"
         ".c img{display:block;max-width:100%}.c b{display:block;margin:0 0 6px;font-size:18px}a{color:#9cf}</style>",
         "<h1>Clips de marcha integrados en el juego</h1>",
         "<p>En cada GIF, a la izquierda con los clips nuevos y a la derecha como estaba. Van a cámara lenta (un cuarto); el enlace abre el mismo a velocidad real.</p>"]
    for clave, titulo in hechos:
        h.append("<div class='c'><b>%s</b><img src='%s_lento.gif'><a href='%s.gif'>a velocidad real</a></div><br>" % (titulo, clave, clave))
    io.open(os.path.join(MARCHA, "MARCHA.html"), "w", encoding="utf-8").write("\n".join(h))
    print("gifs:", len(hechos))


if __name__ == "__main__":
    main()
