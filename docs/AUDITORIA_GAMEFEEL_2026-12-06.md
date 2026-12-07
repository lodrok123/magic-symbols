# Auditoría de gamefeel (6/12/2026)

6/12/2026 · sesión **gamefeel** · para que Pablo revise y elija por dónde empezar. No se ha cambiado código.

**Fuentes:**
- El código en disco de hoy (rama `claude/monte-sumicio-editable`, con cambios sin commit de otras sesiones). Leído, no ejecutado.
- Los registros `PlayLog` de **27 partidas de Pablo** entre el 26/11 y el 6/12: 5 h 21 min, 609 hechizos, 58 combates, 123 golpes recibidos y 10 muertes. Las partidas se han separado de las pruebas automáticas con un filtro aproximado (duración, número de hechizos y patrones repetidos), así que las cifras son orientativas.
- `PLAN_GAMEFEEL_2026-11-22.md` y el tablero, para no repetir lo ya decidido.

**No cubre:** el sonido (lo lleva la revisión de SFX de hoy, `AUDITORIA_SFX_AMPLIADA_2026-12-06.md`), el arte ni el mando (aparcado).

---

## 1. Lo esencial

El **impacto** está bien resuelto: hitstop por daño, destello, respingo, empuje, números, muerte por elemento, avisos rojo/morado en casi todos los enemigos y feedback en tres tamaños al recibir un golpe. Los dos huecos de aviso que se conocían (carga del guerrero y del arquero, dragón) ya están cerrados.

Lo que falla es **la respuesta al control**. Los registros lo dicen con claridad:

| En 5 h 21 min de juego | Veces |
|---|---|
| Hechizos lanzados | 609 |
| Golpes F | **0** |
| Volteretas | **14** |
| Esquivas perfectas y tiempo bruja | **0** |
| Guardias alzadas | 6 |
| Sobrecargas | 2 |
| Pulsaciones salvadas por el buffer | 0 |

Hay herramientas enteras que no se usan. La causa más probable no es de diseño de enemigos sino de tacto: lanzar deja a la jugadora clavada, la voltereta es más lenta que correr y el golpe F no compensa. Las tres cosas están medidas abajo.

La segunda debilidad es de **validación**: casi todos los valores de gamefeel se programaron «sin ventana» y siguen siendo valores de partida. MS-40 («Afinar el gamefeel, lotes 1 a 4») espera desde octubre y hay 67 tarjetas en «Para probar».

---

## 2. Control de la jugadora

### 2.1 · Lanzar te deja clavada (grave)

Es la acción más repetida del juego y la que peor responde.

| Fase | Duración | Qué puede hacer |
|---|---|---|
| Soltar → sale el hechizo | Medido: fuego 0,49 s, agua 0,52 s, tierra 0,68 s de mediana (tierra «alto» o «abajo», hasta 0,84 s) | Nada: ni moverse, ni rodar, ni cancelar |
| Sale → acaba el clip | 0,24–0,48 s (×1,3 con tierra) | Nada: `_lanzando` bloquea andar, rodar y guardia |

- En total, entre **0,65 y 1,3 s** sin control por hechizo. Un goblin avisa su golpe en 0,67 s.
- Es el punto 2.1 del plan del 22/11 (la voltereta cancela el final del lanzamiento). Sigue sin hacer: `CANCELA_LANZAR_CON_VOLTERETA` no existe y nadie llama a `fase_accion()` (`jugador/jugador_3d.gd:1385`, `:1992`).
- El buffer de 0,15 s no cubre esa cola: por eso sale 0 en «pulsaciones salvadas».
- **Cambio:** tras salir el hechizo, dejar andar, rodar y subir la guardia. Antes de que salga, que la voltereta cancele devolviendo tinta y recarga (era la pregunta 1 del plan; mi propuesta entonces fue solo el final, hoy recomiendo las dos cosas porque el tramo previo es el más largo).

### 2.2 · La voltereta no sirve para escapar (grave)

