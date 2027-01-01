# Piezas sueltas (pelo, barba, bigote) recortadas de la lámina de caras, y un lote con las que se pidan.
# Uso: piezas.py <lámina> <carpeta> <lote.png> <pieza> [<pieza>...]     pieza = pelo_NN | barba_NN | bigote_NN
import sys
import numpy as np
from PIL import Image
from scipy import ndimage
lam, sal, lote = sys.argv[1], sys.argv[2], sys.argv[3]
pedidas = sys.argv[4:]
im = Image.open(lam).convert('RGB'); W, H = im.size
fondo = np.array([254, 242, 230]); cw, ch = W / 4.0, H / 3.0
# Fila (fracción del alto de la figura) por la que se separa el pelo de la barba en las caras en que van unidos por la patilla.
CORTE = {8: 0.50, 11: 0.50, 12: 0.47}
def mascara(i):
    f, c = divmod(i - 1, 4)
    a = np.asarray(im.crop((int(c * cw), int(f * ch), int((c + 1) * cw), int((f + 1) * ch)))).astype(int)
    fig = np.abs(a - fondo).max(-1) > 14
    fig[:int(ch * 0.2), :int(cw * 0.2)] = False
    et, n = ndimage.label(fig); t = ndimage.sum(fig, et, range(1, n + 1)); fig = ndimage.binary_fill_holes(et == 1 + int(np.argmax(t)))
    x = a / 255.0; v = x.max(-1); s = np.where(v > 1e-5, (v - x.min(-1)) / np.maximum(v, 1e-5), 0)
    ys = np.where(fig.any(1))[0]; y0, y1 = ys[0], ys[-1]
    filas = np.arange(a.shape[0])[:, None]
    if i >= 9:
        pelo = fig & (s < 0.40) & (v > 0.55) & (filas < y0 + (y1 - y0) * (0.80 if i != 12 else 0.95))
    else:
        camisa = fig & (s < 0.28) & (v > 0.75)
        cand = fig & ~camisa
        p = np.stack([v[cand], s[cand] * 0.6], 1)
        o = np.argsort(p[:, 0]); cen = np.array([p[o[:len(o) // 3]].mean(0), p[o[-len(o) // 3:]].mean(0)])
        for _ in range(15):
            g = ((p[:, None, :] - cen[None]) ** 2).sum(2).argmin(1)
            for k in (0, 1):
                if (g == k).any(): cen[k] = p[g == k].mean(0)
        pelo = np.zeros_like(fig); pelo[cand] = g == 0
    pelo = ndimage.binary_closing(ndimage.binary_opening(pelo, iterations=2), iterations=3)
    pelo = ndimage.binary_fill_holes(pelo)
    return a, pelo, (y0, y1), v, s, fig
def pieza(nombre):
    tipo, i = nombre.split('_'); i = int(i)
    a, pelo, (y0, y1), v, s, fig = mascara(i)
    filas = np.arange(a.shape[0])[:, None] * np.ones((1, a.shape[1]), int)
    cols = np.arange(a.shape[1])[None, :] * np.ones((a.shape[0], 1), int)
    corte = int(y0 + (y1 - y0) * CORTE[i]) if i in CORTE else None
    m = pelo.copy()
    xs_f = np.where(fig.any(0))[0]; xc = (xs_f[0] + xs_f[-1]) / 2.0; ancho = xs_f[-1] - xs_f[0]
    if tipo == 'barba' and i < 9:
        # piel oscura: la barba se separa de la piel solo con lo de debajo del corte
        zona = fig & (filas >= corte) & (filas < y0 + (y1 - y0) * 0.80) & ~((s < 0.28) & (v > 0.75))
        vv = v[zona]; um = (np.percentile(vv, 15) + np.percentile(vv, 85)) / 2.0
        m = ndimage.binary_closing(ndimage.binary_opening(zona & (v < um), iterations=1), iterations=3)
    if tipo == 'pelo':
        # fuera la cara (cejas, ojos): en las columnas centrales, solo lo que queda por encima de la frente
        m &= ~((np.abs(cols - xc) < ancho * 0.21) & (filas > y0 + (y1 - y0) * 0.33))
        m = ndimage.binary_opening(m, iterations=2)
    if corte is not None:
        m &= (filas < corte) if tipo == 'pelo' else (filas >= corte)
    et, n = ndimage.label(m)
    if n == 0:
        raise SystemExit('sin nada: ' + nombre)
    areas = ndimage.sum(m, et, range(1, n + 1)); cms = ndimage.center_of_mass(m, et, range(1, n + 1))
    if tipo == 'pelo':
        # el mechón mayor y los que no son mucho menores, salvo lo que cae dentro de la cara (cejas)
        m = np.zeros_like(m)
        for k in range(n):
            en_cara = abs(cms[k][1] - xc) < ancho * 0.30 and y0 + (y1 - y0) * 0.30 < cms[k][0] < y0 + (y1 - y0) * 0.85
            if areas[k] >= 0.10 * areas.max() and not en_cara:
                m |= et == k + 1
        elegido = None
    elif tipo == 'barba' and corte is not None:
        elegido = 1 + int(np.argmax(areas))
    else:
        # bigote: la pieza mayor que queda en el tercio central, por debajo de los ojos y que no es el pelo
        cand = [(areas[k], k + 1) for k in range(n) if y0 + (y1 - y0) * 0.45 < cms[k][0] < y0 + (y1 - y0) * 0.75 and abs(cms[k][1] - a.shape[1] / 2) < a.shape[1] * 0.12 and k != int(np.argmax(areas))]
        m = np.zeros_like(m)
        for ar, k in cand:
            if ar >= 0.25 * max(cand)[0]:
                m |= et == k
        elegido = None
    if elegido is not None:
        m = ndimage.binary_fill_holes(et == elegido)
    ys = np.where(m.any(1))[0]; xs = np.where(m.any(0))[0]
    rgba = np.dstack([a, np.where(m, 255, 0)]).astype(np.uint8)
    r = Image.fromarray(rgba).crop((xs[0], ys[0], xs[-1] + 1, ys[-1] + 1))
    r.save('%s/%s.png' % (sal, nombre))
    return r
ps = [pieza(n) for n in pedidas]
e = 3.0
ps = [p.resize((int(p.width * e), int(p.height * e)), Image.LANCZOS) for p in ps]
col = 4 if len(ps) > 6 else 3
filas_n = (len(ps) + col - 1) // col
cw2 = max(p.width for p in ps) + 150; ch2 = max(p.height for p in ps) + 150
hoja = Image.new('RGB', (cw2 * col, ch2 * filas_n), tuple(fondo))
for k, p in enumerate(ps):
    x = (k % col) * cw2 + (cw2 - p.width) // 2; y = (k // col) * ch2 + (ch2 - p.height) // 2
    hoja.paste(p, (x, y), p)
hoja.save(lote); print(lote, hoja.size, len(ps), 'piezas')
b = np.asarray(hoja).astype(int); d = np.abs(b - fondo).max(-1); b[d < 14] = 255
Image.fromarray(b.astype(np.uint8)).save(lote[:-4] + '_fondo_blanco.png')
hoja.resize((1300, 1300 * hoja.height // hoja.width)).save(sal + '/lote_peq.png')
