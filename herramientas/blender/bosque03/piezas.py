# Todas las piezas, por lámina.
import piezas_aserradero
import piezas_calzo
import piezas_carboneiros
import piezas_cerrojos
import piezas_gondemunde
import piezas_ruina

PIEZAS = {}
for m in (piezas_aserradero, piezas_calzo, piezas_carboneiros, piezas_gondemunde, piezas_ruina, piezas_cerrojos):
    PIEZAS.update(m.PIEZAS)
