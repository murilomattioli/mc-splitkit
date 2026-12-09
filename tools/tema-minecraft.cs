// MC SplitKit - tema visual no estilo Minecraft para o painel (WinForms).
// Fonte: Monocraft (SIL OFL 1.1, assets/fonts). Componentes desenhados pelo kit com estados
// normal, hover (mouse em cima), pressionado/aberto, foco pelo teclado e desativado.
// Compatível com o compilador C# 5 do PowerShell 5.1 (sem interpolação, sem "=>" em propriedades).
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Drawing.Text;
using System.IO;
using System.Net;
using System.Runtime.InteropServices;
using System.Text.RegularExpressions;
using System.Threading;
using System.Windows.Forms;

public static class KitTema {
  [DllImport("gdi32.dll", CharSet = CharSet.Unicode)] static extern int AddFontResourceEx(string arq, uint fl, IntPtr res);

  // 1 "pixel" do Minecraft na escala do painel (GUI scale 2).
  public const int P = 2;

  public static Color Fundo      = Color.FromArgb(24, 24, 27);
  public static Color Card       = Color.FromArgb(33, 33, 37);
  public static Color Texto      = Color.FromArgb(255, 255, 255);
  public static Color TextoHover = Color.FromArgb(255, 255, 160);
  public static Color Apagado    = Color.FromArgb(160, 160, 160);
  public static Color Desativado = Color.FromArgb(112, 112, 112);
  public static Color Verde      = Color.FromArgb(56, 128, 48);
  public static Color Erro       = Color.FromArgb(255, 96, 96);

  static PrivateFontCollection colecao;
  static FontFamily familia;
  public static bool FonteCarregada { get { return familia != null; } }

  public static void CarregarFonte(string arquivo) {
    if (familia != null || !File.Exists(arquivo)) return;
    try {
      // GDI (TextBox) e GDI+ (desenho do kit) precisam conhecer a fonte; FR_PRIVATE = só este processo.
      AddFontResourceEx(arquivo, 0x10, IntPtr.Zero);
      colecao = new PrivateFontCollection();
      colecao.AddFontFile(arquivo);
      familia = colecao.Families[0];
    } catch { familia = null; }
  }

  public static Font Fonte(float px) {
    if (familia != null) return new Font(familia, px, FontStyle.Regular, GraphicsUnit.Pixel);
    return new Font("Segoe UI", px * 0.75f, FontStyle.Regular, GraphicsUnit.Point);
  }

  public static Color Sombra(Color c) { return Color.FromArgb(c.A, c.R / 4, c.G / 4, c.B / 4); }

  // ---------- Idioma ----------
  // O texto em português é a chave; lang\en.json traz a tradução. {1}, {2}... marcam as partes que variam
  // (nome, número, caminho). Em português nada muda. Texto sem tradução sai como está e vai para Faltam.
  public static string Idioma = "pt";
  static readonly Dictionary<string, string> dic = new Dictionary<string, string>();
  static readonly List<KeyValuePair<Regex, string>> modelos = new List<KeyValuePair<Regex, string>>();
  static readonly Dictionary<string, string> cache = new Dictionary<string, string>();
  public static readonly HashSet<string> Faltam = new HashSet<string>();
  static readonly Regex rePt = new Regex(@"[ãõçáéíóúâêôà]|\b(de|não|para|com|os|um|uma|do|da|no|na|em|ao|só|já|mais|sem|pasta|jogo|jogador|perfil|mundos?)\b", RegexOptions.IgnoreCase);

  public static void DefinirTraducoes(string idioma, System.Collections.IDictionary pares) {
    Idioma = idioma; dic.Clear(); modelos.Clear(); cache.Clear();
    if (pares == null) return;
    var lista = new List<string>();
    foreach (System.Collections.DictionaryEntry p in pares) {
      string k = Convert.ToString(p.Key);
      dic[k] = Convert.ToString(p.Value);
      if (Regex.IsMatch(k, @"\{\d\}")) lista.Add(k);
    }
    // Modelos mais longos primeiro: o mais específico ganha.
    lista.Sort(delegate (string a, string b) { return b.Length.CompareTo(a.Length); });
    foreach (string k in lista) {
      string pad = "^" + Regex.Replace(Regex.Escape(k), @"\\\{(\d)\}", "(?<s$1>.+?)") + "$";
      modelos.Add(new KeyValuePair<Regex, string>(new Regex(pad, RegexOptions.Singleline), dic[k]));
    }
  }

  public static string Tr(string s) {
    if (Idioma == "pt" || string.IsNullOrEmpty(s)) return s;
    string r;
    if (cache.TryGetValue(s, out r)) return r;
    r = Traduzir(s, 0);
    if (cache.Count < 5000) cache[s] = r;
    return r;
  }

  static string Traduzir(string s, int nivel) {
    string r;
    if (dic.TryGetValue(s, out r)) return r;
    string t = s.Trim();
    if (t.Length > 0 && t.Length != s.Length && dic.TryGetValue(t, out r)) return s.Replace(t, r);
    if (nivel < 3) {
      foreach (var m in modelos) {
        var mt = m.Key.Match(s);
        if (!mt.Success) continue;
        int n = nivel;
        return Regex.Replace(m.Value, @"\{(\d)\}", delegate (Match x) {
          var gr = mt.Groups["s" + x.Groups[1].Value];
          return gr.Success ? Traduzir(gr.Value, n + 1) : x.Value;
        });
      }
    }
    if (s.IndexOf('\n') >= 0) {
      var linhas = s.Split('\n');
      for (int i = 0; i < linhas.Length; i++) linhas[i] = Traduzir(linhas[i].TrimEnd('\r'), nivel);
      return string.Join("\n", linhas);
    }
    if (nivel == 0 && rePt.IsMatch(s)) Faltam.Add(s);
    return s;
  }

  // Texto com a sombra do Minecraft (cor / 4, deslocada 1 "pixel" da fonte).
  public static void Escrever(Graphics g, string s, Font f, Color cor, RectangleF r, StringAlignment h, bool sombra) {
    if (string.IsNullOrEmpty(s)) return;
    s = Tr(s);
    var antes = g.TextRenderingHint;
    g.TextRenderingHint = TextRenderingHint.AntiAliasGridFit;
    using (var sf = new StringFormat(StringFormatFlags.NoWrap)) {
      sf.Alignment = h; sf.LineAlignment = StringAlignment.Center; sf.Trimming = StringTrimming.EllipsisCharacter;
      sf.HotkeyPrefix = HotkeyPrefix.None;
      if (sombra) {
        float d = Math.Max(1f, (float)Math.Round(f.Size / 9f));
        using (var bs = new SolidBrush(Sombra(cor))) g.DrawString(s, f, bs, new RectangleF(r.X + d, r.Y + d, r.Width, r.Height), sf);
      }
      using (var b = new SolidBrush(cor)) g.DrawString(s, f, b, r, sf);
    }
    g.TextRenderingHint = antes;
  }

  static void Ret(Graphics g, Color c, int x, int y, int w, int h) {
    if (w <= 0 || h <= 0) return;
    using (var b = new SolidBrush(c)) g.FillRectangle(b, x, y, w, h);
  }

