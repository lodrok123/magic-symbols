# Integración de los SFX aprobados — 30/11/2026

## Ajuste posterior: lanzamiento desde la página sin escritura

Por indicación de Pablo, se retira la capa `conjuro_arcano` (escritura/tiza) de la carga al lanzar desde una página. Las dos rutas de conjuración conservan únicamente el sonido del elemento en esa fase. La escritura al dibujar en el grimorio conserva su funcionamiento. Esta decisión sustituye la mezcla de escritura y elemento aprobada anteriormente para el caso 2. La prueba `prueba_sfx_validados.gd` comprueba los seis elementos sin esa capa.

## Ampliación: tanda 15 aceptada (83–88)

El manifiesto suma **95 entradas aprobadas**. Pasos del gólem: variante 1 (`kenney_paso_golem_0.ogg`, −4 dB, tono base 0,6). Rugido del gólem: actual (`sn_golem_rugido_0.ogg`, −8 dB, tono base 0,8). Alerta del loberno: variante 3 (`sn_loberno_ladrido_2.ogg`, −6 dB). Muerte del loberno: actual (`sn_loberno_muere_0.ogg`, −5 dB). División del limo: actual (`sn_limo_divide_0.ogg`, −9 dB). Raíces: variante 2 (`lc_raices_brotan_1.ogg`, −8 dB). Las seis entradas quedan validadas frente a los selectores antiguos. Sin cambios en volúmenes ni tonos respecto a la escucha.

Se amplía la prueba de aprobaciones con reproducción espacial de estas seis entradas: variante elegida, volumen y tono base. Registros y decisiones en `output/sfx_tanda15_revision_2026-11-30/` y [página de escucha](ESCUCHA_SFX_TANDA15_2026-11-30.html). Sin commit solicitado.

## Ampliación: tanda 14 aceptada (77–82)

El manifiesto se amplía a **89 entradas aprobadas**. Se integra impacto de fuego variante 2 (`lc_fuego_2.ogg`, −15 dB: 3 dB menos que la muestra), lanzamiento de veneno variante 1 (`lc_veneno_bola_0.ogg`, −13 dB), salto y aterrizaje actuales (−20 y −16 dB), chapoteo variante 3 (`lc_salpicadura_1.ogg`, −16 dB) y flecha clavada variante 1 (`sn_flecha_clava_0.ogg`, −10 dB). El impacto de veneno conserva su selección anterior; la carga de fuego conserva el crepitar.

Las seis entradas quedan fijadas como validadas. La prueba de recursos y selectores se repite con las 89 entradas; la prueba de rutas se amplía al impacto de fuego. Registro de decisiones y muestras: [tanda 14](ESCUCHA_SFX_TANDA14_2026-11-30.html). Los resultados de esta ampliación se guardan en `output/sfx_tanda14_revision_2026-11-30/`.

## Revisión inicial

Revisión de las decisiones 1–76, la vagoneta y el último bucle de agua. Se han contrastado **83 entradas de catálogo**: archivos, variantes, nivel configurado, selección en ejecución y llamadas desde el juego. Una decisión puede corresponder a varias entradas (por ejemplo, carga y fuego persistente).

El [manifiesto de aprobaciones](../output/auditoria_sfx_integracion_2026-11-30/aprobados.json) recoge cada entrada, sus archivos, dB y referencias de código. El [barrido de archivos](../output/auditoria_sfx_integracion_2026-11-30/barrido_inicial.json) no encuentra fuentes ausentes ni variantes distintas en esta instalación.

## Discrepancias corregidas

