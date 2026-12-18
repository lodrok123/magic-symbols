# El molino de las nubes · Fases 9, 10 y 11

Si ya tienes Rebobinado, extrae Actualizacion-Camaras-PC2.zip en la carpeta que contiene MagicSymbols y reemplaza los archivos de la copia de pruebas. Para instalación limpia usa MagicSymbols-Camaras-PC2.zip. Conserva los informes previos.

Abre LAB_MOLINO.cmd o W en INICIAR.cmd. El objetivo es subir la cesta de semillas cinco metros. El panel 2D se controla con el teclado. Verde indica controles activos. La pista inferior explica qué impide avanzar.

## Dos recorridos completos

1. **Mecánico.** Activa la lluvia con 4 y el horno con H. Espera a que se consuma la mecha y apaga el horno. Acopla con E y abre el agua con A. Comprueba el atasco en directa. Pulsa G para reducir a 3:1. Observa el ascenso. F frena y X bloquea el eje. Vuelve a pulsar la misma tecla para liberar. La entrega debe completarse con el cristal vacío si acoplas antes de abrir el agua.
2. **Eléctrico.** Reinicia con R. Pulsa 2 para mojar la cuerda, H para calentar la mecha y V para generar con viento. Apaga H al consumirse la mecha. Espera a tener 100 unidades. Pulsa T una vez para llevar el cristal en la mano y otra para instalarlo en los receptores. Pulsa M para elevar la cesta. El molino debe permanecer inmóvil. T vuelve a conectar el cristal al generador.
3. **Sobrecarga.** Repite el segundo recorrido. Antes de activar M, añade lastre con L y activa la bomba con B. Comprueba el corte. Quita el lastre y desconecta B, pulsa D para rearmar. Si agotas la reserva, vuelve al generador con T. La cesta conserva la altura gracias al trinquete.
4. **Incendio.** Reinicia y deja H activo sin agua. La mecha arde primero. Observa cómo disminuye la carga admisible del cable. Retroceso abre la revisión, coma y punto recorren el historial en saltos de medio segundo. Esc cancela e Intro confirma. Vuelve a antes de la rotura y usa 2. La bruma (1) aporta 0,12 dosis, el chorro (2) aporta 0,55 y la inmersión (3) aporta 1. La lluvia (4) aporta 0,20 dosis por segundo. El agua enfría pero no repone combustible.
5. **Transmisiones.** C alterna engranajes, correa y cadena. Observa el sentido de giro de la salida y compara la misma carga con L. La correa puede atascarse con lastre y reducción donde la cadena aún arranca. Prueba a retirar el lastre y a desacoplar con E.

## Modelo y alcance

- [Fase 9 y 10](../../objetos/mecanismos/molino_nubes.gd). El cristal admite 100 unidades y recibe hasta 18 por segundo. El generador eólico aporta 9 y el hidráulico depende de la velocidad angular con embrague abierto. Los receptores comparten una reserva y reciben la misma fracción de su demanda. Por encima de 24 unidades por segundo el corte queda retenido. El motor pide 0,55 por kg y la bomba 6. El motor solo opera con el eje mecánico desacoplado. Comprobar que la generación acumulada coincide con la reserva más el gasto.
- El volante integra par, resistencia de la carga reflejada y rozamiento. Los engranajes invierten el giro, correa y cadena lo conservan y entregan el 80 % y 95 % del par respectivamente. La reducción divide el avance y el esfuerzo reflejado entre tres. El torno recoge en ambos sentidos mediante un trinquete idealizado. Son parámetros de juego con un eje y dos receptores fijos. El cristal se transporta por posiciones discretas.
- [Fase 11](../../nucleo/materiales/combustion_gradual.gd). Usa EstadoMaterial para madera y tela. La exposición avanza a partir de 145 °C por debajo del 5 % de humedad. La mecha encendida añade calor a la cuerda. El agua absorbida se separa de la evaporada y drenada. La rotura bajo carga se registra aparte del agotamiento del combustible.
- [Sala y controles](../../laboratorios/molino_nubes.gd). El modelo integra a 120 pasos internos por segundo. Conserva hasta 241 muestras a 30 Hz, con ocho segundos de historia más el presente de cancelación. Incluye reservas, gastos, ángulos, interruptores, llama, humedad, resistencia derivada y victoria. La revisión suspende el modelo. Confirmar descarta el futuro.
- Laboratorio independiente basado en la [investigación local](VARIEDAD_LOCAL.md). La simulación se limita a este mecanismo y no modifica las salas anteriores ni añade piezas al Taller 3D.

## Validación pendiente en el segundo PC

PROBAR_MOLINO.cmd o Y ejecuta el modo molino a 30, 60 y 120 Hz. Se esperan tres procesos y 108 filas. PROBAR_TODO.cmd incluye el molino en las posiciones 61–63 de completo_camaras, con 1163 filas totales. Las frecuencias prueban la acumulación de pasos del modelo.

| Casos | Comprobaciones |
|---|---|
| N01–N11 | Fuentes, saturación, transporte, bomba, reparto, corte, agotamiento y balance |
| N12–N21 | Inercia, freno, cerrojo, par, reducción, bloqueo, transmisiones y lastre |
| N22–N30 | Ignición, consumo, calor residual, propagación, extinción, agua, lluvia y rotura |
| N31–N36 | Ventana temporal, dos soluciones, pausa, cancelación y rama nueva |

Devuelve el ZIP de Resultados. Añade capturas de las dos entregas y del corte, resolución y secuencia de teclas si hay fallos. Las pruebas sin ventana llaman a los controles de la sala y no comprueban legibilidad ni teclado físico. Consulta el [plan general](PLAN_PC2.md).

