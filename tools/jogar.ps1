# MC SplitKit - inicia os 2 jogadores direto, divide a tela sem bordas e mantém acima da barra/dock enquanto estiverem em foco.
. (Join-Path $PSScriptRoot 'common.ps1')

Get-Process javaw -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue

# Garante que o painel (bandeja + F8) esteja ativo em segundo plano.
$painelAtivo = Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like '*painel.ps1*' }
if (-not $painelAtivo) {
  Start-Process wscript.exe -ArgumentList "//B //Nologo `"$PSScriptRoot\silencio.vbs`" `"$PSScriptRoot\painel.ps1`" -SegundoPlano"
}

$cfg = Read-KitConfig
$mc  = if ($cfg.pastaMinecraft) { $cfg.pastaMinecraft } else { Get-PastaMinecraft }
try {
  if (-not (Test-Path $mc)) { throw "Pasta do Minecraft não encontrada: $mc. Clique em 'Pasta do Minecraft' no HUD para selecionar." }
  [void](Install-ModsKit $mc)
  Set-OpcaoMinecraft $mc 'pauseOnLostFocus' 'false'
  Set-OpcaoMinecraft $mc 'inactivityFpsLimit' '"minimized"'
  Set-OpcoesJanelaSplitscreen $mc
  [void](Set-ControlesNoControlify $mc $cfg)
  $pids = @(Start-MinecraftSplitscreen $mc $cfg)
} catch {
  $errMsg = $_.Exception.Message
  try {
    New-Item -ItemType Directory -Force -Path $Script:KitDir | Out-Null
    Add-Content -LiteralPath (Join-Path $Script:KitDir 'jogar.log') -Value "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  ERRO: $errMsg" -Encoding UTF8
  } catch { }
  Add-Type -AssemblyName System.Windows.Forms
  [Windows.Forms.MessageBox]::Show("Não foi possível iniciar o Minecraft:`n`n$errMsg", 'MC SplitKit - Erro ao iniciar', 'OK', 'Error') | Out-Null
  exit 1
}

$limite = (Get-Date).AddSeconds(60)
$handles = @()
while ((Get-Date) -lt $limite) {
  $jan = @($pids | ForEach-Object { Get-Process -Id $_ -ErrorAction SilentlyContinue } | Where-Object { $_.MainWindowHandle -ne 0 })
  if ($jan.Count -ge 2) {
    $handles = @([IntPtr]$jan[0].MainWindowHandle, [IntPtr]$jan[1].MainWindowHandle)
    Set-JanelasDivididas $jan $cfg
    Start-Sleep -Seconds 6
    # Reaplica usando os handles salvos (o 2º vira toolwindow e MainWindowHandle passa a retornar 0).
    $jan2 = @([pscustomobject]@{ MainWindowHandle = $handles[0] }, [pscustomobject]@{ MainWindowHandle = $handles[1] })
    Set-JanelasDivididas $jan2 $cfg
    break
  }
  Start-Sleep -Milliseconds 500
}

# Enquanto os jogos estiverem abertos: mantém acima da barra/dock (se tela cheia), evita que a janela do controle roube foco do teclado e trava o mouse.
$idxTeclado = -1
for ($i = 0; $i -lt 2; $i++) { if ($cfg.jogadores[$i].teclado) { $idxTeclado = $i; break } }
$hwndTeclado = $(if ($idxTeclado -ge 0 -and $handles.Count -gt $idxTeclado) { $handles[$idxTeclado] } else { [IntPtr]::Zero })
$hwndOutro   = $(if ($idxTeclado -ge 0 -and $handles.Count -eq 2) { $handles[1 - $idxTeclado] } else { [IntPtr]::Zero })

if ($handles.Count -eq 2 -and ($cfg.telaCheia -or $hwndTeclado -ne [IntPtr]::Zero)) {
  $ultimoTopo = $true
  $mouseTravado = $false
  try {
    while ($true) {
      $vivos = @($pids | ForEach-Object { Get-Process -Id $_ -ErrorAction SilentlyContinue })
      if ($vivos.Count -eq 0) { break }
      $fg = [KitWin32]::GetForegroundWindow()
      # Se a janela do jogador de controle pegou foco (ex.: ao terminar de carregar), devolve para a janela do teclado sem afetar Alt+Tab/F8.
      if ($hwndTeclado -ne [IntPtr]::Zero -and $hwndOutro -ne [IntPtr]::Zero -and $fg -eq $hwndOutro) {
        [void][KitWin32]::SetForegroundWindow($hwndTeclado)
        $fg = $hwndTeclado
      }
      if ($cfg.telaCheia) {
        $emFoco = ($fg -eq $handles[0] -or $fg -eq $handles[1])
        if ($emFoco -ne $ultimoTopo) {
          Set-TopoSplitscreen $handles $emFoco
          $ultimoTopo = $emFoco
        }
      }
      if ($cfg.travarMouse -and $hwndTeclado -ne [IntPtr]::Zero) {
        if ($fg -eq $hwndTeclado) {
          Set-TravaMouseJanela $hwndTeclado
          $mouseTravado = $true
        } elseif ($mouseTravado) {
          Set-TravaMouseJanela ([IntPtr]::Zero)
          $mouseTravado = $false
        }
      }
      Start-Sleep -Milliseconds 100
    }
  } finally {
    if ($mouseTravado) { Set-TravaMouseJanela ([IntPtr]::Zero) }
  }
}
