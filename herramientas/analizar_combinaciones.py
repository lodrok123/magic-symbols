"""Resumen de lo que mide herramientas/medir_combinaciones.gd (MS-1024). Misma cuenta que la auditoria del 27/12/2026.

Uso:  python herramientas/analizar_combinaciones.py [medicion.json] [modo] [args del modo]
      Sin ruta lee la salida por defecto de Godot (user://medir_combinaciones/medicion.json). Tambien valen salida=<ruta> y modo=<modo>.

Modos: resumen (por defecto) · inertes · empeora · rechazos · terreno · anuncia [n] · nada · repetir · orden · coste · notas
       receta <elemento> <glifo+glifo+...>
No mide: enemigos que se mueven, recetas de 4 a 6 glifos, haz sostenido ni reactivos reales.
"""
import json, os, sys, collections

CLAVES_MEDICION = ("elemento", "glifos", "muestra", "lista", "escenas", "extras")


def carpeta_usuario():
    """user:// de este proyecto, sin lanzar Godot."""
    raiz = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    nombre = "Magic_Symbols"
    with open(os.path.join(raiz, "project.godot"), encoding="utf-8") as f:
        for linea in f:
            if linea.startswith("config/name="):
                nombre = linea.split("=", 1)[1].strip().strip('"')
    if sys.platform == "win32":
        base = os.path.join(os.environ.get("APPDATA", ""), "Godot")
    elif sys.platform == "darwin":
        base = os.path.expanduser("~/Library/Application Support/Godot")
    else:
        base = os.path.expanduser("~/.local/share/godot")
    return os.path.join(base, "app_userdata", nombre)


def ruta_salida(pedida):
    """La misma regla que _ruta_salida en medir_combinaciones.gd."""
    defecto = os.path.join(carpeta_usuario(), "medir_combinaciones")
    ruta = pedida or "user://medir_combinaciones"
    if ruta.startswith("user://"):
        ruta = os.path.join(carpeta_usuario(), ruta[len("user://"):])
    elif not os.path.isabs(ruta):
        ruta = os.path.join(defecto, ruta)
    if not ruta.lower().endswith(".json"):
        ruta = os.path.join(ruta, "medicion.json")
    return os.path.normpath(ruta)


for flujo in (sys.stdout, sys.stderr):
    flujo.reconfigure(encoding="utf-8", errors="replace")

pedida, modo_pedido, sueltos = "", "", []
for a in sys.argv[1:]:
    clave, igual, valor = a.lstrip("-").partition("=")
    if igual and clave == "salida":
        pedida = valor
    elif igual and clave == "modo":
        modo_pedido = valor
    elif igual and clave in CLAVES_MEDICION:
        continue
    elif a.lower().endswith(".json"):
        pedida = os.path.abspath(a)
    else:
        sueltos.append(a)

ruta = ruta_salida(pedida)
modo = modo_pedido or (sueltos.pop(0) if sueltos else "resumen")
sys.argv = [sys.argv[0], ruta, modo] + sueltos          # los modos leen sus argumentos desde sys.argv[3]
if not os.path.isfile(ruta):
    sys.exit("FALLO no hay medicion en %s: lanza antes tools\\medir_combinaciones.cmd" % ruta)
with open(ruta, encoding="utf-8") as f:
    d = json.load(f)
marca = os.environ.get("MS_MEDICION_MARCA")
if marca and d.get("marca") != marca:
    sys.exit("FALLO la medicion de %s es de otra ejecucion" % ruta)
print("Medicion: %s" % ruta)
ESC = d["escenas"]
GL = d["glifos"]
ELEM = ["fuego", "agua", "tierra"]
LLANAS = [e for e in ["frente", "lateral", "pared", "vacio", "cerca"] if e in ESC]
TERRENO = [e for e in ["agua", "hueco", "cornisa"] if e in ESC]
canon = {g: i for i, g in enumerate(GL)}

