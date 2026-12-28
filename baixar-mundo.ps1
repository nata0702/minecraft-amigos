. "$PSScriptRoot\comum.ps1"
if (-not (Test-Path "$MC\mods")) { Pare "Não achei a pasta de mods em $MC. Instale o jogo e os mods primeiro." }
Confere-Fechado; Prepara-GitHub
$v = @(Versoes); if ($v.Count -eq 0) { Pare 'Ainda não há nenhum mundo no GitHub.' }
$tag = $v[0].tag_name; $minha = ''; if (Test-Path $Marca) { $minha = (Get-Content $Marca -Raw).Trim() }
if ((Test-Path "$Save\level.dat") -and $minha -eq $tag) {
  Write-Host "Você já tem a versão mais nova ($tag)." -ForegroundColor Green
  Write-Host 'Se jogou depois dela, baixar de novo volta o mundo para antes disso.' -ForegroundColor Yellow
  if ((Read-Host 'Para baixar mesmo assim, digite BAIXAR') -cne 'BAIXAR') { exit 0 }
}
$dir = Join-Path $MC ("baixando-" + $tag); if (Test-Path $dir) { Remove-Item $dir -Recurse -Force }
New-Item -ItemType Directory $dir | Out-Null
try {
  Write-Host ("Baixando {0} ({1} MB)..." -f $tag, [int]($v[0].assets[0].size / 1MB))
  & $GH release download $tag -R $Repo -p mundo.zip -D $dir
  if ($LASTEXITCODE -ne 0) { Pare 'O download falhou. Nada mudou no seu PC.' }
  $h = (Get-FileHash "$dir\mundo.zip" -Algorithm SHA256).Hash.ToLower()
  if ($v[0].body -notmatch $h) { Pare 'O arquivo veio com defeito. Nada mudou no seu PC. Tente de novo.' }
  [void][Pacote]::Extrai("$dir\mundo.zip", "$dir\x")
  if (-not (Test-Path "$dir\x\mundo\level.dat")) { Pare 'O arquivo veio incompleto. Nada mudou no seu PC.' }
  Confere-Fechado
  $bk = Join-Path $MC ('backups\' + (Get-Date -Format 'yyyy-MM-dd_HH-mm-ss') + '-antes-de-baixar'); New-Item -ItemType Directory -Force $bk | Out-Null
  if (Test-Path "$MC\config") { Copy-Item "$MC\config" "$bk\config" -Recurse }
  New-Item -ItemType Directory -Force "$MC\saves", "$MC\config" | Out-Null
  if (Test-Path $Save) { Move-Item $Save "$bk\mundo" }
  Move-Item "$dir\x\mundo" $Save
  Copy-Item "$dir\x\config\*" "$MC\config" -Recurse -Force
  Set-Content $Marca $tag -Encoding ascii
  Write-Host "PRONTO! Pode abrir o jogo e hospedar. O mundo antigo ficou em $bk" -ForegroundColor Green
} finally { Remove-Item $dir -Recurse -Force }
