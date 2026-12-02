# -*- coding: utf-8 -*-
"""21 salas de las alas de ruinas (10..30) con alternativas explícitas.

Escribe herramientas/generador_mapas/catalogo/rv<N>_<base>.txt y mundo/datos_nivel/ruinas_alternativas.json.
No modifica las plantillas fuente. 2/12/2026: sustituye a tools/preparar_ruinas_variantes.cjs (la máquina
de Pablo no tiene Node) y las salas 10, 16, 17, 19, 20, 21, 24, 25, 27, 28 y 30 se rehacen sobre bases
propias (herramientas/generador_mapas/bases_ruinas/rd_*.txt) con trampas que trabajan para la jugadora.

    python tools/preparar_ruinas_variantes.py
Después: herramientas/generar_ruinas_alternativas.gd (ver su cabecera).
"""
import json
import os
import re

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CATALOGO = os.path.join(RAIZ, 'herramientas', 'generador_mapas', 'catalogo')
BASES = os.path.join(RAIZ, 'herramientas', 'generador_mapas', 'bases_ruinas')
ABRE = ' | abre cofre'
salas = []


def sala(numero, base, titulo, entrada, idea, soluciones, **opciones):
    s = {'numero': numero, 'id': 'rv%d_%s' % (numero, re.sub(r'^rd_', '', base)), 'base': base, 'titulo': titulo,
         'entrada': entrada, 'idea': idea, 'soluciones': [{'nombre': n, 'pasos': p} for n, p in soluciones]}
    s.update(opciones)
    salas.append(s)


sala(10, 'rd_mazo_amarra', 'El mazo que corta la amarra', [2, 6], 'Quemar la cuerda o liberar el mazo atascado para que la rasgue él.', [
    ('Liberar el mazo', 'empuja roca e 1 | espera puente tendido | max 9' + ABRE),
    ('Quemar', 'golpe fuego cuerda desde 2:5 | espera puente tendido | max 6' + ABRE),
], cofreNuevo=[-2, 0], negativos=[('nada', 'nunca puente tendido | durante 5')])
sala(11, 'cofre_balsa', 'Traer el tesoro o bajar a buscarlo', [4, 7], 'Llenar y traer la balsa al muelle, o vaciar el foso y bajar.', [
    ('Llenar', 'golpe agua riego desde 2:7 | espera balsa atracada | espera alcanzable cofre | max 35' + ABRE),
    ('Vaciar', 'golpe fuego tapon desde 4:5 | espera cuenca foso todas_bajo 0.25 | espera alcanzable cofre | max 20' + ABRE),
], negativos=[('nada', 'nunca alcanzable cofre | durante 4')])
sala(12, 'puente_aliviadero', 'Puente alto, camino bajo', [-1, 3], 'Tender el puente o abrir el desagüe: cambia el camino de cruce.', [
    ('Tender', 'golpe fuego cuerda desde $XC-1:3 | espera puente tendido | max 7 | cruza $XC:3 a $XC:0' + ABRE),
    ('Desaguar', 'golpe fuego tapon desde 1:3 | espera cuenca cauce todas_bajo 0.25 | max 25 | cruza $XC:3 a $XC:0' + ABRE),
], cofreNuevo=[2, 0], negativos=[('nada', 'nunca puente tendido | durante 4')])
sala(13, 'veta_dos_caminos', 'El atajo de piedra y el rodeo del pulso', [5, 6], 'Completar el conductor corto con tierra o girar el prisma y usar la ruta larga.', [
    ('Enlace', 'golpe tierra 5:5 con linea_z desde 5:6 | golpe fuego cristal desde 2:6 | espera receptor activo | max 12' + ABRE),
    ('Prisma', 'usa prisma | golpe fuego cristal desde 2:6 | espera receptor activo | max 14' + ABRE),
], cofreNuevo=[7, 3], negativos=[('nada', 'golpe fuego cristal desde 2:6 | nunca receptor activo | durante 5')])
sala(14, 'setas_veneno', 'Dos maneras de despejar la niebla', [3, 7], 'El fuego consume el gas; una línea de agua atasca ambas setas y permite esperar a que se disipe.', [
    ('Quemar', 'golpe fuego seta_a desde 3:6 | reposo 1 | golpe fuego seta_b desde 3:4 | reposo 1.5 | cruza 3:7 a 3:1 sin_dano' + ABRE),
    ('Atascar', 'golpe agua seta_a con linea_x+linea_x+linea_x desde 3:6 | espera seta_a apagado | espera seta_b apagado | max 3 | reposo 10 | cruza 3:7 a 3:1 sin_dano' + ABRE),
], extraLineas=['; puzle retiene_a cuando=seta_a.apagado hace=seta_a.apagar(18)', '; puzle retiene_b cuando=seta_b.apagado hace=seta_b.apagar(18)'],
    negativos=[('nada', 'cruza 3:7 a 3:1 con_dano')])
