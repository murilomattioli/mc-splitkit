# MC SplitKit - painel HUD em 4 abas (Jogadores, Perfis, Jogo e Tela, Saves) + bandeja + F8.
param([switch]$Captura, [switch]$SegundoPlano, [int]$AbaInicial = 0)
. (Join-Path $PSScriptRoot 'common.ps1')

# Aberto pelo PowerShell (atalho antigo, .cmd, atualização)? Reabre pelo "MC SplitKit.exe", que mostra o
# ícone do kit na barra de tarefas. Se o lançador não compilar, segue aqui mesmo.
if (-not $Captura -and (Get-Process -Id $PID).ProcessName -eq 'powershell') {
  $lancador = try { Update-LancadorKit (Split-Path -Parent $PSScriptRoot) } catch { $null }
  if ($lancador) {
    $argsLanc = @(); if ($SegundoPlano) { $argsLanc += '-SegundoPlano' }; if ($AbaInicial) { $argsLanc += '-AbaInicial', [string]$AbaInicial }
    if ($argsLanc.Count) { Start-Process $lancador -ArgumentList $argsLanc } else { Start-Process $lancador }
    return
  }
}

Add-Type -AssemblyName System.Windows.Forms, System.Drawing

if (-not ('KitHotkey' -as [type])) {
  Add-Type -ReferencedAssemblies System.Windows.Forms, System.Drawing @'
using System; using System.Runtime.InteropServices; using System.Text; using System.Windows.Forms;
public static class KitHotkey {
  [DllImport("user32.dll")] public static extern bool RegisterHotKey(IntPtr h, int id, uint mod, uint vk);
  [DllImport("user32.dll")] public static extern bool UnregisterHotKey(IntPtr h, int id);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int RegisterWindowMessage(string nome);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, int msg, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern bool AllowSetForegroundWindow(int pid);
  delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc p, IntPtr l);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  // Mensagem que um segundo painel manda para o que já está aberto: "mostre-se nesta aba".
  public static readonly int MsgMostrar = RegisterWindowMessage("MC-SplitKit-MostrarPainel");
  // Vai direto para a janela do painel: um broadcast (HWND_BROADCAST) não chega nela quando está oculta,
  // porque sem ícone na barra de tarefas o WinForms a deixa "com dono", e janela com dono oculta não recebe broadcast.
  public static void PedirMostrar(int aba) {
    AllowSetForegroundWindow(-1);
    EnumWindows((h, l) => {
      StringBuilder t = new StringBuilder(64), c = new StringBuilder(128);
      GetWindowText(h, t, 64); GetClassName(h, c, 128);
      if (t.ToString() == "MC SplitKit" && c.ToString().StartsWith("WindowsForms")) PostMessage(h, MsgMostrar, (IntPtr)aba, IntPtr.Zero);
      return true;
    }, IntPtr.Zero);
  }
}
public class KitForm : Form {
  public event Action HotkeyPressed;
  public event Action<int> MostrarPedido;
  [DllImport("dwmapi.dll")] static extern int DwmSetWindowAttribute(IntPtr h, int attr, ref int val, int size);
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, IntPtr pid);
  [DllImport("kernel32.dll")] static extern uint GetCurrentThreadId();
  [DllImport("user32.dll")] static extern bool AttachThreadInput(uint a, uint b, bool ligar);
  [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr h, IntPtr depois, int x, int y, int w, int hh, uint f);
  // Traz o painel para a frente de tudo. O Windows só deixa um programa tomar o foco se ele for o "dono" do
  // foco; o painel demora uns segundos para abrir e perde esse direito. Ligando a entrada à da janela da
  // frente por um instante, o pedido passa. E reaplica o "sempre visível", que se perde ao ocultar e mostrar.
  public void Trazer() {
    if (!IsHandleCreated) return;
    if (WindowState == FormWindowState.Minimized) WindowState = FormWindowState.Normal;
    SetWindowPos(Handle, (IntPtr)(-1), 0, 0, 0, 0, 0x0013);
    IntPtr frente = GetForegroundWindow();
    uint eu = GetCurrentThreadId(), outro = frente == IntPtr.Zero ? 0 : GetWindowThreadProcessId(frente, IntPtr.Zero);
    bool ligou = outro != 0 && outro != eu && AttachThreadInput(eu, outro, true);
    BringWindowToTop(Handle); SetForegroundWindow(Handle); Activate();
    if (ligou) AttachThreadInput(eu, outro, false);
  }
  // Moldura imersiva: barra de título escura com a mesma cor do fundo do painel (Windows 10/11).
  public System.Drawing.Color CorMoldura = System.Drawing.Color.FromArgb(62, 66, 77);
  static int Cor(System.Drawing.Color c) { return c.R | (c.G << 8) | (c.B << 16); }
  void AplicarMoldura() {
    if (!IsHandleCreated) return;
    int um = 1;
    if (DwmSetWindowAttribute(Handle, 20, ref um, 4) != 0) DwmSetWindowAttribute(Handle, 19, ref um, 4);
    int titulo = Cor(BackColor), texto = Cor(ForeColor), borda = Cor(CorMoldura);
    DwmSetWindowAttribute(Handle, 35, ref titulo, 4);
    DwmSetWindowAttribute(Handle, 36, ref texto, 4);
    DwmSetWindowAttribute(Handle, 34, ref borda, 4);
  }
  protected override void OnHandleCreated(EventArgs e) { base.OnHandleCreated(e); AplicarMoldura(); }
  protected override void OnBackColorChanged(EventArgs e) { base.OnBackColorChanged(e); AplicarMoldura(); }
  protected override void WndProc(ref Message m) {
    if (m.Msg == 0x0312 && HotkeyPressed != null) HotkeyPressed();
    if (m.Msg == KitHotkey.MsgMostrar && MostrarPedido != null) MostrarPedido((int)m.WParam);
    base.WndProc(ref m);
  }
}
'@
}
# Na captura, coordenadas reais de tela para o CopyFromScreen bater com a janela.
if ($Captura) { [void][KitForm]::SetProcessDPIAware() }

# Um painel só: se já há um aberto, pede para ele aparecer (quando não é em segundo plano) e sai.
if (-not $Captura) {
  $Script:travaPainel = New-Object Threading.Mutex($false, 'Local\MC-SplitKit-Painel')
  $souPainel = try { $Script:travaPainel.WaitOne(0) } catch [Threading.AbandonedMutexException] { $true }
  if (-not $souPainel) {
    if (-not $SegundoPlano) { [KitHotkey]::PedirMostrar([Math]::Min([Math]::Max($AbaInicial, 0), 3)) }
    return
  }
}

$cfg = Read-KitConfig
$mc  = if ($cfg.pastaMinecraft) { $cfg.pastaMinecraft } else { Get-PastaMinecraft }
$Script:organizadas = @{}

function Get-JanelasMinecraft {
  Get-Process javaw, java -ErrorAction SilentlyContinue |
    Where-Object { $_.MainWindowHandle -ne 0 -and $_.MainWindowTitle -like 'Minecraft*' } |
    Sort-Object StartTime
}

# Organiza cada janela na área do seu jogador (funciona com só um jogador aberto ou com um que foi reaberto).
function Set-JanelasLadoALado([switch]$Forcar) {
  $h = Get-JanelasJogadores
  $abertas = @($h | Where-Object { $_ -ne [IntPtr]::Zero }).Count
  if ($abertas -eq 0) { return 'Janelas do Minecraft abertas: 0 de 2.' }
  $chave = "$($h[0]),$($h[1])"
  if (-not $Forcar -and $Script:organizadas[$chave]) { return $null }
  for ($i = 0; $i -lt 2; $i++) { Set-JanelaJogador $h[$i] $i $cfg }
  for ($i = 0; $i -lt 2; $i++) {
    if ($cfg.jogadores[$i].teclado -and $h[$i] -ne [IntPtr]::Zero) { [void][KitWin32]::SetForegroundWindow($h[$i]) }
  }
  $Script:organizadas[$chave] = $true
  if ($abertas -lt 2) { return "Janela organizada (1 de 2 jogadores aberto)." }
  $modo = switch ($cfg.divisao) { 'horizontal' { 'em cima e embaixo' } 'monitores' { 'um jogo por monitor' } default { 'lado a lado' } }
  return "Janelas organizadas ($modo)."
}

# ---------- tema & helpers (estilo Minecraft) ----------
Initialize-KitTema
# Monocraft tem "pixels" de 1/9 do tamanho: 18 px fica nítido; 14 e 13 px ficam bons com suavização.
$fTitulo = [KitTema]::Fonte(18)
$fBold   = [KitTema]::Fonte(16)
$fBase   = [KitTema]::Fonte(14)
$fSub    = [KitTema]::Fonte(13)

# Cores das mensagens do jogo: branco, cinza (§7), verde (§a) e vermelho (§c).
$cFundo  = [KitTema]::Fundo
$cCard   = [KitTema]::Card
$cTexto  = [Drawing.Color]::White
$cMuted  = [Drawing.Color]::FromArgb(170, 170, 170)
$cVerde  = [Drawing.Color]::FromArgb(85, 255, 85)
$cErro   = [Drawing.Color]::FromArgb(255, 85, 85)
$ALT = 36

$form = New-Object KitForm
$form.Text = 'MC SplitKit'; $form.FormBorderStyle = 'FixedDialog'; $form.MaximizeBox = $false; $form.MinimizeBox = $true; $form.TopMost = $true
# Na barra de tarefas (com o ícone do kit pelo "MC SplitKit.exe"): é para lá que o botão minimizar manda o painel.
$form.ShowInTaskbar = $true; $form.StartPosition = 'CenterScreen'; $form.ClientSize = New-Object Drawing.Size(760, 572)
$form.BackColor = $cFundo; $form.ForeColor = $cTexto; $form.Font = $fBase
$Script:iconeApp = $null
$icoArq = Join-Path (Split-Path -Parent $PSScriptRoot) 'assets\mc-splitkit.ico'
if (Test-Path $icoArq) { try { $Script:iconeApp = New-Object Drawing.Icon($icoArq); $form.Icon = $Script:iconeApp } catch { } }

