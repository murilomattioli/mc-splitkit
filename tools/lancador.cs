// MC SplitKit - lançador "MC SplitKit.exe": roda o painel (tools\painel.ps1) dentro deste processo.
// Assim a barra de tarefas e docks mostram o ícone do kit em vez do ícone do PowerShell.
// Compilado na própria máquina por Update-LancadorKit (common.ps1), com o ícone assets\mc-splitkit.ico.
using System;
using System.IO;
using System.Management.Automation;
using System.Management.Automation.Runspaces;
using System.Threading;
using System.Windows.Forms;

static class LancadorKit {
  [STAThread]
  static int Main(string[] args) {
    string pasta = AppDomain.CurrentDomain.BaseDirectory;
    string script = Path.Combine(pasta, "tools", "painel.ps1");
    try {
      InitialSessionState iss = InitialSessionState.CreateDefault();
      iss.ExecutionPolicy = Microsoft.PowerShell.ExecutionPolicy.Bypass;
      using (Runspace rs = RunspaceFactory.CreateRunspace(iss)) {
        rs.ApartmentState = ApartmentState.STA;
        rs.ThreadOptions = PSThreadOptions.UseCurrentThread;
        rs.Open();
        // Timers e cliques do WinForms rodam os scriptblocks pelo runspace padrão da thread.
        // Sem isso, um pipeline aninhado (ex.: Get-CimInstance) devolve o padrão para nulo ao terminar
        // e o próximo Tick cai com "There is no Runspace available to run scripts in this thread".
        Runspace.DefaultRunspace = rs;
        // Erro num evento (Tick, Click) vira linha no log, em vez de derrubar o painel com a caixa do .NET.
        Application.SetUnhandledExceptionMode(UnhandledExceptionMode.CatchException);
        Application.ThreadException += (s, e) => Registrar(e.Exception);
        AppDomain.CurrentDomain.UnhandledException += (s, e) => { Exception x = e.ExceptionObject as Exception; if (x != null) Registrar(x); };
        using (PowerShell ps = PowerShell.Create()) {
          ps.Runspace = rs;
          // Roda o painel no escopo global, como o "powershell -File": os cliques usam
          // scriptblocks com GetNewClosure(), que só enxergam funções globais.
          // Num escopo próprio, cada clique cairia com "Set-Aba is not recognized".
          ps.AddCommand(script, false);
          // "-Nome valor" vira parâmetro com valor; "-Nome" sozinho vira switch.
          for (int i = 0; i < args.Length; i++) {
            string a = args[i];
            if (a.StartsWith("-") && a.Length > 1) {
              string nome = a.Substring(1);
              if (i + 1 < args.Length && !args[i + 1].StartsWith("-")) { ps.AddParameter(nome, args[++i]); }
              else { ps.AddParameter(nome); }
            } else { ps.AddArgument(a); }
          }
          // Erros que o painel já trata não param nada; só um erro fatal chega ao catch abaixo.
          ps.Invoke();
          foreach (ErrorRecord er in ps.Streams.Error) Registrar(new Exception(er.ToString() + (er.InvocationInfo != null ? " @ " + er.InvocationInfo.PositionMessage : "")));
        }
      }
      return 0;
    } catch (Exception ex) {
      Registrar(ex);
      Avisar(ex.Message);
      return 1;
    }
  }

  static void Registrar(Exception ex) {
    try {
      string pasta = Environment.GetEnvironmentVariable("MCSK_KITDIR");
      if (string.IsNullOrEmpty(pasta)) pasta = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "MC-SplitKit");
      Directory.CreateDirectory(pasta);
      File.AppendAllText(Path.Combine(pasta, "painel.log"), DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss") + "  ERRO: " + ex + Environment.NewLine);
    } catch { }
  }

  static void Avisar(string msg) {
    MessageBox.Show("O painel do MC SplitKit parou com um erro:\n\n" + msg, "MC SplitKit", MessageBoxButtons.OK, MessageBoxIcon.Error);
  }
}