por, orden = {}, []
for r in d["recetas"]:
    gs = r["glifos"]
    clave = (r["elemento"], tuple(sorted(gs, key=lambda g: canon[g])))
    if list(clave[1]) == gs and clave not in por:
        por[clave] = r
    else:
        orden.append(r)


def nombre(gs):
    return "+".join(gs) if gs else "(sin glifos)"


def dano_total(e):
    return round(sum(x["dano"] for x in e.get("enemigos", [])), 1)


def celdas_reales(e):
    """Casillas donde pasa algo: marcas, nodos con casillas, plataformas."""
    c = set()
    for m in e.get("marcas") or []:
        c.add(m.split("@")[1])
    for k, v in e.items():
        if isinstance(v, dict) and "celdas" in v and k != "terreno":
            c.update(v["celdas"])
    return c


def resumen_escena(e):
    out = {}
    out["rechazo"] = e.get("rechazo", "")
    out["dano"] = [round(x["dano"], 1) for x in e.get("enemigos", [])]
    out["golpes"] = [x["golpes"] for x in e.get("enemigos", [])]
    out["estados"] = [sorted(x.get("estados", [])) for x in e.get("enemigos", [])]
    out["movido"] = [x.get("movido", "") for x in e.get("enemigos", [])]
    out["cuando"] = [x.get("t", -1) for x in e.get("enemigos", [])]
    out["marcas"] = sorted(e.get("marcas") or [])
    out["senales"] = sorted(e.get("senales") or [])
    out["pulsos"] = (e.get("pulsos_vivo", 0), (e.get("pulso") or {}).get("n", 0))
    out["proy"] = [(p.get("celda"), p.get("rebotes"), p.get("recorrido")) for p in e.get("proyectiles", [])]
    nodos, tiempos = {}, {}
    for k, v in e.items():
        if isinstance(v, dict) and "n" in v and k != "pulso":
            nodos[k] = (v.get("n"), tuple(sorted(v.get("celdas", []))))
            tiempos[k] = (v.get("dura"), v.get("nace"))
    out["nodos"] = nodos
    out["tiempos"] = tiempos
    pl = e.get("plataformas")
    out["plataformas"] = (tuple(pl["celdas"]), tuple(sorted(pl.get("cotas", {}).items()))) if pl else None
    out["suelo_estado"] = json.dumps(e.get("suelo_estado"), sort_keys=True)
    out["t_fin"] = e.get("t_fin")
    return out


FUERTES = {"rechazo", "dano", "golpes", "estados", "movido", "marcas", "senales", "pulsos", "proy", "nodos", "plataformas", "suelo_estado"}


def difs(a, b, escenas):
    cambios = collections.OrderedDict()
    for esc in escenas:
        ra, rb = resumen_escena(a["escenas"][esc]), resumen_escena(b["escenas"][esc])
        c = [k for k in ra if ra[k] != rb[k]]
        if c:
            cambios[esc] = c
    return cambios


def clasifica(a, b, escenas=None):
    c = difs(a, b, escenas or ESC)
    cats = set()
    for v in c.values():
        cats.update(v)
    if not cats:
        return "INERTE", cats, c
    if not (cats & FUERTES):
        return "SOLO_TIEMPO", cats, c
    return "CAMBIA", cats, c


def hace_algo(e):
    s = resumen_escena(e)
    return bool(dano_total(e) > 0 or s["marcas"] or s["plataformas"] or any(k != "vivo" for k in s["nodos"]) or any(x for x in s["estados"]) or any(m not in ("", "0.0,0.0") for m in s["movido"])
                or e.get("suelo_estado") or s["pulsos"] != (0, 0))