- Recorre 1 casilla (2,3 u) en lo que dura el clip, unos 0,91 s: **2,5 u/s. Correr son 3,0 u/s** (`jugador_3d.gd:89`, `:1460-1462`).
- Es invulnerable el 100 % del tiempo y la recarga de 1,5 s cuenta desde la pulsación.
- Explica las 14 volteretas en cinco horas y las 0 esquivas perfectas.
- **Cambio:** 0,45–0,55 s de duración o 1,5 casillas; invulnerable solo el primer 60–70 %. Afinable en el panel F3.

### 2.3 · El golpe F no compensa (medio)

- 0 usos. Hace 5 de daño con 0,8 s de recarga, no avanza hacia el enemigo y apunta hacia donde anda, no hacia el ratón como los hechizos (`jugador/golpe_cuerpo.gd:16-21`, `jugador_3d.gd:2022`).
- Su feedback va por fuera de `Sensacion3D`: temblor fijo, sin estrella y con el mismo sonido acierte o no.
- **Antes de pulirlo hay que decidir su papel** (pregunta 1 del final).

### 2.4 · Cambiar de sentido patina (medio)

- Arrancar usa 12 u/s² y frenar 30 u/s², pero invertir la marcha también usa 12: **dar media vuelta corriendo tarda 0,5 s**, cuando parar cuesta 0,05 s (`presentacion/sensacion_3d.gd:163-164`, `:1126`).
- **Cambio:** aplicar la frenada a la parte de la velocidad que va contra lo que piden las teclas.

### 2.5 · Bloqueos largos (medio)

| Estado | Duración | Salida |
|---|---|---|
| Muerte → reaparecer | **2,55 s medidos** (más 0,5 s de fundido), sin poder saltarla | Ninguna |
| Guardia rota | 1,5 s quieta y vulnerable | Ninguna |
| Beber | 1,5 s | Solo recibir un golpe, y se pierde la cura |
| Coger un objeto ligero | 1,2 s | Un golpe |

- La reaparición es el punto 2.4 del plan (bajar a 1,45 s): sin hacer (`presentacion/ui/pantalla_muerte.gd:17-21`).
- **Cambio:** reaparición 1,45 s y saltable; guardia rota 1,0 s; la voltereta cancela el trago sin gastar la poción; coger en unos 0,7 s.

### 2.6 · Pulsaciones que se pierden (medio)

- **Página en recarga:** 30 intentos rechazados, con 0,35 s de mediana por recargar. La página no guarda la pulsación ni cuando faltan 0,05 s (`magia/lanzador_3d.gd:1076`).
- Salto, coger/lanzar (E) y lanzable (G) no tienen buffer.
- Durante el hitstop, `_process` sale antes de leer las teclas (`jugador_3d.gd:999-1003`): un toque corto de Ctrl o F se pierde.
- **Cambio:** buffer de página de 0,3–0,4 s; el mismo patrón para salto, E y G; leer la entrada antes de salir por hitstop.

---

## 3. Hechizo y libro

### 3.1 · El «no puedes» no dice por qué (grave)

- 52 lanzamientos fallidos en las partidas: 30 por recarga, 12 por tinta y 10 por construcción. Son 1 de cada 12 intentos.
- Los tres motivos dan el mismo sonido, el mismo temblor del HUD y el mismo cursor rojo. Los textos («Recargando», «Tinta insuficiente») solo los pinta el libro antiguo, no el de la demo. Cinco rechazos son mudos del todo (`lanzador_3d.gd:1042`, `:1055`, `:1074`, `:1092`, `:1098`).
- Además suenan dos sonidos de fallo a la vez (`sello_no` y `no_puedes`).
- **Cambio:** pasar todos por `avisar()` con el motivo escrito; tinta con color y sonido propios; un solo sonido de fallo.

### 3.2 · El retardo cambia según elemento y forma sin razón de diseño (medio)

- Flecha de fuego va por reloj (0,45 s); agua y tierra, por la animación (0,40 y 0,52 s); tierra en alto, 0,84 s.
- El registro miente: el desglose «runa 0,12 + voluta 0,30 + forma 0,14» se escribe desde una tabla fija aunque el lanzamiento vaya por animación (`lanzador_3d.gd:1774-1776`).
- **Cambio:** fijar un tope común (propongo 0,45 s) acelerando el clip, y anotar las fases reales.

