using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.IO;
using System.Windows.Forms;

namespace Showcase
{
    // Elapsed time only. The same state machine drives the form and the offline frame tests.
    public sealed class Scene : IDisposable
    {
        public string Pose { get; private set; }
        public string Line { get; private set; }
        public long Until { get; private set; }
        long started;
        readonly Dictionary<string, Bitmap> sheets = new Dictionary<string, Bitmap>();
        static readonly Color Ink = Color.FromArgb(67, 37, 52);
        static readonly Color Paper = Color.FromArgb(255, 250, 237);
        readonly Font label = new Font("Segoe UI", 11, FontStyle.Bold);
        readonly Font title = new Font("Segoe UI", 13, FontStyle.Bold);
        readonly StringFormat center = new StringFormat { Alignment = StringAlignment.Center, LineAlignment = StringAlignment.Center };
        public static readonly Rectangle Pet = new Rectangle(44, 50, 272, 208);
        public static readonly Rectangle Exit = new Rectangle(318, 13, 31, 31);

        public Scene(string art)
        {
            foreach (string name in new [] { "idle", "pet", "berry", "crumbs", "smile", "focus", "curious", "tuck", "sleep", "wake" })
                sheets[name] = new Bitmap(Path.Combine(art, name + ".png"));
            Enter("idle", "Hi, you!", 0, 0);
        }

        void Enter(string pose, string text, long now, int duration)
        {
            Pose = pose;
            Line = text;
            started = now;
            Until = duration > 0 ? now + duration : 0;
        }

        public void Tick(long now)
        {
            if (Until == 0 || now < Until) return;
            switch (Pose)
            {
                case "berry": Enter("crumbs", "A little jam?", now, 9000); break;
                case "focus": Enter("curious", "How did it go?", now, 0); break;
                case "tuck": Enter("sleep", "Snork...", now, 0); break;
                default: Enter("idle", Pose == "crumbs" ? "All clean!" : "Right here.", now, 0); break;
            }
        }

        public string[] Choices()
        {
            switch (Pose)
            {
                case "idle": return new [] { "Berry tart", "Focus", "Sleep" };
                case "crumbs": return new [] { "Wipe snout" };
                case "focus": return new [] { "Check in", "Done" };
                case "curious": return new [] { "Done", "Keep going" };
                case "sleep": return new [] { "Wake" };
                default: return new string[0];
            }
        }

        public void Act(int index, long now)
        {
            Tick(now);
            if (index == -1 && Pose == "idle") { Enter("pet", "That tickles!", now, 1280); return; }
            if (index == -1 && Pose == "crumbs") index = 0;
            var options = Choices();
            if (index < 0 || index >= options.Length) return;
            switch (options[index])
            {
                case "Berry tart": Enter("berry", "Tiny tart!", now, 1480); break;
                case "Focus":
                case "Keep going": Enter("focus", "I'll keep watch.", now, 15000); break;
                case "Check in": Enter("curious", "How did it go?", now, 0); break;
                case "Done": Enter("smile", "Nice work!", now, 1420); break;
                case "Sleep": Enter("tuck", "Five more minutes...", now, 1560); break;
                case "Wake": Enter("wake", "There you are!", now, 1560); break;
                case "Wipe snout": Enter("smile", "All clean!", now, 1420); break;
            }
        }

        public static Rectangle ButtonAt(int index, int count)
        {
            int width = count == 3 ? 103 : 143;
            return new Rectangle(180 - ((width + 9) * count - 9) / 2 + (width + 9) * index, 260, width, 39);
        }

        void DrawLabel(Graphics g, Rectangle r, string text, Color color, Font font)
        {
            using (var path = new GraphicsPath())
            using (var fill = new SolidBrush(color))
            using (var outline = new Pen(Ink, 2))
            using (var ink = new SolidBrush(Ink))
            {
                int d = 20;
                path.AddArc(r.Left, r.Top, d, d, 180, 90);
                path.AddArc(r.Right-d, r.Top, d, d, 270, 90);
                path.AddArc(r.Right-d, r.Bottom-d, d, d, 0, 90);
                path.AddArc(r.Left, r.Bottom-d, d, d, 90, 90);
                path.CloseFigure();
                g.FillPath(fill, path);
                g.DrawPath(outline, path);
                g.DrawString(text, font, ink, r, center);
            }
        }