  // Botão de pedra do Minecraft: contorno, chanfro claro em cima/esquerda e escuro embaixo/direita.
  public static void Bloco(Graphics g, Rectangle r, Color contorno, Color fundo, Color claro, Color escuro) {
    Ret(g, contorno, r.X, r.Y, r.Width, r.Height);
    Ret(g, fundo, r.X + P, r.Y + P, r.Width - 2 * P, r.Height - 2 * P);
    Ret(g, claro, r.X + P, r.Y + P, r.Width - 2 * P, P);
    Ret(g, claro, r.X + P, r.Y + P, P, r.Height - 2 * P);
    Ret(g, escuro, r.X + P, r.Bottom - 2 * P, r.Width - 2 * P, P);
    Ret(g, escuro, r.Right - 2 * P, r.Y + P, P, r.Height - 2 * P);
  }

  public enum Estado { Normal, Hover, Pressionado, Desativado }

  public static void Botao(Graphics g, Rectangle r, Estado e, bool verde) {
    switch (e) {
      case Estado.Desativado:
        Bloco(g, r, Color.Black, Color.FromArgb(44, 44, 44), Color.FromArgb(52, 52, 52), Color.FromArgb(36, 36, 36)); break;
      case Estado.Pressionado:
        if (verde) Bloco(g, r, Color.White, Color.FromArgb(44, 104, 38), Color.FromArgb(30, 72, 26), Color.FromArgb(70, 150, 60));
        else       Bloco(g, r, Color.White, Color.FromArgb(76, 76, 76), Color.FromArgb(50, 50, 50), Color.FromArgb(118, 118, 118));
        break;
      case Estado.Hover:
        if (verde) Bloco(g, r, Color.White, Color.FromArgb(70, 150, 58), Color.FromArgb(118, 200, 96), Color.FromArgb(40, 92, 34));
        else       Bloco(g, r, Color.White, Color.FromArgb(118, 118, 118), Color.FromArgb(176, 176, 176), Color.FromArgb(72, 72, 72));
        break;
      default:
        if (verde) Bloco(g, r, Color.Black, Verde, Color.FromArgb(100, 178, 82), Color.FromArgb(32, 80, 28));
        else       Bloco(g, r, Color.Black, Color.FromArgb(98, 98, 98), Color.FromArgb(150, 150, 150), Color.FromArgb(60, 60, 60));
        break;
    }
  }

  // Painel afundado (cartões, lista, prévia da skin).
  public static void Afundado(Graphics g, Rectangle r, Color fundo) {
    Ret(g, fundo, r.X, r.Y, r.Width, r.Height);
    Ret(g, Color.FromArgb(12, 12, 14), r.X, r.Y, r.Width, P);
    Ret(g, Color.FromArgb(12, 12, 14), r.X, r.Y, P, r.Height);
    Ret(g, Color.FromArgb(60, 60, 66), r.X, r.Bottom - P, r.Width, P);
    Ret(g, Color.FromArgb(60, 60, 66), r.Right - P, r.Y, P, r.Height);
  }

  // Setinha em pixels (para baixo ou para cima).
  public static void Seta(Graphics g, int cx, int cy, bool cima, Color c) {
    for (int i = 0; i < 3; i++) {
      int w = (5 - 2 * i) * P;
      int y = cima ? cy + (1 - i) * P : cy + (i - 1) * P;
      Ret(g, c, cx - w / 2, y, w, P);
    }
  }

  public static void Check(Graphics g, int x, int y, Color c) {
    // Marca de "visto" em pixels (7x5 "pixels" do jogo).
    int[,] pts = { {0,2},{1,3},{2,4},{3,3},{4,2},{5,1},{6,0} };
    for (int i = 0; i < pts.GetLength(0); i++) Ret(g, c, x + pts[i, 0] * P, y + pts[i, 1] * P, P, 2 * P);
  }
}

// ---------- Ícones em pixel art (grade do jogo: 1 célula = 1 "pixel" = KitTema.P) ----------
// '#' = cor do texto, 'o' = meio-tom da mesma cor, '.' = vazio. Sombra igual à do texto.
public static class KitIcone {
  static readonly Dictionary<string, string[]> mapas = new Dictionary<string, string[]>(StringComparer.OrdinalIgnoreCase) {
    { "play", new string[] { "#.....", "##....", "###...", "####..", "####..", "###...", "##....", "#....." } },
    { "pasta", new string[] { "###.....", "#oo#....", "#oo#####", "#oooooo#", "#oooooo#", "#oooooo#", "########" } },
    { "salvar", new string[] { "#######.", "#.####.#", "#.####.#", "#......#", "#.####.#", "#.#oo#.#", "########" } },
    { "sol", new string[] { "....#....", ".#.....#.", "...###...", "..#####..", "#.#####.#", "..#####..", "...###...", ".#.....#.", "....#...." } },
    { "atualizar", new string[] { "..####..", ".#....##", "#....###", "#.......", ".......#", "###....#", "##....#.", "..####.." } },
    { "janelas", new string[] { "########", "#oo##oo#", "#oo##oo#", "#oo##oo#", "#oo##oo#", "########" } },
    { "controle", new string[] { ".########.", "##.####o##", "#...##o.o#", "##.####o##", "###....###", "##......##" } },
    { "teclado", new string[] { "##########", "#o#o#o#o##", "##o#o#o#o#", "#o######o#", "##########" } },
    { "perfil", new string[] { "########", "#oooooo#", "#o#oo#o#", "#oooooo#", "#oo##oo#", "#oooooo#", "########" } },
    { "mais", new string[] { "..##..", "..##..", "######", "######", "..##..", "..##.." } },
    { "lixeira", new string[] { "..####..", "########", "........", ".#o##o#.", ".#o##o#.", ".#o##o#.", "..####.." } },
    { "baixar", new string[] { "...##...", "...##...", "...##...", ".######.", "..####..", "...##...", "........", "########" } },
    { "monitor", new string[] { "########", "#oooooo#", "#oooooo#", "#oooooo#", "########", "...##...", ".######." } },
    { "raio", new string[] { "..###", ".###.", ".##..", "#####", "..##.", ".##..", ".#..." } },
    { "bloco", new string[] { "########", "########", "#o#oo#o#", "#oooooo#", "#oooooo#", "#oooooo#", "########" } },
    { "disco", new string[] { "########", "#oooooo#", "#oooooo#", "########", "#oooo#.#", "########" } },
    { "servidor", new string[] { "########", "#oooo#.#", "########", "#oooo#.#", "########", "#oooo#.#", "########" } },
    { "engrenagem", new string[] { "...##...", ".#.##.#.", "..####..", "###..###", "###..###", "..####..", ".#.##.#.", "...##..." } },
    { "globo", new string[] { "..####..", ".#o##o#.", "#oo##oo#", "########", "#oo##oo#", ".#o##o#.", "..####.." } }
  };

  public static bool Existe(string nome) { return nome != null && mapas.ContainsKey(nome); }
  public static Size Tamanho(string nome, int esc) {
    string[] m; if (nome == null || !mapas.TryGetValue(nome, out m)) return Size.Empty;
    return new Size(m[0].Length * esc, m.Length * esc);
  }
  static Color Meio(Color c) { return Color.FromArgb(c.A, c.R * 55 / 100, c.G * 55 / 100, c.B * 55 / 100); }
  static void Pintar(Graphics g, string[] m, int x, int y, int esc, Color cheio, Color meio) {
    using (var bc = new SolidBrush(cheio)) using (var bm = new SolidBrush(meio))
      for (int l = 0; l < m.Length; l++)
        for (int k = 0; k < m[l].Length; k++) {
          char ch = m[l][k];
          if (ch == '#') g.FillRectangle(bc, x + k * esc, y + l * esc, esc, esc);
          else if (ch == 'o') g.FillRectangle(bm, x + k * esc, y + l * esc, esc, esc);
        }
  }
  public static void Desenhar(Graphics g, string nome, int x, int y, int esc, Color cor, bool sombra) {
    string[] m; if (nome == null || !mapas.TryGetValue(nome, out m)) return;
    if (sombra) { Color s = KitTema.Sombra(cor); Pintar(g, m, x + esc / 2 + 1, y + esc / 2 + 1, esc, s, s); }
    Pintar(g, m, x, y, esc, cor, Meio(cor));
  }
}

