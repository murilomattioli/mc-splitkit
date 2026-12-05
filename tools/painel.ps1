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
  protected override void WndProc(ref Message m) {
    if (m.Msg == 0x0312 && HotkeyPressed != null) HotkeyPressed();
    base.WndProc(ref m);
  }
}
'@
}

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

# ---------- tema & helpers ----------
$fBase   = New-Object Drawing.Font('Segoe UI', 9.5)
$fBold   = New-Object Drawing.Font('Segoe UI Semibold', 10)
$fTitulo = New-Object Drawing.Font('Segoe UI Semibold', 13)
$fSub    = New-Object Drawing.Font('Segoe UI', 8.5)

$cFundo  = [Drawing.Color]::FromArgb(24, 25, 29)
$cCard   = [Drawing.Color]::FromArgb(34, 36, 42)
$cCampo  = [Drawing.Color]::FromArgb(46, 49, 57)
$cBorda  = [Drawing.Color]::FromArgb(58, 62, 72)
$cTexto  = [Drawing.Color]::FromArgb(238, 240, 244)
$cMuted  = [Drawing.Color]::FromArgb(154, 160, 172)
$cVerde  = [Drawing.Color]::FromArgb(72, 160, 88)
$cErro   = [Drawing.Color]::FromArgb(240, 118, 108)
$ALT = 36

$form = New-Object KitForm
$form.Text = 'MC SplitKit'; $form.FormBorderStyle = 'FixedDialog'; $form.MaximizeBox = $false; $form.TopMost = $true
$form.ShowInTaskbar = $false; $form.StartPosition = 'CenterScreen'; $form.ClientSize = New-Object Drawing.Size(660, 464)
$form.BackColor = $cFundo; $form.ForeColor = $cTexto; $form.Font = $fBase
$Script:iconeApp = $null
$icoArq = Join-Path (Split-Path -Parent $PSScriptRoot) 'assets\mc-splitkit.ico'
if (Test-Path $icoArq) { try { $Script:iconeApp = New-Object Drawing.Icon($icoArq); $form.Icon = $Script:iconeApp } catch { } }

function New-Lbl($pai, $txt, $x, $y, $w, $h, $fonte, $cor) {
  $l = New-Object Windows.Forms.Label
  $l.Text = $txt; $l.Location = New-Object Drawing.Point($x, $y); $l.Size = New-Object Drawing.Size($w, $h)
  $l.Font = $fonte; $l.ForeColor = $cor; $l.TextAlign = 'MiddleLeft'
  $pai.Controls.Add($l); return $l
}

function New-Btn($pai, $txt, $x, $y, $w, $h, $principal) {
  $b = New-Object Windows.Forms.Button
  $b.Text = $txt; $b.FlatStyle = 'Flat'; $b.Location = New-Object Drawing.Point($x, $y); $b.Size = New-Object Drawing.Size($w, $h)
  $b.BackColor = $(if ($principal) { $cVerde } else { $cCampo })
  $b.ForeColor = $(if ($principal) { [Drawing.Color]::White } else { $cTexto })
  $b.Font = $(if ($principal) { $fBold } else { $fBase })
  $b.FlatAppearance.BorderSize = 0; $pai.Controls.Add($b); return $b
}

function New-Combo($pai, $x, $y, $w) {
  $cb = New-Object Windows.Forms.ComboBox
  $cb.DropDownStyle = 'DropDownList'; $cb.FlatStyle = 'Flat'; $cb.BackColor = $cCampo; $cb.ForeColor = $cTexto
  $cb.DrawMode = 'OwnerDrawFixed'; $cb.ItemHeight = $ALT - 6
  $cb.Add_DrawItem({
    param($s, $e)
    if ($e.Index -lt 0) { return }
    $sel = ($e.State -band [Windows.Forms.DrawItemState]::Selected) -and -not ($e.State -band [Windows.Forms.DrawItemState]::ComboBoxEdit)
    $bg = $(if ($sel) { $cVerde } else { $cCampo })
    $e.Graphics.FillRectangle((New-Object Drawing.SolidBrush($bg)), $e.Bounds)
    $r = New-Object Drawing.Rectangle(($e.Bounds.X + 8), $e.Bounds.Y, ($e.Bounds.Width - 10), $e.Bounds.Height)
    [Windows.Forms.TextRenderer]::DrawText($e.Graphics, [string]$s.Items[$e.Index], $fBase, $r, $cTexto, [Windows.Forms.TextFormatFlags]'VerticalCenter, Left, EndEllipsis')
  })
  $cb.Location = New-Object Drawing.Point($x, $y); $cb.Width = $w
  $pai.Controls.Add($cb); return $cb
}

