# Exporta de Unreal las CAPAS DE TERRENO de los packs «Pure Nature» de BK (2/12/2026): las texturas de LandscapeLayers (hierba, musgo, barro…)
# y la receta de cada MI_Landscape. Es el suelo que en Unreal alimenta el RVT (el color del terreno que toma la hierba).
#   "E:\UE_5.8\Engine\Binaries\Win64\UnrealEditor-Cmd.exe" "E:\ue_proyectos\StylescapeRuins\StylescapeRuins501.uproject" -run=pythonscript -script="E:\magic-symbols\tools\ue_exportar_suelo_landscape.py" -unattended -nop4 -nosplash -NullRHI
# Deja en E:\ue_proyectos\Landscape_export: texturas/*.tga|png e informe.json (ver tools/ue_exportar_comun.py).
# Además vuelca el grafo de MM_BK_Landscape en docs/fab_ue/grafos (tools/ue_volcar_grafo_material.py).
# Después: python tools/preparar_suelo_landscape.py
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import unreal
from ue_exportar_comun import Exportador

SALIDA = r"E:\ue_proyectos\Landscape_export"

reg = unreal.AssetRegistryHelpers.get_asset_registry()
packs = sorted(p for p in reg.get_sub_paths("/Game", False) if p.startswith("/Game/PureNature_"))
ex = Exportador(SALIDA)
capas = {}
for pack in packs:
    for d in reg.get_assets_by_path(pack, recursive=True):
        ruta = str(d.package_name)
        clase = str(d.asset_class_path.asset_name)
        nombre = ruta.split("/")[-1]
        try:
            if clase == "Texture2D" and "/LandscapeLayers/" in ruta:
                capas.setdefault(pack, []).append(ex.textura(unreal.load_asset(ruta)))
            elif clase in ("MaterialInstanceConstant", "Material") and nombre in ("MI_Landscape", "MM_BK_Landscape"):
                ex.material(unreal.load_asset(ruta))
        except Exception as e:
            ex.informe["errores"].append(ruta + ": " + str(e))
ex.informe["capas"] = capas
ex.guardar()
i = ex.informe
unreal.log("EXPORT_LANDSCAPE_FIN capas=%s materiales=%d texturas=%d errores=%d" % ({k: len(v) for k, v in capas.items()}, len(i["materiales"]), len(i["texturas"]), len(i["errores"])))

import ue_volcar_grafo_material  # noqa: E402  (vuelca los grafos, MM_BK_Landscape incluido)