// ---------- Dica flutuante no estilo do tooltip do jogo (fundo roxo-escuro, borda roxa) ----------
public class KitDica : ToolTip {
  public Font Fonte;
  public KitDica() {
    OwnerDraw = true; InitialDelay = 350; ReshowDelay = 80; AutoPopDelay = 20000; UseAnimation = false; UseFading = false;
    Popup += AoAbrir; Draw += AoDesenhar;
  }
  Font F { get { if (Fonte == null) Fonte = KitTema.Fonte(13); return Fonte; } }
  void AoAbrir(object s, PopupEventArgs e) {
    string txt = KitTema.Tr(GetToolTip(e.AssociatedControl));
    using (var bmp = new Bitmap(1, 1)) using (var g = Graphics.FromImage(bmp)) {
      var m = g.MeasureString(txt ?? "", F);
      e.ToolTipSize = new Size((int)Math.Ceiling(m.Width) + 22, (int)Math.Ceiling(m.Height) + 14);
    }
  }
  void AoDesenhar(object s, DrawToolTipEventArgs e) {
    var g = e.Graphics; var r = e.Bounds; int p = KitTema.P;
    using (var b = new SolidBrush(Color.FromArgb(16, 0, 16))) g.FillRectangle(b, r);
    using (var lg = new LinearGradientBrush(new Rectangle(0, 0, r.Width, r.Height), Color.FromArgb(48, 0, 120), Color.FromArgb(30, 0, 62), LinearGradientMode.Vertical)) {
      g.FillRectangle(lg, p, p, r.Width - 2 * p, p);
      g.FillRectangle(lg, p, r.Height - 2 * p, r.Width - 2 * p, p);
      g.FillRectangle(lg, p, p, p, r.Height - 2 * p);
      g.FillRectangle(lg, r.Width - 2 * p, p, p, r.Height - 2 * p);
    }
    KitTema.Escrever(g, e.ToolTipText, F, Color.White, new RectangleF(11, 0, r.Width - 14, r.Height), StringAlignment.Near, true);
  }
}

// ---------- Divisor afundado (separa grupos dentro de um cartão) ----------
public class KitDivisor : Control {
  public KitDivisor() { SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true); Height = 2 * KitTema.P; }
  protected override void OnPaint(PaintEventArgs e) {
    using (var a = new SolidBrush(Color.FromArgb(18, 18, 20))) e.Graphics.FillRectangle(a, 0, 0, Width, KitTema.P);
    using (var b = new SolidBrush(Color.FromArgb(48, 48, 54))) e.Graphics.FillRectangle(b, 0, KitTema.P, Width, KitTema.P);
  }
}

// ---------- Rótulo com fonte e sombra do jogo (ícone opcional à esquerda) ----------
public class KitRotulo : Label {
  public bool Sombra = true;
  public string Icone;
  // O texto já entra traduzido (o tamanho medido bate com o desenhado).
  public override string Text { get { return base.Text; } set { base.Text = KitTema.Tr(value); } }
  public KitRotulo() { SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true); }
  protected override void OnPaint(PaintEventArgs e) {
    Color bg = BackColor.A == 0 && Parent != null ? Parent.BackColor : BackColor;
    e.Graphics.Clear(bg);
    var h = StringAlignment.Near;
    if (TextAlign == ContentAlignment.MiddleCenter || TextAlign == ContentAlignment.TopCenter || TextAlign == ContentAlignment.BottomCenter) h = StringAlignment.Center;
    if (TextAlign == ContentAlignment.MiddleRight || TextAlign == ContentAlignment.TopRight || TextAlign == ContentAlignment.BottomRight) h = StringAlignment.Far;
    Color cor = Enabled ? ForeColor : KitTema.Desativado;
    int x = 0;
    if (KitIcone.Existe(Icone)) {
      var ti = KitIcone.Tamanho(Icone, KitTema.P);
      KitIcone.Desenhar(e.Graphics, Icone, 0, (Height - ti.Height) / 2, KitTema.P, cor, Sombra);
      x = ti.Width + 8;
    }
    KitTema.Escrever(e.Graphics, Text, Font, cor, new RectangleF(x, 0, Width - 1 - x, Height), h, Sombra);
  }
}

// ---------- Botão de pedra ----------
public class KitBotao : Button {
  public bool Verde;
  // Aba selecionada: fica verde e não reage como botão comum.
  public bool Selecionado;
  // Nome de um ícone de KitIcone (opcional). Sem texto, o botão fica só com o ícone.
  public string Icone;
  // Só para gerar imagens de conferência dos estados.
  public bool ForcarHover, ForcarPressionado, ForcarFoco;
  bool hover, pressionado, teclado;

  // O texto já entra traduzido (o tamanho medido bate com o desenhado).
  public override string Text { get { return base.Text; } set { base.Text = KitTema.Tr(value); } }
  public KitBotao() {
    SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true);
    FlatStyle = FlatStyle.Flat; FlatAppearance.BorderSize = 0; Cursor = Cursors.Hand;
  }
  protected override bool ShowFocusCues { get { return false; } }
  protected override void OnMouseEnter(EventArgs e) { hover = true; Invalidate(); base.OnMouseEnter(e); }
  protected override void OnMouseLeave(EventArgs e) { hover = false; pressionado = false; Invalidate(); base.OnMouseLeave(e); }
  protected override void OnMouseDown(MouseEventArgs e) { teclado = false; if (e.Button == MouseButtons.Left) pressionado = true; Invalidate(); base.OnMouseDown(e); }
  protected override void OnMouseUp(MouseEventArgs e) { pressionado = false; Invalidate(); base.OnMouseUp(e); }
  protected override void OnKeyDown(KeyEventArgs e) { teclado = true; if (e.KeyCode == Keys.Space) pressionado = true; Invalidate(); base.OnKeyDown(e); }
  protected override void OnKeyUp(KeyEventArgs e) { pressionado = false; Invalidate(); base.OnKeyUp(e); }
  protected override void OnEnter(EventArgs e) { teclado = ShowKeyboardCues; Invalidate(); base.OnEnter(e); }
  protected override void OnChangeUICues(UICuesEventArgs e) { if (e.ChangeFocus && e.ShowFocus) teclado = true; Invalidate(); base.OnChangeUICues(e); }
  protected override void OnLeave(EventArgs e) { Invalidate(); base.OnLeave(e); }
  protected override void OnEnabledChanged(EventArgs e) { Invalidate(); base.OnEnabledChanged(e); }

  protected override void OnPaint(PaintEventArgs e) {
    var g = e.Graphics;
    g.Clear(Parent != null ? Parent.BackColor : KitTema.Fundo);
    bool foco = Focused && (teclado || ForcarFoco);
    KitTema.Estado st = !Enabled ? KitTema.Estado.Desativado
      : (pressionado || ForcarPressionado) ? KitTema.Estado.Pressionado
      : (hover || ForcarHover || foco) ? KitTema.Estado.Hover : KitTema.Estado.Normal;
    KitTema.Botao(g, ClientRectangle, st, Verde || Selecionado);
    Color tc = !Enabled ? KitTema.Apagado : (st == KitTema.Estado.Hover || st == KitTema.Estado.Pressionado) && !Selecionado ? KitTema.TextoHover : KitTema.Texto;
    int dy = st == KitTema.Estado.Pressionado ? 1 : 0;
    if (KitIcone.Existe(Icone)) {
      // Ícone sozinho no centro, ou ícone + texto centralizados juntos.
      var ti = KitIcone.Tamanho(Icone, KitTema.P);
      int iy = (Height - ti.Height) / 2 + dy - 1;
      if (string.IsNullOrEmpty(Text)) { KitIcone.Desenhar(g, Icone, (Width - ti.Width) / 2, iy, KitTema.P, tc, true); return; }
      float tw;
      using (var sf = new StringFormat(StringFormat.GenericTypographic)) tw = g.MeasureString(Text, Font, 2000, sf).Width;
      int gap = 10, total = ti.Width + gap + (int)Math.Ceiling(tw);
      int x0 = Math.Max(8, (Width - total) / 2);
      KitIcone.Desenhar(g, Icone, x0, iy, KitTema.P, tc, true);
      KitTema.Escrever(g, Text, Font, tc, new RectangleF(x0 + ti.Width + gap - 2, dy, Width - (x0 + ti.Width + gap - 2) - 4, Height - 1), StringAlignment.Near, true);
      return;
    }
    KitTema.Escrever(g, Text, Font, tc, new RectangleF(6, dy, Width - 12, Height - 1), StringAlignment.Center, true);
  }
}

