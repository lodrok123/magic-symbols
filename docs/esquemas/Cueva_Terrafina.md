# Cueva de Terra Fina: esquema de lo construido

Fuente: la receta guardada en la cabecera de `mundo/datos_nivel/mapas/Cueva_Terrafina.txt` y sus piezas. Escena: `escenas/CuevaTerraFina.tscn`.
Línea continua: paso libre. Flecha gruesa: se abre al resolver la sala de la que sale.

```mermaid
flowchart TD
    boca([boca: Inicio]) --- pas1[pas1: pasillo]
    pas1 --- p1[p1: La vía de la vagoneta]
    p1 --- r1[r1: La vagoneta contra el muro<br/>premio: oro y poción]
    p1 ==>|puerta_1| galeria[galeria: 3 gatopedros]
    galeria --- r3[r3: El muro que suena hueco<br/>premio: hoja de grimorio]
    galeria --- p2[p2: El relé de braseros]
    p2 --- r2[r2: Tres braseros<br/>premio: savia y oro]
    p2 ==>|puerta_2| pas2[pas2: pasillo]
    pas2 --- p3[p3: Dos braseros que abren]
    p3 --- r4[r4: Las dos piedras<br/>premio: cofre pequeño]
    p3 ==>|puerta_3| pas3[pas3: pasillo]
    pas3 --- p4[p4: El cristal dormido]
    p4 ==>|puerta_4| linea[linea: El cofre de la línea<br/>glifo haz]
    linea --- fin[fin: Sala de la salida<br/>1 gatopedro]
    fin --- salida([salida: a BosqueProto01])
```

## Con qué entra la jugadora (`nucleo/niveles.gd`, `HECHIZOS_RUTA`)

Sellos: fuego, agua, tierra. Glifos: flecha, haz, muro, raido, suelo.

## Por decidir

- El cofre de la línea da `haz`, pero según la tabla de la ruta ya se entra con él.

## Ideas y cambios (escribe aquí)

-
