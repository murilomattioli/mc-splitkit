# MC SplitKit - inicia os jogadores, divide a tela sem bordas e mantém acima da barra/dock enquanto estiverem em foco.
# -Jogador 0 (padrão) abre os dois do zero; -Jogador 1 ou 2 abre só esse jogador, sem fechar o outro.
param([int]$Jogador = 0)
. (Join-Path $PSScriptRoot 'common.ps1')
Initialize-KitWin32

$cfg = Read-KitConfig
$indices = $(if ($Jogador -eq 1 -or $Jogador -eq 2) { @($Jogador - 1) } else { @(0, 1) })

if ($indices.Count -eq 2) {
  Get-Process javaw -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
} else {
  # Esse jogador já está aberto: só traz a janela dele para frente.
  $ja = Get-ProcessoJogador $indices[0]
  if ($ja) {
    $hw = [KitWin32]::JanelaDoProcesso([int]$ja.ProcessId)
    if ($hw -ne [IntPtr]::Zero) { [void][KitWin32]::ShowWindow($hw, 9); [void][KitWin32]::SetForegroundWindow($hw) }
    exit 0
  }
}

# Garante que o painel (bandeja + F8) esteja ativo em segundo plano.
$painelAtivo = Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like '*painel.ps1*' }
if (-not $painelAtivo) {
  Start-Process wscript.exe -ArgumentList "//B //Nologo `"$PSScriptRoot\silencio.vbs`" `"$PSScriptRoot\painel.ps1`" -SegundoPlano"
}

$mc  = if ($cfg.pastaMinecraft) { $cfg.pastaMinecraft } else { Get-PastaMinecraft }
try {
  if (-not (Test-Path $mc)) { throw "Pasta do Minecraft não encontrada: $mc. Clique em 'Pasta do Minecraft' no HUD para selecionar." }
  [void](Install-ModsKit $mc)
  Set-OpcaoMinecraft $mc 'pauseOnLostFocus' 'false'
  Set-OpcaoMinecraft $mc 'inactivityFpsLimit' '"minimized"'
  Set-OpcoesJanelaSplitscreen $mc
  [void](Set-ControlesNoControlify $mc $cfg)
  $pids = @(Start-MinecraftSplitscreen $mc $cfg '' $indices)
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

# Espera a janela de cada jogador aberto agora e coloca na área dele (de novo depois de 6 s, quando o jogo já se ajustou).
function Set-JanelasAbertasAgora {
  for ($k = 0; $k -lt $indices.Count; $k++) {
    $hw = [KitWin32]::JanelaDoProcesso([int]$pids[$k])
    Set-JanelaJogador $hw $indices[$k] $cfg
  }
  foreach ($i in $indices) {
    if ($cfg.jogadores[$i].teclado) {
      $hw = [KitWin32]::JanelaDoProcesso([int]$pids[[array]::IndexOf($indices, $i)])
      if ($hw -ne [IntPtr]::Zero) { [void][KitWin32]::SetForegroundWindow($hw) }
    }
  }
}
$limite = (Get-Date).AddSeconds(90)
while ((Get-Date) -lt $limite) {
  $prontas = @($pids | Where-Object { [KitWin32]::JanelaDoProcesso([int]$_) -ne [IntPtr]::Zero })
  if ($prontas.Count -ge $pids.Count) {
    Set-JanelasAbertasAgora
    Start-Sleep -Seconds 6
    Set-JanelasAbertasAgora
    break
  }
  if (@($pids | Where-Object { Get-Process -Id $_ -ErrorAction SilentlyContinue }).Count -eq 0) { exit 0 }
  Start-Sleep -Milliseconds 500
}

# Só um vigia por vez. Se outro já está rodando (ex.: o Jogador 1 continua aberto), ele passa a cuidar
# também do jogador aberto agora, porque procura as janelas de novo a cada segundo.
$vigia = New-Object Threading.Mutex($false, 'Local\MC-SplitKit-Vigia')
try { $souVigia = $vigia.WaitOne(0) } catch [Threading.AbandonedMutexException] { $souVigia = $true }
if (-not $souVigia) { exit 0 }

# Enquanto houver jogo aberto: mantém acima da barra/dock (se tela cheia), evita que a janela do controle roube foco do teclado e trava o mouse.
$idxTeclado = -1
for ($i = 0; $i -lt 2; $i++) { if ($cfg.jogadores[$i].teclado) { $idxTeclado = $i; break } }

$ultimoTopo = $true
$mouseTravado = $false
$handles = [IntPtr[]]@([IntPtr]::Zero, [IntPtr]::Zero)
$volta = 0
try {
  while ($true) {
    if ($volta % 10 -eq 0) {
      $antes = $handles
      $handles = Get-JanelasJogadores
      if (@($handles | Where-Object { $_ -ne [IntPtr]::Zero }).Count -eq 0) { break }
      # Jogador reaberto: força reaplicar o "acima da barra" nele.
      if ($handles[0] -ne $antes[0] -or $handles[1] -ne $antes[1]) { $ultimoTopo = -not $ultimoTopo }
    }
    $volta++
    $hwndTeclado = $(if ($idxTeclado -ge 0) { $handles[$idxTeclado] } else { [IntPtr]::Zero })
    $hwndOutro   = $(if ($idxTeclado -ge 0) { $handles[1 - $idxTeclado] } else { [IntPtr]::Zero })
    $fg = [KitWin32]::GetForegroundWindow()
    # Se a janela do jogador de controle pegou foco (ex.: ao terminar de carregar), devolve para a janela do teclado sem afetar Alt+Tab/F8.
    if ($hwndTeclado -ne [IntPtr]::Zero -and $hwndOutro -ne [IntPtr]::Zero -and $fg -eq $hwndOutro) {
      [void][KitWin32]::SetForegroundWindow($hwndTeclado)
      $fg = $hwndTeclado
    }
    if ($cfg.telaCheia) {
      $emFoco = ($fg -ne [IntPtr]::Zero -and ($fg -eq $handles[0] -or $fg -eq $handles[1]))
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
    } elseif ($mouseTravado) {
      Set-TravaMouseJanela ([IntPtr]::Zero)
      $mouseTravado = $false
    }
    Start-Sleep -Milliseconds 100
  }
} finally {
  if ($mouseTravado) { Set-TravaMouseJanela ([IntPtr]::Zero) }
  try { $vigia.ReleaseMutex() } catch { }
}
