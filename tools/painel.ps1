# MC SplitKit - painel HUD em 3 passos (Jogadores, Galeria, Jogo e Tela) + bandeja + F8.
param([switch]$Captura, [switch]$SegundoPlano, [int]$AbaInicial = 0)
. (Join-Path $PSScriptRoot 'common.ps1')
Add-Type -AssemblyName System.Windows.Forms, System.Drawing

if (-not ('KitHotkey' -as [type])) {
  Add-Type -ReferencedAssemblies System.Windows.Forms, System.Drawing @'
using System; using System.Runtime.InteropServices; using System.Windows.Forms;
public static class KitHotkey {
  [DllImport("user32.dll")] public static extern bool RegisterHotKey(IntPtr h, int id, uint mod, uint vk);
  [DllImport("user32.dll")] public static extern bool UnregisterHotKey(IntPtr h, int id);
}
public class KitForm : Form {
  public event Action HotkeyPressed;
  [DllImport("dwmapi.dll")] static extern int DwmSetWindowAttribute(IntPtr h, int attr, ref int val, int size);
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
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
    base.WndProc(ref m);
  }
}
'@
}
# Na captura, coordenadas reais de tela para o CopyFromScreen bater com a janela.
if ($Captura) { [void][KitForm]::SetProcessDPIAware() }

$cfg = Read-KitConfig
$mc  = if ($cfg.pastaMinecraft) { $cfg.pastaMinecraft } else { Get-PastaMinecraft }
$Script:organizadas = @{}

function Get-JanelasMinecraft {
  Get-Process javaw, java -ErrorAction SilentlyContinue |
    Where-Object { $_.MainWindowHandle -ne 0 -and $_.MainWindowTitle -like 'Minecraft*' } |
    Sort-Object StartTime
}