        public void Paint(Graphics g, long now)
        {
            Tick(now);
            g.SmoothingMode = SmoothingMode.AntiAlias;
            string line = Pose == "focus" ? "Focus  0:" + ((Until - now + 999) / 1000).ToString("00") : Line;
            DrawLabel(g, new Rectangle(60, 8, 240, 41), line, Paper, title);
            DrawLabel(g, Exit, "\u00d7", Color.FromArgb(255, 211, 210), label);
            int count = Pose == "idle" || Pose == "crumbs" ? 6 : 8;
            long cycle = Pose == "focus" ? 1720 : Pose == "sleep" ? 3520 :
                Pose == "crumbs" || Pose == "idle" ? 1100 : Until > 0 ? Until - started : 1480;
            int frame = (int)((now - started) % cycle * count / cycle);
            g.InterpolationMode = InterpolationMode.NearestNeighbor;
            g.PixelOffsetMode = PixelOffsetMode.Half;
            g.DrawImage(sheets[Pose], Pet, new Rectangle(frame * 272, 0, 272, 208), GraphicsUnit.Pixel);
            var options = Choices();
            for (int i = 0; i < options.Length; i++)
                DrawLabel(g, ButtonAt(i, options.Length), options[i], i == 0 ? Color.FromArgb(255, 173, 180) : Paper, label);
        }

        public void Dispose()
        {
            foreach (var sheet in sheets.Values) sheet.Dispose();
            title.Dispose();
            label.Dispose();
            center.Dispose();
        }
    }

    public sealed class Companion : Form
    {
        readonly Stopwatch clock = Stopwatch.StartNew();
        readonly Timer loop = new Timer { Interval = 40 };
        readonly Scene scene;
        Point origin, mouse;
        bool held, dragged;

        public Companion(string art)
        {
            Text = "Pudge Showcase";
            FormBorderStyle = FormBorderStyle.None;
            StartPosition = FormStartPosition.CenterScreen;
            ClientSize = new Size(360, 308);
            BackColor = TransparencyKey = Color.FromArgb(1, 2, 3);
            TopMost = DoubleBuffered = KeyPreview = true;
            scene = new Scene(art);
            loop.Tick += delegate { Invalidate(); };
            loop.Start();
        }

        protected override void OnPaint(PaintEventArgs e) { scene.Paint(e.Graphics, clock.ElapsedMilliseconds); }
        protected override void OnMouseDown(MouseEventArgs e)
        {
            if (e.Button != MouseButtons.Left) return;
            if (Scene.Exit.Contains(e.Location)) { Close(); return; }
            mouse = Control.MousePosition;
            origin = Location;
            dragged = false;
            Capture = held = true;
        }
        protected override void OnMouseMove(MouseEventArgs e)
        {
            if (!held) return;
            var delta = new Size(Control.MousePosition.X - mouse.X, Control.MousePosition.Y - mouse.Y);
            if (Math.Abs(delta.Width) + Math.Abs(delta.Height) > 5) dragged = true;
            if (dragged) Location = origin + delta;
        }
        protected override void OnMouseUp(MouseEventArgs e)
        {
            if (!held || e.Button != MouseButtons.Left) return;
            Capture = held = false;
            if (dragged) return;
            int n = scene.Choices().Length;
            for (int i = 0; i < n; i++)
                if (Scene.ButtonAt(i,n).Contains(e.Location)) { scene.Act(i, clock.ElapsedMilliseconds); return; }
            if (Scene.Pet.Contains(e.Location)) scene.Act(-1, clock.ElapsedMilliseconds);
        }
        protected override void OnKeyDown(KeyEventArgs e)
        {
            if (e.KeyCode == Keys.Escape) Close();
            else if (e.KeyCode == Keys.Space) scene.Act(-1, clock.ElapsedMilliseconds);
            else if (e.KeyCode >= Keys.D1 && e.KeyCode <= Keys.D3)
                scene.Act((int)e.KeyCode - (int)Keys.D1, clock.ElapsedMilliseconds);
        }
        protected override void Dispose(bool disposing)
        {
            if (disposing) { loop.Dispose(); scene.Dispose(); }
            base.Dispose(disposing);
        }
    }
}