# ---------- cabeçalho + abas ----------
[void](New-Lbl $form "MC SplitKit v$Script:KitVersao" 22 14 260 26 $fTitulo $cTexto)
[void](New-Lbl $form 'F8 abre ou oculta o HUD por cima do jogo' 22 40 340 18 $fSub $cMuted)
$btUpdateTopo = New-Btn $form 'Atualizar' 448 16 190 34 $true
$btUpdateTopo.Visible = $false

$tabBtns = @()
$tabNomes = @('1. Jogadores', '2. Galeria de Perfis', '3. Jogo e Tela')
for ($t = 0; $t -lt 3; $t++) {
  $tb = New-Btn $form $tabNomes[$t] (22 + $t * 206) 68 198 34 $false
  $tabBtns += $tb
}

$pags = @()
for ($t = 0; $t -lt 3; $t++) {
  $pg = New-Object Windows.Forms.Panel
  $pg.Location = '22,112'; $pg.Size = '616,274'; $pg.BackColor = $cFundo; $pg.Visible = ($t -eq 0)
  $form.Controls.Add($pg)
  $pags += $pg
}

function Set-Aba([int]$idx) {
  for ($t = 0; $t -lt 3; $t++) {
    $pags[$t].Visible = ($t -eq $idx)
    $tabBtns[$t].BackColor = $(if ($t -eq $idx) { $cVerde } else { $cCard })
    $tabBtns[$t].ForeColor = $(if ($t -eq $idx) { [Drawing.Color]::White } else { $cMuted })
    $tabBtns[$t].Font      = $(if ($t -eq $idx) { $fBold } else { $fBase })
  }
}
for ($t = 0; $t -lt 3; $t++) { $iCap = $t; $tabBtns[$t].Add_Click({ Set-Aba $iCap }.GetNewClosure()) }

# ---------- ABA 1: JOGADORES (2 cards lado a lado) ----------
$linhas = @()
for ($i = 0; $i -lt 2; $i++) {
  $card = New-Object Windows.Forms.Panel
  $card.Location = New-Object Drawing.Point(($i * 314), 0); $card.Size = New-Object Drawing.Size(302, 270)
  $card.BackColor = $cCard; $pags[0].Controls.Add($card)

  $lado = $(if ($i -eq 0) { 'Jogador 1 (Principal)' } else { 'Jogador 2' })
  [void](New-Lbl $card $lado 16 12 270 22 $fBold $cTexto)
  [void](New-Lbl $card 'Perfil offline' 16 42 270 18 $fSub $cMuted)
  $cbPerf = New-Combo $card 16 62 270

  $tec = New-Object Windows.Forms.CheckBox
  $tec.Text = 'Usar teclado e mouse'; $tec.Size = New-Object Drawing.Size(270, 26)
  $tec.Location = '16,108'; $tec.Checked = [bool]$cfg.jogadores[$i].teclado; $card.Controls.Add($tec)

  [void](New-Lbl $card 'Controle dedicado' 16 140 270 18 $fSub $cMuted)
  $cbCtrl = New-Combo $card 16 160 270

  $btSavesJ = New-Btn $card 'Abrir pasta de saves' 16 202 170 30 $false
  $idxCap = $i
  $btSavesJ.Add_Click({
    $dir = Get-PastaPerfil $mc $cfg ([string]$linhas[$idxCap].Perfil.SelectedItem)
    Start-Process explorer.exe (Join-Path $dir 'saves')
  }.GetNewClosure())

  $linhas += [pscustomobject]@{ Perfil = $cbPerf; Teclado = $tec; Controle = $cbCtrl }
}
$linhas[0].Teclado.Add_CheckedChanged({ if ($linhas[0].Teclado.Checked) { $linhas[1].Teclado.Checked = $false } })
$linhas[1].Teclado.Add_CheckedChanged({ if ($linhas[1].Teclado.Checked) { $linhas[0].Teclado.Checked = $false } })

# ---------- ABA 2: GALERIA DE PERFIS ----------
$cardGal = New-Object Windows.Forms.Panel
$cardGal.Location = '0,0'; $cardGal.Size = '616,270'; $cardGal.BackColor = $cCard; $pags[1].Controls.Add($cardGal)

[void](New-Lbl $cardGal 'Perfis salvos (cada perfil mantém seus próprios mundos e inventário)' 16 12 584 20 $fSub $cMuted)
$lbPerfis = New-Object Windows.Forms.ListBox
$lbPerfis.Location = '16,38'; $lbPerfis.Size = '360,152'; $lbPerfis.BorderStyle = 'FixedSingle'
$lbPerfis.BackColor = $cCampo; $lbPerfis.ForeColor = $cTexto; $lbPerfis.ItemHeight = 24
$cardGal.Controls.Add($lbPerfis)