sala(15, 'roca_tapa_chorro', 'Apagar o tapar', [4, 8], 'Dos maneras físicas de cruzar el fuego: una roca duradera o agua temporal.', [
    ('Roca', 'empuja roca n 2 | cruza 4:6 a 4:3 sin_dano' + ABRE),
    ('Agua', 'golpe agua dragon con flecha+flecha desde 3:6 | espera dragon apagada | max 4 | cruza 4:6 a 4:3 sin_dano' + ABRE),
], negativos=[('nada', 'cruza 4:6 a 4:3 con_dano')])
sala(16, 'rd_prensa_placa', 'La prensa que abre la reja', [4, 6], 'La placa pide peso 2: la roca mediana la deja abierta; la prensa la pisa un momento y hay que disparar en esa ventana.', [
    ('Roca', 'empuja roca e 3 | espera verja abierta | max 5 | golpe fuego br desde 4:4 | espera cofre cerrado | max 7' + ABRE),
    ('Ventana de la prensa', 'espera verja abierta | max 9 | golpe fuego br desde 4:4 | espera br encendido | max 3 | espera cofre cerrado | max 7' + ABRE),
], negativos=[('nada', 'golpe fuego br desde 4:4 | nunca br encendido | durante 1.5'),
              ('nada_losa', 'golpe tierra placa con ninguno desde 5:6 | nunca verja abierta | durante 8')])
sala(17, 'rd_riegos_gotera', 'Un chorro o la gotera', [1, 3], 'Una línea moja los dos riegos a la vez; o se aprovecha que la gotera moja el segundo y solo se riega el primero a tiempo.', [
    ('Linea', 'golpe agua riego_a con linea_x+linea_x desde 1:1 | espera cofre cerrado | max 5' + ABRE),
    ('Gotera', 'espera riego_b activo | max 8 | golpe agua riego_a desde 2:3 | espera cofre cerrado | max 4' + ABRE),
], negativos=[('nada', 'nunca cofre cerrado | durante 7')])
sala(18, 'gotera_brasero', 'La llama bajo la lluvia', [3, 5], 'Quemar la válvula, construir una cubierta o aprovechar el intervalo seco.', [
    ('Valvula', 'golpe fuego cuerda desde 4:4 | espera cuerda rota | max 5 | golpe fuego brasero desde 3:4 | espera brasero encendido | max 5' + ABRE),
    ('Cubierta', 'golpe tierra 1:2 con linea_z desde 3:2 | golpe fuego brasero desde 3:4 | espera brasero encendido | max 5 | nunca brasero apagado | durante 6' + ABRE),
    ('Disparo guiado', 'golpe fuego cuerda con linea_x desde 4:3 | espera cuerda rota | max 5 | golpe fuego brasero con flecha+buscar desde 3:4 | espera brasero encendido | max 5' + ABRE),
], negativos=[('nada', 'golpe fuego brasero desde 3:4 | espera brasero encendido | max 4 | espera brasero apagado | max 12')])
sala(19, 'rd_roca_tiro', 'La roca que abre el tiro', [4, 6], 'Liberar la roca rodante para que tire el muro (lento y seguro) o romperlo a golpes de tierra plantado en el tiro del dragón (rápido y peligroso).', [
    ('Roca rodante', 'empuja bl o 1 | espera muro roto | espera br encendido | max 14' + ABRE),
    ('A golpes', 'golpe tierra muro desde 4:3 | golpe tierra muro desde 4:3 | espera br encendido | max 10' + ABRE),
], negativos=[('nada', 'nunca br encendido | durante 6')])
sala(20, 'rd_placas_vagoneta', 'Una ayudante de piedra o de hierro', [5, 6], 'La placa pide peso 2: empujar la roca mediana o lanzar la vagoneta con el botón. La losa de tierra no basta.', [
    ('Roca', 'empuja roca o 2 | cruza 5:3 a 7:1 | abre cofre desde 7:1'),
    ('Vagoneta', 'golpe fuego boton desde 4:4 | espera pa activo | max 10 | cruza 5:3 a 7:1 | abre cofre desde 7:1'),
], negativos=[('nada', 'no_abre cofre desde 7:1'),
              ('nada_losa', 'golpe tierra pa con ninguno desde 3:5 | cruza 5:3 a 7:1 | no_abre cofre desde 7:1')])
