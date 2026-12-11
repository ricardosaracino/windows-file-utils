using System;
using System.Runtime.InteropServices;

namespace FileUtilities
{
    public static class ExplorerRefresh
    {
        private const int SHCNE_UPDATEDIR = 0x1000;
        private const uint SHCNF_PATHW = 0x0005;
        private const uint SHCNF_FLUSHNOWAIT = 0x2000;

        [DllImport("shell32.dll", CharSet = CharSet.Unicode, ExactSpelling = true)]
        private static extern void SHChangeNotify(int eventId, uint flags, string path, IntPtr unused);

        public static void NotifyDirectoryChanged(string path)
        {
            SHChangeNotify(SHCNE_UPDATEDIR, SHCNF_PATHW | SHCNF_FLUSHNOWAIT, path, IntPtr.Zero);
        }
    }
}