### 3.3 · El libro responde tarde y calla al fallar (medio)

- **1 de cada 5 gestos falla** (19 de 90: 13 confundidos y 6 rechazados). El rechazo no tiene sonido propio (`presentacion/ui/libro_rojo.gd:837`).
- Cada gesto espera 0,75 s sin dibujar antes de reconocerse, sin nada que lo anuncie, y luego 0,55 s de escritura (`libro_rojo.gd:21`).
- Abre y cierra de golpe, con pausa total. El posproceso del plan (2.7) no está en el libro de la demo.
- El punto 2.8 del plan (el HUD de páginas reacciona al daño, a la tinta baja y a la debilidad) está sin hacer.
- **Cambio:** sonido y gesto visual de rechazo; indicador de la espera o reconocer al soltar; fundido corto al abrir.

### 3.4 · La sobrecarga no se siente (menor)

- 2 usos en 609 hechizos. Al salir tiene el mismo zoom, retroceso y sonido que un tiro normal; solo cambia el rótulo.
- **Cambio:** retroceso y zoom ×1,5 y un sonido propio.

### 3.5 · Posible fallo: otra página durante el clip

- `puede_lanzar` no mira `_lanzando`. Pulsar otra página mientras dura el clip podría hacer salir antes de tiempo el hechizo pendiente (`jugador_3d.gd:362`, `lanzador_3d.gd:1684`). **Leído, no reproducido.**

---

## 4. Impacto, enemigos y mundo

### 4.1 · Los jefes pegan y reciben peor que un goblin (grave)

- El temblor y el hitstop por potencia del hechizo solo saltan si el blanco es `Combate3D` (`magia/hechizo_vivo.gd:1731`). **Verraco, coca y dragón se quedan fuera.**
- Verraco: solo destello de 0,1 s y número. Dragón: sin número, y un golpe sin efecto es un parpadeo de 0,06 s. Su muerte no tiene efecto ni sonido.
- **Cambio:** una función común de golpe a jefe en `Sensacion3D`, llamada desde sus `recibir`.

### 4.2 · Enemigos mudos (medio)

- Mouro y ánima: los cuatro sonidos vacíos (`enemigos/mouro_espectro_3d.gd:152-155`, `enemigos/anima_compana_3d.gd:151-154`).
- Coca: ningún sonido salvo el bucle de agua. Verraco y dragón: sin dolor ni muerte.
- Ya hay tarjeta para chamán, gólem y limo (MS-72). **Coordinar con la sesión de SFX**, no asignar por libre.

### 4.3 · El temblor de cámara (medio)

- El último temblor corta al anterior aunque sea más flojo: un «Bloqueado» de 0,12 anula uno de 0,5 (`presentacion/vfx_3d.gd:2344-2367`).
- Dura siempre 0,36 s, sin decaer, y es al azar: no dice de dónde viene el golpe. El temblor direccional del plan (2.6) sigue pendiente.
- **Cambio:** una sola función que se quede con la fuerza mayor, decaiga y acepte dirección. Resuelve las tres cosas.

### 4.4 · Efectos que se apilan (medio)

- **Último enemigo:** cámara lenta + zoom del 6 % y, a la vez, el logro «sala limpia» con otro zoom del 10 %. Son dos animaciones sobre el mismo valor de la cámara, y la regla es «sin zooms grandes» (`sensacion_3d.gd:808-809`, `presentacion/logros_3d.gd:52`).
- **Reacción grande** (vapor, congelado…) no tiene límite: un área que moja a cinco enemigos lanza cinco rótulos y cinco zooms (`sensacion_3d.gd:825`).
- **Cambio:** quitar uno de los dos zooms y poner una veda de 0,3 s a la reacción grande.

### 4.5 · Apagar la sensación quita información (medio)

- Con `Sensacion3D.ACTIVA` apagada en el menú se pierden también el sonido del aviso enemigo, el «no puedes» y el borde de vida baja (`enemigos/aviso_ataque_3d.gd:249`, `sensacion_3d.gd:503`, `presentacion/ui/hud_eow.gd:174`).
- El interruptor es todo o nada: no hay intensidad ni opción separada para temblor o destello.
- **Cambio:** separar lo que informa de lo que adorna; opción de intensidad del temblor.

