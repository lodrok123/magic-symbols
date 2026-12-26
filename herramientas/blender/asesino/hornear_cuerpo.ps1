# Hornea lo pendiente del cuerpo, en tandas de ~1 min y de UNA en una (suelta el turno de Blender entre tandas).
#   herramientas\blender\asesino\hornear_cuerpo.ps1                      todo lo pendiente y compone
#   ... -Parte torso                                                     solo los grupos de esa parte (sin componer)
#   ... -Borrador                                                        prueba rápida a cuarta resolución
#   ... -Componer / -Comparar                                            solo ese paso
param([ValidateSet("", "piernas", "torso", "cabeza", "gorro")][string]$Parte = "",
      [switch]$Borrador, [switch]$Componer, [switch]$Comparar)
$aqui = Split-Path -Parent $MyInvocation.MyCommand.Path
$extra = ""
if ($Borrador) { $extra = " borrador" }
function Invoke-Horneado([string]$a) {
    powershell -ExecutionPolicy Bypass -File (Join-Path $aqui "lanzar.ps1") (Join-Path $aqui "hornear_cuerpo.py") -Argumentos "$a$extra" `
        -Filtro "^(PLAN|MECHONES|PENDIENTES|FUENTE|MANIFIESTO|GRUPO|HORNEADO|MEMORIA|CACHE|AVISO|ATLAS|MALLA|TOTAL|GLB|BLEND|COMPARA)|Error" -Ultimas 300
}
$inicio = Get-Date
if (-not $Componer -and -not $Comparar) {
    $lineas = @(Invoke-Horneado "plan $Parte")
    $lineas
    foreach ($l in ($lineas | Where-Object { $_ -match "^PLAN " })) {
        $t = Get-Date
        Invoke-Horneado ("grupos " + ($l -split " ")[2])
        "TANDA {0:N0} s" -f ((Get-Date) - $t).TotalSeconds
    }
}
if ($Componer -or (-not $Parte -and -not $Comparar)) { Invoke-Horneado "componer" }
if ($Comparar) { Invoke-Horneado "comparar"; Invoke-Horneado "comparar cuerpo,torso,cabeza juego" }
"TOTAL_S {0:N0}" -f ((Get-Date) - $inicio).TotalSeconds
