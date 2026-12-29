using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Windows.Forms;

// A generated speech sprite split into corners, stretchable edges and a movable pointer.
// Keep the same form (and its click-through game mode) and a real accessible text label.
public static class PudgeBalloon {
    private static int Even(int n) { return (n + 1) & ~1; }
    private static int Clamp(int n, int lo, int hi) { return Math.Max(lo, Math.Min(hi, n)); }

    public static void Place(Form bubble, Label text, Bitmap sprite, Rectangle pet, Rectangle area, Rectangle buttons) {
        Size label = text.GetPreferredSize(new Size(Math.Min(220, area.Width - 44), 0));
        int w = Math.Max(112, Even(label.Width + 44));
        int h = Math.Max(56, Even(label.Height + 36));
        int center = pet.Left + pet.Width / 2;
        int x = Clamp(center - w / 2, area.Left, area.Right - w);
        int y = pet.Top - h - 8;
        bool below = y < area.Top;
        if (below) y = pet.Bottom + 8;
        if (buttons.IntersectsWith(new Rectangle(x, y, w, h)))
            y = below ? buttons.Bottom + 4 : buttons.Top - h - 4;
        y = Clamp(y, area.Top, area.Bottom - h);
        int tip = Clamp(Even(center - x), 36, w - 36);
        int tail = 12;
        var frame = new Bitmap(w, h);
        using (Graphics g = Graphics.FromImage(frame)) {
            g.InterpolationMode = InterpolationMode.NearestNeighbor;
            g.PixelOffsetMode = PixelOffsetMode.Half;
            int[] sx = {2, 17, 57, 75, 116, 130};
            int[] sy = {5, 15, 29, 37, 45};
            int[] dx = {0, 20, tip - 12, tip + 12, w - 20, w};
            int[] dy = {0, 14, h - 24, h - tail, h};
            for (int row = 0; row < sy.Length - 1; row++)
                for (int col = 0; col < sx.Length - 1; col++)
                    g.DrawImage(sprite, Rectangle.FromLTRB(dx[col], dy[row], dx[col+1], dy[row+1]),
                        Rectangle.FromLTRB(sx[col], sy[row], sx[col+1], sy[row+1]), GraphicsUnit.Pixel);
        }
        if (below) frame.RotateFlip(RotateFlipType.RotateNoneFlipY);
        // A shaped HWND, not a color key: the layered game-mode style stays intact.
        using (var shape = new GraphicsPath()) {
            for (int row = 0; row < h; row++) {
                int left = 0, right = w;
                while (left < w && frame.GetPixel(left, row).A < 128) left++;
                while (right > left && frame.GetPixel(right - 1, row).A < 128) right--;
                if (right > left) shape.AddRectangle(new Rectangle(left, row, right - left, 1));
            }
            Image old = bubble.BackgroundImage;
            bubble.SuspendLayout();
            bubble.Bounds = new Rectangle(x, y, w, h);
            bubble.Region = new Region(shape);
            bubble.BackgroundImage = frame;
            text.Bounds = new Rectangle(24, (below ? tail : 0) + 9, w - 44, h - tail - 20);
            bubble.ResumeLayout();
            if (old != null) old.Dispose();
        }
    }
}