// ---------- Caixa de marcar ----------
public class KitCheck : CheckBox {
  public bool ForcarHover, ForcarFoco;
  bool hover, teclado;
  // O texto já entra traduzido (o tamanho medido bate com o desenhado).
  public override string Text { get { return base.Text; } set { base.Text = KitTema.Tr(value); } }
  public KitCheck() {
    SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true);
    Cursor = Cursors.Hand;
  }
  protected override void OnMouseEnter(EventArgs e) { hover = true; Invalidate(); base.OnMouseEnter(e); }
  protected override void OnMouseLeave(EventArgs e) { hover = false; Invalidate(); base.OnMouseLeave(e); }
  protected override void OnMouseDown(MouseEventArgs e) { teclado = false; Invalidate(); base.OnMouseDown(e); }
  protected override void OnKeyDown(KeyEventArgs e) { teclado = true; Invalidate(); base.OnKeyDown(e); }
  protected override void OnEnter(EventArgs e) { teclado = ShowKeyboardCues; Invalidate(); base.OnEnter(e); }
  protected override void OnChangeUICues(UICuesEventArgs e) { if (e.ChangeFocus && e.ShowFocus) teclado = true; Invalidate(); base.OnChangeUICues(e); }
  protected override void OnLeave(EventArgs e) { Invalidate(); base.OnLeave(e); }
  protected override void OnCheckedChanged(EventArgs e) { Invalidate(); base.OnCheckedChanged(e); }

  protected override void OnPaint(PaintEventArgs e) {
    var g = e.Graphics;
    g.Clear(Parent != null ? Parent.BackColor : KitTema.Fundo);
    bool ativo = Enabled && (hover || ForcarHover || (Focused && (teclado || ForcarFoco)));
    int t = 20, y = (Height - t) / 2;
    var box = new Rectangle(0, y, t, t);
    if (!Enabled) KitTema.Botao(g, box, KitTema.Estado.Desativado, false);
    else KitTema.Bloco(g, box, ativo ? Color.White : Color.Black, Color.FromArgb(52, 52, 52), Color.FromArgb(30, 30, 30), Color.FromArgb(84, 84, 84));
    if (Checked) KitTema.Check(g, box.X + 3, box.Y + 5, Enabled ? (ativo ? KitTema.TextoHover : Color.White) : KitTema.Apagado);
    Color tc = !Enabled ? KitTema.Desativado : ativo ? KitTema.TextoHover : KitTema.Texto;
    KitTema.Escrever(g, Text, Font, tc, new RectangleF(t + 10, 0, Width - t - 10, Height), StringAlignment.Near, true);
  }
}

// ---------- Caixa de seleção (combobox) ----------
public class KitCombo : ComboBox {
  public bool ForcarHover, ForcarFoco;
  bool hover, teclado;
  // Durante a lista aberta o SelectedIndex acompanha o mouse; guarda o item escolhido de fato.
  int indiceAoAbrir = -1;

  public KitCombo() {
    SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true);
    DropDownStyle = ComboBoxStyle.DropDownList; DrawMode = DrawMode.OwnerDrawFixed; FlatStyle = FlatStyle.Flat;
    ItemHeight = 30; DropDownHeight = 260; Cursor = Cursors.Hand;
    BackColor = Color.FromArgb(16, 16, 18); ForeColor = Color.White;
  }

  bool Hover { get { return hover || ForcarHover; } }
  bool FocoTec { get { return Focused && (teclado || ForcarFoco) && !DroppedDown; } }

  protected override void OnMouseEnter(EventArgs e) { hover = true; Invalidate(); base.OnMouseEnter(e); }
  protected override void OnMouseLeave(EventArgs e) { hover = false; Invalidate(); base.OnMouseLeave(e); }
  protected override void OnMouseDown(MouseEventArgs e) { teclado = false; base.OnMouseDown(e); Invalidate(); }
  protected override void OnKeyDown(KeyEventArgs e) { teclado = true; base.OnKeyDown(e); Invalidate(); }
  protected override void OnEnter(EventArgs e) { teclado = ShowKeyboardCues; base.OnEnter(e); Invalidate(); }
  protected override void OnChangeUICues(UICuesEventArgs e) { if (e.ChangeFocus && e.ShowFocus) teclado = true; Invalidate(); base.OnChangeUICues(e); }
  protected override void OnLeave(EventArgs e) { base.OnLeave(e); Invalidate(); }
  protected override void OnDropDown(EventArgs e) { indiceAoAbrir = SelectedIndex; base.OnDropDown(e); Invalidate(); }
  protected override void OnDropDownClosed(EventArgs e) {
    base.OnDropDownClosed(e);
    hover = ClientRectangle.Contains(PointToClient(Cursor.Position)); Invalidate();
  }
  protected override void OnSelectedIndexChanged(EventArgs e) { base.OnSelectedIndexChanged(e); Invalidate(); }
  protected override void OnEnabledChanged(EventArgs e) { base.OnEnabledChanged(e); Invalidate(); }

  protected override void OnPaint(PaintEventArgs e) {
    var g = e.Graphics;
    g.Clear(Parent != null ? Parent.BackColor : KitTema.Fundo);
    bool aberto = DroppedDown, foco = FocoTec, hov = Hover && !aberto;
    var r = new Rectangle(0, 0, Width, Height);
    KitTema.Estado st = !Enabled ? KitTema.Estado.Desativado : aberto ? KitTema.Estado.Pressionado : (hov || foco) ? KitTema.Estado.Hover : KitTema.Estado.Normal;
    KitTema.Botao(g, r, st, false);
    Color tc = !Enabled ? KitTema.Apagado : (hov || foco) ? KitTema.TextoHover : KitTema.Texto;
    KitTema.Escrever(g, Text, Font, tc, new RectangleF(10, 0, Width - 40, Height - 1), StringAlignment.Near, true);
    KitTema.Seta(g, Width - 18, Height / 2 - 1, aberto, tc);
  }

  protected override void OnDrawItem(DrawItemEventArgs e) {
    if (e.Index < 0 || (e.State & DrawItemState.ComboBoxEdit) != 0) return;
    var g = e.Graphics; var b = e.Bounds;
    bool hov = (e.State & DrawItemState.Selected) != 0;
    bool atual = e.Index == (DroppedDown ? indiceAoAbrir : SelectedIndex);
    using (var fb = new SolidBrush(Color.FromArgb(16, 16, 18))) g.FillRectangle(fb, b);
    if (hov) using (var hb = new SolidBrush(Color.FromArgb(56, 56, 60))) g.FillRectangle(hb, b.X + 2, b.Y + 1, b.Width - 4, b.Height - 2);
    if (atual) using (var ab = new SolidBrush(Color.FromArgb(160, 160, 160))) {
      // Contorno da opção escolhida, como a seleção das listas do jogo.
      g.FillRectangle(ab, b.X + 2, b.Y + 1, b.Width - 4, 2); g.FillRectangle(ab, b.X + 2, b.Bottom - 3, b.Width - 4, 2);
      g.FillRectangle(ab, b.X + 2, b.Y + 1, 2, b.Height - 2); g.FillRectangle(ab, b.Right - 4, b.Y + 1, 2, b.Height - 2);
    }
    KitTema.Escrever(g, GetItemText(Items[e.Index]), Font, hov ? KitTema.TextoHover : (atual ? KitTema.Texto : KitTema.Apagado),
      new RectangleF(b.X + 12, b.Y, b.Width - 18, b.Height), StringAlignment.Near, true);
  }
}

