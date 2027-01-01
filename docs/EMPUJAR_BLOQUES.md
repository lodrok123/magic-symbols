# Empujar bloques

> Puesto al día el 27/12/2026 contra el código y DECISIONES_VIGENTES.

## Qué hace

Un bloque que ocupa una casilla y que la jugadora **empuja andando contra él** o que **el viento se lleva**. Pieza de mapa `bloque`, clase `BloqueEmpujable3D` (`objetos/bloque_empujable_3d.gd`).

```
; pieza <id> bloque <x> <y> material=piedra|hielo
```

- **Piedra (con peso):** va a **1,0 u/s** (≈ 2,3 s por casilla; la jugadora anda a 1,12 u/s): arranque costoso (0,4 s desde parado), tramo constante y frenado suave (0,3 s) solo al final del todo. Si la jugadora sigue apretando y la siguiente casilla está libre **encadena** sin parar; al soltar acaba la casilla en curso frenando, nunca a medias. Sobre el **hueco de una veta** (`enlaces=`) lo **tiende**: el pulso cruza (`BloqueEmpujable3D.piedra_en(c)`, leído por `Pulso3D.enlace_tendido`). Modelo `bloque_enlace`.
- **Hielo:** arranca igual de pesado con la jugadora pegada media casilla; luego se suelta y **resbala** a ~0,25 s por casilla hasta que la siguiente no está libre, frenando un poco al chocar; al pararse suena un golpe y levanta polvo. No conduce el pulso. Cubo translúcido azulado.
- **Roca:** tercer material, roca estilizada mediana o pequeña (pieza `roca_empujable`): ver `docs/ROCAS_EMPUJABLES_2026-11-05.md`.
- Bloquea su casilla (jugadora, enemigos y flechas ven la misma solidez que el muro agrietado: `Terreno3D.bloquear_celda`), está en el grupo `peso` (pisa las placas) y en `empujable`.
- **No se guarda su posición:** al recargar el nivel vuelve a su casilla del mapa (decidido).

## Átomos

| átomo | dónde | qué hace |
|---|---|---|
| **empujar** | `Jugador3D._gestionar_empuje` | andar con dirección cardinal contra un bloque pegado, 0,35 s → `bloque.empujar(dir, true)`; mientras se mueve ella va ACOPLADA (su posición la marca el bloque) |
| **puede_moverse(dir)** | `BloqueEmpujable3D` | destino en el mapa, no bloqueado, ni agua, a la misma altura (en mapas con rampas, la roca pequeña sube y todas bajan y caen por un borde), sin otro bloque, sin enemigo vivo, sin la jugadora |
| **resbalar** | `material=hielo` | el empujón se repite hasta que `puede_moverse` falla; lo que lo pare decide dónde acaba |
| **tender el hueco** | `piedra_en` + `Pulso3D.enlace_tendido` | la piedra sobre un hueco de veta lo hace conductor |
| **viento** | `on_spell_hit` | empuja en la dirección cardinal dominante del impacto (respeta `puede_moverse`) |
| **fila** | `empujar_fila` (haz de púas de tierra) | empuja una casilla todos los bloques de la línea |
| **peso** | grupo `peso` | `Pulsador3D` (`modo=presencia`) lo nota en su casilla |
| **reaparecer** | `_perdido()` + `_reaparecer()` | un bloque sin ningún movimiento posible que no sirve de nada se deshace a los 3 s y vuelve a su casilla |

Empujada andando (o con las púas) contra el **agua**, la piedra o la roca se hunde y vuelve a su casilla del mapa; contra el borde de una **sima**, la rellena para siempre. El hielo no.

Señales: `movido(celda)` (al acabar cada movimiento completo; en Puzle3D, la de por defecto) y `reaparecio` (`reaparece`). Condiciones: `quieto` | `en_marcha`.

### Empujar desde la jugadora

`Jugador3D._gestionar_empuje`: con movimiento hacia una cara (la diagonal no cuenta), en suelo y sin nadar, lanzar, rodar ni hacer un gesto, si la casilla vecina tiene un `empujable` y ella está **pegada** cuenta el tiempo apretando. Mientras empuja (aunque el bloque no ceda: así se lee «atascado») pone el clip `empujar`: a `VEL_CLIP_CARGA` mientras carga los 0,35 s y a la velocidad del bloque / `ZANCADA_EMPUJAR` mientras empuja (es una estimación). Si no puede moverse, reintenta cada 0,35 s.

Cifras para afinar: `VEL_EMPUJE`, `T_ARRANQUE`, `T_FRENADO`, `VEL_HIELO`, `T_SUELTA_HIELO`, `T_FRENADO_HIELO` (en `BloqueEmpujable3D`) y `T_EMPUJAR`, `VEL_CLIP_CARGA`, `ZANCADA_EMPUJAR` (en `Jugador3D`).

## La Sala del Empuje (nivel de prueba, fuera de la ruta)

`mundo/datos_nivel/mapas/SalaEmpuje.txt`, `escenas/PruebaSalaEmpuje.tscn`, `Niveles.ESCENAS["SalaEmpuje"]`. Cuatro salas: E1 el bloque, E2 el hielo, E3 la veta, E4 hielo y viento a distancia. **Regla de oro:** cada bloque vive en una pista de una casilla de ancho, cerrada por paredes y empujable desde un solo lado, para que no se pueda arrinconar en una esquina.

El mapa se diseñó con la barrera de tierra (dibujada con el rombo) para parar el hielo de E2. La Barrera está retirada y el rombo es hoy Posición, así que la sala ya no se resuelve dibujando.

Un bloque nuevo en otro nivel: `; pieza b1 bloque 5 5 material=hielo` y una placa debajo de su destino.

## Lo que no hace

- No hay arrastre ni tirón.
- El fuego no mueve ni funde los bloques.
- Los enemigos no los empujan andando: nada de su IA llama a `empujar`.

## Bloques frente a enemigos y a la jugadora que resbala

Los números son `static var` de `BloqueEmpujable3D`, con su interruptor:

- **Ocupa su casilla para los enemigos:** las rutas (A* de `Caminos3D`) la rodean.
- **Un bloque en marcha que va a entrar en una casilla con un enemigo se para antes** (`ENEMIGO_OCUPA_POR_CUERPO`). Con `BLOQUE_EMPUJA_ENEMIGOS = true` el bloque de HIELO que resbala y se para contra un enemigo le daría un empujón y `DANO_BLOQUE_HIELO`; por defecto es false.
- **La jugadora que resbala sobre hielo** y choca de frente (≥ `VEL_MIN_EMPUJE_RESBALANDO`) contra un bloque de HIELO lo empuja (`EMPUJE_AL_RESBALAR`). Contra piedra o roca se para como contra una pared.

Prueba: `herramientas/prueba_bloque_enemigos.gd`.

## Sonido

La piedra y la roca suenan con un arrastre grabado en bucle mientras se mueven (`Sfx3D.AMBIENTES["arrastre"]`); el hielo, `rodar` al empezar y `clavar` al parar; `derrumbe` al reaparecer.
