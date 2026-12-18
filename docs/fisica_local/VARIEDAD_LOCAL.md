# Nuevas posibilidades para Magic Symbols

## Qué se comprobó

El lector local auditoria_variedad_local.py recorrió 15 049 paquetes de actor, dos paquetes comunes y el directorio Chemical del RomFS. Los [recuentos](variedad.json) agrupan por ruta y toman la primera definición encontrada. Solo se cuentan campos explícitos. Una omisión puede depender de herencia o valores por defecto. Los nombres de familias incluyen variantes y cápsulas. No se ha observado el código del motor ni su ejecución.

- De 144 rutas de material, una combina capacidad y velocidad de carga positivas. Esa ruta también declara conducción. Se cuentan todas las rutas encontradas, frente a las 143 resueltas desde los perfiles del [cruce anterior](QUIMICA_Y_CONTACTOS.md).
- De 18 rutas de control, nueve declaran consumo positivo, tres cero y seis lo omiten. El recuento no establece una conexión directa con el material anterior.
- De 64 rutas de elemento, seis declaran luz, dos aire cálido y una aire frío. Siete especifican cantidad de agua, distribuida en tres niveles. Cinco declaran alcance direccional.
- Hay siete valores explícitos de tiempo de ignición y cinco velocidades de combustión positivas distintas. No se asume una conversión de fotogramas a segundos.
- Los nombres de paquete incluyen 20 coincidencias de BalloonEnvelope, 18 de SwitchGear y siete de SpurGear. Sirven como pistas para explorar familias de mecanismos.

## Propuesta de diseño propio por orden de integración

| Sistema | Punto de partida | Decisión jugable | Prueba decisiva |
|---|---|---|---|
| Cristal acumulador | RedAmbiental.resolver_corriente y Taller | Conectar un cristal, cargarlo, retirarlo y elegir entre alimentar un ascensor o una bomba | Dos receptores comparten la reserva. Cerrar un bucle o rebobinar no multiplica la energía |
| Transmisión modular | Molino3D, poleas y juntas del Taller | Elegir velocidad o fuerza con ruedas de distinto tamaño. Un embrague cambia de carga | Un eje bloqueado detiene el tren sin generar energía. El molino recupera velocidad al desacoplar |
| Combustión gradual y caudal | EstadoMaterial y RedAmbiental._paso | Una bruma aplaza la ignición de una mecha. Un chorro la apaga y añade peso al tejido | Dosificar el mismo volumen en distintos pasos conserva la masa. Interrumpir el calentamiento retrasa la ignición |
| Aerostato de tela | AireCompartido, banco de viento y carga de plataformas | Calentar para subir, ventilar para bajar y aprovechar la corriente lateral. La lluvia añade lastre | Con la misma fuente, una cesta más pesada asciende menos. Al aterrizar se transfiere el movimiento una sola vez |
| Luz continua | PrismaPulso3D y vapor | Orientar un reflector sobre una bisagra para calentar una placa helada. Despejar la niebla con viento | La sombra corta la entrada de calor. Dos espejos enfrentados terminan por límite de rebotes y pérdidas |

## Primer escenario propuesto · El molino de las nubes

Entregar una cesta de semillas en una terraza alta. El primer tramo enseña a desviar agua al molino. El segundo permite elegir entre izar la cesta con reducción mecánica o cargar un cristal y transportarlo hasta el ascensor. Como ampliación, una tercera ruta aprovecha el aire caliente y una envoltura seca. Cada ruta debe poder completarse con las demás desconectadas. Una plataforma inferior recoge la cesta si cae.

Primera entrega sugerida con acumulador, molino y dos rutas. Mostrar nivel de carga, sentido de giro y atasco. Mantener la energía de manipulación del personaje separada de la reserva de las máquinas. Resolver componentes eléctricos por paso, aplicar un solo balance por componente y usar la reserva restante para limitar la entrega. Conservar el circuito binario actual en las salas anteriores.

Para integrar con el [rebobinado](REBOBINADO_PC2.md), registrar carga, giro, embrague y progreso del elevador en el mismo instante. Restaurar sin volver a generar energía. Añadir después combustible, temperatura de la envoltura y lastre. Verificar las ramas antes y después de desconectar un cristal a 30, 60 y 120 Hz en el segundo PC. Las fases 9 a 11 cuentan ya con un [laboratorio jugable](MOLINO_PC2.md). La óptica se amplió en [Las cámaras del alquimista](CAMARAS_PC2.md). La aerostática queda aplazada. Las pruebas corresponden al equipo de destino.