- **Selección:** las entradas aprobadas quedan marcadas como `validado`. Los interruptores antiguos de comparación GRABADOS, SONNISS y PACK_MAGIA ya no recuperan sus versiones anteriores. Las entradas pendientes de revisión conservan su comportamiento de comparación.
- **Volumen de interfaz:** una llamada con un nivel antiguo más alto ya no anula la bajada aprobada. Sigue siendo posible reproducir un evento más suave y utilizar el mezclador de audio.
- **Recogidas:** los objetos comunes, épicos y legendarios usan el clic de recogida aprobado. Antes los de calidad superior utilizaban otras señales. Sus diferencias visuales permanecen.
- **Fuego:** la carga utiliza el crepitar aprobado sin añadir el zumbido genérico antiguo. Conserva su tono y su máximo de volumen durante la rampa.
- **Impactos elementales:** el proyectil ya no reproduce el impacto al nacer. Lo solicita al contactar o terminar su recorrido, con posición de contacto. Se cubren rebotes, perforaciones y el inicio del retorno; recoger el proyectil de vuelta o consumirlo en un cruce no produce un falso impacto.
- **Emisores simultáneos:** dos proyectiles distintos pueden reproducir el mismo impacto en el mismo instante. La protección contra duplicados sigue actuando sobre cada emisor.
- **Audio espacial:** los sonidos 3D lanzados a través de Sfx utilizan el bus del mundo y su oclusión. La salida de la flecha se coloca en la mano.
- **Protección mágica:** la burbuja y el bálsamo utilizan la rotura de burbuja; los eventos del escudo físico mantienen la madera aprobada.
- **Gólem:** tanto el cuerpo vulnerable como la coraza usan las dos variantes de impacto de piedra aprobadas. El intervalo entre los rótulos «Piedra» ya no silencia los golpes siguientes.
- **Opciones visuales:** desactivar Sensacion3D no elimina daño, voltereta, recarga o carga elemental. Los controles explícitos de silencio de audio siguen respetándose.

## Comprobación

Pruebas sin ventana con Godot 4.7.2:

| Prueba | Cobertura |
|---|---|
| `prueba_sfx_aprobados.gd` | 83 entradas, carga de los recursos y ocho combinaciones de selectores; 1.435 comprobaciones |
| `prueba_sfx_rutas_aprobadas.gd` | Jugadora, impactos y posición, retorno, burbuja, recogidas por calidad, carga y coraza del gólem |
| `prueba_sfx_validados.gd` | Compra y venta reales, clics, páginas y escritura bajo la carga |
| `prueba_sonidos_grabados.gd` | Recursos del catálogo, variantes instaladas y bucles |
| `prueba_sfx_carga_sostenida.gd` | Bucles de los cinco elementos, nivel/tono y parada al lanzar o cancelar |
| `prueba_sfx_vuelo.gd` | Seis vuelos, retardo, rebote y retirada del audio |
| `prueba_sfx_persistencia.gd` | Bucles de carga reutilizados para la persistencia |
| `prueba_sfx_finales.gd` | Seis finales y ausencia de finales al cerrar escenas |

**Resultado: las ocho pruebas terminan con cero fallos funcionales y sin errores de script.** Los registros están en [output/auditoria_sfx_integracion_2026-11-30](../output/auditoria_sfx_integracion_2026-11-30). Las pruebas de escena muestran avisos de recursos del renderizador headless al cerrar; se registran aparte de las comprobaciones funcionales de audio.

## Alcance

Esta revisión comprueba integración y recursos; no sustituye una escucha humana dentro de la mezcla final del juego. Los sonidos aprobados mantienen su función: los seis sonidos de salida acompañan a las flechas, los crepitares de fuego sirven para carga y fuego persistente y el flujo de agua de la referencia es ambiental. No se aplica una aprobación a eventos diferentes que siguen pendientes de escuchar.

Los respaldos antiguos permanecen para instalaciones sin las fuentes licenciadas. En esta máquina están presentes todos los archivos aprobados. Los archivos Sonniss continúan excluidos de la distribución del repositorio conforme a la política documentada en [audio/LICENCIAS.md](../audio/LICENCIAS.md).

No se ha creado un commit con esta revisión.
