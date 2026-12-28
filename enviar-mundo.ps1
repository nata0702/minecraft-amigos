. "$PSScriptRoot\comum.ps1"
if (-not (Test-Path "$Save\level.dat")) { Pare "Não achei o mundo em $Save" }
Confere-Fechado; Prepara-GitHub
$v = @(Versoes); $minha = ''; if (Test-Path $Marca) { $minha = (Get-Content $Marca -Raw).Trim() }
if ($v.Count -gt 0 -and $v[0].tag_name -ne $minha) {
  Write-Host "ATENÇÃO: no GitHub há um mundo ($($v[0].tag_name)) que você não baixou neste PC." -ForegroundColor Yellow
  Write-Host 'Se alguém jogou depois de você, enviar agora faz o progresso dessa pessoa deixar de valer.' -ForegroundColor Yellow
  if ((Read-Host 'Para enviar mesmo assim, digite ENVIAR') -cne 'ENVIAR') { Pare 'Nada foi enviado.' }
}
$tag = 'mundo-' + [DateTime]::UtcNow.ToString('yyyyMMdd-HHmmss')
$dir = Join-Path $env:TEMP $tag; New-Item -ItemType Directory $dir | Out-Null; $zip = Join-Path $dir 'mundo.zip'
try {
  Write-Host 'Juntando o mundo...'
  $n = [Pacote]::Cria($Save, (Join-Path $MC 'config'), $zip)
  $h = (Get-FileHash $zip -Algorithm SHA256).Hash.ToLower()
  Write-Host ("Enviando {0} MB. Pode demorar, não feche esta janela..." -f [int]((Get-Item $zip).Length / 1MB))
  $ErrorActionPreference = 'Continue'
  # Rascunho primeiro: se a internet cair no meio, ninguem baixa um mundo pela metade.
  & $GH release create $tag $zip -R $Repo --draft --title $tag --notes "Mundo e configuracoes. $n arquivos. SHA-256: $h"
  if ($LASTEXITCODE -ne 0) { Pare 'O envio falhou. O mundo no seu PC está intacto. Tente de novo.' }
  & $GH release edit $tag -R $Repo --draft=false --latest=false | Out-Null
  if ($LASTEXITCODE -ne 0) { Pare 'O envio não terminou. Tente de novo.' }
  $ErrorActionPreference = 'Stop'
  Set-Content $Marca $tag -Encoding ascii
  Write-Host "PRONTO! Mundo enviado: $tag" -ForegroundColor Green
} finally { Remove-Item $dir -Recurse -Force }