# Grade do layout: margem 24, espaço entre blocos 16, respiro interno dos cartões 20, altura de botão 44.
$M = 24; $G = 16; $PAD = 20; $HB = 44

# Dicas flutuantes no estilo do tooltip do jogo: o texto longo sai da tela e aparece ao parar o mouse.
$dica = New-Object KitDica
$dica.Fonte = $fSub
function Set-Dica($ctrl, $txt) { $dica.SetToolTip($ctrl, $txt) }

function New-Lbl($pai, $txt, $x, $y, $w, $h, $fonte, $cor, $icone) {
  $l = New-Object KitRotulo
  $l.Text = $txt; $l.Location = New-Object Drawing.Point($x, $y); $l.Size = New-Object Drawing.Size($w, $h)
  $l.Font = $fonte; $l.ForeColor = $cor; $l.TextAlign = 'MiddleLeft'
  if ($icone) { $l.Icone = $icone }
  $pai.Controls.Add($l); return $l
}

function New-Btn($pai, $txt, $x, $y, $w, $h, $principal, $icone, $dicaTxt) {
  $b = New-Object KitBotao
  $b.Text = $txt; $b.Location = New-Object Drawing.Point($x, $y); $b.Size = New-Object Drawing.Size($w, $h)
  $b.Verde = [bool]$principal; $b.Font = $fBase
  if ($icone) { $b.Icone = $icone }
  if ($dicaTxt) { Set-Dica $b $dicaTxt }
  $pai.Controls.Add($b); return $b
}

function New-Combo($pai, $x, $y, $w) {
  $cb = New-Object KitCombo
  $cb.Font = $fBase; $cb.ItemHeight = $ALT - 6
  $cb.Location = New-Object Drawing.Point($x, $y); $cb.Width = $w
  $pai.Controls.Add($cb); return $cb
}

function New-Check($pai, $txt, $x, $y, $w, $marcado) {
  $c = New-Object KitCheck
  $c.Text = $txt; $c.Font = $fBase; $c.Location = New-Object Drawing.Point($x, $y); $c.Size = New-Object Drawing.Size($w, 28)
  $c.Checked = [bool]$marcado; $pai.Controls.Add($c); return $c
}

function New-Card($pai, $x, $y, $w, $h) {
  $p = New-Object KitPainel
  $p.Location = New-Object Drawing.Point($x, $y); $p.Size = New-Object Drawing.Size($w, $h); $p.BackColor = $cCard
  $pai.Controls.Add($p); return $p
}

# ---------- cabeçalho + abas ----------
$lblTitulo = New-Lbl $form 'MC SplitKit' $M 16 156 30 $fTitulo $cTexto
$lblVersao = New-Lbl $form "v$Script:KitVersao" 184 20 120 26 $fSub $cMuted
$lblAtalho = New-Lbl $form 'F8 mostra/oculta' 344 16 300 30 $fSub $cMuted
$lblAtalho.TextAlign = 'MiddleRight'
Set-Dica $lblAtalho 'F8 abre ou oculta este HUD por cima do jogo'
# Idioma: o botão mostra o idioma atual e abre um menu com os idiomas (cada um no próprio idioma).
$btIdioma = New-Btn $form $(if ([KitTema]::Idioma -eq 'en') { 'EN' } else { 'PT' }) 652 12 84 38 $false 'globo' 'Idioma · Language'
$btUpdateTopo = New-Btn $form 'Atualizar' 424 12 220 38 $true 'baixar'
$btUpdateTopo.Visible = $false

$tabBtns = @()
$tabNomes = @('Jogadores', 'Perfis', 'Jogo e Tela', 'Saves')
$tabIcones = @('controle', 'perfil', 'engrenagem', 'disco')
# 4 abas de 172 px com 8 de espaço ocupam a largura útil (712).
for ($t = 0; $t -lt 4; $t++) {
  $tb = New-Btn $form $tabNomes[$t] ($M + $t * 180) 64 172 40 $false $tabIcones[$t]
  $tb.Font = $fBold
  $tabBtns += $tb
}

$pags = @()
for ($t = 0; $t -lt 4; $t++) {
  $pg = New-Object Windows.Forms.Panel
  $pg.Location = New-Object Drawing.Point($M, 120); $pg.Size = '712,344'; $pg.BackColor = $cFundo; $pg.Visible = ($t -eq 0)
  $form.Controls.Add($pg)
  $pags += $pg
}

function Set-Aba([int]$idx) {
  for ($t = 0; $t -lt 4; $t++) {
    $pags[$t].Visible = ($t -eq $idx)
    $tabBtns[$t].Selecionado = ($t -eq $idx)
    $tabBtns[$t].Invalidate()
  }
  if ($idx -eq 3) { Open-AbaSaves }
}
for ($t = 0; $t -lt 4; $t++) { $iCap = $t; $tabBtns[$t].Add_Click({ Set-Aba $iCap }.GetNewClosure()) }

# ---------- ABA 1: JOGADORES (2 cards lado a lado, com a skin de cada perfil) ----------
# Cartão: título | skin à esquerda, perfil/controle/teclado à direita | ação principal + pasta embaixo.
$linhas = @()
$CW = 348; $COL = 144; $CWD = $CW - $COL - $PAD
for ($i = 0; $i -lt 2; $i++) {
  $card = New-Card $pags[0] ($i * ($CW + $G)) 0 $CW 344

  [void](New-Lbl $card "Jogador $($i + 1)" $PAD 16 180 28 $fBold $cTexto)
  if ($i -eq 0) {
    $tag = New-Lbl $card 'principal' 200 16 ($CW - 200 - $PAD) 28 $fSub $cMuted
    $tag.TextAlign = 'MiddleRight'
    Set-Dica $tag 'O Jogador 1 usa a pasta principal do Minecraft'
  }

  $skin = New-Object KitSkinView
  $skin.Location = New-Object Drawing.Point($PAD, 60); $skin.Size = '108,196'; $skin.Font = $fSub; $card.Controls.Add($skin)

  [void](New-Lbl $card 'Perfil' $COL 60 $CWD 22 $fSub $cMuted 'perfil')
  $cbPerf = New-Combo $card $COL 86 $CWD
  Set-Dica $cbPerf 'Perfil offline: cada um tem mundos e inventário próprios'
  [void](New-Lbl $card 'Controle' $COL 138 $CWD 22 $fSub $cMuted 'controle')
  $cbCtrl = New-Combo $card $COL 164 $CWD

  $tec = New-Check $card 'Teclado' $COL 224 $CWD $cfg.jogadores[$i].teclado
  Set-Dica $tec 'Este jogador usa teclado e mouse (só um dos dois pode usar)'

  $btAbrirJ = New-Btn $card 'Abrir' $PAD (344 - $PAD - $HB) ($CW - 2 * $PAD - $HB - 8) $HB $false 'play' 'Abre só este jogador, sem fechar o outro'
  $btSavesJ = New-Btn $card '' ($CW - $PAD - $HB) (344 - $PAD - $HB) $HB $HB $false 'pasta' 'Pasta de saves deste perfil'
  $idxCap = $i
  $btAbrirJ.Add_Click({ Start-Jogador ($idxCap + 1) }.GetNewClosure())
  $btSavesJ.Add_Click({
    $dir = Get-PastaPerfil $mc $cfg ([string]$linhas[$idxCap].Perfil.SelectedItem)
    Start-Process explorer.exe (Join-Path $dir 'saves')
  }.GetNewClosure())
  $cbPerf.Add_SelectedIndexChanged({ $skin.Nome = [string]$cbPerf.SelectedItem }.GetNewClosure())

  $linhas += [pscustomobject]@{ Perfil = $cbPerf; Teclado = $tec; Controle = $cbCtrl; Skin = $skin }
}
$linhas[0].Teclado.Add_CheckedChanged({ if ($linhas[0].Teclado.Checked) { $linhas[1].Teclado.Checked = $false } })
$linhas[1].Teclado.Add_CheckedChanged({ if ($linhas[1].Teclado.Checked) { $linhas[0].Teclado.Checked = $false } })

# ---------- ABA 2: GALERIA DE PERFIS ----------
$cardGal = New-Card $pags[1] 0 0 712 344

$lbPerfis = New-Object KitLista
$lbPerfis.Location = New-Object Drawing.Point($PAD, $PAD); $lbPerfis.Size = '428,304'; $lbPerfis.Font = $fBase
$cardGal.Controls.Add($lbPerfis)
Set-Dica $lbPerfis 'Cada perfil mantém seus próprios mundos e inventário'

$GX = 468; $GW = 712 - $PAD - $GX
[void](New-Lbl $cardGal 'Novo perfil' $GX $PAD $GW 22 $fSub $cMuted 'perfil')
$txtNovo = New-Object KitCampo
$txtNovo.Location = New-Object Drawing.Point($GX, 46); $txtNovo.Size = New-Object Drawing.Size(($GW - $HB - 8), $HB); $txtNovo.Font = $fBase
$cardGal.Controls.Add($txtNovo)
$btAddPerf = New-Btn $cardGal '' ($GX + $GW - $HB) 46 $HB $HB $true 'mais' 'Adicionar perfil offline'

$divGal = New-Object KitDivisor
$divGal.Location = New-Object Drawing.Point($GX, 110); $divGal.Width = $GW; $cardGal.Controls.Add($divGal)

[void](New-Lbl $cardGal 'Selecionado' $GX 130 $GW 22 $fSub $cMuted)
$btAbrirGal = New-Btn $cardGal 'Saves' $GX 156 (($GW - 8) / 2) $HB $false 'pasta' 'Abrir a pasta de saves do perfil selecionado'
$btRemPerf = New-Btn $cardGal 'Remover' ($GX + ($GW + 8) / 2) 156 (($GW - 8) / 2) $HB $false 'lixeira' 'Remover da lista (os saves são preservados)'

# ---------- ABA 3: JOGO E TELA ----------
# Duas colunas com o mesmo ritmo: rótulo (22) + campo (36), 72 px por linha.
$cardCfg = New-Card $pags[2] 0 0 712 344
$C1 = $PAD; $C2 = 364; $CL = 328