function Set-JanelasLadoALado([switch]$Forcar) {
  $jan = @(Get-JanelasMinecraft)
  if ($jan.Count -lt 2) { return "Janelas do Minecraft abertas: $($jan.Count) de 2." }
  $chave = ($jan[0..1] | ForEach-Object { $_.Id }) -join ','
  if (-not $Forcar -and $Script:organizadas[$chave]) { return $null }
  Set-JanelasDivididas $jan $cfg
  $Script:organizadas[$chave] = $true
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
$form.Text = 'MC SplitKit'; $form.FormBorderStyle = 'FixedDialog'; $form.MaximizeBox = $false; $form.MinimizeBox = $false; $form.TopMost = $true
$form.ShowInTaskbar = $false; $form.StartPosition = 'CenterScreen'; $form.ClientSize = New-Object Drawing.Size(760, 572)
$form.BackColor = $cFundo; $form.ForeColor = $cTexto; $form.Font = $fBase
$Script:iconeApp = $null
$icoArq = Join-Path (Split-Path -Parent $PSScriptRoot) 'assets\mc-splitkit.ico'
if (Test-Path $icoArq) { try { $Script:iconeApp = New-Object Drawing.Icon($icoArq); $form.Icon = $Script:iconeApp } catch { } }

function New-Lbl($pai, $txt, $x, $y, $w, $h, $fonte, $cor) {
  $l = New-Object KitRotulo
  $l.Text = $txt; $l.Location = New-Object Drawing.Point($x, $y); $l.Size = New-Object Drawing.Size($w, $h)
  $l.Font = $fonte; $l.ForeColor = $cor; $l.TextAlign = 'MiddleLeft'
  $pai.Controls.Add($l); return $l
}

function New-Btn($pai, $txt, $x, $y, $w, $h, $principal) {
  $b = New-Object KitBotao
  $b.Text = $txt; $b.Location = New-Object Drawing.Point($x, $y); $b.Size = New-Object Drawing.Size($w, $h)
  $b.Verde = [bool]$principal; $b.Font = $fBase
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
[void](New-Lbl $form "MC SplitKit v$Script:KitVersao" 22 12 400 30 $fTitulo $cTexto)
[void](New-Lbl $form 'F8 abre ou oculta o HUD por cima do jogo' 22 42 460 20 $fSub $cMuted)
$btUpdateTopo = New-Btn $form 'Atualizar' 548 16 190 36 $true
$btUpdateTopo.Visible = $false

$tabBtns = @()
$tabNomes = @('Jogadores', 'Perfis', 'Jogo e Tela')
for ($t = 0; $t -lt 3; $t++) {
  $tb = New-Btn $form $tabNomes[$t] (22 + $t * 242) 74 230 38 $false
  $tb.Font = $fBold
  $tabBtns += $tb
}

$pags = @()
for ($t = 0; $t -lt 3; $t++) {
  $pg = New-Object Windows.Forms.Panel
  $pg.Location = '22,124'; $pg.Size = '716,352'; $pg.BackColor = $cFundo; $pg.Visible = ($t -eq 0)
  $form.Controls.Add($pg)
  $pags += $pg
}

function Set-Aba([int]$idx) {
  for ($t = 0; $t -lt 3; $t++) {
    $pags[$t].Visible = ($t -eq $idx)
    $tabBtns[$t].Selecionado = ($t -eq $idx)
    $tabBtns[$t].Invalidate()
  }
}
for ($t = 0; $t -lt 3; $t++) { $iCap = $t; $tabBtns[$t].Add_Click({ Set-Aba $iCap }.GetNewClosure()) }

# ---------- ABA 1: JOGADORES (2 cards lado a lado, com a skin de cada perfil) ----------
$linhas = @()
for ($i = 0; $i -lt 2; $i++) {
  $card = New-Card $pags[0] ($i * 366) 0 350 352

  $lado = $(if ($i -eq 0) { 'Jogador 1 (Principal)' } else { 'Jogador 2' })
  [void](New-Lbl $card $lado 16 12 318 28 $fBold $cTexto)

  $skin = New-Object KitSkinView
  $skin.Location = '16,48'; $skin.Size = '104,184'; $skin.Font = $fSub; $card.Controls.Add($skin)

  [void](New-Lbl $card 'Perfil offline' 134 48 200 20 $fSub $cMuted)
  $cbPerf = New-Combo $card 134 70 200
  [void](New-Lbl $card 'Controle' 134 122 200 20 $fSub $cMuted)
  $cbCtrl = New-Combo $card 134 144 200

  $tec = New-Check $card 'Usar teclado e mouse' 16 248 318 $cfg.jogadores[$i].teclado

  $btSavesJ = New-Btn $card 'Abrir pasta de saves' 16 292 318 38 $false
  $idxCap = $i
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
$cardGal = New-Card $pags[1] 0 0 716 352

[void](New-Lbl $cardGal 'Cada perfil mantém seus próprios mundos e inventário' 16 12 684 22 $fSub $cMuted)
$lbPerfis = New-Object KitLista
$lbPerfis.Location = '16,42'; $lbPerfis.Size = '420,246'; $lbPerfis.Font = $fBase
$cardGal.Controls.Add($lbPerfis)

[void](New-Lbl $cardGal 'Novo perfil offline' 452 42 248 22 $fSub $cMuted)
$txtNovo = New-Object KitCampo
$txtNovo.Location = '452,66'; $txtNovo.Size = '248,38'; $txtNovo.Font = $fBase
$cardGal.Controls.Add($txtNovo)

$btAddPerf = New-Btn $cardGal '+ Adicionar perfil' 452 114 248 38 $true
$btAbrirGal = New-Btn $cardGal 'Abrir saves do perfil' 452 160 248 38 $false
$btRemPerf = New-Btn $cardGal 'Remover selecionado' 16 298 248 38 $false

# ---------- ABA 3: JOGO E TELA ----------
$cardCfg = New-Card $pags[2] 0 0 716 352

[void](New-Lbl $cardCfg 'Versão do Minecraft' 18 12 336 22 $fBold $cTexto)
$cbVer = New-Combo $cardCfg 18 38 336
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

[void](New-Lbl $cardCfg 'Modo de tela' 18 84 336 22 $fBold $cTexto)
$cbDiv = New-Combo $cardCfg 18 110 336
[void]$cbDiv.Items.Add('Vertical (lado a lado)')
[void]$cbDiv.Items.Add('Horizontal (em cima / embaixo)')
[void]$cbDiv.Items.Add('Um jogo por monitor')
$cbDiv.SelectedIndex = switch ($cfg.divisao) { 'horizontal' { 1 } 'monitores' { 2 } default { 0 } }

$lblMon1 = New-Lbl $cardCfg 'Monitor do Jogador 1' 362 12 336 22 $fBold $cTexto
$cbMon1 = New-Combo $cardCfg 362 38 336
$lblMon2 = New-Lbl $cardCfg 'Monitor do Jogador 2' 362 84 336 22 $fBold $cTexto
$cbMon2 = New-Combo $cardCfg 362 110 336

[void](New-Lbl $cardCfg 'Limite de FPS' 18 156 336 22 $fBold $cTexto)
$cbFps = New-Combo $cardCfg 18 182 336
foreach ($k in $Script:ModosFps) { [void]$cbFps.Items.Add($k.Rotulo) }
$cbFps.SelectedIndex = [Math]::Max(0, [array]::IndexOf(@($Script:ModosFps | ForEach-Object { $_.Id }), [string]$cfg.fps))
$lblFps = New-Lbl $cardCfg '' 362 182 336 36 $fSub $cMuted

$chkTelaCheia = New-Check $cardCfg 'Tela cheia sem bordas (cobre a barra de tarefas)' 18 230 680 $cfg.telaCheia
$chkTravarMouse = New-Check $cardCfg 'Travar mouse no jogador de teclado (F8 ou Alt+Tab libera)' 18 262 680 $cfg.travarMouse

$btAtualizar = New-Btn $cardCfg 'Atualizar controles' 18 300 216 38 $false
$btJanelas   = New-Btn $cardCfg 'Reorganizar janelas' 250 300 216 38 $false
$btCheckUpd  = New-Btn $cardCfg 'Buscar atualização' 482 300 216 38 $false

# ---------- RODAPÉ FIXO ----------
$status = New-Lbl $form '' 22 486 716 24 $fSub $cMuted
$btPastaMc = New-Btn $form 'Pasta do Minecraft' 22 518 196 40 $false
$btShaders = New-Btn $form 'Shaders' 226 518 130 40 $false
$btSalvar  = New-Btn $form 'Salvar' 364 518 120 40 $false
$btIniciar = New-Btn $form 'Iniciar 2 jogadores' 492 518 246 40 $true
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

function Set-TemaMenu($m) { $m.Renderer = New-Object KitMenuRender; $m.Font = $fBase; $m.ShowImageMargin = $false }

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
  $lblMon1.Text = $(if ($porMonitor) { 'Monitor do Jogador 1' } else { 'Monitor da tela dividida' })
  $cbMon2.Enabled = $porMonitor
  $lblMon2.ForeColor = $(if ($porMonitor) { $cTexto } else { $cMuted })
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
    $lblFps.Text = "J1: $(& $txt $h1) | J2: $(& $txt $h2)"
  } else {
    $lblFps.Text = "$h1 Hz: $(& $txt $h1) por jogador"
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
  $res = [Windows.Forms.MessageBox]::Show($form, $msg, 'Atualização do MC SplitKit', 'YesNo', 'Question')
  if ($res -ne 'Yes') { return }
  $status.ForeColor = $cMuted; $status.Text = "Baixando atualização $($rel.Tag)..."
  $form.Refresh()
  try {
    [void](Install-AtualizacaoRelease $rel $Script:pastaApp)
    [Windows.Forms.MessageBox]::Show($form, "MC SplitKit atualizado para $($rel.Tag). O HUD será reiniciado.", 'Atualização concluída', 'OK', 'Information') | Out-Null
    $Script:sairDeVerdade = $true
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
    $btUpdateTopo.Visible = $true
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
    $dlg.Description = 'Selecione a pasta do Minecraft (que contém versions, libraries e mods)'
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
$btIniciar.Add_Click({
  if (-not (Save-PainelConfig)) { return }
  $Script:jogoIniciado = $true
  $Script:semJogoTicks = 0
  $status.ForeColor = $cMuted; $status.Text = 'Jogos iniciados. Aperte F8 para abrir/ocultar este HUD.'
  $form.Hide()
  Start-Process wscript.exe -ArgumentList "//B //Nologo `"$PSScriptRoot\silencio.vbs`" `"$PSScriptRoot\jogar.ps1`""
})

Update-GaleriaPerfis
Update-ListaControles
Update-ListaMonitores
Set-Aba ([Math]::Min([Math]::Max($AbaInicial, 0), 2))
$status.Text = "$($cfg.perfis.Count) perfil(is) | $($Script:controles.Count) controle(s) | $($cfg.versao)"

$Script:jogoIniciado = [bool]$SegundoPlano
$Script:semJogoTicks = 0
$timer = New-Object Windows.Forms.Timer; $timer.Interval = 2000
$timer.Add_Tick({
  $r = Set-JanelasLadoALado
  if ($r -and $r -like 'Janelas organizadas*') { $status.Text = $r }
  if ($Script:jogoIniciado -and -not $form.Visible) {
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

if ($Captura) {
  $form.Add_Shown({
    $form.Refresh(); Start-Sleep -Milliseconds 300; [Windows.Forms.Application]::DoEvents()
    # Captura da tela (não DrawToBitmap) para mostrar a moldura real do Windows.
    $b = $form.Bounds
    $bmp = New-Object Drawing.Bitmap($b.Width, $b.Height)
    $g = [Drawing.Graphics]::FromImage($bmp); $g.CopyFromScreen($b.X, $b.Y, 0, 0, $b.Size); $g.Dispose()
    $bmp.Save((Join-Path $Script:KitDir "painel.png")); $form.Close()
  })
  [void]$form.ShowDialog()
  return
}

$Script:sairDeVerdade = $false
$tray = New-Object Windows.Forms.NotifyIcon
$tray.Icon = $(if ($Script:iconeApp) { $Script:iconeApp } else { [Drawing.SystemIcons]::Application })
$tray.Text = 'MC SplitKit (F8 para abrir/ocultar)'
$tray.Visible = $true

$menu = New-Object Windows.Forms.ContextMenuStrip; Set-TemaMenu $menu
$miToggle = $menu.Items.Add('Abrir / Ocultar (F8)')
$miIniciar = $menu.Items.Add('Iniciar 2 jogadores')
$miSair = $menu.Items.Add('Sair')
$tray.ContextMenuStrip = $menu

function Switch-Painel {
  if ($form.Visible) { $form.Hide() }
  else { Set-TravaMouseJanela ([IntPtr]::Zero); $form.Show(); $form.WindowState = 'Normal'; $form.Activate() }
}

$miToggle.Add_Click({ Switch-Painel })
$tray.Add_DoubleClick({ Switch-Painel })
$miIniciar.Add_Click({ $btIniciar.PerformClick() })
$miSair.Add_Click({ $Script:sairDeVerdade = $true; $form.Close() })

$form.Add_FormClosing({
  param($s, $e)
  if (-not $Script:sairDeVerdade -and $e.CloseReason -eq 'UserClosing') {
    $jogoAberto = (@(Get-JanelasMinecraft).Count -gt 0)
    if ($jogoAberto) {
      $e.Cancel = $true
      $form.Hide()
    }
  }
})

$form.Add_HandleCreated({ [void][KitHotkey]::RegisterHotKey($form.Handle, 1, 0, 0x77) })
$form.add_HotkeyPressed({ Switch-Painel })

if (-not $SegundoPlano) {
  $updTimer = New-Object Windows.Forms.Timer; $updTimer.Interval = 1200
  $updTimer.Add_Tick({
    $updTimer.Stop(); $updTimer.Dispose()
    Test-AtualizacaoRelease
  })
  $form.Add_Shown({ $updTimer.Start() })
}

try {
  $ctx = New-Object Windows.Forms.ApplicationContext
  $form.Add_FormClosed({ $ctx.ExitThread() })
  if ($SegundoPlano) { [void]$form.Handle } else { $form.Show() }
  [Windows.Forms.Application]::Run($ctx)
} finally {
  [void][KitHotkey]::UnregisterHotKey($form.Handle, 1)
  $tray.Visible = $false
  $tray.Dispose()
}
