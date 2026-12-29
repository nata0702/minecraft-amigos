$ErrorActionPreference = 'Stop'
if ($env:MC_TESTE) { $MC = $env:MC_TESTE } else { $MC = Join-Path $env:APPDATA '.minecraft' }
function Pare($m) { Write-Host ''; Write-Host $m -ForegroundColor Red; exit 1 }
$utf8 = New-Object Text.UTF8Encoding $false
$cfgs = @('minimap', 'world-map' | ForEach-Object { Join-Path $MC "config\xaero\$_\client.cfg" })
foreach ($c in $cfgs) { if (-not (Test-Path -LiteralPath $c)) { Pare "Não achei $c. Abra o Minecraft com os mods uma vez, feche e tente de novo." } }
# Com o jogo aberto, ele gravaria a opcao antiga por cima.
if (-not $env:MC_TESTE -and (Get-Process java, javaw -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle -like 'Minecraft*' })) { Pare 'O Minecraft está aberto. Feche o jogo e tente de novo.' }
$linha = '(?m)^(differentiate_by_server_address\s*=\s*)true'
$texto = @{}; foreach ($c in $cfgs) { $texto[$c] = [IO.File]::ReadAllText($c); if ($texto[$c] -notmatch 'differentiate_by_server_address') { Pare "O mapa está numa versão diferente da nossa. Baixe o modsV1.zip de novo." } }
if (-not ($cfgs | Where-Object { $texto[$_] -match $linha })) { Write-Host 'PRONTO! O mapa deste PC já estava arrumado.' -ForegroundColor Green; exit 0 }

$X = Join-Path $MC 'xaero'; $dir = Join-Path $MC ('backups\' + (Get-Date -Format 'yyyy-MM-dd_HH-mm-ss') + '-antes-mapa')
New-Item -ItemType Directory -Force $dir | Out-Null
Copy-Item -LiteralPath (Join-Path $MC 'config\xaero') (Join-Path $dir 'config-xaero') -Recurse
if (Test-Path -LiteralPath "$X\minimap") { Copy-Item -LiteralPath "$X\minimap" (Join-Path $dir 'xaero-minimap') -Recurse }

# Pastas dos links antigos da LAN, da mais nova para a mais velha.
function Antigas($tipo) {
  if (-not (Test-Path -LiteralPath "$X\$tipo")) { return }
  Get-ChildItem -LiteralPath "$X\$tipo" -Directory | Where-Object { $_.Name -like 'Multiplayer_*e4mc.link' } | Sort-Object -Descending {
    $f = Get-ChildItem -LiteralPath $_.FullName -Recurse -File | Sort-Object LastWriteTime | Select-Object -Last 1
    if ($f) { $f.LastWriteTime } else { $_.LastWriteTime } }
}
function Junta($de, $para) {
  $a = [IO.File]::ReadAllLines($para); $sets = New-Object Collections.Generic.List[string]; $pontos = New-Object Collections.Generic.List[string]
  $resto = New-Object Collections.Generic.List[string]; $vistos = @{}
  foreach ($l in @($a) + @([IO.File]::ReadAllLines($de) | Where-Object { $_ -match '^(sets|waypoint):' })) {
    if ($l.StartsWith('sets:')) { foreach ($s in $l.Substring(5).Split(':')) { if (-not $sets.Contains($s)) { $sets.Add($s) } } }
    elseif ($l.StartsWith('waypoint:')) { $p = $l.Split(':'); $k = ($p[1], $p[3], $p[4], $p[5], $p[9]) -join ':'; if (-not $vistos.ContainsKey($k)) { $vistos[$k] = 1; $pontos.Add($l) } }
    else { $resto.Add($l) }
  }
  $fim = @(); if ($sets.Count) { $fim += 'sets:' + ($sets -join ':') }
  [IO.File]::WriteAllLines($para, [string[]]($fim + $resto + $pontos), $utf8)
}
foreach ($tipo in 'minimap', 'world-map') {
  $novo = "$X\$tipo\Multiplayer_Any Address"
  foreach ($v in @(Antigas $tipo)) {
    foreach ($f in Get-ChildItem -LiteralPath $v.FullName -Recurse -File) {
      $r = $f.FullName.Substring($v.FullName.Length + 1)
      if ($f.Name -eq '.lock' -or $r -match '(^|\\)cache[^\\]*\\') { continue }
      $d = Join-Path $novo $r
      if (-not (Test-Path -LiteralPath $d)) { [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($d)) | Out-Null; [IO.File]::Copy($f.FullName, $d) }
      elseif ($tipo -eq 'minimap' -and $f.Name -ne 'config.txt' -and $f.Extension -eq '.txt') { Junta $f.FullName $d }
    }
  }
}
# So muda a opcao depois de juntar tudo: se algo falhar antes, da para rodar de novo.
foreach ($c in $cfgs) { [IO.File]::WriteAllText($c, [regex]::Replace($texto[$c], $linha, '${1}false'), $utf8) }
$n = 0; if (Test-Path -LiteralPath "$X\minimap\Multiplayer_Any Address") { Get-ChildItem -LiteralPath "$X\minimap\Multiplayer_Any Address" -Recurse -Filter *.txt | ForEach-Object { $n += @([IO.File]::ReadAllLines($_.FullName) -match '^waypoint:').Count } }
Write-Host "PRONTO! Os pontos do mapa não somem mais quando o link mudar. Pontos recuperados: $n" -ForegroundColor Green
Write-Host "Uma cópia de como estava ficou em $dir"