// ---------- Campo de texto (borda cinza; branca com foco) ----------
public class KitCampo : Panel {
  public readonly TextBox Caixa = new TextBox();
  public bool ForcarFoco;
  public KitCampo() {
    SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true);
    BackColor = Color.Black; Cursor = Cursors.IBeam;
    Caixa.BorderStyle = BorderStyle.None; Caixa.BackColor = Color.Black; Caixa.ForeColor = Color.White;
    Caixa.GotFocus += delegate { Invalidate(); };
    Caixa.LostFocus += delegate { Invalidate(); };
    Controls.Add(Caixa);
    Click += delegate { Caixa.Focus(); };
  }
  public override string Text { get { return Caixa.Text; } set { Caixa.Text = value; } }
  protected override void OnFontChanged(EventArgs e) { base.OnFontChanged(e); Caixa.Font = Font; PerformLayout(); }
  protected override void OnLayout(LayoutEventArgs e) {
    base.OnLayout(e);
    Caixa.Location = new Point(10, Math.Max(4, (Height - Caixa.PreferredHeight) / 2));
    Caixa.Width = Width - 20;
  }
  protected override void OnPaint(PaintEventArgs e) {
    var g = e.Graphics; g.Clear(Color.Black);
    Color bd = (Caixa.Focused || ForcarFoco) ? Color.White : Color.FromArgb(160, 160, 160);
    using (var p = new Pen(bd, KitTema.P)) { p.Alignment = PenAlignment.Inset; g.DrawRectangle(p, 0, 0, Width - 1, Height - 1); }
  }
}

// ---------- Lista de perfis com cabeça da skin ----------
public class KitLista : ListBox {
  public Image[] Icones;
  int hoverIdx = -1;
  public KitLista() {
    DrawMode = DrawMode.OwnerDrawFixed; BorderStyle = BorderStyle.None; ItemHeight = 34; IntegralHeight = false;
    BackColor = Color.FromArgb(16, 16, 18); ForeColor = Color.White;
    SetStyle(ControlStyles.OptimizedDoubleBuffer, true);
  }
  protected override void OnMouseMove(MouseEventArgs e) {
    int i = IndexFromPoint(e.Location);
    if (i != hoverIdx) { hoverIdx = i; Invalidate(); }
    base.OnMouseMove(e);
  }
  protected override void OnMouseLeave(EventArgs e) { hoverIdx = -1; Invalidate(); base.OnMouseLeave(e); }
  protected override void OnSelectedIndexChanged(EventArgs e) { Invalidate(); base.OnSelectedIndexChanged(e); }
  protected override void OnDrawItem(DrawItemEventArgs e) {
    var g = e.Graphics; var b = e.Bounds;
    using (var fb = new SolidBrush(BackColor)) g.FillRectangle(fb, b);
    if (e.Index < 0 || e.Index >= Items.Count) return;
    bool sel = e.Index == SelectedIndex, hov = e.Index == hoverIdx;
    if (sel) {
      using (var c = new SolidBrush(Focused ? Color.White : Color.FromArgb(128, 128, 128))) g.FillRectangle(c, b.X + 2, b.Y + 1, b.Width - 4, b.Height - 2);
      using (var c = new SolidBrush(Color.Black)) g.FillRectangle(c, b.X + 4, b.Y + 3, b.Width - 8, b.Height - 6);
    } else if (hov) {
      using (var c = new SolidBrush(Color.FromArgb(40, 40, 44))) g.FillRectangle(c, b.X + 2, b.Y + 1, b.Width - 4, b.Height - 2);
    }
    int x = b.X + 10;
    Image ic = (Icones != null && e.Index < Icones.Length) ? Icones[e.Index] : null;
    if (ic != null) {
      g.InterpolationMode = InterpolationMode.NearestNeighbor; g.PixelOffsetMode = PixelOffsetMode.Half;
      g.DrawImage(ic, new Rectangle(x, b.Y + (b.Height - 24) / 2, 24, 24));
      x += 34;
    }
    KitTema.Escrever(g, GetItemText(Items[e.Index]), Font, hov ? KitTema.TextoHover : KitTema.Texto,
      new RectangleF(x, b.Y, b.Right - x - 8, b.Height), StringAlignment.Near, true);
  }
}

// ---------- Painel afundado (cartões) ----------
public class KitPainel : Panel {
  public KitPainel() { SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true); }
  protected override void OnPaint(PaintEventArgs e) { KitTema.Afundado(e.Graphics, ClientRectangle, BackColor); }
}

// ---------- Menus (Pasta do Minecraft, Shaders) ----------
public class KitMenuRender : ToolStripProfessionalRenderer {
  protected override void OnRenderToolStripBackground(ToolStripRenderEventArgs e) { e.Graphics.Clear(Color.FromArgb(16, 16, 18)); }
  protected override void OnRenderToolStripBorder(ToolStripRenderEventArgs e) {
    using (var p = new Pen(Color.FromArgb(160, 160, 160), KitTema.P)) { p.Alignment = PenAlignment.Inset; e.Graphics.DrawRectangle(p, 0, 0, e.ToolStrip.Width - 1, e.ToolStrip.Height - 1); }
  }
  protected override void OnRenderImageMargin(ToolStripRenderEventArgs e) { }
  // Item marcado (ex.: idioma atual): quadrado verde com relevo, no lugar do visto padrão do Windows.
  protected override void OnRenderItemCheck(ToolStripItemImageRenderEventArgs e) {
    int t = KitTema.P * 6;
    var r = new Rectangle(e.ImageRectangle.X + (e.ImageRectangle.Width - t) / 2, e.Item.Height / 2 - t / 2, t, t);
    using (var b = new SolidBrush(Color.FromArgb(85, 255, 85))) e.Graphics.FillRectangle(b, r);
    using (var b = new SolidBrush(Color.FromArgb(157, 255, 157))) e.Graphics.FillRectangle(b, r.X, r.Y, r.Width, KitTema.P);
    using (var p = new Pen(Color.Black, KitTema.P)) { p.Alignment = PenAlignment.Inset; e.Graphics.DrawRectangle(p, r); }
  }
  protected override void OnRenderMenuItemBackground(ToolStripItemRenderEventArgs e) {
    if (!e.Item.Selected) return;
    var r = new Rectangle(3, 1, e.Item.Width - 6, e.Item.Height - 2);
    using (var b = new SolidBrush(Color.FromArgb(56, 56, 60))) e.Graphics.FillRectangle(b, r);
  }
  protected override void OnRenderItemText(ToolStripItemTextRenderEventArgs e) {
    Color c = !e.Item.Enabled ? KitTema.Desativado : e.Item.Selected ? KitTema.TextoHover : KitTema.Texto;
    KitTema.Escrever(e.Graphics, e.Text, e.TextFont, c, e.TextRectangle, StringAlignment.Near, true);
  }
  protected override void OnRenderSeparator(ToolStripSeparatorRenderEventArgs e) {
    using (var b = new SolidBrush(Color.FromArgb(70, 70, 74))) e.Graphics.FillRectangle(b, 8, e.Item.Height / 2 - 1, e.Item.Width - 16, 2);
  }
}

