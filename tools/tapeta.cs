// Sets the Windows wallpaper without a console window. Built by build_release.ps1 with the
// compiler that is part of Windows. Usage: tapeta.exe <picture> [--check]
// Exit code 0 = done. --check only tests the picture and changes nothing.
using System;
using System.IO;
using System.Runtime.InteropServices;
using Microsoft.Win32;

static class Tapeta
{
    [DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    static extern bool SystemParametersInfo(uint action, uint param, string path, uint flags);

    [STAThread]
    static int Main(string[] args)
    {
        try
        {
            if (args.Length == 0 || !File.Exists(args[0])) return 2;
            string path = Path.GetFullPath(args[0]);
            using (System.Drawing.Image.FromFile(path)) { }
            if (args.Length > 1 && args[1] == "--check") return 0;
            using (RegistryKey key = Registry.CurrentUser.OpenSubKey(@"Control Panel\Desktop", true))
            {
                if (key != null)
                {
                    // 6 = fit: the whole picture is always visible.
                    key.SetValue("WallpaperStyle", "6");
                    key.SetValue("TileWallpaper", "0");
                }
            }
            return SystemParametersInfo(0x0014, 0, path, 0x01 | 0x02) ? 0 : 3;
        }
        catch (Exception)
        {
            return 1;
        }
    }
}
