# Efectos del chamán (naturaleza) y del druida (veneno): referencias y rehecho en Blender

27/12/2026. Pablo: «Revisa el VFX de ambos y depura con blender ambos conceptos para que no tengan aspecto placeholder, busca referencias de VFX estilizados para naturaleza y veneno.»

Las láminas (`lamina_chaman.png`, `lamina_druida.png`, `lamina_seta.png`) siguen mandando en silueta y color. Las referencias de fuera dicen cómo dar acabado; no se copia ninguna.

## Referencias

| Referencia | Qué se toma |
|---|---|
| [Guía de VFX de League of Legends](https://nexus.leagueoflegends.com/wp-content/uploads/2017/10/VFX_Styleguide_final_public_hidpjqwx7lqyx0pjj3ss.pdf), resumida en [VFX Apprentice](https://www.vfxapprentice.com/blog/10-league-of-legends-vfx-design-tips) | Un elemento principal nítido y contrastado; el resto, más oscuro, pequeño y breve. Nada de blanco ni negro puros. Formas dibujadas que mezclan canto duro y blando. |
| [Proyectil de veneno de Kamen](https://kamentechart.artstation.com/projects/n0WlE9) | Mallas con UV y color de vértice propios: cabeza grumosa, jirones que se rasgan hacia atrás y **huecos oscuros entre ellos**. |
| [Estado de veneno de Theo Droulez](https://realtimevfx.com/t/theo-droulez-sketch-25-dot-done/9841) | Volumen oscuro abajo y trazos claros encima; el suelo manchado con bordes en punta, no un disco. |
| [Poison VFX de Binbun](https://binbun3d.itch.io/poison-vfx) (Godot) | Lima con morado como color de sombra; charcos con el borde roto y burbujas que revientan. |
| [Humo de Spellbreak](https://www.artstation.com/artwork/OmqdKg) y [cómo se intenta repetir](https://realtimevfx.com/t/how-to-create-stylized-smoke-spellbreak-inspired/21571) | Humo de masas grandes con luz propia, que se deshace por erosión del borde y no por transparencia. |
| [Nature Magic de Mythforge](https://forums.unrealengine.com/t/mythforge-games-nature-magic-vfx/2855801) | La magia de naturaleza **crece del suelo**, de la raíz a la punta, y se marchita al irse: brotes, zarcillos, flores a los pies del curado. |
| [Cura de Guilherme Coelho](https://guilmeer-gcb.artstation.com/projects/blDYea) | Dos anillos que giran distinto y contorno encendido en el objetivo. |

## Qué delata lo provisional

| Efecto | Hoy | Pasa a ser |
|---|---|---|
| Gas del impacto | Bolas verdes borrosas, sin luz ni sombra | Masas de humo modeladas, con luz lima, medio verde y sombra morada; se deshacen por erosión |
| Área de la nube | Disco verde plano que tapa el suelo | Mancha de bordes en punta con vetas; el suelo se ve |
| Charco y salpicadura | Estrella plana y lenguas de plastilina | Corona de líquido modelada, con labio, gotas que se estiran y grosor |
| Seta | Semiesfera lisa con bolas pegadas | Sombrero irregular y arrugado, verrugas que nacen de la carne, láminas, anillo y pie con tierra |
| Bola | Canica verde con una raya detrás | Vaina de esporas grumosa con jirones rasgados |
| Dardo | Icono de flecha | Espina retorcida con púas, que gotea, y jirones |
| Aviso | Anillos de compás | Los mismos anillos a trazo, con grosor vivo y puntas |
| Llama del orbe | Cuatro lenguas planas | Llama modelada, con hueco oscuro y volutas |
| Sello | Línea de compás | La misma forma, a trazo, de la que brotan helechos y zarcillos al clavar |
| Hojas | Rombo plano de un verde | Tres hojas modeladas con nervio, curva y dos tonos |
| Escudo | Canica de cristal | Burbuja más fina abrazada por zarcillos que trepan, con hojas grandes |
| Cura | Cruces y rayas rectas | Cruces con volumen, brotes que crecen a los pies y volutas |
| Polvo | Círculos borrosos | Bocanadas modeladas |

## Paleta

- **Naturaleza:** esmeralda y verde hoja, luz crema-dorada, sombra verde azulada. Formas curvas que crecen.
- **Veneno:** lima ácido, medio verde oliva, sombra **ciruela** (la del sombrero de la seta). Formas grumosas y en punta que gotean.

Así, dos magias verdes se distinguen por el color de la sombra y por la forma.