def valor(r):
    """Vector de «cuánto hace» una receta, sumado en todas las escenas: (daño, golpes, casillas, estados, plataformas)."""
    dano = golpes = cas = est = plat = 0
    for esc in ESC:
        e = r["escenas"][esc]
        dano += dano_total(e)
        golpes += sum(x["golpes"] for x in e.get("enemigos", []))
        cas += len(celdas_reales(e))
        est += sum(len(x.get("estados", [])) for x in e.get("enemigos", []))
        plat += len((e.get("plataformas") or {}).get("celdas", []))
    return (round(dano, 1), golpes, cas, est, plat)


pares = collections.defaultdict(list)   # (elem, g) -> [(gs, r, r2)]
for (el, gs), r in sorted(por.items()):
    if len(gs) > 2:
        continue
    for g in GL:
        gs2 = tuple(sorted(gs + (g,), key=lambda x: canon[x]))
        r2 = por.get((el, gs2))
        if r2 is not None:
            pares[(el, g)].append((gs, r, r2))

if modo == "resumen":
    print("recetas:", len(d["recetas"]), "multiconjuntos:", len(por), "ordenadas:", len(orden), "segundos:", d.get("segundos"), "escenas:", ESC)
    for titulo, escenas in (("TODAS las escenas", ESC), ("solo las 5 escenas llanas (comparable con la auditoría del 26/12)", LLANAS)):
        print()
        print("== %s: en cuántas bases (0-2 glifos) añadir el glifo CAMBIA / SOLO_TIEMPO / INERTE ==" % titulo)
        tot = collections.Counter()
        for g in GL:
            for el in ELEM:
                n = collections.Counter(clasifica(r, r2, escenas)[0] for gs, r, r2 in pares[(el, g)])
                tot.update(n)
                print("%-12s %-7s cambia %3d · solo tiempo %3d · inerte %3d   (de %d)" % (g, el, n["CAMBIA"], n["SOLO_TIEMPO"], n["INERTE"], len(pares[(el, g)])))
        print("TOTAL cambia %d · solo tiempo %d · inerte %d" % (tot["CAMBIA"], tot["SOLO_TIEMPO"], tot["INERTE"]))
elif modo == "inertes":
    for g in GL:
        for el in ELEM:
            filas = [(gs, r, r2, clasifica(r, r2)) for gs, r, r2 in pares[(el, g)]]
            filas = [f for f in filas if f[3][0] != "CAMBIA"]
            if not filas:
                continue
            print("## %s en %s: %d casos sin efecto fuerte" % (g, el, len(filas)))
            for gs, r, r2, (clase, cats, c) in filas:
                print("   %-11s %-34s rama %-14s→%-14s tinta %g→%g  %s" % (clase, nombre(gs), r["rama"], r2["rama"], r["tinta"], r2["tinta"], ",".join(sorted(cats))))
elif modo == "empeora":
    # añadir el glifo cuesta lo mismo o más y deja la receta igual o peor en TODO lo que medimos (y no es inerte: algo cambia, a peor)
    print("== Añadir el glifo EMPEORA: mismo o más coste, y ningún valor medido sube ==")
    n_tot = collections.Counter()
    for g in GL:
        for el in ELEM:
            for gs, r, r2 in pares[(el, g)]:
                clase, cats, c = clasifica(r, r2)
                if clase != "CAMBIA":
                    continue
                va, vb = valor(r), valor(r2)
                rech_a = sum(1 for e in ESC if r["escenas"][e].get("rechazo"))
                rech_b = sum(1 for e in ESC if r2["escenas"][e].get("rechazo"))
                if all(y <= x for x, y in zip(va, vb)) and vb != va and r2["tinta"] >= r["tinta"] and rech_b >= rech_a:
                    n_tot[(g, el)] += 1
                    print("  %-7s %-30s + %-11s valor %s → %s  tinta %g→%g  rechazos %d→%d  rama %s→%s" % (el, nombre(gs), g, va, vb, r["tinta"], r2["tinta"], rech_a, rech_b, r["rama"], r2["rama"]))
    print()
    for k, v in sorted(n_tot.items()):
        print(k, v)
