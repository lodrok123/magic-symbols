# Las cámaras del alquimista · Fases 12, 13 y 14

Para actualizar desde Molino, extrae Molino-a-Camaras-PC2.zip en la carpeta que contiene MagicSymbols. Para una copia más antigua de PruebasFisica usa Actualizacion-Camaras-PC2.zip. Reemplaza los archivos coincidentes en la copia de pruebas y conserva Resultados. Para una instalación nueva usa MagicSymbols-Camaras-PC2.zip.

## Primera partida

Ejecuta LAB_CAMARAS.cmd o X en INICIAR.cmd. Muévete con flechas o WASD. Los controles de cada mecanismo actúan a distancia. F1 alterna una pista explícita. R dentro del juego reinicia solo la sala actual. Las cinco luces ante el arco indican el progreso. Mantén el objetivo medio segundo y camina hacia el norte por el centro. La reja queda abierta incluso si luego desactivas el mecanismo. Al cruzar la quinta puerta, Intro inicia una partida nueva. El progreso solo dura durante la sesión.

### 1 · Galería de espejos

Q y E giran los espejos. T desplaza el segundo por su carril. El prisma reparte la luz entre el sol y la lente que calienta el hielo. Z tapa el rayo auxiliar que ilumina la luna. Prueba Q, E, T y espera el deshielo. La puerta debe seguir cerrada hasta pulsar Z. Quédate en el rayo izquierdo durante un segundo para comprobar que el vigía te devuelve a la entrada. En sombra baja la alerta.

### 2 · Sala de superficies

O lubrica la rampa. Sin freno la caja pasa de largo. X repone la caja y limpia la pista. B añade barro y frena. J coloca o retira resina en la placa. Usa J antes de O para capturar la caja. Un pulso de fuego (3) debilita la resina y el segundo la quita. Otra solución es deslizar con O y usar agua (1) y hielo (2) cuando la caja esté sobre la placa. El hielo sobre seco reduce el rozamiento. Sobre una caja mojada la fija al soporte hasta aplicar fuego.

### 3 · Cámara hidráulica

Prueba primero 1 para encender la bomba y V para conectar el pistón. La fuga naranja descarga el circuito. Reinicia con R, sella con 2 y activa 1 y V. C desvía parte de la presión al riego. Con agua líquida y ambas ramas abiertas el pistón no alcanza el umbral. H calienta el agua sin romper el sello. El fuego directo (3) también funde el tapón. Si se agota el agua, R recupera el depósito.

### 4 · Invernadero abandonado

La óptica empieza alineada. Pulsa 2, 1 y C para regar. La planta seguirá detenida mientras el vapor impida el deshielo. Despeja con viento (4) y espera a que florezca. La caldera activa puede volver a empañar la lente. Apágala con H antes de despejar.

### 5 · El corazón de la cámara

Elige dos sellos simultáneos. Antes de cruzar puedes repetir con R para comparar las tres rutas.

| Ruta | Secuencia desde el estado inicial |
|---|---|
| Luz y peso | Q, E, T, Z, J, O |
| Luz y presión | Q, E, T, Z, 2, 1, V |
| Peso y presión | 2, 1, V, J, O |

Las runas actúan sobre todos los sistemas presentes. Por ejemplo, mojar la caja también conmuta la bomba. Al sellar la fuga con hielo, una caja ya mojada se queda pegada. X repone solo la rampa.

## Implementación y límites

- [Óptica](../../objetos/mecanismos/optica_alquimista.gd). Trazado continuo sobre una cuadrícula XZ con direcciones cardinales. Cada reflexión conserva el 92 % de la intensidad. El prisma entrega el 45 % a cada salida. La niebla atenúa el tramo previo al prisma. El receptor solar exige más de 0,26 y el lunar menos de 0,05. Se limita la traza a 64 segmentos y se descartan estados de posición y dirección repetidos. El vigía usa la distancia a los segmentos iluminados.
- [Superficies](../../objetos/mecanismos/rampa_alquimista.gd). Integración sobre un eje con los coeficientes del catálogo de materiales, fricción estática y dinámica y modificadores de aceite, barro y hielo. La resina compara velocidad de cruce y adherencia restante. La placa exige velocidad inferior a 0,05 y distancia al centro inferior a 0,6.
- [Hidráulica](../../objetos/mecanismos/presion_alquimista.gd). Circuito de juego con 12 unidades de agua. La presión equivale al líquido de la cámara más el doble del vapor. Las ramas abiertas se reparten la presión y el pistón requiere al menos 3. El volumen desplazado por el avance retorna al depósito. La suma de reserva, cámara, vapor, riego y fuga se conserva. El vapor visible representa opacidad y no se suma de nuevo al balance.
- [Partida](../../laboratorios/alquimista/partida.gd) y [vista 3D](../../laboratorios/alquimista/sala.gd). Escena independiente. El movimiento se limita al recinto y la salida se valida por posición. Los mecanismos se representan con geometría 3D y un modelo lógico, sin colisión libre entre el personaje y los decorados. Usa recursos de runa existentes y pasos internos de 1/120 s. El catálogo de salas de la campaña queda intacto.

## Pruebas en el segundo PC

PROBAR_CAMARAS.cmd o R en el menú ejecuta el modo camaras. Se esperan tres procesos a 30, 60 y 120 Hz con 120 mediciones. PROBAR_TODO.cmd incluye las cámaras como procesos 64–66 de completo_camaras. El total esperado es de 66 procesos y 1163 mediciones. Consulta el [plan general](PLAN_PC2.md).

| Casos | Comprobaciones |
|---|---|
| D01–D09 | Reja, alineación, reparto de luz, deshielo, sombra y vigía |
| D10–D18 | Fricción, frenado, captura, calor y unión helada |
| D19–D27 | Fuga, conservación, válvulas, pistón, vapor y condensación |
| D28–D30 | Crecimiento y condiciones que lo impiden |
| D31–D33 | Un sello insuficiente y dos combinaciones finales |
| D34–D40 | Recorrido de las cinco salas, tercera combinación, victoria y reinicio |

Los ensayos instancian la escena y ejercitan la lógica y la actualización visual. Verifica a mano el teclado, la legibilidad, la visibilidad de los haces y la salida de cada sala. Devuelve el ZIP de Resultados con la resolución, las teclas y capturas si hay incidencias. La ejecución en Godot está pendiente del segundo PC.

