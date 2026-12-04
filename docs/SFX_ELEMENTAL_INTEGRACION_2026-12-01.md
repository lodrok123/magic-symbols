# SFX del elemental — decisiones e integración, 1/12/2026

## Integrado

| Caso | Decisión aplicada |
|---|---|
| EB01 | A, tono un 15 % más grave y +3 dB respecto a la escucha. Pisadas por distancia recorrida, también en el elemental normal. |
| EB02 | Sin sonido de alerta. |
| EB03 | Sin golpes de carne. Un crepitar mientras arde; la reacción visual no inicia otra voz. |
| EB04 | Actual 1 para el puñetazo. El catálogo compartido de impactos de otros enemigos conserva sus variantes. |
| EB06 | Raíces aprobadas en el punto del brote, en vez de la posición del elemental. |
| EB07 | B, tensión más grave al conjurar enredaderas. |
| EB08 | B, brote alternativo de las enredaderas defensivas. Se compensa el nivel por tamaño de tanda para evitar sumar amplitud. |
| EB09 | Sin impacto genérico de suelo al golpear una defensa. Las formas estáticas y haces utilizan el impacto de su elemento; las flechas conservan el impacto que ya emiten al detenerse. |
| EB10 | Crepitar de las enredaderas: una voz compartida por elemental, con posición media de sus defensas ardiendo. Si arde el cuerpo, esa misma voz se sitúa en él. |
| EB11 | Retirada de madera aprobada al deshacerse una defensa conjurada. No afecta al resto de enredaderas del mapa. |
| EB12 | B, 12 dB por debajo de la muestra. Bucle con cruce corto, detenido al terminar, interrumpir, morir o retirar el elemental. |
| EB13 | A al crecer por primera vez, sin repetirla en curaciones posteriores. |
| EB14 | Cambio de fase sin sonido propio. |
| EB16 | A breve, una vez al entrar en furia. |
| EB17 | Muerte actual, rugido con tono base 0,75. |

Los derivados parten de las muestras escuchadas: sus niveles y tonos están aplicados al PCM. Por eso sus entradas de catálogo usan 0 dB/tono base 1; los ajustes efectivos y procedencias figuran en `output/elemental_sfx_integracion_2026-12-01/integrados.json`. Las entradas quedan fijadas como validadas. Las fuentes y derivados Sonniss conservan el prefijo `sn_` y su exclusión de la distribución pública del repositorio.

## Cierre de la revisión: EB05, EB15 y EB18 aceptados

**EB05 C**: chasquido seco muy breve para los avisos del elemental, incluidos los de raíces. **EB15 B**: choque mágico amortiguado al aturdirse; los demás enemigos conservan su reacción genérica. **EB18 B**: raíces y peso sobre tierra; la capa de raíces acompaña al cierre, y los dos apoyos graves se sincronizan con la aparición. Se retiran del elemental el arco y los impactos genéricos anteriores de la presentación y sus cierres. El director genérico conserva esos sonidos para otros anfitriones que no proporcionen audio propio.

La [revisión original](REVISION_SFX_ELEMENTAL_2026-12-01.html) conserva las 18 decisiones y notas, y la [revisión 2](REVISION_SFX_ELEMENTAL_REVISION2_2026-12-01.html) registra las últimas tres elecciones. No quedan eventos EB pendientes de elección. Los derivados de cierre y su procedencia están en `output/elemental_sfx_cierre_2026-12-01/integrados.json`. El manifiesto de aprobaciones suma 110 entradas.

Validación del cierre: `prueba_sfx_elemental.gd`, `prueba_sfx_aprobados.gd` (1.891 comprobaciones) y `prueba_secuencia_jefe_elemental.gd` terminan con cero fallos funcionales y sin errores de script. La prueba de escena mantiene avisos del renderizador headless al cerrar. Registros en `output/elemental_sfx_cierre_2026-12-01/`.

## Validación

- `prueba_sfx_elemental.gd`: rutas del normal y jefe, pasos, raíces espaciales, variante única de puñetazo, una voz de fuego compartida, retirada de defensas, crecimiento, bebida e impactos elementales.
- `prueba_elemental_jefe.gd` y `prueba_elemental_v2.gd`: regresión de las reglas de combate.
- `prueba_sfx_aprobados.gd`: selección de las 106 entradas aprobadas con las ocho combinaciones de selectores antiguos.

Resultado: las cuatro pruebas terminan sin fallos funcionales ni errores de script; el catálogo ejecuta 1.827 comprobaciones. Registros en `output/elemental_sfx_integracion_2026-12-01/`. Se comprueba integración y recursos; la mezcla final depende de la escucha en partida. No se ha creado un commit.