elif modo == "rechazos":
    print("== Rechazos por escena y motivo ==")
    rech = collections.Counter()
    det = collections.defaultdict(list)
    for (el, gs), r in sorted(por.items()):
        for esc in ESC:
            x = r["escenas"][esc].get("rechazo", "")
            if x:
                rech[(esc, el, x)] += 1
                det[(esc, el, x)].append(nombre(gs))
    for k, v in sorted(rech.items()):
        print("%-8s %-7s %3d  %s   p.ej. %s" % (k[0], k[1], v, k[2], " · ".join(det[k][:4])))
    print()
    print("== Recetas rechazadas en TODAS las escenas llanas (no se pueden lanzar nunca en suelo normal) ==")
    for (el, gs), r in sorted(por.items()):
        if LLANAS and all(r["escenas"][e].get("rechazo") for e in LLANAS):
            print("  ", el, nombre(gs), "|", r["escenas"][LLANAS[0]].get("rechazo"))
elif modo == "terreno":
    for esc in TERRENO:
        print("== Escena «%s»: recetas que en llano hacen algo y aquí se pierden SIN aviso (se cobra y no pasa nada) ==" % esc)
        n = collections.Counter()
        ej = collections.defaultdict(list)
        n_rech = collections.Counter()
        n_ok = collections.Counter()
        for (el, gs), r in sorted(por.items()):
            llano = any(hace_algo(r["escenas"][e]) for e in LLANAS)
            e = r["escenas"][esc]
            if e.get("rechazo"):
                n_rech[(el, r["rama"])] += 1
            elif hace_algo(e):
                n_ok[(el, r["rama"])] += 1
            elif llano:
                n[(el, r["rama"])] += 1
                ej[(el, r["rama"])].append(nombre(gs))
        for k in sorted(set(list(n) + list(n_rech) + list(n_ok))):
            print("  %-7s %-15s hace algo %3d · rechazada %3d · SE PIERDE %3d   %s" % (k[0], k[1], n_ok[k], n_rech[k], n[k], " · ".join(ej[k][:5])))
        print()
elif modo == "anuncia":
    esc = "vacio"
    print("== Lo que el libro anuncia (casillas de golpe) frente a lo que pasa en suelo llano sin enemigos ==")
    n = collections.Counter()
    ej = collections.defaultdict(list)
    for (el, gs), r in sorted(por.items()):
        e = r["escenas"][esc]
        if e.get("rechazo"):
            continue
        anun = set(r["anuncia"]["golpe"])
        real = celdas_reales(e)
        if not anun and not real:
            tipo = "nada y nada"
        elif anun and not real:
            tipo = "anuncia y no pasa nada medible"
        elif real and not anun:
            tipo = "pasa y no lo anuncia"
        elif anun == real:
            tipo = "coincide"
        elif anun & real:
            tipo = "coincide en parte"
        else:
            tipo = "no coincide ninguna casilla"
        n[(tipo, r["rama"])] += 1
        ej[(tipo, r["rama"])].append("%s %s: anuncia %s · real %s" % (el, nombre(gs), sorted(anun)[:6], sorted(real)[:6]))
    for k, v in sorted(n.items()):
        print("%-34s %-15s %3d" % (k[0], k[1], v))
    print()
    for k in sorted(ej):
        if k[0] in ("coincide", "nada y nada"):
            continue
        print("##", k)
        for x in ej[k][:int(sys.argv[3]) if len(sys.argv) > 3 else 6]:
            print("    ", x)
elif modo == "nada":
    print("== Recetas que no hacen NADA medible en ninguna escena ==")
    for (el, gs), r in sorted(por.items()):
        if not any(hace_algo(r["escenas"][e]) for e in ESC):
            rech = sum(1 for e in ESC if r["escenas"][e].get("rechazo"))
            print("  ", el, nombre(gs), r["rama"], "tinta", r["tinta"], "rechazada en %d de %d" % (rech, len(ESC)))
