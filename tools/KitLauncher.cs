// Iniciador do kit: um .exe com o nome e o ícone do kit, compilado no próprio PC pelo instalador (install.ps1).
// Roda o launch.ps1 ao lado dele dentro do próprio processo, sem janela de console. Assim o Windows mostra
// "OpenBLOPS Kit" (barra de tarefas, Gerenciador de Tarefas, Alt+Tab) em vez de PowerShell.
// Argumentos iguais aos do launch.ps1: -Game sp|mp, -Join, -ShowIp, -Report.
using System;
using System.IO;
using System.Management.Automation;
using System.Management.Automation.Runspaces;
using System.Reflection;
using System.Windows.Forms;

[assembly: AssemblyTitle("OpenBLOPS Kit")]
[assembly: AssemblyProduct("OpenBLOPS Kit")]
[assembly: AssemblyDescription("Launcher for the OpenBLOPS Kit (open source)")]
[assembly: AssemblyCompany("openblops-kit")]
[assembly: AssemblyCopyright("Copyright (c) 2026 murilomattioli. MIT License.")]
[assembly: AssemblyVersion("1.0.0.0")]
[assembly: AssemblyFileVersion("1.0.0.0")]

static class KitLauncher {
    [STAThread]
    static int Main(string[] args) {
        string dir = Path.GetDirectoryName(Application.ExecutablePath);
        string script = Path.Combine(dir, "launch.ps1");
        try {
            InitialSessionState iss = InitialSessionState.CreateDefault();
            iss.ExecutionPolicy = Microsoft.PowerShell.ExecutionPolicy.Bypass;
            using (Runspace rs = RunspaceFactory.CreateRunspace(iss)) {
                rs.ApartmentState = System.Threading.ApartmentState.STA;
                rs.ThreadOptions = PSThreadOptions.UseCurrentThread;
                rs.Open();
                using (PowerShell ps = PowerShell.Create()) {
                    ps.Runspace = rs;
                    Command cmd = new Command(script);
                    for (int i = 0; i < args.Length; i++) {
                        string a = args[i];
                        if (!a.StartsWith("-")) continue;
                        string name = a.TrimStart('-');
                        if (i + 1 < args.Length && !args[i + 1].StartsWith("-")) { cmd.Parameters.Add(name, args[i + 1]); i++; }
                        else cmd.Parameters.Add(name, true);
                    }
                    ps.Commands.AddCommand(cmd);
                    ps.Invoke();
                    if (ps.HadErrors) Log(dir, ps.Streams.Error.Count > 0 ? ps.Streams.Error[0].ToString() : "erro sem detalhe");
                }
            }
            return 0;
        } catch (Exception e) {
            Log(dir, e.GetType().Name + ": " + e.Message);
            return 1;
        }
    }

    static void Log(string dir, string text) {
        try { File.AppendAllText(Path.Combine(dir, "update.log"), DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss") + "  iniciador: " + text + Environment.NewLine); } catch { }
    }
}
