# 26/12/2026 - Pone ritmo y bucle a un gif (el que escribe el GifBitmapEncoder de WPF sale sin ellos: tools/gif_haz_gas.ps1).
#   python herramientas/gif_tiempos.py entrada.gif salida.gif [centesimas por fotograma = 6] [pausa final en centesimas = 80]
# Reescribe el gif bloque a bloque: quita las extensiones de control que traiga, mete la de bucle infinito (NETSCAPE2.0) y una de control delante de cada imagen.
import struct
import sys


def subbloques(d, p):
    ini = p
    while d[p] != 0:
        p += d[p] + 1
    return d[ini:p + 1], p + 1


def main():
    ent, sal = sys.argv[1], sys.argv[2]
    cs = int(sys.argv[3]) if len(sys.argv) > 3 else 6
    fin = int(sys.argv[4]) if len(sys.argv) > 4 else 80
    d = open(ent, "rb").read()
    assert d[:3] == b"GIF", "no es un gif"
    out = bytearray(b"GIF89a")
    p = 6
    lsd = d[p:p + 7]
    p += 7
    out += lsd
    if lsd[4] & 0x80:
        n = 3 * (2 << (lsd[4] & 7))
        out += d[p:p + n]
        p += n
    out += b"\x21\xFF\x0BNETSCAPE2.0\x03\x01\x00\x00\x00"
    imagenes = []
    while p < len(d) and d[p] != 0x3B:
        if d[p] == 0x21:
            etiqueta = d[p + 1]
            cuerpo, q = subbloques(d, p + 2)
            if etiqueta not in (0xF9, 0xFF):          # control y aplicacion: se rehacen
                imagenes.append(("ext", d[p:p + 2] + cuerpo))
            p = q
        elif d[p] == 0x2C:
            desc = d[p:p + 10]
            q = p + 10
            tabla = b""
            if desc[9] & 0x80:
                n = 3 * (2 << (desc[9] & 7))
                tabla = d[q:q + n]
                q += n
            lzw = d[q:q + 1]
            cuerpo, q = subbloques(d, q + 1)
            imagenes.append(("img", desc + tabla + lzw + cuerpo))
            p = q
        else:
            raise ValueError("bloque desconocido %02x en %d" % (d[p], p))
    n_img = sum(1 for t, _ in imagenes if t == "img")
    k = 0
    for tipo, b in imagenes:
        if tipo == "img":
            k += 1
            out += b"\x21\xF9\x04\x04" + struct.pack("<H", fin if k == n_img else cs) + b"\x00\x00"
        out += b
    out += b"\x3B"
    open(sal, "wb").write(out)
    print("gif: %d fotogramas, %d cs cada uno, %d bytes" % (n_img, cs, len(out)))


main()