### 4.6 · Huecos de lectura (menor)

- El segundo corte del goblin asesino no tiene aviso (`enemigos/combate_3d.gd:2687`). El conjuro de enredaderas del elemental tampoco (`:4084`).
- El canouro avisa 0,4 s, el mínimo permitido.
- El aviso se dibuja con prioridad 2, igual que los núcleos de fuego y por debajo de la niebla del canouro: el punto 2.5 del plan (avisos por encima de nuestros efectos) sigue pendiente.
- «Golpe sin efecto» es desigual: «Resiste» en los goblins, nada en el dragón, 1 de cada 3 en el verraco.
- La tinta baja solo cambia de color: sin pulso ni sonido.
- 10 de los 123 golpes recibidos llegaron a menos de 1 s del anterior. No es alarmante, pero conviene mirarlo si se baja algún bloqueo.

### 4.7 · Restos (menor)

- Constantes sin uso: `TEMBLOR_DANO`, `HITSTOP_DANO`, `VOZ_GOLPE` vacía. `VIDA_BAJA` 0,25 frente a `VIDA_LATIDO` 0,34.
- `PROBAR_AVISOS_NATURALES = true` sigue en modo prueba (`aviso_ataque_3d.gd:29`).
- Teclas de depuración vivas en la jugadora: F7 (pigmento) y F11 (invoca enemigos). Van con MS-75.
- Comentarios viejos de la voltereta («4 s de espera») y valores «de partida» sin afinar (`INVULNERABLE`, `TIEMPO_VOLTERETA`).

---

## 5. Orden propuesto

**Tanda 1 · control (coste bajo, lo que más se nota):**
1. Lanzar: libre tras salir el hechizo y cancelable antes (2.1).
2. Voltereta más rápida (2.2).
3. Media vuelta sin patinar (2.4).
4. Reaparición en 1,45 s y saltable (2.5).
5. Buffer de página y entrada durante el hitstop (2.6).

**Tanda 2 · claridad:**
6. «No puedes» con motivo (3.1).
7. Rechazo del libro con sonido y espera visible (3.3).
8. Temblor único con máximo, decaimiento y dirección (4.3).
9. Quitar el zoom doble y vedar la reacción grande (4.4).

**Tanda 3 · cobertura:**
10. Golpe a jefes (4.1) y sonidos de los mudos (4.2, con SFX).
11. Retardo común del conjuro (3.2).
12. Golpe F, según lo que se decida.

Cada punto llevaría su escenario automático y sus valores en el panel F3. **Después de la tanda 1 hace falta una partida de Pablo**: son cambios de tacto y no se validan con pruebas.

---

## 6. Preguntas para Pablo

1. **Golpe F:** ¿se queda como recurso de emergencia (y se deja), se le da un papel (romper guardias, empujar, recuperar tinta) o se quita de la demo? Recomiendo decidirlo antes de pulirlo.
2. **Cancelar antes de que salga el hechizo:** ¿la voltereta cancela devolviendo tinta y recarga? Recomiendo que sí.
3. **Voltereta:** ¿más corta en tiempo (0,5 s, misma casilla) o más larga en distancia (1,5 casillas)? Recomiendo más corta: no cambia el diseño de salas.

---

## 7. Lo que no se ha comprobado

- Nada se ha ejecutado ni visto con ventana. Las cifras de código son leídas; las de juego, de los registros.
- Las duraciones de los clips salen de comentarios y de `docs/LAB_CASTPOINT.md`, salvo las medidas en los registros.
- Tierra «abajo» mide 0,83 s y la fórmula da 0,68 s: 0,15 s de diferencia sin explicar.
- El fallo de 3.5 (otra página durante el clip) y la caducidad del pigmento con conjuros largos.
- Cómo se ordena de verdad el aviso frente a los VFX en pantalla, y si los dos zooms del último enemigo se ven mal.
- Bloqueos de cofre, diálogo y secuencia de jefe; ataques del gatopedro; sonidos del canouro.
- Dos de las 22 partidas con medición de rendimiento bajaron de 50 fps de media (14 y 48). No se ha mirado en qué escena.