// Still a WinForms Button: keyboard navigation, focus, automation and existing click
// handlers use the framework. Only drawing and transient visual states are custom.
public sealed class PudgePixelButton : Button {
    private bool hot, held, space;
    private static readonly Color Berry = Color.FromArgb(99, 24, 62);
    public PudgePixelButton() {
        SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint |
            ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true);
        FlatStyle = FlatStyle.Flat;
        FlatAppearance.BorderSize = 0;
        Font = new Font("Consolas", 14, FontStyle.Bold, GraphicsUnit.Pixel);
        ForeColor = Color.FromArgb(74, 31, 56);
        Size = new Size(86, 38);
        Cursor = Cursors.Hand;
        UseVisualStyleBackColor = false;
    }

    protected override void OnMouseEnter(EventArgs e) { base.OnMouseEnter(e); hot = true; Invalidate(); }
    protected override void OnMouseLeave(EventArgs e) { base.OnMouseLeave(e); hot = false; Invalidate(); }
    protected override void OnMouseDown(MouseEventArgs e) {
        base.OnMouseDown(e); held = e.Button == MouseButtons.Left; Invalidate();
    }
    protected override void OnMouseUp(MouseEventArgs e) { held = false; base.OnMouseUp(e); Invalidate(); }
    protected override void OnMouseCaptureChanged(EventArgs e) {
        if (!Capture) held = false;
        base.OnMouseCaptureChanged(e); Invalidate();
    }
    protected override void OnKeyDown(KeyEventArgs e) {
        if (e.KeyCode == Keys.Space) { space = true; Invalidate(); }
        base.OnKeyDown(e);
    }
    protected override void OnKeyUp(KeyEventArgs e) {
        if (e.KeyCode == Keys.Space) { space = false; Invalidate(); }
        base.OnKeyUp(e);
    }
    protected override void OnLostFocus(EventArgs e) { space = false; base.OnLostFocus(e); Invalidate(); }
    private static void Plate(Graphics g, Color color, int x, int y, int w, int h) {
        using (var b = new SolidBrush(color)) {
            g.FillRectangle(b, x + 4, y, w - 8, h);
            g.FillRectangle(b, x + 2, y + 2, w - 4, h - 4);
            g.FillRectangle(b, x, y + 4, w, h - 8);
        }
    }
    protected override void OnPaint(PaintEventArgs e) {
        Graphics g = e.Graphics;
        bool down = Enabled && ((hot && held) || space);
        int y = down ? 1 : 0;
        bool sleep = Text == "Sleep" || Text == "Wake";
        bool focus = Text == "Focus" || Text == "Check" || Text == "Done";
        Color face = sleep ? Color.FromArgb(225,212,255) : focus ? Color.FromArgb(194,239,218) : Color.FromArgb(255,210,218);
        Color lip = sleep ? Color.FromArgb(160,134,201) : focus ? Color.FromArgb(92,159,144) : Color.FromArgb(223,120,153);
        if (Text == "+" || Text == "-") face = Color.FromArgb(255,238,204);
        if (down) face = ControlPaint.Dark(face, .05f);
        else if (hot && Enabled) face = ControlPaint.Light(face, .6f);
        if (!Enabled) { face = Color.Gainsboro; lip = Color.Silver; }
        g.Clear(Parent == null ? BackColor : Parent.BackColor);
        Plate(g, Enabled ? Berry : Color.DimGray, 0, y, Width, Height - y);
        Plate(g, lip, 2, 2 + y, Width - 4, Height - 4 - y);
        Plate(g, face, 2, 2 + y, Width - 4, Height - 8);
        g.FillRectangle(down ? Brushes.Transparent : Brushes.FloralWhite, 6, y + 2, Width - 12, 2);
        g.FillRectangle(Brushes.FloralWhite, 4, y + 4, 2, 3);
        int start = 4;
        if (Image != null) {
            var icon = new Rectangle(4, y + (Height - 32) / 2 - 1, 32, 32);
            if (Enabled) g.DrawImageUnscaled(Image, icon.Location);
            else ControlPaint.DrawImageDisabled(g, Image, icon.X, icon.Y, face);
            start = 35;
        }
        TextRenderer.DrawText(g, Text, Font, new Rectangle(start, y - 1, Width - start - 5, Height),
            Enabled ? ForeColor : Color.DimGray, TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter |
            TextFormatFlags.NoPadding | TextFormatFlags.NoPrefix | TextFormatFlags.SingleLine);
        if (Focused && ShowFocusCues)
            ControlPaint.DrawFocusRectangle(g, new Rectangle(5, 5 + y, Width - 10, Height - 12), ForeColor, face);
    }
}
