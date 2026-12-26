# Los ocho planos de la secuencia. Coordenadas de Godot en local de la sala. Lo mismo, con sus tiempos, en presentacion/canouro_cabana.gd.
# Ella está en M mirando al escritorio (norte); el Canouro baja de la viga del sur (z = 1,0), por detrás.


def PLANOS(i, b, ella, luz, M, FUE, FRIA, COLGADO, ascua):
    def hogar(e=60):
        luz((-1.7, 0.5, -2.45), e, FUE, 0.2)
        for k, (dx, r, h) in enumerate(((0, 0.13, 2.2), (-0.17, 0.09, 1.7), (0.16, 0.10, 1.5))): ascua((-1.7 + dx, 0.42, -2.7), r, (1.0, 0.30, 0.04), 7, h)
    luna = lambda e=30: luz((2.8, 4.0, 2.9), e, FRIA, 0.4)
    if i == 1:      # la llama: ella lee, la vela tiembla
        ella('leer', M, 180); hogar(35); luz((1.2, 0.95, -1.9), 7, (1.0, 0.62, 0.26), 0.05)
        return dict(cam=(1.62, 0.92, -2.2), mira=(0.80, 0.84, -1.1), fov=26, foco=(0.9, 0.9, -1.2), bicho=False, mundo=0.05)
    if i == 2:      # el techo respira: detrás, arriba, dos ojos
        ella('leer', M, 180); hogar(28); luna(2)
        b.postura('C13', 0.5, [('Head', 'X', 14)]); b.coloca('Head', (0.30, 2.35, 0.55), 180, 12)
        return dict(cam=(1.25, 0.62, -2.45), mira=(0.62, 1.55, -0.2), fov=44, foco=(0.9, 0.9, -1.2), f=5, mundo=0.02, ojos=16)
    if i == 3:      # la garra se cierra en la viga
        ella(None, M, 0); luz((-0.9, 2.9, -0.5), 60, FUE, 0.15); luna(80)
        b.postura('C13', 0.5); b.coloca('FrontLowerLeg_L', (0.35, 3.47, 1.05), 180, 0)
        return dict(cam=(0.85, 3.42, -0.25), mira=(0.30, 3.20, 0.95), fov=30, mundo=0.05)
    if i == 4:      # desde la viga: ella, pequeña y de espaldas, no lo sabe
        ella('leer', M, 180); hogar(150); luna(45)
        b.postura('C13', 0.5, [('Head', 'X', 10)]); b.coloca('Head', (0.55, 3.0, 0.35), 180, 25)
        return dict(cam=(1.35, 3.95, 1.25), mira=(0.72, 0.7, -1.25), fov=40, mundo=0.08)
    if i == 5:      # baja cabeza abajo, por detrás
        ella('leer', M, 180); hogar(90); luna(60)
        b.postura('C01', 0.5, COLGADO); b.coloca('BackLowerLeg_L', (0.45, 3.45, 1.0), 180, 86)
        return dict(cam=(1.9, 0.75, -2.3), mira=(0.55, 1.45, 0.0), fov=48, mundo=0.05)
    if i == 6:      # cara a cara
        ella('miedo', M, 0); hogar(110); luna(75)
        b.postura('C01', 0.5, COLGADO); b.coloca('Head', (0.9, 1.12, 0.06), 180, 86)
        return dict(cam=(2.75, 0.80, -0.62), mira=(0.9, 1.0, -0.42), fov=33, mundo=0.06)
    if i == 7:      # las fauces
        ella(None, M, 0); luz((-0.3, 0.5, -1.7), 26, FUE, 0.15); luna(60)
        b.postura('C01', 0.5, COLGADO + [('Jaw', 'X', 30), ('Head', 'X', -8)]); b.coloca('Head', (0.9, 1.05, -0.45), 180, 86)
        return dict(cam=(0.99, 1.02, -1.75), mira=(0.88, 1.13, -0.5), fov=40, ladeo=7, mundo=0.05)
    # 8: entra en el hogar y el fuego muere
    ella(None, M, 0); hogar(70); luna(14)
    b.postura('C10', 0.5, [('Neck1', 'X', 25), ('Tail1', 'X', 12)]); b.coloca('Head', (-1.45, 1.0, -2.05), 170, 6)
    return dict(cam=(0.35, 0.28, 1.3), mira=(-1.35, 1.0, -2.2), fov=42, mundo=0.06)