// ---------- Skins do TLauncher ----------
public static class KitSkin {
  public static string Pasta;
  public static string Servidor = "https://auth.tlauncher.org/";
  // Muda quando uma skin termina de baixar (o painel compara para redesenhar).
  static int versao;
  public static int Versao { get { return versao; } }
  static readonly Dictionary<string, Bitmap> cache = new Dictionary<string, Bitmap>(StringComparer.OrdinalIgnoreCase);
  static readonly HashSet<string> pedidos = new HashSet<string>(StringComparer.OrdinalIgnoreCase);

  static string Seguro(string nome) { return Regex.Replace((nome ?? "").ToLowerInvariant(), "[^a-z0-9_.-]", "_"); }
  static string Arquivo(string nome) { return Path.Combine(Pasta ?? "", Seguro(nome) + ".png"); }

  public static Bitmap Skin(string nome) {
    if (string.IsNullOrEmpty(nome) || Pasta == null) return null;
    lock (cache) {
      Bitmap b;
      if (cache.TryGetValue(nome, out b)) return b;
      string arq = Arquivo(nome);
      if (!File.Exists(arq)) return null;
      try {
        using (var fs = new FileStream(arq, FileMode.Open, FileAccess.Read, FileShare.ReadWrite)) using (var tmp = new Bitmap(fs)) b = new Bitmap(tmp);
        if (b.Width != 64 || (b.Height != 64 && b.Height != 32)) { b.Dispose(); return null; }
        cache[nome] = b; return b;
      } catch { return null; }
    }
  }

  // Baixa a skin em segundo plano (uma vez por sessão). O TLauncher busca pelo apelido, sem diferenciar maiúsculas.
  public static void Atualizar(string nome) {
    if (string.IsNullOrEmpty(nome) || Pasta == null) return;
    lock (pedidos) { if (!pedidos.Add(nome)) return; }
    ThreadPool.QueueUserWorkItem(delegate {
      try {
        ServicePointManager.SecurityProtocol |= SecurityProtocolType.Tls12;
        Directory.CreateDirectory(Pasta);
        string json = Baixar(Servidor + "skin/v1/profile/texture/login/" + Uri.EscapeDataString(nome));
        var m = Regex.Match(json ?? "", "\"SKIN\"\\s*:\\s*\\{[^}]*?\"url\"\\s*:\\s*\"([^\"]+)\"");
        if (!m.Success) return;
        string url = m.Groups[1].Value.Replace("\\/", "/");
        if (!url.StartsWith("http", StringComparison.OrdinalIgnoreCase)) url = Servidor + url.TrimStart('/');
        byte[] png = BaixarBytes(url);
        if (png == null || png.Length < 8) return;
        string arq = Arquivo(nome), tmp = arq + ".tmp";
        File.WriteAllBytes(tmp, png);
        if (File.Exists(arq)) File.Delete(arq);
        File.Move(tmp, arq);
        lock (cache) { cache.Remove(nome); }
        Interlocked.Increment(ref versao);
      } catch { }
    });
  }

  static byte[] BaixarBytes(string url) {
    var req = (HttpWebRequest)WebRequest.Create(url);
    req.Timeout = 8000; req.ReadWriteTimeout = 8000; req.UserAgent = "MC-SplitKit";
    using (var resp = req.GetResponse()) using (var s = resp.GetResponseStream()) using (var ms = new MemoryStream()) { s.CopyTo(ms); return ms.ToArray(); }
  }
  static string Baixar(string url) { var b = BaixarBytes(url); return b == null ? null : System.Text.Encoding.UTF8.GetString(b); }

  static bool Fino(Bitmap s) {
    // Skins de braço fino (Alex) deixam transparente a coluna 54-55 do braço direito.
    if (s.Height < 64) return false;
    return s.GetPixel(54, 20).A == 0 && s.GetPixel(55, 31).A == 0;
  }

  static void Parte(Graphics g, Bitmap s, int sx, int sy, int w, int h, int dx, int dy, int esc, bool espelhar) {
    if (sx + w > s.Width || sy + h > s.Height) return;
    var dest = new Rectangle(dx * esc, dy * esc, w * esc, h * esc);
    if (espelhar) { dest = new Rectangle((dx + w) * esc, dy * esc, -w * esc, h * esc); }
    g.DrawImage(s, new Point[] { new Point(dest.X, dest.Y), new Point(dest.X + dest.Width, dest.Y), new Point(dest.X, dest.Y + dest.Height) },
      new Rectangle(sx, sy, w, h), GraphicsUnit.Pixel);
  }

  public static Bitmap Cabeca(string nome, int esc) {
    var s = Skin(nome); if (s == null) return null;
    var b = new Bitmap(8 * esc, 8 * esc, PixelFormat.Format32bppArgb);
    using (var g = Graphics.FromImage(b)) {
      g.InterpolationMode = InterpolationMode.NearestNeighbor; g.PixelOffsetMode = PixelOffsetMode.Half;
      Parte(g, s, 8, 8, 8, 8, 0, 0, esc, false);
      Parte(g, s, 40, 8, 8, 8, 0, 0, esc, false);
    }
    return b;
  }

  // Corpo inteiro de frente (16 x 32 "pixels" da skin).
  public static Bitmap Corpo(string nome, int esc) {
    var s = Skin(nome); if (s == null) return null;
    bool novo = s.Height == 64, fino = Fino(s);
    int aw = fino ? 3 : 4;
    var b = new Bitmap(16 * esc, 32 * esc, PixelFormat.Format32bppArgb);
    using (var g = Graphics.FromImage(b)) {
      g.InterpolationMode = InterpolationMode.NearestNeighbor; g.PixelOffsetMode = PixelOffsetMode.Half;
      // Camada base
      Parte(g, s, 8, 8, 8, 8, 4, 0, esc, false);              // cabeça
      Parte(g, s, 20, 20, 8, 12, 4, 8, esc, false);           // tronco
      Parte(g, s, 44, 20, aw, 12, 4 - aw, 8, esc, false);     // braço direito
      if (novo) Parte(g, s, 36, 52, aw, 12, 12, 8, esc, false); else Parte(g, s, 44, 20, aw, 12, 12, 8, esc, true);
      Parte(g, s, 4, 20, 4, 12, 4, 20, esc, false);           // perna direita
      if (novo) Parte(g, s, 20, 52, 4, 12, 8, 20, esc, false); else Parte(g, s, 4, 20, 4, 12, 8, 20, esc, true);
      // Segunda camada (chapéu, jaqueta, mangas, calça)
      Parte(g, s, 40, 8, 8, 8, 4, 0, esc, false);
      if (novo) {
        Parte(g, s, 20, 36, 8, 12, 4, 8, esc, false);
        Parte(g, s, 44, 36, aw, 12, 4 - aw, 8, esc, false);
        Parte(g, s, 52, 52, aw, 12, 12, 8, esc, false);
        Parte(g, s, 4, 36, 4, 12, 4, 20, esc, false);
        Parte(g, s, 4, 52, 4, 12, 8, 20, esc, false);
      }
    }
    return b;
  }
}

