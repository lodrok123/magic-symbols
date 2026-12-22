#!/usr/bin/env python3
"""Trocea un .gd enorme en una CADENA DE HERENCIA de capas, sin reescribir el codigo.

    python -X utf8 tools/trocear_gd.py <reparto.json> [--repo RAIZ] [--ref GIT_REF] [--solo-informe] [--grafo]

Se puede volver a ejecutar desde cero sobre una version mas nueva del original (--ref o el disco): reescribe todas las capas.
El original conserva su ruta, su `class_name` y todo lo que el reparto no nombre.
Cada capa `extends` la anterior (la primera extiende lo que extendia el original) y el original
extiende la ultima:   base <- capa1 <- capa2 <- ... <- original.gd

Formato del reparto (JSON, UTF-8):
{
  "original": "escenas/puzle.gd",          # ruta relativa a --repo (por defecto, la raiz del repo)
  "indice": ["# Capas:", "#   ..."],        # opcional: lineas que se insertan tras el `extends` del original
  "ignorar": ["nombre", ...],               # opcional: nombres que el analisis NO debe tratar como referencia
                                            #   (variables locales o parametros que se llaman como un miembro)
  "original_miembros": ["func:_ready", ...],   # OBLIGATORIO: lo que se queda en el original. Todo miembro tiene que estar
                                            #   en una capa o aqui: si el original trae uno nuevo, la herramienta se para y lo lista
  "capas": [                                # de la mas baja a la mas alta
    {"archivo": "escenas/puzle/puzle_datos.gd",
     "cabecera": "Una o varias lineas\\nque salen como comentario",
     "miembros": ["SENALES", "Pieza", "func:_crear", "re:^_leer_", "static func:re:^_x"]}
  ]
}
Cada entrada de `miembros` es un nombre exacto, o `tipo:nombre` (tipo = func, static func, var, static var,
const, class, enum, signal), o `re:patron` / `tipo:re:patron` (expresion regular sobre el nombre).
Un miembro de primer nivel es una declaracion en columna 0 con sus anotaciones y los comentarios que lleva
justo encima; los comentarios sueltos (separados por una linea en blanco) viajan con el miembro anterior.

Reglas que comprueba (y por las que falla con codigo de salida 1):
  * un miembro repartido dos veces, o una entrada que no encuentra nada;
  * una capa que usa una VARIABLE, CONSTANTE, CLASE, SENAL o FUNCION ESTATICA declarada en una capa
    superior (no se puede arreglar con @abstract: se mueve de capa);
  * lo que SI arregla: una llamada `f(...)` a una funcion de instancia de una capa superior se resuelve
    con un `@abstract func f(args) -> Tipo` (firma exacta) en la capa baja, que pasa a ser `@abstract`.
    El original nunca es abstracto.
Los avisos (referencias sin parentesis a funciones de capas superiores, uso del `class_name` en capas bajas)
se escriben pero no fallan: hay que mirarlos.
"""
import argparse, collections, json, os, re, subprocess, sys

DECL = re.compile(r'^((?:@\w+(?:\([^)]*\))?[ \t]+)*)(static func|func|static var|var|const|signal|enum|class)\b[ \t]*(\w+)?')
ANOT = re.compile(r'^@\w+(?:\(.*\))?[ \t]*$')
PALABRAS = {'if', 'elif', 'else', 'for', 'while', 'match', 'return', 'and', 'or', 'not', 'in', 'is', 'as', 'await',
            'var', 'func', 'const', 'self', 'null', 'true', 'false', 'pass', 'break', 'continue', 'super', 'void'}


def quitar_cadenas_y_comentarios(txt):
    """Devuelve el texto con el contenido de las cadenas vaciado y sin comentarios (conserva los saltos de linea)."""
    out = []
    i, n = 0, len(txt)
    while i < n:
        c = txt[i]
        if c == '#':
            while i < n and txt[i] != '\n':
                i += 1
            continue
        if c in '"\'':
            tri = txt[i:i + 3] == c * 3
            q = c * 3 if tri else c
            i += len(q)
            while i < n and txt[i:i + len(q)] != q:
                if txt[i] == '\\':
                    i += 1
                if i < n and txt[i] == '\n':
                    out.append('\n')
                i += 1
            i += len(q)
            out.append('""')
            continue
        out.append(c)
        i += 1
    return ''.join(out)


