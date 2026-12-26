# Dibuja planos en varios Blender a la vez y los junta. lanzar.ps1 -Glb <carpeta> -Salida <carpeta> [-Ancho 480] [-Muestras 16] [-Planos 1..8] [-Grupos 2]
param([string]$Glb,[string]$Salida,[int]$Ancho=480,[int]$Muestras=16,[int[]]$Planos=(1..8),[int]$Grupos=2,[int]$Tope=80)
$bl='C:\Program Files\Blender Foundation\Blender 5.2\blender.exe'; New-Item -ItemType Directory -Force $Salida | Out-Null
$env:PYTHONPATH=$PSScriptRoot
$ps=@(0..($Grupos-1) | % { $g=$_; $l=@($Planos | ? { ([array]::IndexOf($Planos,$_) % $Grupos) -eq $g }) -join ','; if($l){ Start-Process $bl -ArgumentList "--background --factory-startup --python-use-system-env --python `"$PSScriptRoot\laminas.py`" -- `"$($Glb.Replace('\','/'))`" `"$($Salida.Replace('\','/'))`" $Ancho $Muestras $l" -PassThru -WindowStyle Hidden -RedirectStandardOutput "$Salida\g$g.log" -RedirectStandardError "$Salida\g$g.err" } })
foreach($p in $ps){ if(-not $p.WaitForExit($Tope*1000)){ Stop-Process -Id $p.Id; 'tope' } }
Select-String "$Salida\g*.log" -Pattern '^(PLANO|OJOS)' | % Line
Select-String "$Salida\g*.err" -Pattern 'Error|line ' | Select-Object -Last 6 | % Line