// ---------- Prévia da skin no cartão do jogador ----------
public class KitSkinView : Control {
  string nome; int versaoVista = -1; Bitmap corpo;
  public KitSkinView() { SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true); }
  public string Nome { get { return nome; } set { if (!string.Equals(nome, value, StringComparison.OrdinalIgnoreCase)) { nome = value; versaoVista = -1; KitSkin.Atualizar(value); Invalidate(); } } }
  public void Conferir() { if (versaoVista != KitSkin.Versao) Invalidate(); }
  protected override void OnPaint(PaintEventArgs e) {
    var g = e.Graphics;
    KitTema.Afundado(g, ClientRectangle, Color.FromArgb(16, 16, 18));
    if (versaoVista != KitSkin.Versao || corpo == null) {
      if (corpo != null) { corpo.Dispose(); corpo = null; }
      int esc = Math.Max(1, Math.Min((Width - 12) / 16, (Height - 12) / 32));
      corpo = KitSkin.Corpo(nome, esc);
      versaoVista = KitSkin.Versao;
    }
    if (corpo != null) {
      g.DrawImageUnscaled(corpo, (Width - corpo.Width) / 2, (Height - corpo.Height) / 2);
    } else {
      KitTema.Escrever(g, string.IsNullOrEmpty(nome) ? "" : "sem skin", Font, KitTema.Apagado, new RectangleF(0, 0, Width, Height), StringAlignment.Center, true);
    }
  }
}

// ---------- Lista com caixas de marcar (aba Saves) ----------
// Cada linha: caixa, título, tamanho à direita e uma segunda linha apagada (etiqueta verde opcional + caminho).
public class KitItemMarcar {
  public string Id, Texto, Detalhe, Sub, Etiqueta;
  public bool Marcado;
  public override string ToString() { return Texto ?? ""; }
}

public class KitListaMarcar : ListBox {
  public Font FonteSub;
  public event EventHandler MarcadosMudaram;
  int hoverIdx = -1;
  public KitListaMarcar() {
    DrawMode = DrawMode.OwnerDrawFixed; BorderStyle = BorderStyle.None; ItemHeight = 50; IntegralHeight = false;
    BackColor = Color.FromArgb(16, 16, 18); ForeColor = Color.White; Cursor = Cursors.Hand;
    SetStyle(ControlStyles.OptimizedDoubleBuffer, true);
  }
  void Alternar(int i) {
    if (!Enabled || i < 0 || i >= Items.Count) return;
    var it = Items[i] as KitItemMarcar; if (it == null) return;
    it.Marcado = !it.Marcado; Invalidate();
    if (MarcadosMudaram != null) MarcadosMudaram(this, EventArgs.Empty);
  }
  protected override void OnMouseMove(MouseEventArgs e) {
    int i = IndexFromPoint(e.Location);
    if (i != hoverIdx) { hoverIdx = i; Invalidate(); }
    base.OnMouseMove(e);
  }
  protected override void OnMouseLeave(EventArgs e) { hoverIdx = -1; Invalidate(); base.OnMouseLeave(e); }
  protected override void OnMouseDown(MouseEventArgs e) { base.OnMouseDown(e); if (e.Button == MouseButtons.Left) Alternar(IndexFromPoint(e.Location)); }
  protected override void OnKeyDown(KeyEventArgs e) { if (e.KeyCode == Keys.Space) { Alternar(SelectedIndex); e.Handled = true; } base.OnKeyDown(e); }
  protected override void OnKeyPress(KeyPressEventArgs e) { if (e.KeyChar == ' ') e.Handled = true; base.OnKeyPress(e); }
  protected override void OnEnabledChanged(EventArgs e) { Invalidate(); base.OnEnabledChanged(e); }
  protected override void OnGotFocus(EventArgs e) { Invalidate(); base.OnGotFocus(e); }
  protected override void OnLostFocus(EventArgs e) { Invalidate(); base.OnLostFocus(e); }

  protected override void OnDrawItem(DrawItemEventArgs e) {
    var g = e.Graphics; var b = e.Bounds;
    using (var fb = new SolidBrush(BackColor)) g.FillRectangle(fb, b);
    if (e.Index < 0 || e.Index >= Items.Count) return;
    var it = Items[e.Index] as KitItemMarcar; if (it == null) return;
    bool hov = Enabled && e.Index == hoverIdx, foco = Enabled && Focused && e.Index == SelectedIndex, ativo = hov || foco;
    if (hov) using (var c = new SolidBrush(Color.FromArgb(40, 40, 44))) g.FillRectangle(c, b.X + 2, b.Y + 1, b.Width - 4, b.Height - 2);
    if (foco) using (var p = new Pen(Color.White, KitTema.P)) { p.Alignment = PenAlignment.Inset; g.DrawRectangle(p, b.X + 2, b.Y + 1, b.Width - 5, b.Height - 3); }

    var box = new Rectangle(b.X + 12, b.Y + 6, 20, 20);
    if (!Enabled) KitTema.Botao(g, box, KitTema.Estado.Desativado, false);
    else KitTema.Bloco(g, box, ativo ? Color.White : Color.Black, Color.FromArgb(52, 52, 52), Color.FromArgb(30, 30, 30), Color.FromArgb(84, 84, 84));
    if (it.Marcado) KitTema.Check(g, box.X + 3, box.Y + 5, !Enabled ? KitTema.Apagado : ativo ? KitTema.TextoHover : Color.White);

    int x = box.Right + 12, dir = b.Right - 12;
    Color tc = !Enabled ? KitTema.Desativado : ativo ? KitTema.TextoHover : it.Marcado ? KitTema.Texto : KitTema.Apagado;
    float wDet = 0;
    string det = KitTema.Tr(it.Detalhe), etq = KitTema.Tr(it.Etiqueta);
    if (!string.IsNullOrEmpty(det)) {
      wDet = g.MeasureString(det, Font).Width;
      KitTema.Escrever(g, det, Font, tc, new RectangleF(dir - wDet - 4, b.Y + 4, wDet + 4, 24), StringAlignment.Far, true);
    }
    KitTema.Escrever(g, it.Texto, Font, tc, new RectangleF(x, b.Y + 4, Math.Max(10, dir - wDet - 12 - x), 24), StringAlignment.Near, true);

    Font fs = FonteSub ?? Font; float y2 = b.Y + 26; float x2 = x;
    if (!string.IsNullOrEmpty(etq)) {
      float we = g.MeasureString(etq, fs).Width;
      KitTema.Escrever(g, etq, fs, Enabled ? Color.FromArgb(85, 255, 85) : KitTema.Desativado, new RectangleF(x2, y2, we + 4, 20), StringAlignment.Near, true);
      x2 += we + 6;
    }
    if (!string.IsNullOrEmpty(it.Sub))
      KitTema.Escrever(g, it.Sub, fs, Enabled ? KitTema.Apagado : KitTema.Desativado, new RectangleF(x2, y2, Math.Max(10, dir - x2), 20), StringAlignment.Near, true);
  }
}