class Unidad:
    def __init__(self, ini, tipo, nombre):
        self.ini, self.tipo, self.nombre = ini, tipo, nombre
        self.lineas = []
        self.capa = None  # indice de capa, o len(capas) = el original

    @property
    def clave(self):
        return f'{self.tipo}:{self.nombre}'

    @property
    def texto(self):
        return '\n'.join(self.lineas)


def partir(L):
    """Lista de Unidad (con sus lineas) y el preambulo (lineas antes de la primera)."""
    marcas = []
    en_tri = False
    for i, l in enumerate(L):
        if not en_tri:
            m = DECL.match(l)
            if m and not l.startswith(' '):
                marcas.append((i, m.group(2), m.group(3) or f'anon{i}'))
        # las comillas triples abren/cierran cadena (contadas fuera de comentarios)
        sin = l.split('#')[0] if '"""' not in l.split('#')[0] and "'''" not in l.split('#')[0] else l
        for q in ('"""', "'''"):
            if sin.count(q) % 2 == 1:
                en_tri = not en_tri
    # inicio real de cada unidad: sube por los comentarios/anotaciones pegados encima
    inicios = []
    for (i, _, _) in marcas:
        j = i
        while j > 0 and (L[j - 1].startswith('#') or ANOT.match(L[j - 1])):
            j -= 1
        inicios.append(j)
    unidades = []
    for k, (i, t, n) in enumerate(marcas):
        u = Unidad(i, t, n)
        fin = inicios[k + 1] if k + 1 < len(marcas) else len(L)
        trozo = L[inicios[k]:fin]
        while trozo and not trozo[-1].strip():
            trozo.pop()
        u.lineas = trozo
        unidades.append(u)
    pre = L[:inicios[0]] if inicios else L
    return pre, unidades


def firma(u):
    """Texto `func nombre(args) -> T` de una funcion, sin el `:` final ni el cuerpo."""
    t = u.texto
    k = t.index('func ' + u.nombre)
    t = t[k:]
    prof, i = 0, 0
    while i < len(t):
        c = t[i]
        if c in '"\'':
            q = c
            i += 1
            while t[i] != q:
                i += 2 if t[i] == '\\' else 1
        elif c in '([{':
            prof += 1
        elif c in ')]}':
            prof -= 1
        elif c == ':' and prof == 0:
            return ' '.join(t[:i].split())
        i += 1
    raise ValueError(f'firma sin cerrar: {u.nombre}')


def identificadores(u):
    """Identificadores usados en la unidad (sin cadenas ni comentarios), con si van seguidos de `(`."""
    t = quitar_cadenas_y_comentarios(u.texto)
    t = re.sub(r'\bself\.', '', t)
    propios = set(re.findall(r'\bfunc\s+(\w+)', t))  # las funciones que define la propia unidad (clases internas)
    llamadas, sueltos = set(), set()
    for m in re.finditer(r'(?<![\w.$%@&^])([A-Za-z_]\w*)(\s*\()?', t):
        nom = m.group(1)
        if nom in PALABRAS or nom in propios:
            continue
        (llamadas if m.group(2) else sueltos).add(nom)
    return llamadas, sueltos