[void](New-Lbl $cardGal 'Novo perfil offline' 392 38 208 18 $fSub $cMuted)
$txtNovo = New-Object Windows.Forms.TextBox
$txtNovo.Location = '392,60'; $txtNovo.Size = '208,28'; $txtNovo.BackColor = $cCampo; $txtNovo.ForeColor = $cTexto; $txtNovo.BorderStyle = 'FixedSingle'
$cardGal.Controls.Add($txtNovo)

$btAddPerf = New-Btn $cardGal '+ Adicionar perfil' 392 96 208 34 $true
$btAbrirGal = New-Btn $cardGal 'Abrir saves do perfil' 392 138 208 34 $false
$btRemPerf = New-Btn $cardGal 'Remover selecionado' 16 198 180 34 $false

# ---------- ABA 3: JOGO E TELA ----------
$cardCfg = New-Object Windows.Forms.Panel
$cardCfg.Location = '0,0'; $cardCfg.Size = '616,270'; $cardCfg.BackColor = $cCard; $pags[2].Controls.Add($cardCfg)

[void](New-Lbl $cardCfg 'Versão do Minecraft' 18 14 280 20 $fBold $cTexto)
$cbVer = New-Combo $cardCfg 18 38 286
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

[void](New-Lbl $cardCfg 'Modo de tela' 18 86 280 20 $fBold $cTexto)
$cbDiv = New-Combo $cardCfg 18 110 286
[void]$cbDiv.Items.Add('Vertical (lado a lado)')
[void]$cbDiv.Items.Add('Horizontal (em cima / embaixo)')
[void]$cbDiv.Items.Add('Um jogo por monitor')
$cbDiv.SelectedIndex = switch ($cfg.divisao) { 'horizontal' { 1 } 'monitores' { 2 } default { 0 } }

$lblMon1 = New-Lbl $cardCfg 'Monitor do Jogador 1' 322 14 276 20 $fBold $cTexto
$cbMon1 = New-Combo $cardCfg 322 38 276
$lblMon2 = New-Lbl $cardCfg 'Monitor do Jogador 2' 322 86 276 20 $fBold $cTexto
$cbMon2 = New-Combo $cardCfg 322 110 276

$chkTelaCheia = New-Object Windows.Forms.CheckBox
$chkTelaCheia.Text = 'Tela cheia sem bordas (cobre a barra de tarefas)'; $chkTelaCheia.Size = New-Object Drawing.Size(580, 26)
$chkTelaCheia.Location = '18,156'; $chkTelaCheia.Checked = [bool]$cfg.telaCheia; $cardCfg.Controls.Add($chkTelaCheia)

$chkTravarMouse = New-Object Windows.Forms.CheckBox
$chkTravarMouse.Text = 'Travar mouse na janela do jogador de teclado (F8 ou Alt+Tab libera)'; $chkTravarMouse.Size = New-Object Drawing.Size(580, 26)
$chkTravarMouse.Location = '18,184'; $chkTravarMouse.Checked = [bool]$cfg.travarMouse; $cardCfg.Controls.Add($chkTravarMouse)

$btAtualizar = New-Btn $cardCfg 'Atualizar controles' 18 222 170 32 $false
$btJanelas   = New-Btn $cardCfg 'Reorganizar janelas' 198 222 180 32 $false
$btCheckUpd  = New-Btn $cardCfg 'Verificar atualização' 388 222 210 32 $false

# ---------- RODAPÉ FIXO ----------
$status = New-Lbl $form '' 22 394 616 20 $fSub $cMuted
$btPastaMc = New-Btn $form 'Pasta do Minecraft' 22 420 154 36 $false
$btShaders = New-Btn $form 'Shaders' 184 420 142 36 $false
$btSalvar  = New-Btn $form 'Salvar' 334 420 120 36 $false
$btIniciar = New-Btn $form 'Iniciar 2 jogadores' 462 420 176 36 $true

# ---------- dados & eventos ----------
function Update-GaleriaPerfis {
  $lbPerfis.Items.Clear()
  foreach ($p in $cfg.perfis) {
    $tag = $(if ($p.usaSavesPadrao) { "$($p.nome)  (saves principais)" } else { "$($p.nome)  (saves próprios)" })
    [void]$lbPerfis.Items.Add($tag)
  }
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
}
$cbDiv.Add_SelectedIndexChanged({ Update-EstadoMonitores })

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
  $menuPastas = New-Object Windows.Forms.ContextMenuStrip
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
  $menuSh = New-Object Windows.Forms.ContextMenuStrip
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
    $form.Refresh(); Start-Sleep -Milliseconds 300
    $bmp = New-Object Drawing.Bitmap($form.Width, $form.Height)
    $form.DrawToBitmap($bmp, (New-Object Drawing.Rectangle(0, 0, $form.Width, $form.Height)))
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

$menu = New-Object Windows.Forms.ContextMenuStrip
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