[void](New-Lbl $cardCfg 'Versão' $C1 16 $CL 22 $fSub $cMuted 'bloco')
$cbVer = New-Combo $cardCfg $C1 42 $CL
function Update-ListaVersoes {
  $cbVer.Items.Clear()
  $versoes = @(Get-VersoesInstaladas $mc)
  foreach ($v in $versoes) { [void]$cbVer.Items.Add($v) }
  $vIdx = $cbVer.Items.IndexOf([string]$cfg.versao)
  if ($vIdx -ge 0) { $cbVer.SelectedIndex = $vIdx }
  elseif ($cbVer.Items.Count -gt 0) {
    # Prefere automaticamente uma versão Fabric se existir na lista
    $fabIdx = -1
    for ($k = 0; $k -lt $cbVer.Items.Count; $k++) { if ([string]$cbVer.Items[$k] -match 'fabric') { $fabIdx = $k; break } }
    $cbVer.SelectedIndex = $(if ($fabIdx -ge 0) { $fabIdx } else { 0 })
  }
}
Update-ListaVersoes
$cbVer.Add_SelectedIndexChanged({
  $v = [string]$cbVer.SelectedItem
  if ($v -and $v -notmatch 'fabric') {
    $status.ForeColor = $cErro
    $status.Text = "Atenção: '$v' não parece ser Fabric (o Controlify só funciona em versões Fabric)."
  }
})

[void](New-Lbl $cardCfg 'Modo de tela' $C1 88 $CL 22 $fSub $cMuted 'janelas')
$cbDiv = New-Combo $cardCfg $C1 114 $CL
[void]$cbDiv.Items.Add('Vertical (lado a lado)')
[void]$cbDiv.Items.Add('Horizontal (em cima / embaixo)')
[void]$cbDiv.Items.Add('Um jogo por monitor')
$cbDiv.SelectedIndex = switch ($cfg.divisao) { 'horizontal' { 1 } 'monitores' { 2 } default { 0 } }

[void](New-Lbl $cardCfg 'FPS' $C1 160 80 22 $fSub $cMuted 'raio')
$cbFps = New-Combo $cardCfg $C1 186 $CL
foreach ($k in $Script:ModosFps) { [void]$cbFps.Items.Add($k.Rotulo) }
$cbFps.SelectedIndex = [Math]::Max(0, [array]::IndexOf(@($Script:ModosFps | ForEach-Object { $_.Id }), [string]$cfg.fps))
# A dica de FPS por jogador fica ao lado do rótulo, alinhada à direita, para não ocupar uma linha própria.
$lblFps = New-Lbl $cardCfg '' ($C1 + 80) 160 ($CL - 80) 22 $fSub $cMuted
$lblFps.TextAlign = 'MiddleRight'

$lblMon1 = New-Lbl $cardCfg 'Monitor J1' $C2 16 $CL 22 $fSub $cMuted 'monitor'
$cbMon1 = New-Combo $cardCfg $C2 42 $CL
$lblMon2 = New-Lbl $cardCfg 'Monitor J2' $C2 88 $CL 22 $fSub $cMuted 'monitor'
$cbMon2 = New-Combo $cardCfg $C2 114 $CL

$chkTelaCheia = New-Check $cardCfg 'Tela cheia sem bordas' $C2 182 $CL $cfg.telaCheia
Set-Dica $chkTelaCheia 'Cobre a barra de tarefas'
$chkTravarMouse = New-Check $cardCfg 'Travar mouse' $C2 214 $CL $cfg.travarMouse
Set-Dica $chkTravarMouse "Prende o mouse na janela do jogador de teclado`nF8 ou Alt+Tab libera"

$divCfg = New-Object KitDivisor
$divCfg.Location = New-Object Drawing.Point($PAD, 260); $divCfg.Width = 712 - 2 * $PAD; $cardCfg.Controls.Add($divCfg)

$BW = [int]((712 - 2 * $PAD - 2 * $G) / 3)
$btAtualizar = New-Btn $cardCfg 'Controles' $PAD 280 $BW $HB $false 'atualizar' 'Procurar controles e monitores de novo'
$btJanelas   = New-Btn $cardCfg 'Janelas' ($PAD + $BW + $G) 280 $BW $HB $false 'janelas' 'Reorganizar as janelas dos jogadores'
$btCheckUpd  = New-Btn $cardCfg 'Atualização' ($PAD + 2 * ($BW + $G)) 280 $BW $HB $false 'baixar' 'Buscar nova versão do MC SplitKit'

# ---------- ABA 4: SAVES (mudar os mundos de pasta ou de disco) ----------
# Motor em mover-saves.ps1. O painel fecha o jogo (salvando) antes de mover e abre os dois de novo no fim.
# Com o MCHostKit junto (servidor.ps1), também desliga o servidor antes e liga de novo depois.
$Script:TemServidor = Test-Path (Join-Path $PSScriptRoot 'servidor.ps1')
if ($Script:TemServidor) { . (Join-Path $PSScriptRoot 'servidor.ps1') }
. (Join-Path $PSScriptRoot 'mover-saves.ps1')

$cardSav = New-Card $pags[3] 0 0 712 344
$cardMov = New-Card $pags[3] 0 0 712 344
$cardMov.Visible = $false

[void](New-Lbl $cardSav 'O que mover' $C1 16 $CL 22 $fSub $cMuted 'disco')
$lbLocais = New-Object KitListaMarcar
$lbLocais.Location = New-Object Drawing.Point($C1, 42); $lbLocais.Size = New-Object Drawing.Size($CL, 222)
$lbLocais.Font = $fBase; $lbLocais.FonteSub = $fSub
$cardSav.Controls.Add($lbLocais)
$btCopias = New-Btn $cardSav 'Cópias antigas' $C1 280 $CL $HB $false 'lixeira' "Pastas de antes de cada mudança, guardadas por segurança`nApague quando o jogo estiver abrindo os mundos no lugar novo"

[void](New-Lbl $cardSav 'Para onde' $C2 16 $CL 22 $fSub $cMuted 'pasta')
$cbDestino = New-Combo $cardSav $C2 42 ($CL - $ALT - 8)
$btDestino = New-Btn $cardSav '' ($C2 + $CL - $ALT) 42 $ALT $ALT $false 'pasta' 'Escolher outra pasta'
$lblDestino = New-Lbl $cardSav '' $C2 84 $CL 22 $fSub $cMuted
$confPlano = New-Object KitConferencia
$confPlano.Location = New-Object Drawing.Point($C2, 116); $confPlano.Size = New-Object Drawing.Size($CL, 152); $confPlano.Font = $fSub
$cardSav.Controls.Add($confPlano)
$btMover = New-Btn $cardSav 'Mover' $C2 280 $CL $HB $true 'disco'
$btMover.Font = $fBold

# Tela do andamento
$lblMovTitulo = New-Lbl $cardMov '' $PAD 16 (712 - 2 * $PAD) 28 $fBold $cTexto
$passos = New-Object KitPassos
$passos.Location = New-Object Drawing.Point($PAD, 56); $passos.Size = New-Object Drawing.Size((712 - 2 * $PAD), 36); $passos.Font = $fSub
$passos.Nomes = @('Conferir', 'Copiar', 'Comparar', 'Trocar', 'Testar')
$cardMov.Controls.Add($passos)
$barra = New-Object KitBarra
$barra.Location = New-Object Drawing.Point($PAD, 108); $barra.Size = New-Object Drawing.Size((712 - 2 * $PAD), 36); $barra.Font = $fSub
$cardMov.Controls.Add($barra)
$lblMovRitmo = New-Lbl $cardMov '' $PAD 152 (712 - 2 * $PAD) 22 $fSub $cMuted
$lblMovArq = New-Lbl $cardMov '' $PAD 176 (712 - 2 * $PAD) 22 $fSub $cMuted
$lblMovArq.AutoEllipsis = $true
$confMov = New-Object KitConferencia
$confMov.Location = New-Object Drawing.Point($PAD, 152); $confMov.Size = New-Object Drawing.Size((712 - 2 * $PAD), 116); $confMov.Font = $fSub
$confMov.Visible = $false
$cardMov.Controls.Add($confMov)
$btMovCancelar = New-Btn $cardMov 'Cancelar' (712 - $PAD - 220) 280 220 $HB $false '' 'Para a cópia e apaga só o que já foi copiado. Os mundos ficam onde estavam.'
$btMovOk = New-Btn $cardMov 'Entendi' (712 - $PAD - 220) 280 220 $HB $true ''
$btMovOk.Visible = $false

$Script:destinos = @()          # valor de cada item do combo "Para onde"
$Script:destinoOutro = $null    # pasta escolhida à mão
$Script:planoSaves = $null
$Script:tarefaMover = $null
$Script:savesCarregado = $false

function Test-MovendoNoPainel { return [bool]($Script:tarefaMover -and -not $Script:tarefaMover.fim) }

function Get-IdsMarcados { @($lbLocais.Items | Where-Object { $_.Marcado } | ForEach-Object { $_.Id }) }

function Update-ListaLocais {
  $marcados = @(Get-IdsMarcados)
  $primeira = -not $lbLocais.Items.Count
  $lbLocais.BeginUpdate(); $lbLocais.Items.Clear()
  foreach ($l in Get-LocaisSaves $Script:mc $cfg) {
    $info = Get-InfoLocal $l
    $it = New-Object KitItemMarcar
    $it.Id = $l.id; $it.Texto = $l.rotulo; $it.Detalhe = Format-Bytes $info.bytes
    $it.Sub = $(if ($info.real) { $info.real } else { 'ainda sem pasta' })
    if ($info.movido) { $it.Etiqueta = 'movido' }
    # Na primeira vez já vêm marcados os perfis que ainda estão no disco do Windows.
    $it.Marcado = $(if ($primeira) { $l.tipo -eq 'perfil' -and -not $info.movido -and $info.disco -ieq $env:SystemDrive } else { $l.id -in $marcados })
    [void]$lbLocais.Items.Add($it)
  }
  $lbLocais.EndUpdate()
  $copias = @(Get-CopiasAntigas)
  $btCopias.Text = $(if ($copias.Count) { "Cópias antigas ($($copias.Count))" } else { 'Cópias antigas' })
  $btCopias.Enabled = [bool]$copias.Count
}