def coincide(u, entrada):
    tipo = None
    pat = entrada
    for tp in ('static func', 'static var', 'func', 'var', 'const', 'class', 'enum', 'signal'):
        if entrada.startswith(tp + ':'):
            tipo, pat = tp, entrada[len(tp) + 1:]
            break
    if tipo and u.tipo != tipo:
        return False
    if pat == '*':
        return tipo is not None
    if pat.startswith('re:'):
        return re.search(pat[3:], u.nombre) is not None
    return u.nombre == pat


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('reparto')
    ap.add_argument('--repo', default=os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    ap.add_argument('--git', help='repositorio donde hacer git show con --ref (por defecto, --repo)')
    ap.add_argument('--ref', help='leer el original de este commit en vez del disco (para repetir el troceo)')
    ap.add_argument('--solo-informe', action='store_true', help='no escribe nada, solo analiza')
    a = ap.parse_args()
    cfg = json.load(open(a.reparto, encoding='utf-8'))
    ruta = cfg['original']
    if a.ref:
        crudo = subprocess.run(['git', '-C', a.git or a.repo, 'show', f'{a.ref}:{ruta}'], capture_output=True, check=True).stdout.decode('utf-8')
    else:
        crudo = open(os.path.join(a.repo, ruta), encoding='utf-8', newline='').read()
    eol = '\r\n' if '\r\n' in crudo else '\n'
    L = crudo.replace('\r\n', '\n').split('\n')
    pre, unidades = partir(L)
    capas = cfg['capas']
    N = len(capas)
    ignorar = set(cfg.get('ignorar', []))
    fallos, avisos = [], []

    # ---- reparto ----
    for ci, capa in enumerate(capas):
        for ent in capa['miembros']:
            hit = [u for u in unidades if coincide(u, ent)]
            if not hit:
                fallos.append(f'la entrada "{ent}" de {capa["archivo"]} no encuentra nada')
            for u in hit:
                if u.capa is not None and u.capa != ci:
                    fallos.append(f'{u.clave} repartido dos veces ({capas[u.capa]["archivo"]} y {capa["archivo"]})')
                u.capa = ci
    for ent in cfg.get('original_miembros', []):
        hit = [u for u in unidades if coincide(u, ent)]
        if not hit:
            fallos.append(f'la entrada "{ent}" de original_miembros no encuentra nada')
        for u in hit:
            if u.capa is not None:
                fallos.append(f'{u.clave} esta en una capa y tambien en original_miembros')
            u.capa = N  # se queda en el original
    sin = [u for u in unidades if u.capa is None]
    if sin:
        print('MIEMBROS SIN ASIGNAR (anadelos a una capa o a original_miembros del reparto):')
        for u in sin:
            print(f'  {u.clave}  (linea {u.ini + 1})')
        sys.exit(1)
    nombres_capa = [c['archivo'] for c in capas] + [ruta]

    # ---- analisis ----
    definido = collections.defaultdict(list)  # nombre -> unidades
    for u in unidades:
        definido[u.nombre].append(u)
    clase = re.search(r'^class_name\s+(\w+)', '\n'.join(pre), re.M)
    clase = clase.group(1) if clase else None
    stubs = [collections.OrderedDict() for _ in range(N)]
    stub_hecho = {}
    for u in unidades:
        llam, suel = identificadores(u)
        for nom in sorted(llam | suel):
            if nom in ignorar or nom not in definido:
                if nom == clase and u.capa < N:
                    avisos.append(f'{nombres_capa[u.capa]}: {u.clave} usa el class_name {clase}')
                continue
            for d in definido[nom]:
                if d.capa <= u.capa or d is u:
                    continue
                en_llamada = nom in llam
                donde = f'{u.clave} ({nombres_capa[u.capa]}) usa {d.clave} ({nombres_capa[d.capa]})'
                if d.tipo == 'func' and en_llamada:
                    if nom not in stub_hecho:
                        stub_hecho[nom] = u.capa
                        stubs[u.capa][nom] = firma(d)
                    elif stub_hecho[nom] > u.capa:  # una capa aun mas baja lo necesita: se mueve abajo
                        stubs[stub_hecho[nom]].pop(nom, None)
                        stub_hecho[nom] = u.capa
                        stubs[u.capa][nom] = firma(d)
                elif d.tipo == 'func' and nom.startswith('_'):
                    avisos.append(f'REFERENCIA SIN PARENTESIS: {donde}')
                elif d.tipo == 'func':
                    pass  # nombre corto de funcion, casi seguro una variable local con el mismo nombre
                elif d.tipo in ('var', 'const', 'class', 'enum', 'signal', 'static var', 'static func'):
                    fallos.append(f'SUBIR/BAJAR: {donde}')
    # un stub no puede existir si la funcion queda en esa misma capa o inferior
    for ci in range(N):
        for nom in list(stubs[ci]):
            if any(d.capa <= ci for d in definido[nom]):
                del stubs[ci][nom]

    # ---- informe ----
    print(f'{ruta}: {len(L)} lineas, {len(unidades)} miembros de primer nivel')
    cuenta = collections.Counter()
    for u in unidades:
        cuenta[u.capa] += len(u.lineas)
    for ci in range(N + 1):
        print(f'  capa {ci}: {nombres_capa[ci]}: {sum(1 for u in unidades if u.capa == ci)} miembros, ~{cuenta[ci]} lineas'
              + (f', {len(stubs[ci])} @abstract' if ci < N and stubs[ci] else ''))
    for ci in range(N):
        for nom, f in stubs[ci].items():
            print(f'  @abstract en {nombres_capa[ci]}: {f}')
    for s in avisos:
        print('AVISO', s)
    for s in fallos:
        print('FALLO', s)
    if fallos:
        sys.exit(1)
    if a.solo_informe:
        return

    # ---- escritura ----
    m = re.search(r'^extends\s+(.+?)\s*$', '\n'.join(pre), re.M)
    if not m:
        print('FALLO: el original no tiene `extends`')
        sys.exit(1)
    base = m.group(1)
    previa = base
    pendientes = set()  # abstractos heredados que aun no implementa ninguna capa de la cadena
    for ci, capa in enumerate(capas):
        out = []
        pendientes |= set(stubs[ci])
        pendientes -= {u.nombre for u in unidades if u.capa == ci and u.tipo == 'func'}
        if stubs[ci] or pendientes:  # una capa que hereda un @abstract sin implementar tambien tiene que ser @abstract
            out.append('@abstract')
        cab = capa.get('cabecera', '')
        for l in cab.split('\n') if cab else []:
            out.append(l if l.startswith('#') or not l else '# ' + l)
        out.append(f'extends {previa}')
        out.append('')
        if stubs[ci]:
            out.append('# Funciones que implementa una capa superior (la firma es la misma que la de la original).')
            for nom, f in stubs[ci].items():
                out.append(f'@abstract {f}')
            out.append('')
        for u in sorted((u for u in unidades if u.capa == ci), key=lambda u: u.ini):
            out.extend(u.lineas)
            out.append('')
        dest = os.path.join(a.repo, capa['archivo'])
        os.makedirs(os.path.dirname(dest), exist_ok=True)
        with open(dest, 'w', encoding='utf-8', newline='') as f:
            f.write(eol.join(out).rstrip('\n') + eol)
        previa = f'"res://{capa["archivo"]}"'
    out = []
    for l in pre:
        if re.match(r'^extends\s', l):
            out.append(f'extends {previa}')
            out.extend(cfg.get('indice', []))
        else:
            out.append(l)
    while out and not out[-1].strip():
        out.pop()
    out.append('')
    for u in unidades:
        if u.capa == N:
            out.extend(u.lineas)
            out.append('')
    with open(os.path.join(a.repo, ruta), 'w', encoding='utf-8', newline='') as f:
        f.write(eol.join(out).rstrip('\n') + eol)
    print('escrito')


# ---- segunda herramienta: partir una funcion que acaba en un match enorme ----
# Uso: python -X utf8 tools/trocear_gd.py partir-match <archivo.gd> <funcion> [--prefijo _crear_] [--min-lineas 3] [--comprobar-nombres a.gd ...]
# Cada brazo largo del match (patron solo de cadenas literales) pasa a su funcion <prefijo><primera cadena>(<solo los parametros que usa>) -> void
# con el cuerpo literal (2 tabuladores menos). Exige un unico match de primer nivel SIN codigo despues (los eturn siguen valiendo igual) y sin await.


def partir_match(argv):
    ap = argparse.ArgumentParser(prog='trocear_gd.py partir-match')
    ap.add_argument('archivo')
    ap.add_argument('funcion')
    ap.add_argument('--prefijo', default=None)
    ap.add_argument('--min-lineas', type=int, default=3)
    ap.add_argument('--comprobar-nombres', nargs='*', default=[])
    a = ap.parse_args(argv)
    prefijo = a.prefijo or a.funcion + '_'
    crudo = open(a.archivo, encoding='utf-8', newline='').read()
    eol = '\r\n' if '\r\n' in crudo else '\n'
    L = crudo.replace('\r\n', '\n').split('\n')

    ini = next((i for i, l in enumerate(L) if re.match(r'^(static )?func ' + re.escape(a.funcion) + r'\(', l)), None)
    if ini is None:
        sys.exit('no encuentro la funcion')
    # el cuerpo acaba en la ultima linea con sangria antes de la siguiente declaracion de columna 0 (los comentarios de columna 0 no cuentan)
    fin = ini + 1
    ultimo = ini
    while fin < len(L):
        l = L[fin]
        if l.strip() and l[0] not in '\t ':
            if l.startswith('#') or l.startswith('@'):
                fin += 1
                continue
            break
        if l.strip():
            ultimo = fin
        fin += 1
    cuerpo = L[ini + 1:ultimo + 1]
    if any('await' in l for l in cuerpo):
        sys.exit('la funcion usa await')
    sig = L[ini]
    m = re.match(r'^(?:static )?func \w+\((.*)\)\s*(?:->\s*\w+)?\s*:', sig)
    params = []  # (nombre, tipo)
    if m and m.group(1).strip():
        for p in m.group(1).split(','):
            p = p.strip()
            pm = re.match(r'^(\w+)\s*(?::\s*([\w.\[\]]+))?', p)
            params.append((pm.group(1), pm.group(2) or ''))
    # el match de primer nivel
    imatch = [i for i, l in enumerate(cuerpo) if re.match(r'^\tmatch\b.*:\s*(#.*)?$', l)]
    if len(imatch) != 1:
        sys.exit(f'se esperaba un match de primer nivel, hay {len(imatch)}')
    im = imatch[0]
    # nada despues del match en el primer nivel
    for l in cuerpo[im + 1:]:
        if l.strip() and not l.startswith('\t\t') and not l.strip().startswith('#'):
            sys.exit('hay codigo de primer nivel despues del match: ' + l)
    # locales de primer nivel antes del match
    locales = list(params)
    for l in cuerpo[:im]:
        lm = re.match(r'^\tvar (\w+)\s*(?::\s*([\w.\[\]]+))?\s*(:?=)?', l)
        if lm:
            tipo = lm.group(2) or ''
            locales.append((lm.group(1), tipo))
    # brazos: lineas con exactamente dos tabuladores, no comentario
    brazos = []  # (indice de linea del patron, inicio con comentarios)
    for i in range(im + 1, len(cuerpo)):
        l = cuerpo[i]
        if re.match(r'^\t\t[^\t#\s]', l):
            j = i
            while j - 1 > im and cuerpo[j - 1].startswith('\t\t#'):
                j -= 1
            brazos.append((i, j))
    if not brazos:
        sys.exit('no hay brazos')
    nuevos = []
    cambios = {}  # (inicio, fin) -> lineas nuevas del brazo en el match
    usados = set(re.findall(r'^func (\w+)', '\n'.join(L), re.M))
    for f in a.comprobar_nombres:
        usados |= set(re.findall(r'^\s*(?:static )?func (\w+)', open(f, encoding='utf-8').read(), re.M))
    partidos = 0
    for k, (ip, ic) in enumerate(brazos):
        fin_b = brazos[k + 1][1] if k + 1 < len(brazos) else len(cuerpo)
        patron = cuerpo[ip]
        # separar patron y cuerpo en linea
        dos = None
        prof = 0
        q = None
        for pos, ch in enumerate(patron):
            if q:
                if ch == q and patron[pos - 1] != '\\':
                    q = None
            elif ch in '"\'':
                q = ch
            elif ch in '([{':
                prof += 1
            elif ch in ')]}':
                prof -= 1
            elif ch == ':' and prof == 0:
                dos = pos
                break
        if dos is None:
            sys.exit('patron sin dos puntos: ' + patron)
        pat_txt = patron[2:dos]
        resto = patron[dos + 1:].strip()
        lineas_b = cuerpo[ip + 1:fin_b]
        # quitar los blancos del final
        while lineas_b and not lineas_b[-1].strip():
            lineas_b.pop()
        cadenas = re.fullmatch(r'\s*"[^"]*"(?:\s*,\s*"[^"]*")*\s*', pat_txt)
        codigo = [l for l in lineas_b if l.strip() and not l.strip().startswith('#')]
        if resto and not resto.startswith('#'):
            continue  # brazo de una linea: se queda
        if not cadenas or len(codigo) < a.min_lineas:
            continue
        primera = re.match(r'\s*"([^"]*)"', pat_txt).group(1)
        nombre = prefijo + re.sub(r'\W', '_', primera)
        if nombre in usados:
            sys.exit('el nombre ya existe: ' + nombre)
        usados.add(nombre)
        texto = quitar_cadenas_y_comentarios('\n'.join(lineas_b))
        usa = []
        for (n, t) in locales:
            if re.search(r'(?<![\w.])' + re.escape(n) + r'\b', texto):
                usa.append((n, t))
        # dedup por nombre (la ultima declaracion manda)
        vistos = {}
        for n, t in usa:
            vistos[n] = t
        usa = list(vistos.items())
        # el orden: el de declaracion
        orden = {n: i for i, (n, _) in enumerate(locales)}
        usa.sort(key=lambda x: orden[x[0]])
        pars = ', '.join(f'{n}: {t}' if t else n for n, t in usa)
        # cuerpo: quitar dos tabuladores
        cuerpo_f = []
        en_tri = False
        for l in lineas_b:
            if en_tri:
                cuerpo_f.append(l)
            elif l.startswith('\t\t'):
                cuerpo_f.append(l[2:])
            elif l.strip():
                sys.exit('linea con menos sangria que el brazo: ' + l)
            else:
                cuerpo_f.append(l)
            for qq in ('"""', "'''"):
                if l.count(qq) % 2 == 1:
                    en_tri = not en_tri
        coment = [l[2:] for l in cuerpo[ic:ip]]
        nuevos.append(coment + [f'func {nombre}({pars}) -> void:'] + cuerpo_f)
        llamada = '\t\t\t' + nombre + '(' + ', '.join(n for n, _ in usa) + ')'
        cambios[(ip, fin_b)] = (ic, [patron, llamada], len(lineas_b))
        partidos += 1
    por_patron = {ip: (fin_b, ic, nuevo, nb) for (ip, fin_b), (ic, nuevo, nb) in cambios.items()}
    # quitar los comentarios de encima de los brazos partidos (viajaron a la funcion nueva): estan justo antes del patron
    # (se emitieron como lineas normales antes de llegar al patron)
    quitar = set()
    for (ip, fin_b), (ic, nuevo, nb) in cambios.items():
        for j in range(ic, ip):
            quitar.add(j)
    out_cuerpo = []
    i = 0
    while i < len(cuerpo):
        if i in quitar:
            i += 1
            continue
        if i in por_patron:
            fin_b, ic, nuevo, nb = por_patron[i]
            out_cuerpo.extend(nuevo)
            out_cuerpo.extend(cuerpo[i + 1 + nb:fin_b])
            i = fin_b
        else:
            out_cuerpo.append(cuerpo[i])
            i += 1
    final = L[:ini + 1] + out_cuerpo
    for n in nuevos:
        final.append('')
        final.extend(n)
    final += L[ultimo + 1:]
    open(a.archivo, 'w', encoding='utf-8', newline='').write(eol.join(final))
    print(f'{a.funcion}: {len(brazos)} brazos, {partidos} partidos, {len(brazos) - partidos} se quedan; funcion {len(cuerpo) + 1} -> {len(out_cuerpo) + 1} lineas')



if __name__ == '__main__':
    if len(sys.argv) > 1 and sys.argv[1] == 'partir-match':
        partir_match(sys.argv[2:])
    else:
        main()