sala(21, 'rd_eco_mazo', 'Escuchar tras el mazo', [2, 7], 'Desde lejos, flecha y pulso pasan bajo el mazo; de cerca, hay que atascarlo y emitir el pulso a los pies.', [
    ('A distancia', 'golpe tierra hueca con flecha+raido desde 2:7 | espera hueca abierta | max 6' + ABRE),
    ('Atascar y escuchar', 'golpe tierra 2:5 con ninguno desde 2:7 | espera mazo atascada | max 3 | golpe fuego 2:3 con raido desde 2:4 | espera hueca abierta | max 6' + ABRE),
], negativos=[('nada_sin_pulso', 'golpe tierra hueca desde 2:7 | nunca hueca abierta | durante 4')])
sala(22, 'puente_cuerda', 'Cuerda y contrapeso', [1, 6], 'Quemar el amarre de esta orilla o llevar agua al mecanismo de la otra.', [
    ('Amarre', 'golpe fuego cuerda desde 1:6 | espera puente tendido | max 6' + ABRE),
    ('Contrapeso', 'golpe agua placa con linea_x+linea_x+linea_x desde 2:5 | espera puente tendido | max 9' + ABRE),
], cofreNuevo=[-2, 0], negativos=[('nada', 'nunca puente tendido | durante 4')])
sala(23, 'vagoneta_aguja', 'La vía buena: motor o manos', [3, 8], 'Cambiar la aguja con E y lanzar la vagoneta, o conducirla empujando por el ramal elegido.', [
    ('Motor', 'usa aguja | golpe fuego boton desde 1:5 | espera placa activo | max 25' + ABRE),
    ('Manos', 'usa aguja | empuja vag n 2 | empuja vag e 2 | empuja vag n 2 | espera placa activo | max 8' + ABRE),
], cofreNuevo=[2, 1], negativos=[('nada', 'golpe fuego boton desde 1:5 | nunca placa activo | durante 12')])
sala(24, 'rd_ariete_brasero', 'El ariete y el farol', [4, 4], 'El brasero que lanza el ariete es un farol que no para: flecha+buscar lo alcanza desde la entrada; o tres golpes de tierra al muro. La flecha recta llega tarde.', [
    ('Buscar', 'reinicia br | reposo 0.3 | golpe fuego br con flecha+buscar desde 5:7 | espera br encendido | max 4 | espera muro roto | max 15' + ABRE),
    ('Tierra', ' | '.join(['golpe tierra muro desde 4:4'] * 3) + ' | espera muro roto | max 6' + ABRE),
], negativos=[('nada_recto', 'reinicia br | reposo 0.3 | golpe fuego br desde 5:7 | nunca br encendido | durante 4')])
sala(25, 'rd_lava_canal', 'El canal que enfría la lava', [1, 4], 'Una flecha de agua enfría la lava 22 s y hay que empujar deprisa; regar la pila abre el canal viejo, que la mantiene fría sin prisa. La placa pide la roca mediana: la tierra no basta.', [
    ('Flecha a la lava', 'golpe agua rio desde 2:2 | empuja roca e 5 | espera peso activo | max 20' + ABRE),
    ('Canal', 'golpe agua riego desde 2:4 | espera rio apagada | max 20 | empuja roca e 5 | espera peso activo | max 20' + ABRE),
], negativos=[('nada', 'nunca peso activo | durante 4')])
sala(26, 'barril_muro', 'Pólvora o puntería', [3, 5], 'Encender el barril desde abajo o apuntar tierra al muro desde el hueco lateral.', [
    ('Polvora', 'golpe fuego barril desde 3:4 | espera muro roto | max 8' + ABRE),
    ('Tierra', 'golpe tierra muro desde 3:3 | golpe tierra muro desde 3:3 | espera muro roto | max 7' + ABRE),
    ('Rebote', 'golpe fuego 7:3 con flecha+flecha+flecha+flecha+rebote desde 3:4 | espera muro roto | max 9' + ABRE),
], filas=['#######', '##.####', '##.####', '##...##', '##...##', '.......'], negativos=[('nada', 'nunca muro roto | durante 4')])
sala(27, 'rd_seto_rodeo', 'Quemar o rodear', [4, 6], 'Roca mediana y placa de peso 2: quemar el seto y empujar recto, o rodearlo empujando por encima de los pinchos.', [
    ('Quemar', 'golpe fuego seto desde 4:6 | espera seto ardiendo | max 6 | espera seto no ardiendo | max 25 | empuja roca e 2 | espera cofre cerrado | max 5' + ABRE),
    ('Rodear', 'empuja roca s 1 | empuja roca e 2 | empuja roca n 1 | espera cofre cerrado | max 6' + ABRE),
], negativos=[('nada_losa', 'golpe tierra placa con ninguno desde 5:5 | nunca cofre cerrado | durante 4')])
sala(28, 'rd_rele_gotera', 'La cadena bajo la gotera', [1, 3], 'La gotera apaga el segundo brasero y corta el relé: taparla con un muro de tierra o saltarse el eslabón mojado encendiendo el tercero.', [
    ('Cubrir', 'golpe tierra 2:1 con linea_z desde 4:1 | golpe fuego a desde 0:3 | espera luces todos | max 10' + ABRE),
    ('Saltar el eslabon', 'golpe fuego a desde 0:3 | golpe fuego c desde 4:3 | espera luces todos | max 6' + ABRE),
], cofreNuevo=[5, 3], negativos=[('nada', 'golpe fuego a desde 0:3 | nunca luces todos | durante 8')])
sala(29, 'geoda_columna', 'Despertar el cristal o tocar la veta', [4, 5], 'Un hechizo al cristal libera su pulso; el glifo Pulso permite saltarse el emisor.', [
    ('Cristal', 'golpe fuego cristal desde 4:5 | espera columna caida | max 8' + ABRE),
    ('Pulso propio', 'golpe tierra geoda con flecha+raido desde 4:4 | espera columna caida | max 8' + ABRE),
], negativos=[('nada', 'nunca columna caida | durante 4')])
sala(30, 'rd_termica_dragon', 'Calor de dragón', [2, 4], 'La roca térmica se parte con fuego y luego agua: o los dos hechizos, o esperar a que el dragón la ponga al rojo y solo echar agua.', [
    ('Fuego y agua', 'golpe fuego muro desde 2:4 | golpe agua muro desde 2:4 | espera muro roto | max 7' + ABRE),
    ('Calor del dragon', 'espera muro caliente | max 10 | golpe agua muro desde 2:4 | espera muro roto | max 5' + ABRE),
], negativos=[('nada', 'nunca muro roto | durante 8')])

