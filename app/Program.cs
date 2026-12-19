using Microsoft.Web.WebView2.Core;
using Microsoft.Web.WebView2.WinForms;

namespace XJ220Racing;

static class Program
{
    [STAThread]
    static void Main()
    {
        ApplicationConfiguration.Initialize();
        Application.Run(new GameWindow());
    }
}

/// <summary>
/// A native Windows window that runs the game from the "game" folder next to the .exe.
/// Rendering uses WebView2 (the Edge engine built into Windows 11), with no browser UI.
/// </summary>
sealed class GameWindow : Form
{
    const string Host = "xj220.game";

    readonly WebView2 view = new() { Dock = DockStyle.Fill, DefaultBackgroundColor = Color.Black };
    bool fullScreen;
    Rectangle windowedBounds;

    public GameWindow()
    {
        Text = "XJ 220 Racing";
        BackColor = Color.Black;
        StartPosition = FormStartPosition.CenterScreen;
        // Windowed size: 75% of the screen, 16:9 (pixel sizes alone look tiny at 150-200% display scaling)
        var area = Screen.PrimaryScreen?.WorkingArea ?? new Rectangle(0, 0, 1920, 1080);
        int w = Math.Min(area.Width * 3 / 4, area.Height * 3 / 4 * 16 / 9);
        ClientSize = new Size(w, w * 9 / 16);
        MinimumSize = new Size(area.Width / 3, area.Height / 3);
        Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
        Controls.Add(view);
        Load += async (_, _) => await StartAsync();
    }

    async Task StartAsync()
    {
        string gameDir = Path.Combine(AppContext.BaseDirectory, "game");
        if (!File.Exists(Path.Combine(gameDir, "index.html")))
        {
            MessageBox.Show(this, $"Game files not found in:\n{gameDir}", Text, MessageBoxButtons.OK, MessageBoxIcon.Error);
            Close();
            return;
        }

        // Settings and championship progress are kept per Windows user.
        string dataDir = Path.Combine(
            Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "XJ220Racing");

        try
        {
            var options = new CoreWebView2EnvironmentOptions("--autoplay-policy=no-user-gesture-required");
            var env = await CoreWebView2Environment.CreateAsync(null, dataDir, options);
            await view.EnsureCoreWebView2Async(env);
        }
        catch (WebView2RuntimeNotFoundException)
        {
            MessageBox.Show(this,
                "This game needs the Microsoft Edge WebView2 Runtime, which is part of Windows 11.\n" +
                "Install it from https://go.microsoft.com/fwlink/p/?LinkId=2124703 and start the game again.",
                Text, MessageBoxButtons.OK, MessageBoxIcon.Error);
            Close();
            return;
        }

        var web = view.CoreWebView2;
        web.Settings.AreDevToolsEnabled = false;
        web.Settings.AreDefaultContextMenusEnabled = false;
        web.Settings.IsZoomControlEnabled = false;
        web.Settings.IsStatusBarEnabled = false;
        web.Settings.AreBrowserAcceleratorKeysEnabled = false;
        web.Settings.IsPinchZoomEnabled = false;
        web.Settings.IsSwipeNavigationEnabled = false;

        web.SetVirtualHostNameToFolderMapping(Host, gameDir, CoreWebView2HostResourceAccessKind.Deny);
        web.WebMessageReceived += OnGameMessage;
        web.NewWindowRequested += (_, e) => e.Handled = true; // never pop out browser windows

        // Self-test: XJ220Racing.exe --selftest <file.png> [--demo]
        // Loads the game, saves a picture of what it renders, then exits.
        string[] args = Environment.GetCommandLineArgs();
        int st = Array.IndexOf(args, "--selftest");
        bool demo = args.Contains("--demo");
        if (st > 0 && st + 1 < args.Length)
        {
            string png = Path.GetFullPath(args[st + 1]);
            web.NavigationCompleted += async (_, _) =>
            {
                await Task.Delay(demo ? 20000 : 8000);
                using (var fs = File.Create(png))
                    await web.CapturePreviewAsync(CoreWebView2CapturePreviewImageFormat.Png, fs);
                Close();
            };
        }
        else SetFullScreen(true);

        int fl = Array.IndexOf(args, "--flags");                // test switches, e.g. --flags noenv,nopost
        string hash = (demo ? "demo" : "") + (fl > 0 && fl + 1 < args.Length ? "," + args[fl + 1] : "");
        web.Navigate($"https://{Host}/index.html" + (hash.Length > 0 ? "#" + hash : ""));
        view.Focus();
    }

    void OnGameMessage(object? sender, CoreWebView2WebMessageReceivedEventArgs e)
    {
        switch (e.TryGetWebMessageAsString())
        {
            case "fullscreen": SetFullScreen(!fullScreen); break;
            case "quit": Close(); break;
        }
    }

    void SetFullScreen(bool on)
    {
        if (on == fullScreen) return;
        fullScreen = on;
        if (on)
        {
            windowedBounds = WindowState == FormWindowState.Normal ? Bounds : RestoreBounds;
            FormBorderStyle = FormBorderStyle.None;
            WindowState = FormWindowState.Normal;
            Bounds = Screen.FromControl(this).Bounds;
            TopMost = false;
        }
        else
        {
            FormBorderStyle = FormBorderStyle.Sizable;
            if (!windowedBounds.IsEmpty) Bounds = windowedBounds;
        }
    }
}
