using System;
using System.Drawing;
using System.Runtime.InteropServices;

public static class LayeredWindow {
    [StructLayout(LayoutKind.Sequential)]
    public struct POINT {
        public int X;
        public int Y;
        public POINT(int x, int y) { X = x; Y = y; }
    }

    [StructLayout(LayoutKind.Sequential)]
    public struct SIZE {
        public int CX;
        public int CY;
        public SIZE(int cx, int cy) { CX = cx; CY = cy; }
    }

    [StructLayout(LayoutKind.Sequential, Pack = 1)]
    public struct BLENDFUNCTION {
        public byte BlendOp;
        public byte BlendFlags;
        public byte SourceConstantAlpha;
        public byte AlphaFormat;
    }

    public const int AC_SRC_OVER = 0;
    public const int AC_SRC_ALPHA = 1;
    public const int ULW_ALPHA = 2;
    public const int GWL_EXSTYLE = -20;
    public const int WS_EX_TOPMOST = 0x8;
    public const int WS_EX_LAYERED = 0x80000;
    public const int WS_EX_TOOLWINDOW = 0x80;
    public const int WS_EX_TRANSPARENT = 0x20;
    public const int WS_EX_NOACTIVATE = 0x08000000;

    [DllImport("user32.dll", SetLastError = true)]
    public static extern bool UpdateLayeredWindow(
        IntPtr hwnd,
        IntPtr hdcDst,
        ref POINT pptDst,
        ref SIZE psize,
        IntPtr hdcSrc,
        ref POINT pptSrc,
        int crKey,
        ref BLENDFUNCTION pblend,
        int dwFlags
    );

    [DllImport("user32.dll")]
    public static extern int GetWindowLong(IntPtr hwnd, int index);

    [DllImport("user32.dll")]
    public static extern int SetWindowLong(IntPtr hwnd, int index, int value);

    private delegate bool EnumWindowProc(IntPtr hwnd, IntPtr context);
    [DllImport("user32.dll")]
    private static extern bool EnumWindows(EnumWindowProc callback, IntPtr context);
    [DllImport("user32.dll")]
    private static extern bool IsWindowVisible(IntPtr hwnd);
    [DllImport("user32.dll")]
    private static extern bool IsIconic(IntPtr hwnd);
    [StructLayout(LayoutKind.Sequential)]
    private struct RECT { public int Left, Top, Right, Bottom; }
    [DllImport("user32.dll")]
    private static extern bool GetWindowRect(IntPtr hwnd, out RECT bounds);
    [DllImport("dwmapi.dll")]
    private static extern int DwmGetWindowAttribute(IntPtr hwnd, int attribute, out int value, int size);
    [DllImport("user32.dll")]
    private static extern bool SetWindowPos(IntPtr hwnd, IntPtr after, int x, int y, int w, int h, uint flags);

    public static void RestoreOverlayOrder(IntPtr target) {
        RECT bounds;
        if (!GetWindowRect(target, out bounds) || IsIconic(target)) return;
        int petPid;
        GetWindowThreadProcessId(target, out petPid);
        bool covered = false;
        var companions = new System.Collections.Generic.List<IntPtr>();
        // EnumWindows visits the frontmost windows first. Stop at the pet or its controls.
        EnumWindows(delegate(IntPtr hwnd, IntPtr unused) {
            if (hwnd == target) return false;
            if (!IsWindowVisible(hwnd) || IsIconic(hwnd)) return true;
            int pid;
            GetWindowThreadProcessId(hwnd, out pid);
            if (pid == petPid) {
                if ((GetWindowLong(hwnd, GWL_EXSTYLE) & WS_EX_TOPMOST) != 0) companions.Add(hwnd);
                return true;
            }
            RECT other;
            int cloaked;
            if (GetWindowRect(hwnd, out other) && other.Left < bounds.Right && other.Right > bounds.Left &&
                other.Top < bounds.Bottom && other.Bottom > bounds.Top &&
                (DwmGetWindowAttribute(hwnd, 14, out cloaked, sizeof(int)) != 0 || cloaked == 0)) covered = true;
            return true;
        }, IntPtr.Zero);
        if (!covered && (GetWindowLong(target, GWL_EXSTYLE) & WS_EX_TOPMOST) != 0) return;
        // Keep focus and owner order when raising the pet and its owned bowl windows.
        const uint flags = 0x0213; // NOSIZE | NOMOVE | NOACTIVATE | NOOWNERZORDER
        IntPtr topmost = new IntPtr(-1);
        if (!SetWindowPos(target, topmost, 0, 0, 0, 0, flags)) return;
        for (int i = companions.Count - 1; i >= 0; --i)
            SetWindowPos(companions[i], topmost, 0, 0, 0, 0, flags);
    }

