# Roda um programa numa area de trabalho invisivel do Windows: a janela existe e
# renderiza (Vulkan incluso), mas nao aparece, nao rouba foco nem mouse.
# Uso: . tools/segundo-plano.ps1; $codigo = Invoke-SegundoPlano $exe @('--path', 'game')
if (-not ('Nightshift.HiddenDesktop' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.ComponentModel;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
namespace Nightshift {
public static class HiddenDesktop {
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    struct STARTUPINFO { public int cb; public string r; public string desktop; public string title; public int x, y, xs, ys, xc, yc, fill, flags; public short show, cb2; public IntPtr r2, hin, hout, herr; }
    [StructLayout(LayoutKind.Sequential)]
    struct PROCESS_INFORMATION { public IntPtr process, thread; public int pid, tid; }
    [DllImport("user32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    static extern IntPtr CreateDesktopW(string name, IntPtr device, IntPtr mode, int flags, uint access, IntPtr security);
    [DllImport("user32.dll")] static extern bool CloseDesktop(IntPtr desktop);
    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    static extern bool CreateProcessW(string app, StringBuilder command, IntPtr pa, IntPtr ta, bool inherit, uint flags, IntPtr env, string dir, ref STARTUPINFO si, out PROCESS_INFORMATION pi);
    [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr handle);
    public static void Close(IntPtr desktop) { CloseDesktop(desktop); }
    // Quem chama fecha desktop depois que o processo terminar: antes disso o
    // filho morre com 0xC0000142 (a area some antes de ele entrar nela).
    public static System.Diagnostics.Process Start(string command, string log, out IntPtr desktop) {
        desktop = CreateDesktopW("nightshift-" + Guid.NewGuid().ToString("N"), IntPtr.Zero, IntPtr.Zero, 0, 0x10000000, IntPtr.Zero);
        if (desktop == IntPtr.Zero) throw new Win32Exception();
        string name = NameOf(desktop);
        try {
            using (var output = new FileStream(log, FileMode.Create, FileAccess.Write, FileShare.ReadWrite | FileShare.Inheritable)) {
                var si = new STARTUPINFO();
                si.cb = Marshal.SizeOf(typeof(STARTUPINFO));
                si.desktop = "winsta0\\" + name;
                si.flags = 0x100;
                si.hout = si.herr = output.SafeFileHandle.DangerousGetHandle();
                PROCESS_INFORMATION pi;
                // CREATE_NO_WINDOW | BELOW_NORMAL_PRIORITY_CLASS
                if (!CreateProcessW(null, new StringBuilder(command), IntPtr.Zero, IntPtr.Zero, true, 0x08004000, IntPtr.Zero, null, ref si, out pi)) throw new Win32Exception();
                var process = System.Diagnostics.Process.GetProcessById(pi.pid);
                IntPtr keep = process.Handle;
                CloseHandle(pi.thread); CloseHandle(pi.process);
                return process;
            }
        } catch { CloseDesktop(desktop); throw; }
    }
    [DllImport("user32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    static extern bool GetUserObjectInformationW(IntPtr handle, int index, StringBuilder info, int bytes, out int needed);
    static string NameOf(IntPtr desktop) {
        var text = new StringBuilder(256); int needed;
        if (!GetUserObjectInformationW(desktop, 2, text, 512, out needed)) throw new Win32Exception();
        return text.ToString();
    }
}
}
'@
}

function Invoke-SegundoPlano([string]$Executable, [string[]]$Arguments, [string]$Log, [int]$TimeoutMinutes = 30) {
    # ponytail: aspas simples por argumento; nao trata aspas dentro do argumento.
    $command = '"' + $Executable + '" ' + (($Arguments | ForEach-Object { '"' + $_ + '"' }) -join ' ')
    $desktop = [IntPtr]::Zero
    $process = [Nightshift.HiddenDesktop]::Start($command, $Log, [ref]$desktop)
    try {
        if (-not $process.WaitForExit($TimeoutMinutes * 60000)) { throw "Tempo esgotado ($TimeoutMinutes min). Veja $Log" }
        # Write-Host: a saida da funcao e so o codigo de retorno.
        Get-Content -LiteralPath $Log -Encoding UTF8 | Write-Host
        return $process.ExitCode
    } finally {
        # O _console.exe do Godot abre o jogo como filho: encerra a arvore.
        if (-not $process.HasExited) { & taskkill.exe /PID $process.Id /T /F | Out-Null }
        $process.Dispose()
        [Nightshift.HiddenDesktop]::Close($desktop)
    }
}
