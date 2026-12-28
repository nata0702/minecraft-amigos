$ErrorActionPreference = 'Stop'
if ($env:MC_TESTE) { $MC = $env:MC_TESTE } else { $MC = Join-Path $env:APPDATA '.minecraft' }
$Op = Join-Path $MC 'options.txt'
function Pare($m) { Write-Host ''; Write-Host $m -ForegroundColor Red; exit 1 }
if (-not (Test-Path $Op)) { Pare "Não achei $Op. Abra o Minecraft uma vez e feche, depois tente de novo." }
# Com o jogo aberto, ele gravaria as teclas antigas por cima.
if (-not $env:MC_TESTE -and (Get-Process java, javaw -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle -like 'Minecraft*' })) { Pare 'O Minecraft está aberto. Feche o jogo e tente de novo.' }
$novas = [ordered]@{}; $normal = @{}
foreach ($l in [IO.File]::ReadAllLines((Join-Path $PSScriptRoot 'teclas.txt'))) {
  if ($l -match '^normal (key_[^:]+):(.+)$') { $normal[$matches[1]] = $matches[2] }
  elseif ($l -match '^(key_[^:]+):(.+)$') { $novas[$matches[1]] = $matches[2] }
}
if ($novas.Count -eq 0) { Pare 'O arquivo teclas.txt está vazio ou estragado. Baixe de novo do GitHub.' }
$dir = Join-Path $MC ('backups\' + (Get-Date -Format 'yyyy-MM-dd_HH-mm-ss') + '-antes-teclas')
New-Item -ItemType Directory -Force $dir | Out-Null; Copy-Item $Op $dir
$saida = New-Object Collections.Generic.List[string]; $vistas = @{}; $mudou = 0; $avisos = @()
foreach ($l in [IO.File]::ReadAllLines($Op)) {
  if ($l -match '^(key_[^:]+):(.+)$') {
    $k = $matches[1]; $v = $matches[2]
    if ($novas.Contains($k)) { $vistas[$k] = 1; if ($v -ne $novas[$k]) { $mudou++ }; $l = "${k}:$($novas[$k])" }
    elseif ($normal.ContainsKey($k) -and $v -ne $normal[$k] -and $v -ne 'key.keyboard.unknown' -and $novas.Values -contains $v) { $avisos += "$k ($v)" }
  }
  $saida.Add($l)
}
foreach ($k in $novas.Keys) { if (-not $vistas.ContainsKey($k)) { $saida.Add("${k}:$($novas[$k])"); $mudou++ } }
[IO.File]::WriteAllLines($Op, $saida, (New-Object Text.UTF8Encoding $false))
Write-Host "PRONTO! $mudou teclas ajustadas." -ForegroundColor Green
Write-Host "As antigas ficaram guardadas em $dir"
if ($avisos) { Write-Host 'Você trocou estas teclas do Minecraft e elas batem com as de algum mod. Veja nos Controles:' -ForegroundColor Yellow; $avisos | ForEach-Object { Write-Host "  $_" } }
