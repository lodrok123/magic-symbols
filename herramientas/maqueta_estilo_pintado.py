"""Maqueta 2D: qué da un pase de posproceso «pintado» sobre una captura del juego.
Kuwahara anisótropo simplificado (4 sectores) + gradación cálida/turquesa + borde de luz."""
import sys, numpy as np, cv2

src, dst = sys.argv[1], sys.argv[2]
img = cv2.imread(src).astype(np.float32) / 255.0

def kuwahara(im, r):
    # media y varianza en 4 cuadrantes; se queda la del cuadrante más uniforme
    k = r + 1
    mean = cv2.blur(im, (k, k), borderType=cv2.BORDER_REFLECT)
    sq = cv2.blur(im * im, (k, k), borderType=cv2.BORDER_REFLECT)
    var = (sq - mean * mean).sum(axis=2)
    h, w = var.shape
    offs = [(-r // 2, -r // 2), (-r // 2, r // 2), (r // 2, -r // 2), (r // 2, r // 2)]
    best = np.full((h, w), 1e9, np.float32)
    out = np.zeros_like(im)
    for dy, dx in offs:
        M = np.float32([[1, 0, dx], [0, 1, dy]])
        v = cv2.warpAffine(var, M, (w, h), borderMode=cv2.BORDER_REFLECT)
        m = cv2.warpAffine(mean, M, (w, h), borderMode=cv2.BORDER_REFLECT)
        sel = v < best
        best[sel] = v[sel]
        out[sel] = m[sel]
    return out

p = kuwahara(img, 6)
p = kuwahara(p, 4)

# gradación: sombras hacia azul-verdoso, luces hacia ámbar, más saturación en medios
lum = (p * np.array([0.114, 0.587, 0.299], np.float32)).sum(axis=2, keepdims=True)
sombra = np.array([0.42, 0.30, 0.12], np.float32)   # BGR: turquesa oscuro
luz = np.array([0.55, 0.85, 1.00], np.float32)      # BGR: ámbar
tinte = sombra * (1 - lum) + luz * lum
p = p * 0.65 + p * tinte * 0.55
hsv = cv2.cvtColor(np.clip(p, 0, 1), cv2.COLOR_BGR2HSV)
hsv[..., 1] = np.clip(hsv[..., 1] * 1.25, 0, 1)
p = cv2.cvtColor(hsv, cv2.COLOR_HSV2BGR)
# curva en S para contraste de valor
p = np.clip(p, 0, 1)
p = p * p * (3 - 2 * p) * 0.6 + p * 0.4

# trazo: ruido de pincel orientado que modula un poco el valor
rng = np.random.default_rng(3)
n = rng.random(img.shape[:2]).astype(np.float32)
n = cv2.GaussianBlur(n, (0, 0), sigmaX=6, sigmaY=1.5)
n = (n - n.mean()) / (n.std() + 1e-6)
p = np.clip(p * (1 + n[..., None] * 0.035), 0, 1)

lado = np.hstack([img, p])
cv2.imwrite(dst, (lado * 255).astype(np.uint8))
print("ok", dst)