elif modo == "repetir":
    print("== Repetir un glifo: ¿la 2.ª y la 3.ª copia añaden algo? (base: solo ese glifo) ==")
    for g in GL:
        for el in ELEM:
            r1, r2, r3 = por.get((el, (g,))), por.get((el, (g, g))), por.get((el, (g, g, g)))
            if not (r1 and r2 and r3):
                continue
            c2, c3 = clasifica(r1, r2), clasifica(r2, r3)
            print("%-12s %-7s x2: %-11s [%s] valor %s→%s tinta %g→%g | x3: %-11s [%s] valor →%s tinta →%g" % (g, el, c2[0], ",".join(sorted(c2[1])), valor(r1), valor(r2), r1["tinta"], r2["tinta"],
                                                                                                         c3[0], ",".join(sorted(c3[1])), valor(r3), r3["tinta"]))
elif modo == "orden":
    for r in orden:
        base = por.get((r["elemento"], tuple(sorted(r["glifos"], key=lambda g: canon[g]))))
        if base is None:
            continue
        clase, cats, c = clasifica(base, r)
        print("%-7s %-36s %-11s rama %s→%s hijo=%s [%s] valor %s→%s" % (r["elemento"], nombre(r["glifos"]), clase, base["rama"], r["rama"], r.get("hijo"), ",".join(sorted(cats)), valor(base), valor(r)))
elif modo == "coste":
    print("== Daño total medido (todas las escenas) por punto de tinta: las más rentables y las menos, por elemento ==")
    for el in ELEM:
        filas = []
        for (e2, gs), r in por.items():
            if e2 != el:
                continue
            v = valor(r)
            filas.append((v[0] / max(r["tinta"], 0.1), v[0], r["tinta"], r["recarga"], nombre(gs), r["rama"]))
        filas.sort(reverse=True)
        print("##", el, "(%d recetas, %d con daño 0)" % (len(filas), sum(1 for f in filas if f[1] == 0)))
        for f in filas[:8]:
            print("   +  %6.1f daño/tinta  daño %7.1f tinta %5.1f recarga %4.1f  %-34s %s" % f)
        con = [f for f in filas if f[1] > 0]
        for f in con[-6:]:
            print("   -  %6.1f daño/tinta  daño %7.1f tinta %5.1f recarga %4.1f  %-34s %s" % f)
    print()
    print("== Daño 0 en todas las escenas, por rama ==")
    n = collections.Counter()
    for (el, gs), r in por.items():
        if valor(r)[0] == 0:
            n[(el, r["rama"])] += 1
    for k, v in sorted(n.items()):
        print("  ", k, v)
elif modo == "receta":
    el = sys.argv[3]
    gs = tuple(x for x in sys.argv[4].split("+") if x) if len(sys.argv) > 4 else ()
    cand = [r for r in d["recetas"] if r["elemento"] == el and tuple(r["glifos"]) == gs]
    if not cand:
        gs2 = tuple(sorted(gs, key=lambda x: canon[x]))
        cand = [por[(el, gs2)]] if (el, gs2) in por else []
    for r in cand:
        print(json.dumps({k: v for k, v in r.items() if k != "escenas"}, ensure_ascii=False))
        for esc in ESC:
            print("  ", esc, json.dumps(r["escenas"][esc], ensure_ascii=False))
elif modo == "notas":
    # recetas cuyo texto de notas es idéntico al de la base aunque el glifo cambie lo que pasa (el libro no cuenta la diferencia)
    n = collections.Counter()
    for g in GL:
        for el in ELEM:
            for gs, r, r2 in pares[(el, g)]:
                clase = clasifica(r, r2)[0]
                igual = r.get("notas") == r2.get("notas") and r["anuncia"] == r2["anuncia"]
                n[(g, clase, "libro igual" if igual else "libro distinto")] += 1
    for k, v in sorted(n.items()):
        print("%-12s %-11s %-15s %3d" % (k[0], k[1], k[2], v))
