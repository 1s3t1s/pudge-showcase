using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Management.Automation;
using System.Management.Automation.Runspaces;
using System.Reflection;
using System.Text;
using System.Threading;
using System.Windows.Forms;

[assembly: AssemblyTitle("Desktop Pudge")]
[assembly: AssemblyProduct("Desktop Pudge")]
[assembly: AssemblyDescription("Offline Windows desktop companion")]
[assembly: AssemblyVersion("1.0.0.0")]

public static class PudgeApp {
    public static bool Restart { get; set; }

    // The app only loads its embedded artwork and fixed set of source files.
    // Never resolve scripts or assets relative to the Downloads folder.
    static Stream Resource(string name) {
        Stream data = typeof(PudgeApp).Assembly.GetManifestResourceStream(name);
        if (data == null) throw new InvalidDataException("Missing resource " + name);
        return data;
    }

    public static Bitmap Image(string name) {
        // Keep the source stream alive with the image for GDI+.
        Stream data = Resource(name);
        try {
            var bitmap = new Bitmap(data);
            bitmap.Tag = data;
            return bitmap;
        } catch {
            data.Dispose();
            throw;
        }
    }

    static string ReadScript(string name) {
        using (var reader = new StreamReader(Resource(name), Encoding.UTF8)) {
            return reader.ReadToEnd();
        }
    }

    public static void Save(string file, string json) {
        string folder = Path.GetDirectoryName(file);
        Directory.CreateDirectory(folder);
        string pending = Path.Combine(folder, Path.GetRandomFileName());
        try {
            using (var stream = new FileStream(pending, FileMode.CreateNew, FileAccess.Write, FileShare.None))
            using (var writer = new StreamWriter(stream, new UTF8Encoding(false))) writer.Write(json);
            if (File.Exists(file)) File.Replace(pending, file, null);
            else File.Move(pending, file);
        } finally {
            if (File.Exists(pending)) File.Delete(pending);
        }
    }

    // One STA thread owns the runspace, timers, layered windows and tray menu.
    static void Run(EventWaitHandle showEvent, string statePath) {
        var source = new StringBuilder();
        foreach (string file in new [] {
            "Config.ps1", "Window.ps1", "State.ps1", "Napkin.ps1", "Snacks.ps1", "Pillow.ps1"
        }) source.AppendLine(ReadScript(file));
#if CHECK
        source.AppendLine(ReadScript("WindowsCheck.ps1"));
#endif
        source.AppendLine(ReadScript("Pet.ps1"));

        using (var runspace = RunspaceFactory.CreateRunspace()) {
            runspace.ApartmentState = ApartmentState.STA;
            runspace.ThreadOptions = PSThreadOptions.UseCurrentThread;
            runspace.Open();
            Runspace.DefaultRunspace = runspace;
            runspace.SessionStateProxy.SetVariable("showEvent", showEvent);
            runspace.SessionStateProxy.SetVariable("statePath", statePath);
            using (var shell = PowerShell.Create()) {
                shell.Runspace = runspace;
                shell.AddScript(source.ToString());
                shell.Invoke();
#if CHECK
                foreach (ErrorRecord error in shell.Streams.Error)
                    Console.Error.WriteLine(error.ToString() + "\n" + error.ScriptStackTrace);
                if (shell.HadErrors || !Object.Equals(runspace.SessionStateProxy.GetVariable("checksOK"), true))
                    throw new InvalidOperationException("Windows checks did not complete.");
#endif
            }
        }
    }

    [STAThread]
    static int Main() {
        try {
            Application.SetUnhandledExceptionMode(UnhandledExceptionMode.ThrowException);
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
#if CHECK
            string instance = @"Local\PudgeShowcase.Check." + Guid.NewGuid().ToString("N");
            string file = Path.Combine(Path.GetTempPath(), Path.GetRandomFileName());
#else
            string instance = @"Local\PudgeShowcase.Desktop";
            string file = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                                       "PudgeShowcase", "desktop.json");
#endif
            bool first;
            using (var wake = new EventWaitHandle(false, EventResetMode.AutoReset, instance + ".Show"))
            using (var singleton = new Mutex(true, instance, out first)) {
                if (!first) { wake.Set(); return 0; }
                try {
                    Run(wake, file);
                } finally {
                    singleton.ReleaseMutex();
#if CHECK
                    if (File.Exists(file)) File.Delete(file);
#endif
                }
            }
            if (Restart) Process.Start(new ProcessStartInfo(Application.ExecutablePath) { UseShellExecute = false });
            return 0;
        } catch (Exception error) {
#if CHECK
            Console.Error.WriteLine(error.ToString());
            var failure = error as RuntimeException;
            if (failure != null) Console.Error.WriteLine(failure.ErrorRecord.ScriptStackTrace);
#else
            MessageBox.Show("Pudge couldn't start or continue. This desktop edition needs Windows PowerShell 5.1 and .NET Framework 4.8.\n\n" +
                error.Message, "Desktop Pudge", MessageBoxButtons.OK, MessageBoxIcon.Error);
#endif
            return 1;
        }
    }
}