MAPA = ('; prueba mapa algoritmo=pagina ancho=40 alto=34 n_salas=4 lado_min=11 lado_max=14 simetria=0 estilo=ruinas luz=ruinas '
        'kit=demo enemigos=0.0 arqueros=0 charcas=0 barreras=0 llave=0 tesoro=0 decorado=0 acabado=0')
PERMITIDOS = {'flecha', 'linea_x', 'linea_z', 'rebote', 'buscar', 'raido', 'suelo', 'ninguno'}

if len(salas) != 21 or len({s['id'] for s in salas}) != 21 or any(s['numero'] != 10 + i for i, s in enumerate(salas)):
    raise SystemExit('Deben ser las salas 10 a 30, sin duplicados.')
for s in salas:
    if len(s['soluciones']) < 2:
        raise SystemExit('Faltan alternativas en ' + s['id'])
    for sol in s['soluciones']:
        for con in re.findall(r' con ([a-z_+]+)', sol['pasos']):
            glifos = con.split('+')
            if len(glifos) > 6 or any(g not in PERMITIDOS for g in glifos):
                raise SystemExit('Receta fuera de demo: ' + s['id'])
    propia = os.path.join(BASES, s['base'] + '.txt')
    ruta = propia if os.path.exists(propia) else os.path.join(CATALOGO, s['base'] + '.txt')
    with open(ruta, encoding='utf-8') as f:
        lineas = f.read().replace('\r', '').split('\n')
    inicio = next(i for i, l in enumerate(lineas) if l.strip() and not l.startswith(';'))
    cuerpo = '\n'.join(l for l in lineas[inicio:] if not l.startswith(';') or re.match(r'^; (pieza|puzle) ', l)).rstrip()
    if s.get('filas'):
        cuerpo = '\n'.join(s['filas']) + '\n' + '\n'.join(l for l in cuerpo.split('\n') if l.startswith(';'))
    for a, b in s.get('reemplazos', []):
        cuerpo = cuerpo.replace(a, b)
    if s.get('extraLineas'):
        cuerpo += '\n' + '\n'.join(s['extraLineas'])

    def campo(nombre):
        for l in lineas:
            if l.startswith('; ' + nombre + ' '):
                return l[len(nombre) + 3:]
        return ''
    tipo = 'paso' if campo('tipo') == 'paso' else 'premio'
    senal = campo('resuelto') or campo('activa')
    if s.get('cofreNuevo'):
        x, y = ['$XC' if n == -1 else '$X1' if n == -2 else str(n) for n in s['cofreNuevo']]
        origen = campo('activa') or campo('resuelto') or 'puente.tendido'
        condicion = ''
        if campo('tipo') in ('salida', 'paso'):
            cuerpo += '\n; puzle recompensa cuando=%s hace=flag.poner($NIVEL.$ID.premio)' % origen
            if s['base'] == 'puente_aliviadero':
                cuerpo += '\n; puzle recompensa_desague cuando=tapon.abierta hace=flag.poner($NIVEL.$ID.premio)'
            condicion = ' aparece_si=flag.$NIVEL.$ID.premio'
        cuerpo += '\n; pieza cofre cofre %s %s%s abierto=$NIVEL.$ID.cofre da=oro:40' % (x, y, condicion)
    repertorios = []
    for sol in s['soluciones']:
        runas = []
        for golpe in re.finditer(r'golpe (fuego|agua|tierra) [^|,]+', sol['pasos']):
            if golpe.group(1) not in runas:
                runas.append(golpe.group(1))
            formas = re.search(r' con ([a-z_+]+)', golpe.group(0))
            for g in (formas.group(1).split('+') if formas else ['flecha']):
                if g == 'ninguno':
                    continue
                g = 'linea' if g in ('linea_x', 'linea_z') else g
                if g not in runas:
                    runas.append(g)
        repertorios.append('+'.join(runas))
    necesita = '-' if '' in repertorios else ' | '.join(dict.fromkeys(repertorios))
    cabecera = ['; catalogo ' + s['id'], '; titulo %d %s' % (s['numero'], s['titulo']), '; tipo ' + tipo,
                '; necesita ' + necesita, '; bioma ruinas', '; solo_mano si', '; validacion pendiente',
                '; fuente ' + s['base'], '; diseno ' + s['idea'], '; resuelto ' + (senal or 'cofre.abierto'), MAPA]
    if campo('estira'):
        cabecera += ['; estira ' + campo('estira'), '; ancho_min ' + (campo('ancho_min') or '7'), '; prueba anchos 9']
    for i, v in enumerate(s['soluciones']):
        cabecera += ['; prueba solucion %s: %s' % (chr(65 + i), v['pasos']), '; alternativa %s: %s' % (v['nombre'], s['idea'])]
    for nombre, pasos in s.pop('negativos'):
        cabecera.append('; prueba %s: %s' % (nombre, pasos))
    s['catalogo'] = s['id']
    with open(os.path.join(CATALOGO, s['id'] + '.txt'), 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(cabecera) + '\n' + cuerpo + '\n')

alas = [
    {'nombre': 'RuinasAlternativasA', 'semilla': 3, 'titulo': 'Ala A - caminos y mecanismos', 'salas': salas[0:7]},
    {'nombre': 'RuinasAlternativasB', 'semilla': 3, 'titulo': 'Ala B - formas y punteria', 'salas': salas[7:14]},
    {'nombre': 'RuinasAlternativasC', 'semilla': 2, 'titulo': 'Ala C - materia y reacciones', 'salas': salas[14:21]},
]
with open(os.path.join(RAIZ, 'mundo', 'datos_nivel', 'ruinas_alternativas.json'), 'w', encoding='utf-8', newline='\n') as f:
    f.write(json.dumps({'version': 1, 'total': 30, 'original': 'RuinasGlifos', 'alas': alas}, indent=2, ensure_ascii=False) + '\n')
print('21 plantillas, %d soluciones propuestas, 3 alas; 30 salas con las 9 originales.' % sum(len(s['soluciones']) for s in salas))