// ---------- Lista de conferência: ícone de estado + texto que quebra linha ----------
// Estados: 0 = certo, 1 = atenção, 2 = problema, 3 = texto sem ícone.
public class KitConferencia : Control {
  readonly List<int> estados = new List<int>();
  readonly List<string> textos = new List<string>();
  public KitConferencia() { SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true); }
  public void Limpar() { estados.Clear(); textos.Clear(); Invalidate(); }
  public void Adicionar(int estado, string texto) { estados.Add(estado); textos.Add(KitTema.Tr(texto ?? "")); Invalidate(); }
  public string TextoCompleto() { return string.Join("\n", textos.ToArray()); }

  public static void Icone(Graphics g, int x, int y, int estado) {
    Color fundo = estado == 0 ? KitTema.Verde : estado == 1 ? Color.FromArgb(160, 138, 32) : Color.FromArgb(139, 42, 42);
    using (var bk = new SolidBrush(Color.Black)) g.FillRectangle(bk, x, y, 18, 18);
    using (var bf = new SolidBrush(fundo)) g.FillRectangle(bf, x + 2, y + 2, 14, 14);
    if (estado == 0) { KitTema.Check(g, x + 2, y + 3, Color.White); return; }
    using (var bm = new SolidBrush(estado == 1 ? Color.Black : Color.White)) { g.FillRectangle(bm, x + 8, y + 4, 2, 6); g.FillRectangle(bm, x + 8, y + 12, 2, 2); }
  }

  protected override void OnPaint(PaintEventArgs e) {
    var g = e.Graphics;
    g.Clear(Parent != null ? Parent.BackColor : KitTema.Card);
    g.TextRenderingHint = TextRenderingHint.AntiAliasGridFit;
    float d = Math.Max(1f, (float)Math.Round(Font.Size / 9f));
    int y = 0;
    using (var sf = new StringFormat()) {
      sf.Trimming = StringTrimming.EllipsisWord; sf.HotkeyPrefix = HotkeyPrefix.None;
      for (int i = 0; i < textos.Count; i++) {
        int x = estados[i] == 3 ? 0 : 28;
        int w = Math.Max(10, Width - x - 2);
        int h = (int)Math.Ceiling(g.MeasureString(textos[i], Font, w, sf).Height);
        if (y + h > Height) { h = (Height - y) / Font.Height * Font.Height; if (h < Font.Height) break; }
        if (estados[i] != 3) Icone(g, 0, y + Math.Max(0, (Font.Height - 18) / 2), estados[i]);
        Color c = estados[i] == 2 ? Color.FromArgb(255, 176, 176) : estados[i] == 1 ? KitTema.TextoHover : estados[i] == 0 ? Color.FromArgb(221, 221, 221) : KitTema.Apagado;
        using (var bs = new SolidBrush(KitTema.Sombra(c))) g.DrawString(textos[i], Font, bs, new RectangleF(x + d, y + d, w, h), sf);
        using (var bc = new SolidBrush(c)) g.DrawString(textos[i], Font, bc, new RectangleF(x, y, w, h), sf);
        y += h + 8;
      }
    }
  }
}

// ---------- Etapas de uma tarefa longa (feita, agora, com erro, por vir) ----------
public class KitPassos : Control {
  public string[] Nomes = new string[0];
  public int Atual;        // 1..n (0 = nenhuma ainda)
  public bool Falhou, Concluido;
  public KitPassos() { SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true); }
  protected override void OnPaint(PaintEventArgs e) {
    var g = e.Graphics;
    g.Clear(Parent != null ? Parent.BackColor : KitTema.Card);
    int n = Nomes.Length; if (n == 0) return;
    int gap = 8; float w = (Width - gap * (n - 1)) / (float)n;
    for (int i = 0; i < n; i++) {
      var r = new Rectangle((int)Math.Round(i * (w + gap)), 0, (int)Math.Floor(w), Height);
      int num = i + 1;
      bool feito = Concluido || num < Atual, agora = !Concluido && num == Atual;
      Color txt;
      if (feito) { KitTema.Bloco(g, r, Color.Black, KitTema.Verde, Color.FromArgb(100, 178, 82), Color.FromArgb(32, 80, 28)); txt = Color.White; }
      else if (agora && Falhou) { KitTema.Bloco(g, r, Color.FromArgb(255, 85, 85), Color.FromArgb(72, 26, 26), Color.FromArgb(92, 36, 36), Color.FromArgb(52, 18, 18)); txt = Color.FromArgb(255, 176, 176); }
      else if (agora) { KitTema.Bloco(g, r, KitTema.TextoHover, Color.FromArgb(48, 46, 30), Color.FromArgb(64, 62, 42), Color.FromArgb(34, 32, 22)); txt = KitTema.TextoHover; }
      else { KitTema.Afundado(g, r, Color.FromArgb(16, 16, 18)); txt = Color.FromArgb(150, 150, 150); }
      int x = r.X + 10;
      if (feito) { KitTema.Check(g, x, r.Y + (r.Height - 12) / 2, Color.White); x += 20; }
      else { KitTema.Escrever(g, num.ToString(), Font, txt, new RectangleF(x, r.Y, 16, r.Height), StringAlignment.Near, true); x += 16; }
      KitTema.Escrever(g, Nomes[i], Font, txt, new RectangleF(x, r.Y, r.Right - x - 4, r.Height), StringAlignment.Near, true);
    }
  }
}

// ---------- Barra de progresso afundada com preenchimento verde em relevo ----------
public class KitBarra : Control {
  double valor; bool indet; int fase;
  readonly System.Windows.Forms.Timer anim = new System.Windows.Forms.Timer();
  public string Texto;
  public KitBarra() {
    SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true);
    anim.Interval = 40; anim.Tick += delegate { fase = (fase + 12) % 1000; Invalidate(); };
  }
  public double Valor { get { return valor; } set { valor = Math.Max(0, Math.Min(1, value)); Invalidate(); } }
  public bool Indeterminado { get { return indet; } set { indet = value; anim.Enabled = indet && Visible; Invalidate(); } }
  protected override void OnVisibleChanged(EventArgs e) { anim.Enabled = indet && Visible; base.OnVisibleChanged(e); }
  protected override void Dispose(bool disposing) { if (disposing) anim.Dispose(); base.Dispose(disposing); }
  static void Preencher(Graphics g, Rectangle r) {
    if (r.Width <= 0) return;
    int p = KitTema.P;
    using (var b = new SolidBrush(Color.FromArgb(74, 154, 64))) g.FillRectangle(b, r);
    using (var b = new SolidBrush(Color.FromArgb(118, 200, 96))) g.FillRectangle(b, r.X, r.Y, r.Width, p);
    using (var b = new SolidBrush(Color.FromArgb(40, 96, 34))) g.FillRectangle(b, r.X, r.Bottom - p, r.Width, p);
  }
  protected override void OnPaint(PaintEventArgs e) {
    var g = e.Graphics; int p = KitTema.P;
    KitTema.Afundado(g, ClientRectangle, Color.Black);
    var dentro = new Rectangle(2 * p, 2 * p, Width - 4 * p, Height - 4 * p);
    if (indet) {
      int seg = dentro.Width * 3 / 10;
      int x = dentro.X - seg + (int)((long)(dentro.Width + seg) * fase / 1000);
      var r = Rectangle.Intersect(dentro, new Rectangle(x, dentro.Y, seg, dentro.Height));
      Preencher(g, r);
    } else {
      Preencher(g, new Rectangle(dentro.X, dentro.Y, (int)Math.Round(dentro.Width * valor), dentro.Height));
    }
    KitTema.Escrever(g, Texto, Font, Color.White, new RectangleF(0, 0, Width, Height), StringAlignment.Center, true);
  }
}