function Update-ListaDestinos {
  $antes = $(if ($cbDestino.SelectedIndex -ge 0) { $Script:destinos[$cbDestino.SelectedIndex] } else { $null })
  $cbDestino.Items.Clear(); $Script:destinos = @()
  $discos = @(Get-DiscosDestino)
  foreach ($d in $discos) {
    $nome = $(if ($d.nome) { " $($d.nome)" } else { '' })
    [void]$cbDestino.Items.Add("$($d.letra)$nome · $(Format-Bytes $d.livre) livres")
    $Script:destinos += "$($d.letra)\MC-SplitKit"
  }
  if ($Script:destinoOutro) { [void]$cbDestino.Items.Add("Outra: $Script:destinoOutro"); $Script:destinos += $Script:destinoOutro }
  if (@($lbLocais.Items | Where-Object { $_.Etiqueta }).Count) { [void]$cbDestino.Items.Add('De volta ao lugar original'); $Script:destinos += '*original*' }
  $idx = [array]::IndexOf($Script:destinos, $antes)
  if ($idx -lt 0) {
    # Sugestão: o disco com mais espaço livre que não seja o do Windows.
    $melhor = $discos | Where-Object { $_.letra -ine $env:SystemDrive } | Sort-Object { $_.livre } -Descending | Select-Object -First 1
    $idx = $(if ($melhor) { [array]::IndexOf($Script:destinos, "$($melhor.letra)\MC-SplitKit") } else { 0 })
  }
  if ($cbDestino.Items.Count) { $cbDestino.SelectedIndex = [Math]::Max(0, $idx) }
}

function Get-DestinoEscolhido { if ($cbDestino.SelectedIndex -ge 0) { $Script:destinos[$cbDestino.SelectedIndex] } else { '' } }

function Update-PlanoSaves {
  if (Test-MovendoNoPainel) { return }
  $form.Cursor = 'WaitCursor'
  try { $p = Get-PlanoMover $Script:mc $cfg (Get-IdsMarcados) (Get-DestinoEscolhido) }
  catch { $p = [ordered]@{ ok = $false; checks = @([ordered]@{ ok = $false; aviso = $false; texto = $_.Exception.Message; cod = '' }); itens = @(); bytes = 0; destino = $null } }
  finally { $form.Cursor = 'Default' }
  $Script:planoSaves = $p
  $dest = Get-DestinoEscolhido
  $lblDestino.Text = $(if ($dest -eq '*original*') { 'Cada mundo volta para a pasta de sempre' } elseif ($dest) { $dest } else { '' })
  Set-Dica $lblDestino $lblDestino.Text

  # Problemas primeiro, depois avisos, depois o que já está certo.
  $confPlano.Limpar()
  $ordem = @($p.checks | Where-Object { -not $_.ok }) + @($p.checks | Where-Object { $_.ok -and $_.aviso }) + @($p.checks | Where-Object { $_.ok -and -not $_.aviso })
  foreach ($c in $ordem) {
    $txt = $c.texto
    if (-not $c.ok -and $c.cod -eq 'jogo') { $txt = 'O jogo está aberto: ele fecha sozinho (salvando) e abre de novo no fim.' }
    if (-not $c.ok -and $c.cod -eq 'servidor') { $txt = 'O servidor está ligado: ele desliga (salvando) e liga de novo no fim.' }
    $estado = $(if (-not $c.ok -and $c.cod) { 1 } elseif (-not $c.ok) { 2 } elseif ($c.aviso) { 1 } else { 0 })
    $confPlano.Adicionar($estado, $txt)
  }

  $falhas = @($p.checks | Where-Object { -not $_.ok })
  $resolvo = @($falhas | Where-Object { $_.cod })
  $pode = ($p.itens.Count -gt 0) -and ($falhas.Count -eq $resolvo.Count)
  $volta = $dest -eq '*original*'
  $verbo = $(if ($volta) { 'Trazer de volta' } else { 'Mover' })
  $Script:fecharJogo = [bool]($resolvo | Where-Object { $_.cod -eq 'jogo' })
  $Script:desligarSrv = [bool]($resolvo | Where-Object { $_.cod -eq 'servidor' })
  $btMover.Text = $(if (-not $pode) { $verbo }
    elseif ($Script:fecharJogo -and $Script:desligarSrv) { 'Fechar tudo e mover' }
    elseif ($Script:fecharJogo) { 'Fechar o jogo e mover' }
    elseif ($Script:desligarSrv) { 'Desligar o servidor e mover' }
    else { "$verbo ($(Format-Bytes $p.bytes))" })
  $btMover.Enabled = $pode
  Set-Dica $btMover $(if ($pode) { "Copia, confere arquivo por arquivo e só então troca a pasta.`nA pasta antiga fica guardada até você apagar." } else { 'Resolva os itens marcados em vermelho' })
}

function Open-AbaSaves([switch]$Recarregar) {
  if (Test-MovendoNoPainel) { return }
  if ($Script:savesCarregado -and -not $Recarregar) { Update-PlanoSaves; return }
  $status.ForeColor = $cMuted; $status.Text = 'Medindo as pastas de saves...'; $form.Refresh()
  $form.Cursor = 'WaitCursor'
  try {
    if ($Recarregar) { $Script:CacheInfo = @{} }
    Update-ListaLocais; Update-ListaDestinos
    $Script:savesCarregado = $true
  } finally { $form.Cursor = 'Default' }
  Update-PlanoSaves
  $status.Text = "$($lbLocais.Items.Count) $(if ($lbLocais.Items.Count -eq 1) { 'local' } else { 'locais' }) de saves."
}

