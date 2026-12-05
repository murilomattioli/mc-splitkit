# MC SplitKit - instalador
# Coloca Fabric API, YACL e Controlify na pasta de mods do Minecraft (TLauncher ou launcher oficial)
# e ajusta o jogo para não pausar quando a janela perde o foco. Não mexe em contas nem no launcher.
param([string]$PastaMinecraft)
. (Join-Path $PSScriptRoot 'tools\common.ps1')

$mc = if ($PastaMinecraft) { $PastaMinecraft } else { Get-PastaMinecraft }
if (-not (Test-Path $mc)) { throw "Pasta do Minecraft não encontrada: $mc" }
Write-Host "Pasta do jogo: $mc"

$pastaMods = Join-Path $mc 'mods'
New-Item -ItemType Directory -Force -Path $pastaMods | Out-Null
$cache = Join-Path $Script:KitDir 'mods'
New-Item -ItemType Directory -Force -Path $cache | Out-Null

foreach ($m in $Script:Mods) {
  $alvo = Join-Path $pastaMods $m.Arquivo
  if (Test-Path $alvo) { Write-Host "  $($m.Nome): já instalado"; continue }
  # Versões antigas do mesmo mod na raiz de mods\ conflitam: move para mods\.kit-antigos
  $antigos = Get-ChildItem $pastaMods -File -Filter "$($m.Prefixo)*.jar" -ErrorAction SilentlyContinue
  if ($antigos) {
    $bak = Join-Path $pastaMods '.kit-antigos'; New-Item -ItemType Directory -Force -Path $bak | Out-Null
    $antigos | Move-Item -Destination $bak -Force
    Write-Host "  $($m.Nome): versão antiga movida para mods\.kit-antigos"
  }
  $local = Join-Path $cache $m.Arquivo
  if (-not (Test-Path $local)) {
    Write-Host "  $($m.Nome): baixando..."
    Invoke-WebRequest -UseBasicParsing -Uri $m.Url -OutFile $local
  }
  Copy-Item $local $alvo
  Write-Host "  $($m.Nome): instalado"
}

Set-OpcaoMinecraft $mc 'pauseOnLostFocus' 'false'
Set-OpcaoMinecraft $mc 'inactivityFpsLimit' '"minimized"'
Write-Host '  Jogo configurado para não pausar nem reduzir FPS fora de foco'

$cfg = Read-KitConfig
$cfg | Add-Member -Force -NotePropertyName pastaMinecraft -NotePropertyValue $mc
Save-KitConfig $cfg

# Cria atalho silencioso "MC Splitscreen" na Área de Trabalho e no Menu Iniciar
Set-AtalhosKit $PSScriptRoot
Write-Host '  Atalho "MC Splitscreen" criado na Área de Trabalho e no Menu Iniciar'
Write-Host 'Pronto. Abra o Minecraft com o Fabric 26.3 uma vez, com os controles ligados, e depois use o atalho MC Splitscreen.'
