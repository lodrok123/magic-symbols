# Canouro · usos de cada glifo en la sala de prueba PtCanouroJefe

> Puesto al día el 27/12/2026 contra el código y DECISIONES_VIGENTES.

**Esto no es el combate de la ruta.** La demo juega el Canouro en `CuevaCanouro` (`escenas/canouro_ruta.gd` sobre `canouro_encuentro.gd`), con el libro de quien juega y sus propias fases, que aquí no se describen. Este documento es de `PtCanouroJefe`, la sala de prueba anterior (fuera de la ruta desde el 24/12), con el kit `canouro_fuego`: fuego, tres páginas y cinco glifos (flecha, haz, muro, rebote y buscar). Código: `escenas/pt_canouro_jefe.gd`, `pt_canouro_jefe_fases.gd` y `pt_canouro_jefe_glifos.gd`.

## Regla de la caza

Las seis antorchas (cuatro en la arena y dos en los refugios), los motes y los tramos encendidos del rastro quitan el velo. En esta sala un golpe de fuego hace daño pero no quita el velo: solo la luz.

## Fase 1 (100 a 70 %) · La carrera

El Canouro fija 0,8 s con la cabeza gacha y corre recto hacia donde estaba la jugadora. Si falla, levanta polvo y tarda 1,2 s en recuperarse. Para atraerlo a una antorcha hay que colocarse al otro lado antes de que arranque.

- Flecha permite encender la antorcha desde lejos antes del cruce. Un mote en el punto de llegada también vale.
- Ante un Muro retrocede y se aparta de lado. Con un fuego entre los dos no arranca; si ya se lanzó, atraviesa las llamas y se quema.

## Fase 2 (70 a 35 %) · La luz

Además sofoca antorchas con la niebla (avisa antes), hace fintas y pone ojos falsos en la oscuridad.

**El ladrón de luz:** tras al menos dos carreras y una espera, elige una antorcha que vaya a durar el viaje y los 2 s de excavación. Se planta entre esta y la jugadora, escarba y la apaga. Un golpe que le quite más de medio punto de vida lo interrumpe y devuelve la luz.

- El Haz atraviesa enemigos: con animal y antorcha alineados, un tiro lo hiere y la vuelve a encender.

## El refugio

Si ha perdido un 15 % de vida y se queda sin velo, puede correr detrás de un saliente de roca y recuperarlo a oscuras. Flecha + Rebote desde la pared lateral enciende la antorcha del refugio: entonces no lo recupera, aguanta unos segundos y sale. Si la jugadora se acerca, la embiste.

## Fase 3 (35 a 0 %) · La última llama

Al entrar aúlla y apaga todas las antorchas. Encadena dos carreras y queda exhausto 2 s. Si cruza la luz se corta la cadena.

## La huida

Al perder el velo sale en zigzag para dejar la luz, y sigue sin velo 2,5 s fuera de ella. Flecha + Buscar lo sigue mientras no tiene velo; con velo, Buscar lo ignora. Un tiro manual adelantado también acierta.

## Prueba de juego

1. Ganar con Flecha y motes sin cambiar de página. Debe ser posible aunque más lento.
2. Repetir con Haz, Muro y Flecha + Buscar. Comprobar si cada cambio de página aporta una ventaja visible.
3. Probar Rebote desde ambos lados. Si nunca compensa frente a Haz, dejarlo como recurso opcional.
4. Probar sin sonido y con el jefe junto al borde de la cámara. Los avisos deben verse antes del daño.