$lbLocais.add_MarcadosMudaram({ Update-PlanoSaves })
$cbDestino.Add_SelectedIndexChanged({ if ($Script:savesCarregado) { Update-PlanoSaves } })
$btDestino.Add_Click({
  $dlg = New-Object Windows.Forms.FolderBrowserDialog
  $dlg.Description = (T 'Escolha a pasta para onde os mundos vão (cada perfil ganha uma subpasta)')
  $dest = Get-DestinoEscolhido
  if ($dest -and $dest -ne '*original*') { $raiz = [IO.Path]::GetPathRoot($dest); if (Test-Path $raiz) { $dlg.SelectedPath = $raiz } }
  if ($dlg.ShowDialog($form) -eq 'OK' -and $dlg.SelectedPath) {
    $Script:destinoOutro = $dlg.SelectedPath.TrimEnd('\')
    $cbDestino.SelectedIndex = -1
    Update-ListaDestinos
    $cbDestino.SelectedIndex = [array]::IndexOf($Script:destinos, $Script:destinoOutro)
  }
})

$btCopias.Add_Click({
  $menuCop = New-Object Windows.Forms.ContextMenuStrip; Set-TemaMenu $menuCop
  foreach ($c in Get-CopiasAntigas) {
    $quando = try { ([datetime]$c.quando).ToString('dd/MM HH:mm') } catch { '' }
    $mi = New-Object Windows.Forms.ToolStripMenuItem("$($c.rotulo) · $(Format-Bytes $c.bytes) · $quando")
    $antigoCap = [string]$c.antigo; $bytesCap = [long]$c.bytes; $rotCap = [string]$c.rotulo
    $miAbrir = $mi.DropDownItems.Add('Abrir a pasta')
    $miAbrir.Add_Click({ Start-Process explorer.exe $antigoCap }.GetNewClosure())
    $miApagar = $mi.DropDownItems.Add("Apagar (libera $(Format-Bytes $bytesCap))")
    $miApagar.Add_Click({
      $msg = "Apagar a cópia antiga de $rotCap?`n`n$antigoCap`n`nFaça isso só depois de abrir o jogo e ver os mundos no lugar novo. Não dá para desfazer."
      if ([Windows.Forms.MessageBox]::Show($form, (T $msg), (T 'Apagar cópia antiga'), 'YesNo', 'Warning', 'Button2') -ne 'Yes') { return }
      $status.ForeColor = $cMuted; $status.Text = 'Apagando a cópia antiga...'; $form.Refresh(); $form.Cursor = 'WaitCursor'
      try { $r = Remove-CopiaAntiga $Script:mc $cfg $antigoCap; $status.ForeColor = $cVerde; $status.Text = $r }
      catch { $status.ForeColor = $cErro; $status.Text = $_.Exception.Message }
      finally { $form.Cursor = 'Default' }
      Update-ListaLocais
    }.GetNewClosure())
    Set-TemaMenu $mi.DropDown
    [void]$menuCop.Items.Add($mi)
  }
  $menuCop.Show($btCopias, (New-Object Drawing.Point(0, -$menuCop.PreferredSize.Height)))
})

function Start-MoverSaves {
  $p = $Script:planoSaves
  if (-not $p -or -not $btMover.Enabled) { return }
  $dest = Get-DestinoEscolhido
  $lista = ($p.itens | ForEach-Object { "  - $($_.rotulo) ($(Format-Bytes $_.bytes))" }) -join "`n"
  $para = $(if ($dest -eq '*original*') { 'de volta para a pasta de sempre' } else { "para $dest" })
  $extra = @()
  if ($Script:fecharJogo) { $extra += 'O jogo vai fechar (salvando os mundos) e abrir de novo no fim.' }
  if ($Script:desligarSrv) { $extra += 'O servidor vai desligar (salvando o mundo) e ligar de novo no fim.' }
  $msg = "Mover $para`:`n$lista`n`n" + $(if ($extra.Count) { ($extra -join "`n") + "`n`n" } else { '' }) + 'A pasta antiga fica guardada até você apagar.'
  if ([Windows.Forms.MessageBox]::Show($form, (T $msg), (T 'Mover saves'), 'OKCancel', 'Question') -ne 'OK') { return }

  # Quem estava jogando volta a jogar no fim.
  $Script:reabrir = -1
  if ($Script:fecharJogo) {
    $h = Get-JanelasJogadores
    $Script:reabrir = $(if ($h[0] -ne [IntPtr]::Zero -and $h[1] -ne [IntPtr]::Zero) { 0 } elseif ($h[0] -ne [IntPtr]::Zero) { 1 } elseif ($h[1] -ne [IntPtr]::Zero) { 2 } else { 0 })
  }

  $t = [hashtable]::Synchronized(@{
    fase = 'preparo'; texto = 'Preparando'; etapa = 0; etapaNome = ''; bytesFeitos = [long]0; bytesTotal = [long]0; inicioEtapa = ''
    itens = $p.itens.Count; itemAtual = 0; rotuloItem = ''; arquivo = ''; cancelar = $false
    fim = $false; resultado = $null; erro = $null; msg = $null; erroSrv = $null
  })
  $Script:tarefaMover = $t
  $rs = [runspacefactory]::CreateRunspace(); $rs.ApartmentState = 'STA'; $rs.Open()
  $ps = [powershell]::Create(); $ps.Runspace = $rs
  [void]$ps.AddScript({
    param($raiz, $tarefa, $mc, $cfg, $ids, $destino, $fecharJogo, $desligarSrv)
    . (Join-Path $raiz 'common.ps1')
    if (Test-Path (Join-Path $raiz 'servidor.ps1')) { . (Join-Path $raiz 'servidor.ps1') }
    . (Join-Path $raiz 'mover-saves.ps1')
    $desliguei = $false
    try {
      if ($fecharJogo) {
        $tarefa.fase = 'jogo'; $tarefa.texto = 'Fechando o jogo (ele salva os mundos antes)'
        foreach ($w in Get-MinecraftAberto) { try { [void](Get-Process -Id $w.ProcessId -ErrorAction Stop).CloseMainWindow() } catch { } }
        # Nunca força: fechar à força no meio do salvamento pode estragar o mundo.
        $limite = (Get-Date).AddSeconds(120)
        while (@(Get-MinecraftAberto).Count) {
          if ($tarefa.cancelar) { throw 'Cancelado. Nada foi movido.' }
          if ((Get-Date) -gt $limite) { throw 'O jogo não fechou em 2 minutos (talvez uma tela pedindo confirmação). Nada foi movido. Feche o jogo e tente de novo.' }
          Start-Sleep -Milliseconds 800
        }
        Start-Sleep -Seconds 2
      }
      if ($desligarSrv) {
        if ($tarefa.cancelar) { throw 'Cancelado. Nada foi movido.' }
        $tarefa.fase = 'servidor'; $tarefa.texto = 'Desligando o servidor (ele salva o mundo antes)'
        $desliguei = $true
        [void](Stop-Servidor 90)
      }
      if ($tarefa.cancelar) { throw 'Cancelado. Nada foi movido.' }
      $tarefa.fase = 'mover'
      $tarefa.msg = Move-Saves $mc $cfg $ids $destino $tarefa
    } catch {
      $tarefa.erro = $_.Exception.Message
    } finally {
      if ($desliguei) {
        $tarefa.fase = 'religar'; $tarefa.texto = 'Ligando o servidor de novo'
        try { [void](Start-Servidor $mc) } catch { $tarefa.erroSrv = $_.Exception.Message }
      }
      $tarefa.fim = $true
    }
  }).AddArgument($PSScriptRoot).AddArgument($t).AddArgument($Script:mc).AddArgument($cfg).AddArgument([string[]]@($p.itens | ForEach-Object { $_.id })).AddArgument($dest).AddArgument($Script:fecharJogo).AddArgument($Script:desligarSrv)
  $Script:moverPs = $ps
  $Script:moverAsync = $ps.BeginInvoke()

  $Script:moverInicio = Get-Date
  $passos.Atual = 0; $passos.Falhou = $false; $passos.Concluido = $false; $passos.Invalidate()
  $barra.Valor = 0; $barra.Texto = ''; $barra.Indeterminado = $true
  $lblMovTitulo.ForeColor = $cTexto; $lblMovTitulo.Text = 'Preparando'
  $lblMovRitmo.Text = ''; $lblMovArq.Text = ''
  $lblMovRitmo.Visible = $true; $lblMovArq.Visible = $true; $confMov.Visible = $false
  $btMovCancelar.Visible = $true; $btMovCancelar.Enabled = $true; $btMovOk.Visible = $false
  $cardSav.Visible = $false; $cardMov.Visible = $true
  $status.ForeColor = $cMuted; $status.Text = 'Movendo os saves. Não desligue o PC.'
  $timerMover.Start()
}
$btMover.Add_Click({ Start-MoverSaves })
$btMovCancelar.Add_Click({
  if (-not (Test-MovendoNoPainel)) { return }
  $Script:tarefaMover.cancelar = $true
  $btMovCancelar.Enabled = $false; $btMovCancelar.Text = 'Cancelando...'
})
$btMovOk.Add_Click({
  $cardMov.Visible = $false; $cardSav.Visible = $true
  $btMovCancelar.Text = 'Cancelar'
  Open-AbaSaves -Recarregar
})

function Update-AndamentoMover {
  $t = $Script:tarefaMover; if (-not $t) { return }
  if ($t.fase -eq 'mover' -and $t.etapa -gt 0) {
    $passos.Atual = [int]$t.etapa; $passos.Invalidate()
    $qual = $(if ($t.itens -gt 1) { " ($($t.itemAtual) de $($t.itens))" } else { '' })
    $lblMovTitulo.Text = "$($t.etapaNome) · $($t.rotuloItem)$qual"
    $tot = [long]$t.bytesTotal; $feito = [long]$t.bytesFeitos
    if ($tot -gt 0) {
      $barra.Indeterminado = $false; $barra.Valor = $feito / $tot
      $barra.Texto = "$([int][Math]::Floor(100 * $feito / $tot))% · $(Format-Bytes $feito) de $(Format-Bytes $tot)"
      $seg = 0; try { $seg = ((Get-Date) - [datetime]$t.inicioEtapa).TotalSeconds } catch { }
      if ($seg -gt 1.5 -and $feito -gt 0) {
        $ritmo = $feito / $seg; $falta = ($tot - $feito) / $ritmo
        $txtFalta = $(if ($falta -lt 60) { 'menos de 1 min' } else { "cerca de $([int][Math]::Ceiling($falta / 60)) min" })
        $lblMovRitmo.Text = "$(Format-Bytes ([long]$ritmo))/s · falta $txtFalta nesta etapa"
      } else { $lblMovRitmo.Text = 'Medindo a velocidade...' }
    } else {
      $barra.Indeterminado = $true; $barra.Texto = ''; $lblMovRitmo.Text = ''
    }
    $lblMovArq.Text = [string]$t.arquivo
    # Da troca em diante não tem mais o que cancelar: são segundos.
    if ($t.etapa -ge 4) { $btMovCancelar.Enabled = $false }
  } else {
    $lblMovTitulo.Text = [string]$t.texto
    $barra.Indeterminado = $true; $barra.Texto = ''
    $lblMovRitmo.Text = $(if ($t.fase -eq 'jogo') { 'Se aparecer alguma pergunta no jogo, responda para ele fechar.' } else { '' })
  }
  if ($t.fim) { Complete-MoverSaves }
}

function Complete-MoverSaves {
  $timerMover.Stop()
  $t = $Script:tarefaMover
  try { [void]$Script:moverPs.EndInvoke($Script:moverAsync) } catch { }
  try { $Script:moverPs.Runspace.Dispose(); $Script:moverPs.Dispose() } catch { }
  $r = $t.resultado
  $ok = [bool]($r -and $r.ok -and -not $t.erro)
  $cancelado = [bool]$t.cancelar -and -not $ok

  $barra.Indeterminado = $false
  $lblMovRitmo.Visible = $false; $lblMovArq.Visible = $false
  $confMov.Limpar()
  if ($ok) {
    $passos.Concluido = $true; $barra.Valor = 1; $barra.Texto = 'Pronto'
    $lblMovTitulo.ForeColor = $cVerde; $lblMovTitulo.Text = 'Saves movidos e conferidos'
    foreach ($f in @($r.feitos)) { $confMov.Adicionar(0, "$($f.rotulo): $($f.arquivos) arquivos agora em $($f.agora)") }
    $confMov.Adicionar(3, 'A pasta antiga ficou guardada. Apague em "Cópias antigas" depois de ver os mundos no jogo.')
  } else {
    $passos.Falhou = ($passos.Atual -gt 0); $barra.Texto = ''
    $lblMovTitulo.ForeColor = $(if ($cancelado) { $cTexto } else { $cErro })
    $lblMovTitulo.Text = $(if ($cancelado) { 'Mudança cancelada' } else { 'A mudança não deu certo' })
    foreach ($f in @($r.feitos)) { $confMov.Adicionar(0, "$($f.rotulo) foi movido antes do problema e está em $($f.agora).") }
    $erro = $(if ($cancelado) { 'Nada foi trocado no que faltava: os mundos continuam onde estavam.' } else { [string]$t.erro })
    $confMov.Adicionar($(if ($cancelado) { 1 } else { 2 }), $erro)
  }
  if ($t.erroSrv) { $confMov.Adicionar(2, "O servidor não ligou de novo: $($t.erroSrv) Ligue pela Central.") }
  elseif ($Script:desligarSrv) { $confMov.Adicionar(0, 'Servidor ligado de novo.') }
  $confMov.Visible = $true
  $btMovCancelar.Visible = $false; $btMovOk.Visible = $true
  $Script:savesCarregado = $false

  if ($Script:reabrir -ge 0) {
    $qual = $Script:reabrir; $Script:reabrir = -1
    Start-Jogador $qual -SemOcultar
    $status.ForeColor = $(if ($ok) { $cVerde } else { $cMuted })
    $status.Text = 'O jogo está abrindo de novo. Aperte F8 para mostrar ou ocultar este HUD.'
  } else {
    $status.ForeColor = $(if ($ok) { $cVerde } elseif ($cancelado) { $cMuted } else { $cErro })
    $status.Text = $(if ($ok) { [string]$t.msg } elseif ($cancelado) { 'Cancelado. Os mundos continuam onde estavam.' } else { 'A mudança parou. Veja o motivo acima.' })
  }
}

$timerMover = New-Object Windows.Forms.Timer; $timerMover.Interval = 300
$timerMover.Add_Tick({ Update-AndamentoMover })

# ---------- RODAPÉ FIXO ----------
$status = New-Lbl $form '' $M 476 712 22 $fSub $cMuted
$btPastaMc = New-Btn $form '' $M 508 $HB $HB $false 'pasta' 'Pasta do Minecraft'
$btShaders = New-Btn $form '' ($M + $HB + 8) 508 $HB $HB $false 'sol' 'Shaders'
$btSalvar  = New-Btn $form '' ($M + 2 * ($HB + 8)) 508 $HB $HB $false 'salvar' 'Salvar configurações'
$btCentral = New-Btn $form 'Central' ($M + 3 * ($HB + 8)) 508 136 $HB $false 'servidor' "Servidor online e galeria de construções`nAbre no navegador"
$btCentral.Visible = Test-Path (Join-Path $PSScriptRoot 'central.ps1') # só com o MCHostKit junto
$btIniciar = New-Btn $form 'Iniciar 2 jogadores' 456 508 280 $HB $true 'play' 'Abre os dois jogadores do zero'
$btIniciar.Font = $fBold

# ---------- dados & eventos ----------
# Cabeça da skin (do TLauncher, pelo apelido) ao lado de cada perfil; baixa em segundo plano.
$Script:versaoSkins = -1
function Update-CabecasPerfis {
  $Script:versaoSkins = [KitSkin]::Versao
  $perfis = @($cfg.perfis)
  $icones = New-Object 'Drawing.Image[]' $perfis.Count
  for ($k = 0; $k -lt $perfis.Count; $k++) { $icones[$k] = [KitSkin]::Cabeca([string]$perfis[$k].nome, 3) }
  $lbPerfis.Icones = $icones
  $lbPerfis.Invalidate()
  foreach ($l in $linhas) { $l.Skin.Conferir() }
}
$timerSkins = New-Object Windows.Forms.Timer; $timerSkins.Interval = 400
$timerSkins.Add_Tick({ if ([KitSkin]::Versao -ne $Script:versaoSkins) { Update-CabecasPerfis } })
$timerSkins.Start()

function Set-TemaMenu($m) {
  $m.Renderer = New-Object KitMenuRender; $m.Font = $fBase; $m.ShowImageMargin = $false
  # Traduz os itens na hora de abrir (os itens são criados depois desta chamada).
  $m.Add_Opening({ param($s, $e) foreach ($it in $s.Items) { if ($it.Text) { $it.Text = [KitTema]::Tr($it.Text) } } })
}

function Update-GaleriaPerfis {
  $lbPerfis.Items.Clear()
  foreach ($p in $cfg.perfis) {
    $tag = $(if ($p.usaSavesPadrao) { "$($p.nome) (principal)" } else { "$($p.nome)" })
    [void]$lbPerfis.Items.Add($tag)
    [KitSkin]::Atualizar([string]$p.nome)
  }
  Update-CabecasPerfis
  if ($lbPerfis.Items.Count -gt 0) { $lbPerfis.SelectedIndex = 0 }

  for ($i = 0; $i -lt 2; $i++) {
    $cb = $linhas[$i].Perfil; $atual = $(if ($cb.SelectedItem) { [string]$cb.SelectedItem } else { [string]$cfg.jogadores[$i].nome })
    $cb.Items.Clear()
    foreach ($p in $cfg.perfis) { [void]$cb.Items.Add([string]$p.nome) }
    $idx = $cb.Items.IndexOf($atual)
    if ($idx -lt 0 -and $cb.Items.Count -gt $i) { $idx = $i }
    if ($idx -ge 0) { $cb.SelectedIndex = $idx }
  }
}

function Update-ListaControles {
  $controles = @(Get-ControlesConhecidos $mc)
  for ($i = 0; $i -lt 2; $i++) {
    $cb = $linhas[$i].Controle; $cb.Items.Clear()
    [void]$cb.Items.Add('Sem controle')
    [void]$cb.Items.Add('Automático (detectar ao abrir)')
    $atual = [string]$cfg.jogadores[$i].controle
    $sel = if (-not $cfg.jogadores[$i].teclado -and ($atual -eq '__auto__' -or -not $atual)) { 1 } else { 0 }
    $n = 2
    foreach ($c in $controles) {
      [void]$cb.Items.Add(("{0}. {1}" -f ($n - 1), ($(if ($c.Nome) { $c.Nome } else { 'Controle' }))))
      if ($c.Uid -eq $atual) { $sel = $n }
      $n++
    }
    $cb.SelectedIndex = $sel
  }
  $Script:controles = $controles
}

function Update-ListaMonitores {
  $mons = @(Get-MonitoresDisponiveis)
  $Script:monitores = $mons
  foreach ($cb in @($cbMon1, $cbMon2)) { $cb.Items.Clear(); foreach ($m in $mons) { [void]$cb.Items.Add($m.Rotulo) } }
  if ($mons.Count -gt 0) {
    $cbMon1.SelectedIndex = [Math]::Min([Math]::Max([int]$cfg.monitorJ1, 0), $mons.Count - 1)
    $cbMon2.SelectedIndex = [Math]::Min([Math]::Max([int]$cfg.monitorJ2, 0), $mons.Count - 1)
  }
  Update-EstadoMonitores
}

function Update-EstadoMonitores {
  $porMonitor = ($cbDiv.SelectedIndex -eq 2)
  $lblMon1.Text = $(if ($porMonitor) { 'Monitor J1' } else { 'Monitor' })
  $cbMon2.Enabled = $porMonitor
  $lblMon2.ForeColor = $(if ($porMonitor) { $cMuted } else { [KitTema]::Desativado })
  Update-DicaFps
}

# Mostra ao lado do combo quanto de FPS cada jogador vai ter com os monitores escolhidos agora.
function Update-DicaFps {
  $modo = $Script:ModosFps[[Math]::Max($cbFps.SelectedIndex, 0)].Id
  $mons = @($Script:monitores)
  $txt = { param($hz) $f = Get-FpsMaximo $hz $modo; if ($f -ge $Script:FpsIlimitado) { 'ilimitado' } elseif ($f -gt 0) { "$f FPS" } else { 'sem mudança' } }
  if ($mons.Count -eq 0) { $lblFps.Text = ''; return }
  $h1 = Get-HzMonitor $mons[[Math]::Max($cbMon1.SelectedIndex, 0)].DeviceName
  if ($cbDiv.SelectedIndex -eq 2 -and $mons.Count -ge 2) {
    $h2 = Get-HzMonitor $mons[[Math]::Max($cbMon2.SelectedIndex, 0)].DeviceName
    $lblFps.Text = "J1 $(& $txt $h1) · J2 $(& $txt $h2)"
  } else {
    $lblFps.Text = "$h1 Hz · $(& $txt $h1)"
  }
}
$cbDiv.Add_SelectedIndexChanged({ Update-EstadoMonitores })
$cbFps.Add_SelectedIndexChanged({ Update-DicaFps })
$cbMon1.Add_SelectedIndexChanged({ Update-DicaFps })
$cbMon2.Add_SelectedIndexChanged({ Update-DicaFps })

function Save-PainelConfig {
  for ($i = 0; $i -lt 2; $i++) {
    $cfg.jogadores[$i].nome = [string]$linhas[$i].Perfil.SelectedItem
    $cfg.jogadores[$i].teclado = $linhas[$i].Teclado.Checked
    $idx = $linhas[$i].Controle.SelectedIndex
    $cfg.jogadores[$i].controle = if ($idx -eq 1) { '__auto__' } elseif ($idx -gt 1) { $Script:controles[$idx - 2].Uid } else { '' }
    # Teclado e mouse + Automático = travado só no teclado/mouse (evita pegar o controle do outro jogador).
    if ($cfg.jogadores[$i].teclado -and $cfg.jogadores[$i].controle -eq '__auto__') { $cfg.jogadores[$i].controle = ''; $linhas[$i].Controle.SelectedIndex = 0 }
  }
  $divValor = switch ($cbDiv.SelectedIndex) { 1 { 'horizontal' } 2 { 'monitores' } default { 'vertical' } }
  $cfg | Add-Member -Force -NotePropertyName versao -NotePropertyValue ([string]$cbVer.SelectedItem)
  $cfg | Add-Member -Force -NotePropertyName divisao -NotePropertyValue $divValor
  $cfg | Add-Member -Force -NotePropertyName telaCheia -NotePropertyValue ([bool]$chkTelaCheia.Checked)
  $cfg | Add-Member -Force -NotePropertyName travarMouse -NotePropertyValue ([bool]$chkTravarMouse.Checked)
  $cfg | Add-Member -Force -NotePropertyName monitorJ1 -NotePropertyValue ([Math]::Max($cbMon1.SelectedIndex, 0))
  $cfg | Add-Member -Force -NotePropertyName monitorJ2 -NotePropertyValue ([Math]::Max($cbMon2.SelectedIndex, 0))
  $cfg | Add-Member -Force -NotePropertyName fps -NotePropertyValue $Script:ModosFps[[Math]::Max($cbFps.SelectedIndex, 0)].Id
  $erros = @(Test-Kit $cfg)
  if ($erros.Count) { $status.ForeColor = $cErro; $status.Text = $erros -join ' '; return $false }
  Save-KitConfig $cfg
  $aviso = Set-ControlesNoControlify $mc $cfg
  $status.ForeColor = $cMuted
  $status.Text = $(if ($aviso) { "Salvo. $aviso" } else { "Salvo: $($cfg.jogadores[0].nome) vs $($cfg.jogadores[1].nome) ($($cfg.versao))." })
  return $true
}

$btAddPerf.Add_Click({
  $novo = $txtNovo.Text.Trim()
  if (-not $novo) { $status.ForeColor = $cErro; $status.Text = 'Digite um nome para o novo perfil.'; return }
  if ($cfg.perfis | Where-Object { $_.nome -eq $novo }) { $status.ForeColor = $cErro; $status.Text = "O perfil '$novo' já existe."; return }
  $cfg.perfis = @($cfg.perfis) + @([pscustomobject]@{ nome = $novo; usaSavesPadrao = $false })
  Save-KitConfig $cfg; $txtNovo.Text = ''; Update-GaleriaPerfis
  $status.ForeColor = $cMuted; $status.Text = "Perfil '$novo' adicionado à galeria."
})

$btRemPerf.Add_Click({
  if ($lbPerfis.SelectedIndex -lt 0) { return }
  if (@($cfg.perfis).Count -le 2) { $status.ForeColor = $cErro; $status.Text = 'Mantenha pelo menos 2 perfis na galeria.'; return }
  $p = $cfg.perfis[$lbPerfis.SelectedIndex]
  if ($p.usaSavesPadrao) { $status.ForeColor = $cErro; $status.Text = "O perfil principal '$($p.nome)' não pode ser removido."; return }
  $cfg.perfis = @($cfg.perfis | Where-Object { $_.nome -ne $p.nome })
  Save-KitConfig $cfg; Update-GaleriaPerfis
  $status.ForeColor = $cMuted; $status.Text = "Perfil '$($p.nome)' removido da lista (saves preservados)."
})

$btAbrirGal.Add_Click({
  if ($lbPerfis.SelectedIndex -lt 0) { return }
  $p = $cfg.perfis[$lbPerfis.SelectedIndex]
  Start-Process explorer.exe (Join-Path (Get-PastaPerfil $mc $cfg $p.nome) 'saves')
})

$Script:releaseNova = $null
$Script:pastaApp = Split-Path -Parent $PSScriptRoot

function Invoke-AplicarRelease($rel) {
  if (-not $rel) { return }
  $msg = "Nova versão disponível: $($rel.Tag) (atual: v$Script:KitVersao).`n`nDeseja atualizar o MC SplitKit agora?`nSuas configurações e saves serão preservados."
  $res = [Windows.Forms.MessageBox]::Show($form, (T $msg), (T 'Atualização do MC SplitKit'), 'YesNo', 'Question')
  if ($res -ne 'Yes') { return }
  $status.ForeColor = $cMuted; $status.Text = "Baixando atualização $($rel.Tag)..."
  $form.Refresh()
  try {
    [void](Install-AtualizacaoRelease $rel $Script:pastaApp)
    [Windows.Forms.MessageBox]::Show($form, (T "MC SplitKit atualizado para $($rel.Tag). O HUD será reiniciado."), (T 'Atualização concluída'), 'OK', 'Information') | Out-Null
    $Script:sairDeVerdade = $true
    # Solta a trava de painel único antes, para o painel novo não achar que este ainda está aberto.
    try { $Script:travaPainel.ReleaseMutex() } catch { }
    Start-Process wscript.exe -ArgumentList "//B //Nologo `"$PSScriptRoot\silencio.vbs`" `"$PSScriptRoot\painel.ps1`""
    $form.Close()
  } catch {
    $status.ForeColor = $cErro; $status.Text = "Falha ao atualizar: $($_.Exception.Message)"
  }
}

function Test-AtualizacaoRelease([switch]$Manual) {
  if (-not $Manual -and (Test-Path (Join-Path $Script:pastaApp 'noupdate'))) { return }
  if ($Manual) { $status.ForeColor = $cMuted; $status.Text = 'Verificando releases no GitHub...'; $form.Refresh() }
  $rel = Get-ReleaseMaisRecente
  if (-not $rel) {
    if ($Manual) { $status.ForeColor = $cMuted; $status.Text = "Nenhuma release publicada ainda (atual: v$Script:KitVersao)." }
    return
  }
  if ($rel.Disponivel) {
    $Script:releaseNova = $rel
    $btUpdateTopo.Text = "Atualizar para $($rel.Tag)"
    $btUpdateTopo.Visible = $true; $lblAtalho.Visible = $false
    $status.ForeColor = $cVerde; $status.Text = "Nova versão disponível: $($rel.Tag)."
    Invoke-AplicarRelease $rel
  } elseif ($Manual) {
    $status.ForeColor = $cMuted; $status.Text = "Você já está na versão mais recente (v$Script:KitVersao)."
  }
}

function Set-PastaMinecraftAtiva([string]$novaPasta) {
  if (-not $novaPasta -or -not (Test-Path $novaPasta)) { return }
  Set-Variable -Scope Script -Name mc -Value $novaPasta
  $cfg | Add-Member -Force -NotePropertyName pastaMinecraft -NotePropertyValue $Script:mc
  Save-KitConfig $cfg
  $status.ForeColor = $cMuted; $status.Text = 'Verificando mods na pasta selecionada...'; $form.Refresh()
  try { [void](Install-ModsKit $Script:mc) } catch { }
  Update-ListaVersoes
  Update-ListaControles
  $status.ForeColor = $cMuted
  $status.Text = "Pasta ativa: $Script:mc ($($cbVer.Items.Count) versão(ões))"
}

$btPastaMc.Add_Click({
  $menuPastas = New-Object Windows.Forms.ContextMenuStrip; Set-TemaMenu $menuPastas
  $detectadas = @(Get-PastasMinecraftDetectadas $Script:mc)
  foreach ($d in $detectadas) {
    $marc = $(if ($d.Caminho.TrimEnd('\') -ieq $Script:mc.TrimEnd('\')) { '✓ ' } else { '   ' })
    $mi = $menuPastas.Items.Add("$marc$($d.Rotulo)  ($($d.Caminho))")
    $camCap = $d.Caminho
    $mi.Add_Click({ Set-PastaMinecraftAtiva $camCap }.GetNewClosure())
  }
  if ($detectadas.Count -gt 0) { [void]$menuPastas.Items.Add((New-Object Windows.Forms.ToolStripSeparator)) }
  $miOutra = $menuPastas.Items.Add('Escolher outra pasta...')
  $miOutra.Add_Click({
    $dlg = New-Object Windows.Forms.FolderBrowserDialog
    $dlg.Description = (T 'Selecione a pasta do Minecraft (que contém versions, libraries e mods)')
    if (Test-Path $Script:mc) { $dlg.SelectedPath = $Script:mc }
    if ($dlg.ShowDialog($form) -eq 'OK' -and $dlg.SelectedPath) {
      Set-PastaMinecraftAtiva $dlg.SelectedPath
    }
  })
  $menuPastas.Show($btPastaMc, (New-Object Drawing.Point(0, -$menuPastas.PreferredSize.Height)))
})
$btShaders.Add_Click({
  $menuSh = New-Object Windows.Forms.ContextMenuStrip; Set-TemaMenu $menuSh
  foreach ($sh in $Script:ShadersRecomendados) {
    $mi = $menuSh.Items.Add("Baixar e aplicar: $($sh.Nome)")
    $idCap = $sh.Id; $nomeCap = $sh.Nome
    $mi.Add_Click({
      $status.ForeColor = $cMuted; $status.Text = "Baixando Iris, Sodium e $nomeCap..."; $form.Refresh()
      try {
        [void](Install-PacoteShader $Script:mc $idCap)
        $status.ForeColor = $cVerde; $status.Text = "Shader aplicado: $nomeCap (pronto ao abrir o jogo)."
      } catch {
        $status.ForeColor = $cErro; $status.Text = "Erro ao instalar shader: $($_.Exception.Message)"
      }
    }.GetNewClosure())
  }
  [void]$menuSh.Items.Add((New-Object Windows.Forms.ToolStripSeparator))
  $miOff = $menuSh.Items.Add('Desativar shaders')
  $miOff.Add_Click({
    Set-IrisPropriedade $Script:mc @{ 'enableShaders' = 'false' }
    $status.ForeColor = $cMuted; $status.Text = 'Shaders desativados no iris.properties.'
  })
  $miPastaSh = $menuSh.Items.Add('Abrir pasta shaderpacks')
  $miPastaSh.Add_Click({
    $p = Join-Path $Script:mc 'shaderpacks'
    New-Item -ItemType Directory -Force -Path $p | Out-Null
    Start-Process explorer.exe $p
  })
  $menuSh.Show($btShaders, (New-Object Drawing.Point(0, -$menuSh.PreferredSize.Height)))
})

$btUpdateTopo.Add_Click({ Invoke-AplicarRelease $Script:releaseNova })
$btCheckUpd.Add_Click({ Test-AtualizacaoRelease -Manual })
$btAtualizar.Add_Click({
  Update-ListaControles; Update-ListaMonitores
  $winCtrls = @(Get-ControlesConectadosWindows)
  $status.ForeColor = $cMuted
  $extra = $(if ($winCtrls.Count -gt 0) { " | Conectados agora: $($winCtrls -join ', ')" } else { '' })
  $status.Text = "$($Script:controles.Count) no Controlify | $($Script:monitores.Count) monitor(es)$extra"
})
$btJanelas.Add_Click({ $r = Set-JanelasLadoALado -Forcar; if ($r) { $status.ForeColor = $cMuted; $status.Text = $r } })
$btSalvar.Add_Click({ [void](Save-PainelConfig) })
# Central: site local com o servidor e a galeria. Se já estiver aberta, só abre o navegador.
function Open-Central {
  $status.ForeColor = $cMuted
  $status.Text = 'Abrindo a Central no navegador...'
  Start-Process wscript.exe -ArgumentList "//B //Nologo `"$PSScriptRoot\silencio.vbs`" `"$PSScriptRoot\central.ps1`" -Abrir"
}
$btCentral.Add_Click({ Open-Central })
# 0 = os dois jogadores do zero; 1 ou 2 = só esse jogador, sem fechar o outro (se já estiver aberto, só traz para frente).
# -SemOcultar: o HUD continua na tela (usado no fim da mudança de saves, para mostrar o resultado).
function Start-Jogador([int]$qual, [switch]$SemOcultar) {
  if ((Test-MovendoNoPainel) -or (Test-MoverEmAndamento)) { $status.ForeColor = $cErro; $status.Text = 'Os saves estão sendo movidos. Espere terminar para abrir o jogo.'; return }
  if (-not (Save-PainelConfig)) { return }
  $Script:jogoIniciado = $true
  $Script:semJogoTicks = 0
  $status.ForeColor = $cMuted
  $status.Text = $(if ($qual -eq 0) { 'Jogos iniciados. Aperte F8 para abrir/ocultar este HUD.' } else { "Abrindo o Jogador $qual. Aperte F8 para abrir/ocultar este HUD." })
  if (-not $SemOcultar) { $form.Hide() }
  Start-Process wscript.exe -ArgumentList "//B //Nologo `"$PSScriptRoot\silencio.vbs`" `"$PSScriptRoot\jogar.ps1`" -Jogador $qual"
}
$btIniciar.Add_Click({ Start-Jogador 0 })

Update-GaleriaPerfis
Update-ListaControles
Update-ListaMonitores
$nP = @($cfg.perfis).Count; $nC = @($Script:controles).Count
$status.Text = "$nP $(if ($nP -eq 1) { 'perfil' } else { 'perfis' }) · $nC $(if ($nC -eq 1) { 'controle' } else { 'controles' }) · $($cfg.versao)"
# PC desligou no meio de uma troca de pasta: desfaz antes de qualquer coisa (só se ninguém estiver movendo agora).
if (-not (Test-MoverEmAndamento)) {
  try { $rep = Repair-MoverInterrompido; if ($rep) { $status.ForeColor = $cVerde; $status.Text = $rep } } catch { }
}
Set-Aba ([Math]::Min([Math]::Max($AbaInicial, 0), 3))

$Script:jogoIniciado = [bool]$SegundoPlano
$Script:semJogoTicks = 0
$timer = New-Object Windows.Forms.Timer; $timer.Interval = 2000
$timer.Add_Tick({
  $r = Set-JanelasLadoALado
  if ($r -and $r -like 'Janelas organizadas*') { $status.Text = $r }
  # Durante a mudança de saves o jogo fica fechado de propósito: o HUD não pode sair sozinho.
  if ($Script:jogoIniciado -and -not $form.Visible -and -not (Test-MovendoNoPainel)) {
    $rodando = @(Get-Process javaw, java -ErrorAction SilentlyContinue)
    if ($rodando.Count -gt 0) { $Script:semJogoTicks = 0 }
    else {
      $Script:semJogoTicks++
      # Dá ~20s iniciais para o jogo subir; depois que todos fecharem, encerra o HUD da bandeja automaticamente.
      if ($Script:semJogoTicks -ge 12) { $Script:sairDeVerdade = $true; $form.Close() }
    }
  }
})
$timer.Start()

# Troca de idioma: menu com os idiomas (o atual marcado) e o aviso de que o painel reabre, na mesma aba.
function Switch-Idioma([string]$novo) {
  if ($novo -eq [KitTema]::Idioma) { return }
  if (Test-MovendoNoPainel) { $form.Show(); Set-Aba 3; $status.ForeColor = $cErro; $status.Text = 'Espere a mudança de saves terminar (ou cancele) antes de fechar.'; return }
  $cfg | Add-Member -Force -NotePropertyName idioma -NotePropertyValue $novo
  Save-KitConfig $cfg
  $aba = 0; for ($t = 0; $t -lt 4; $t++) { if ($pags[$t].Visible) { $aba = $t } }
  try { $Script:travaPainel.ReleaseMutex() } catch { }
  Start-Process wscript.exe -ArgumentList "//B //Nologo `"$PSScriptRoot\silencio.vbs`" `"$PSScriptRoot\painel.ps1`" -AbaInicial $aba"
  $Script:sairDeVerdade = $true; $form.Close()
}
function Add-ItensIdioma($itens) {
  foreach ($par in @(@('pt', 'Português (Brasil)'), @('en', 'English'))) {
    $it = New-Object Windows.Forms.ToolStripMenuItem($par[1])
    $it.Checked = ($par[0] -eq [KitTema]::Idioma)
    $cod = $par[0]; $it.Add_Click({ Switch-Idioma $cod }.GetNewClosure())
    [void]$itens.Add($it)
  }
  [void]$itens.Add((New-Object Windows.Forms.ToolStripSeparator))
  $nota = New-Object Windows.Forms.ToolStripMenuItem('Reabre o painel')
  $nota.Enabled = $false; [void]$itens.Add($nota)
}
$menuIdioma = New-Object Windows.Forms.ContextMenuStrip; Set-TemaMenu $menuIdioma; $menuIdioma.ShowCheckMargin = $true
Add-ItensIdioma $menuIdioma.Items
$btIdioma.Add_Click({ $menuIdioma.Show($btIdioma, (New-Object Drawing.Point($btIdioma.Width, ($btIdioma.Height + 4))), [Windows.Forms.ToolStripDropDownDirection]::BelowLeft) })

if ($Captura) {
  $form.Add_Shown({
    $form.Refresh(); Start-Sleep -Milliseconds 300; [Windows.Forms.Application]::DoEvents()
    # MCSK_CAPTURA_MENU=idioma abre o menu de idioma antes da captura (imagens de conferência).
    if ($env:MCSK_CAPTURA_MENU -eq 'idioma') { $btIdioma.PerformClick(); Start-Sleep -Milliseconds 300; [Windows.Forms.Application]::DoEvents() }
    # Captura da tela (não DrawToBitmap) para mostrar a moldura real do Windows.
    $b = $form.Bounds
    $bmp = New-Object Drawing.Bitmap($b.Width, $b.Height)
    $g = [Drawing.Graphics]::FromImage($bmp); $g.CopyFromScreen($b.X, $b.Y, 0, 0, $b.Size); $g.Dispose()
    $bmp.Save((Join-Path $Script:KitDir "painel.png"))
    if ([KitTema]::Idioma -ne 'pt') { [IO.File]::WriteAllLines((Join-Path $Script:KitDir 'faltam.txt'), [string[]]@([KitTema]::Faltam), (New-Object Text.UTF8Encoding($false))) }
    $form.Close()
  })
  [void]$form.ShowDialog()
  return
}

$Script:sairDeVerdade = $false
$tray = New-Object Windows.Forms.NotifyIcon
$tray.Icon = $(if ($Script:iconeApp) { $Script:iconeApp } else { [Drawing.SystemIcons]::Application })
$tray.Text = (T 'MC SplitKit (F8 para abrir/ocultar)')
$tray.Visible = $true

$menu = New-Object Windows.Forms.ContextMenuStrip; Set-TemaMenu $menu
$miToggle = $menu.Items.Add('Abrir / Ocultar (F8)')
$miIniciar = $menu.Items.Add('Iniciar 2 jogadores')
$miJ1 = $menu.Items.Add('Abrir só o Jogador 1')
$miJ2 = $menu.Items.Add('Abrir só o Jogador 2')
$miCentral = $menu.Items.Add('Central (servidor e galeria)')
$miSair = $menu.Items.Add('Sair')
$miCentral.Visible = $btCentral.Visible
$miCentral.Add_Click({ Open-Central })
$miIdioma = New-Object Windows.Forms.ToolStripMenuItem('Idioma · Language')
$miIdioma.DropDown.Renderer = $menuIdioma.Renderer; $miIdioma.DropDown.Font = $fBase
Add-ItensIdioma $miIdioma.DropDownItems
$miIdioma.Add_DropDownOpening({ param($s, $e) foreach ($it in $s.DropDownItems) { if ($it.Text) { $it.Text = [KitTema]::Tr($it.Text) } } })
$menu.Items.Insert($menu.Items.IndexOf($miSair), $miIdioma)
$miJ1.Add_Click({ Start-Jogador 1 })
$miJ2.Add_Click({ Start-Jogador 2 })
$tray.ContextMenuStrip = $menu

function Switch-Painel {
  # Minimizado conta como visível para o WinForms: o F8 traz de volta em vez de ocultar.
  if ($form.Visible -and $form.WindowState -ne 'Minimized') { $form.Hide() }
  else { Set-TravaMouseJanela ([IntPtr]::Zero); $form.Show(); $form.Trazer() }
}

$miToggle.Add_Click({ Switch-Painel })
$tray.Add_DoubleClick({ Switch-Painel })
$miIniciar.Add_Click({ $btIniciar.PerformClick() })
$miSair.Add_Click({ $Script:sairDeVerdade = $true; $form.Close() })

$form.Add_FormClosing({
  param($s, $e)
  if (Test-MovendoNoPainel) {
    $e.Cancel = $true; $Script:sairDeVerdade = $false
    $form.Show(); Set-Aba 3
    $status.ForeColor = $cErro; $status.Text = 'Espere a mudança de saves terminar (ou cancele) antes de fechar.'
    return
  }
  if (-not $Script:sairDeVerdade -and $e.CloseReason -eq 'UserClosing') {
    $jogoAberto = (@(Get-JanelasMinecraft).Count -gt 0)
    if ($jogoAberto) {
      $e.Cancel = $true
      $form.Hide()
    }
  }
})

# Guarda o handle: depois de fechar, a janela já foi descartada e $form.Handle daria erro.
$Script:hwndPainel = [IntPtr]::Zero
$form.Add_HandleCreated({ $Script:hwndPainel = $form.Handle; [void][KitHotkey]::RegisterHotKey($form.Handle, 1, 0, 0x77) })
$form.add_HotkeyPressed({ Switch-Painel })
$form.add_MostrarPedido({
  param($aba)
  Set-Aba $aba
  if (-not $form.Visible) { Switch-Painel } else { $form.Trazer() }
})

if (-not $SegundoPlano) {
  $updTimer = New-Object Windows.Forms.Timer; $updTimer.Interval = 1200
  $updTimer.Add_Tick({
    $updTimer.Stop(); $updTimer.Dispose()
    Test-AtualizacaoRelease
  })
  $form.Add_Shown({ $form.Trazer(); $updTimer.Start() })
}

try {
  $ctx = New-Object Windows.Forms.ApplicationContext
  $form.Add_FormClosed({ $ctx.ExitThread() })
  if ($SegundoPlano) { [void]$form.Handle } else { $form.Show() }
  [Windows.Forms.Application]::Run($ctx)
} finally {
  if ($Script:hwndPainel -ne [IntPtr]::Zero) { [void][KitHotkey]::UnregisterHotKey($Script:hwndPainel, 1) }
  try { $timer.Stop() } catch { }
  try { $tray.Visible = $false; $tray.Dispose() } catch { }
}
