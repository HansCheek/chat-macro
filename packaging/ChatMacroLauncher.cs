using System;
using System.Diagnostics;
using System.IO;
using System.Reflection;
using System.Runtime.InteropServices;
using System.ComponentModel;
using System.Security.Principal;
using System.Windows.Forms;

[assembly: AssemblyTitle("채팅 매크로")]
[assembly: AssemblyDescription("선택한 클라이언트에 채팅을 자동 입력하는 반복 매크로")]
[assembly: AssemblyProduct("Chat Macro Beta")]

internal static class ChatMacroLauncher
{
    [DllImport("shell32.dll", CharSet = CharSet.Unicode)]
    private static extern int SetCurrentProcessExplicitAppUserModelID(string id);
    private static readonly string[] Files = { "macro.ps1", "assets/chat-macro.png", "assets/chat-macro.ico" };

    [STAThread]
    private static int Main(string[] args)
    {
        if (!IsAdministrator()) return RestartAsAdministrator(args);
        Marshal.ThrowExceptionForHR(SetCurrentProcessExplicitAppUserModelID("Hans.ChatMacro.Beta"));
        Application.EnableVisualStyles();
        if (Array.IndexOf(args, "--updated-start") < 0)
        {
            string updated = StartupUpdater.ResolveWithWindow();
            if (!String.IsNullOrEmpty(updated))
            {
                using (Process process = Process.Start(new ProcessStartInfo(updated, "--updated-start")
                { UseShellExecute = false, CreateNoWindow = true, WindowStyle = ProcessWindowStyle.Hidden }))
                {
                    if (process == null) return 1;
                    process.WaitForExit();
                    return process.ExitCode;
                }
            }
        }
        string session = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
            "ChatMacroBeta", "Sessions", Guid.NewGuid().ToString("N"));
        try
        {
            ExtractResources(session);
            return MacroRuntime.Run(session);
        }
        catch (Exception error)
        {
            MessageBox.Show(error.Message, "채팅 매크로 실행 오류", MessageBoxButtons.OK, MessageBoxIcon.Error);
            return 1;
        }
        finally { Cleanup(session); }
    }

    internal static bool IsAdministrator()
    {
        using (WindowsIdentity identity = WindowsIdentity.GetCurrent())
            return new WindowsPrincipal(identity).IsInRole(WindowsBuiltInRole.Administrator);
    }

    internal static ProcessStartInfo ElevationInfo(string executable, string[] args)
    {
        return new ProcessStartInfo {
            FileName = executable,
            Arguments = Array.IndexOf(args, "--updated-start") >= 0 ? "--updated-start" : "",
            UseShellExecute = true,
            Verb = "runas",
            WorkingDirectory = Path.GetDirectoryName(executable),
            WindowStyle = ProcessWindowStyle.Hidden
        };
    }

    private static int RestartAsAdministrator(string[] args)
    {
        try {
            using (Process process = Process.Start(ElevationInfo(Application.ExecutablePath, args))) {
                if (process == null) return 1;
                process.WaitForExit();
                return process.ExitCode;
            }
        }
        catch (Win32Exception error) {
            if (error.NativeErrorCode == 1223) return 0;
            MessageBox.Show(error.Message, "관리자 권한 실행 오류", MessageBoxButtons.OK, MessageBoxIcon.Error);
            return 1;
        }
    }

    internal static void ExtractResources(string directory)
    {
        foreach (string file in Files)
        {
            string destination = Path.Combine(directory, file.Replace('/', Path.DirectorySeparatorChar));
            Directory.CreateDirectory(Path.GetDirectoryName(destination));
            using (Stream source = Assembly.GetExecutingAssembly().GetManifestResourceStream(file))
            {
                if (source == null) throw new InvalidOperationException("필수 파일이 없습니다: " + file);
                using (FileStream output = File.Create(destination)) source.CopyTo(output);
            }
        }
    }

    private static void Cleanup(string directory)
    {
        // Only remove the exact files created for this unique launch; never recurse.
        try
        {
            foreach (string file in Files) File.Delete(Path.Combine(directory, file.Replace('/', Path.DirectorySeparatorChar)));
            string assets = Path.Combine(directory, "assets");
            if (Directory.Exists(assets)) Directory.Delete(assets, false);
            if (Directory.Exists(directory)) Directory.Delete(directory, false);
        }
        catch (IOException) { }
        catch (UnauthorizedAccessException) { }
    }
}