    [DllImport("user32.dll")]
    public static extern IntPtr GetForegroundWindow();

    [DllImport("user32.dll")]
    public static extern int GetWindowThreadProcessId(IntPtr hWnd, out int processId);

    [DllImport("user32.dll", SetLastError = true)]
    public static extern bool DestroyIcon(IntPtr hIcon);

    [DllImport("user32.dll")]
    public static extern IntPtr GetDC(IntPtr hwnd);

    [DllImport("user32.dll")]
    public static extern int ReleaseDC(IntPtr hwnd, IntPtr hdc);

    [DllImport("gdi32.dll")]
    public static extern IntPtr CreateCompatibleDC(IntPtr hdc);

    [DllImport("gdi32.dll")]
    public static extern bool DeleteDC(IntPtr hdc);

    [DllImport("gdi32.dll")]
    public static extern IntPtr SelectObject(IntPtr hdc, IntPtr h);

    [DllImport("gdi32.dll")]
    public static extern bool DeleteObject(IntPtr hObject);
}
// UpdateLayeredWindow can resize the HWND without updating WinForms' cached Bounds.
public class PudgePetForm : System.Windows.Forms.Form {
    public void SyncLayeredBounds() { UpdateBounds(); }
}
public class PudgeFoodForm : System.Windows.Forms.Form {
    public PudgeFoodForm() {
        DoubleBuffered = true;
        ResizeRedraw = true;
    }
    private bool clickThrough;
    public bool ClickThrough {
        get { return clickThrough; }
        set {
            if (clickThrough == value) return;
            clickThrough = value;
            if (IsHandleCreated) UpdateStyles();
        }
    }

    protected override void WndProc(ref System.Windows.Forms.Message m) {
        if (m.Msg == 0x0021) { // WM_MOUSEACTIVATE: deliver the click without taking focus
            m.Result = new IntPtr(3); // MA_NOACTIVATE
            return;
        }
        base.WndProc(ref m);
    }
    protected override bool ShowWithoutActivation { get { return true; } }
    protected override System.Windows.Forms.CreateParams CreateParams {
        get {
            var cp = base.CreateParams;
            cp.ExStyle |= LayeredWindow.WS_EX_NOACTIVATE | LayeredWindow.WS_EX_TOOLWINDOW;
            if (clickThrough) cp.ExStyle |= LayeredWindow.WS_EX_TRANSPARENT | LayeredWindow.WS_EX_LAYERED;
            return cp;
        }
    }
}
public class PudgeSpeechForm : System.Windows.Forms.Form {
    private bool gameMode;
    [DllImport("user32.dll", SetLastError = true)]
    private static extern bool SetLayeredWindowAttributes(IntPtr hwnd, uint key, byte alpha, uint flags);

    public bool GameMode {
        get { return gameMode; }
        set {
            gameMode = value;
            if (IsHandleCreated) {
                UpdateStyles();
                ApplySpeechTransparency();
            }
        }
    }

    protected override bool ShowWithoutActivation {
        get { return gameMode || base.ShowWithoutActivation; }
    }

    protected override System.Windows.Forms.CreateParams CreateParams {
        get {
            var cp = base.CreateParams;
            if (gameMode) {
                cp.ExStyle |= LayeredWindow.WS_EX_LAYERED |
                    LayeredWindow.WS_EX_TRANSPARENT | LayeredWindow.WS_EX_NOACTIVATE;
            }
            return cp;
        }
    }

    protected override void OnHandleCreated(EventArgs e) {
        base.OnHandleCreated(e);
        ApplySpeechTransparency();
    }

    private void ApplySpeechTransparency() {
        // Keep the bubble fully opaque while layered transparency passes clicks through.
        if (gameMode) SetLayeredWindowAttributes(Handle, 0, 255, 2);
    }
}
