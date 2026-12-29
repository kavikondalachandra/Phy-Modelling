using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Net;
using System.Net.Sockets;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Windows.Forms;
using Microsoft.Win32;

namespace PhysicsModellingLauncher
{
    internal sealed class LauncherForm : Form
    {
        private Label lblTitle;
        private Label lblSubtitle;
        private Label lblStatus;
        private Label lblUrl;
        private Button btnOpenApp;
        private Button btnOpenBrowser;
        private Button btnToggleMode;
        private Button btnRestart;
        private Button btnStopExit;
        private Button btnToggleLog;
        private TextBox txtLog;
        private Panel headerPanel;
        private Panel statusPanel;
        private Panel buttonPanel;
        private Panel logContainer;
        private NotifyIcon trayIcon;

        private string appDir;
        private string pythonExe;
        private int preferredPort = 8000;
        private volatile int activePort = 8000;
        private volatile string activeUrl = "";
        private Process serverProcess;
        private volatile bool isClosing = false;
        private bool logVisible = false;
        private bool suppressAutoBrowser = false;
        private bool useAppWindow = true;
        private bool useStreamlit = false;
        private int launchGeneration = 0;

        private static readonly Regex UrlRegex = new Regex(@"https?://(?:127\.0\.0\.1|localhost):(\d+)", RegexOptions.IgnoreCase | RegexOptions.Compiled);

        public LauncherForm(bool noBrowser, bool streamlitMode, bool defaultBrowser, int portOverride)
        {
            suppressAutoBrowser = noBrowser;
            useStreamlit = streamlitMode;
            useAppWindow = !defaultBrowser;
            if (portOverride > 0)
            {
                preferredPort = portOverride;
            }
            else if (useStreamlit)
            {
                preferredPort = 8501;
            }

            InitializeUI();
            // Also clean up child processes if exiting unexpectedly
            AppDomain.CurrentDomain.ProcessExit += delegate { StopServerProcess(); };

            this.Load += OnFormLoad;
            this.FormClosing += OnFormClosing;
        }

        private void InitializeUI()
        {
            this.Text = "Physics Modelling Lab";
            this.ClientSize = new Size(640, 232);
            this.FormBorderStyle = FormBorderStyle.FixedSingle;
            this.MaximizeBox = false;
            this.StartPosition = FormStartPosition.CenterScreen;
            this.BackColor = Color.FromArgb(7, 14, 28);
            this.ForeColor = Color.FromArgb(241, 245, 249);
            this.Font = new Font("Segoe UI", 9.5f, FontStyle.Regular);

            try
            {
                this.Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
            }
            catch { }

            // Header panel matching app cosmic cyan-indigo branding
            headerPanel = new Panel();
            headerPanel.Dock = DockStyle.Top;
            headerPanel.Height = 82;
            headerPanel.BackColor = Color.FromArgb(11, 22, 44);

            lblTitle = new Label();
            lblTitle.Text = "Physics Modelling Lab";
            lblTitle.Font = new Font("Segoe UI", 16f, FontStyle.Bold);
            lblTitle.ForeColor = Color.FromArgb(56, 189, 248);
            lblTitle.AutoSize = true;
            lblTitle.Location = new Point(20, 14);

            lblSubtitle = new Label();
            lblSubtitle.Text = "Concept & Design by K.S.Chandra 2026  •  kavikondalaschandra@gmail.com";
            lblSubtitle.Font = new Font("Segoe UI", 8.8f, FontStyle.Regular);
            lblSubtitle.ForeColor = Color.FromArgb(148, 163, 184);
            lblSubtitle.AutoSize = true;
            lblSubtitle.Location = new Point(22, 48);

            Label badge = new Label();
            badge.Text = "v2.0 Direct Launcher";
            badge.Font = new Font("Segoe UI", 8f, FontStyle.Bold);
            badge.ForeColor = Color.FromArgb(125, 211, 252);
            badge.BackColor = Color.FromArgb(15, 32, 63);
            badge.AutoSize = true;
            badge.Padding = new Padding(8, 3, 8, 3);
            badge.Anchor = AnchorStyles.Top | AnchorStyles.Right;
            badge.Location = new Point(495, 20);

            headerPanel.Controls.Add(lblTitle);
            headerPanel.Controls.Add(lblSubtitle);
            headerPanel.Controls.Add(badge);
            headerPanel.Resize += delegate
            {
                badge.Left = headerPanel.ClientSize.Width - badge.Width - 22;
            };
            badge.Left = headerPanel.ClientSize.Width - badge.Width - 22;

            // Status panel
            statusPanel = new Panel();
            statusPanel.Dock = DockStyle.Top;
            statusPanel.Height = 62;
            statusPanel.BackColor = Color.FromArgb(7, 14, 28);

            lblStatus = new Label();
            lblStatus.Text = "● Initializing simulation engine...";
            lblStatus.Font = new Font("Segoe UI", 10f, FontStyle.Bold);
            lblStatus.ForeColor = Color.FromArgb(250, 204, 21);
            lblStatus.AutoSize = true;
            lblStatus.Location = new Point(22, 11);

            lblUrl = new Label();
            lblUrl.Text = "Engine: detecting Python environment...";
            lblUrl.Font = new Font("Consolas", 8.8f, FontStyle.Regular);
            lblUrl.ForeColor = Color.FromArgb(148, 163, 184);
            lblUrl.AutoSize = true;
            lblUrl.Location = new Point(23, 36);

            statusPanel.Controls.Add(lblStatus);
            statusPanel.Controls.Add(lblUrl);

            // Buttons panel
            buttonPanel = new Panel();
            buttonPanel.Dock = DockStyle.Top;
            buttonPanel.Height = 56;
            buttonPanel.BackColor = Color.FromArgb(7, 14, 28);

            btnOpenApp = CreateButton("Open App Window", new Point(22, 8), new Size(134, 36), Color.FromArgb(14, 165, 233), Color.FromArgb(4, 8, 20));
            btnOpenApp.Enabled = false;
            btnOpenApp.Click += delegate { OpenAppWindow(); };

            btnOpenBrowser = CreateButton("Open Browser", new Point(164, 8), new Size(108, 36), Color.FromArgb(23, 47, 92), Color.FromArgb(241, 245, 249));
            btnOpenBrowser.Enabled = false;
            btnOpenBrowser.Click += delegate { OpenDefaultBrowser(); };

            btnToggleMode = CreateButton(useStreamlit ? "Flask UI" : "Streamlit UI", new Point(280, 8), new Size(96, 36), Color.FromArgb(23, 47, 92), Color.FromArgb(196, 181, 253));
            btnToggleMode.Enabled = false;
            btnToggleMode.Click += delegate { SwitchMode(); };

            btnRestart = CreateButton("Restart", new Point(384, 8), new Size(72, 36), Color.FromArgb(30, 41, 59), Color.FromArgb(226, 232, 240));
            btnRestart.Enabled = false;
            btnRestart.Click += delegate { RestartServer(); };

            btnStopExit = CreateButton("Stop && Exit", new Point(464, 8), new Size(96, 36), Color.FromArgb(190, 18, 60), Color.White);
            btnStopExit.Click += delegate { this.Close(); };

            btnToggleLog = CreateButton("Log", new Point(568, 8), new Size(50, 36), Color.FromArgb(15, 23, 42), Color.FromArgb(148, 163, 184));
            btnToggleLog.Font = new Font("Segoe UI", 8.5f, FontStyle.Bold);
            btnToggleLog.Click += delegate { ToggleLogPanel(); };

            buttonPanel.Controls.Add(btnOpenApp);
            buttonPanel.Controls.Add(btnOpenBrowser);
            buttonPanel.Controls.Add(btnToggleMode);
            buttonPanel.Controls.Add(btnRestart);
            buttonPanel.Controls.Add(btnStopExit);
            buttonPanel.Controls.Add(btnToggleLog);

            // Footer hint strip
            Panel footerPanel = new Panel();
            footerPanel.Dock = DockStyle.Top;
            footerPanel.Height = 32;
            footerPanel.BackColor = Color.FromArgb(4, 8, 20);

            Label lblFooter = new Label();
            lblFooter.Text = "Close this window or click Stop & Exit to shut down the local server cleanly.";
            lblFooter.Font = new Font("Segoe UI", 8.2f, FontStyle.Regular);
            lblFooter.ForeColor = Color.FromArgb(100, 116, 139);
            lblFooter.AutoSize = true;
            lblFooter.Location = new Point(22, 8);
            footerPanel.Controls.Add(lblFooter);

            // Collapsible log panel
            logContainer = new Panel();
            logContainer.Dock = DockStyle.Fill;
            logContainer.Padding = new Padding(22, 10, 22, 14);
            logContainer.BackColor = Color.FromArgb(4, 8, 20);
            logContainer.Visible = false;

            txtLog = new TextBox();
            txtLog.Multiline = true;
            txtLog.ReadOnly = true;
            txtLog.ScrollBars = ScrollBars.Vertical;
            txtLog.Dock = DockStyle.Fill;
            txtLog.BackColor = Color.FromArgb(2, 6, 23);
            txtLog.ForeColor = Color.FromArgb(203, 213, 225);
            txtLog.BorderStyle = BorderStyle.FixedSingle;
            txtLog.Font = new Font("Consolas", 8.5f);
            logContainer.Controls.Add(txtLog);

            this.Controls.Add(logContainer);
            this.Controls.Add(footerPanel);
            this.Controls.Add(buttonPanel);
            this.Controls.Add(statusPanel);
            this.Controls.Add(headerPanel);

            // System tray icon & context menu
            ContextMenuStrip trayMenu = new ContextMenuStrip();
            trayMenu.Items.Add("Open App Window", null, delegate { OpenAppWindow(); });
            trayMenu.Items.Add("Open in Default Browser", null, delegate { OpenDefaultBrowser(); });
            trayMenu.Items.Add("Show Launcher", null, delegate { ShowLauncher(); });
            trayMenu.Items.Add(new ToolStripSeparator());
            trayMenu.Items.Add("Stop & Exit", null, delegate { this.Close(); });

            trayIcon = new NotifyIcon();
            trayIcon.Text = "Physics Modelling Lab";
            trayIcon.Icon = this.Icon ?? SystemIcons.Application;
            trayIcon.ContextMenuStrip = trayMenu;
            trayIcon.Visible = true;
            trayIcon.DoubleClick += delegate { ShowLauncher(); };
        }

        private static Button CreateButton(string text, Point location, Size size, Color back, Color fore)
        {
            Button btn = new Button();
            btn.Text = text;
            btn.Location = location;
            btn.Size = size;
            btn.BackColor = back;
            btn.ForeColor = fore;
            btn.FlatStyle = FlatStyle.Flat;
            btn.FlatAppearance.BorderSize = 0;
            btn.Font = new Font("Segoe UI", 8.7f, FontStyle.Bold);
            btn.Cursor = Cursors.Hand;
            return btn;
        }

        private void ShowLauncher()
        {
            this.Show();
            if (this.WindowState == FormWindowState.Minimized)
                this.WindowState = FormWindowState.Normal;
            this.Activate();
        }

        private void ToggleLogPanel()
        {
            logVisible = !logVisible;
            logContainer.Visible = logVisible;
            this.ClientSize = logVisible ? new Size(640, 440) : new Size(640, 232);
            btnToggleLog.ForeColor = logVisible ? Color.FromArgb(56, 189, 248) : Color.FromArgb(148, 163, 184);
        }

        private void OnFormLoad(object sender, EventArgs e)
        {
            ThreadPool.QueueUserWorkItem(delegate { StartSequence(); });
        }

        private void AppendLog(string message)
        {
            if (isClosing || txtLog.IsDisposed) return;
            try
            {
                if (txtLog.InvokeRequired)
                {
                    txtLog.BeginInvoke((Action)(delegate { AppendLog(message); }));
                    return;
                }
                txtLog.AppendText(message + Environment.NewLine);
            }
            catch { }
        }

        private void SetStatus(string statusText, Color statusColor, string urlText, bool ready)
        {
            if (isClosing || lblStatus.IsDisposed) return;
            try
            {
                if (this.InvokeRequired)
                {
                    this.BeginInvoke((Action)(delegate { SetStatus(statusText, statusColor, urlText, ready); }));
                    return;
                }
                lblStatus.Text = statusText;
                lblStatus.ForeColor = statusColor;
                if (urlText != null) lblUrl.Text = urlText;
                btnOpenApp.Enabled = ready;
                btnOpenBrowser.Enabled = ready;
                btnRestart.Enabled = !string.IsNullOrEmpty(pythonExe);
                btnToggleMode.Enabled = !string.IsNullOrEmpty(pythonExe);
                btnToggleMode.Text = useStreamlit ? "Flask UI" : "Streamlit UI";
            }
            catch { }
        }

        private void RevealLogIfHidden()
        {
            if (isClosing || this.IsDisposed) return;
            try
            {
                if (this.InvokeRequired)
                {
                    this.BeginInvoke((Action)(delegate { RevealLogIfHidden(); }));
                    return;
                }
                if (!logVisible) ToggleLogPanel();
            }
            catch { }
        }

        private string ResolveAppDirectory()
        {
            string exeDir = AppDomain.CurrentDomain.BaseDirectory.TrimEnd('\\', '/');
            if (File.Exists(Path.Combine(exeDir, "launch.py")) && File.Exists(Path.Combine(exeDir, "app.py")))
                return exeDir;

            DirectoryInfo parent = Directory.GetParent(exeDir);
            if (parent != null && File.Exists(Path.Combine(parent.FullName, "launch.py")) && File.Exists(Path.Combine(parent.FullName, "app.py")))
                return parent.FullName;

            return null;
        }

        private void StartSequence()
        {
            appDir = ResolveAppDirectory();
            if (string.IsNullOrEmpty(appDir))
            {
                SetStatus("● Missing application files", Color.FromArgb(248, 113, 113), "Place this EXE inside the Phy Modelling folder.", false);
                AppendLog("[ERROR] Could not locate launch.py and app.py relative to the launcher executable.");
                RevealLogIfHidden();
                MessageBox.Show(
                    "Could not locate launch.py and app.py next to Physics Modelling Lab.exe.\n\nPlease keep Physics Modelling Lab.exe inside the 'Phy Modelling' folder.",
                    "Physics Modelling Lab - Missing Files",
                    MessageBoxButtons.OK,
                    MessageBoxIcon.Error
                );
                return;
            }

            AppendLog("[INFO] App directory: " + appDir);
            SetStatus("● Locating Python environment...", Color.FromArgb(250, 204, 21), "Scanning virtualenvs, PATH, and registry...", false);

            pythonExe = FindBestPython(appDir);
            if (string.IsNullOrEmpty(pythonExe))
            {
                SetStatus("● Python 3 not found", Color.FromArgb(248, 113, 113), "Install Python 3.9+ and check 'Add Python to PATH'.", false);
                AppendLog("[ERROR] No working Python 3 interpreter was found.");
                RevealLogIfHidden();
                MessageBox.Show(
                    "Python 3.9+ was not found on this computer.\n\nPlease install Python 3 from https://www.python.org/downloads/ (enable 'Add Python to PATH') and relaunch.",
                    "Physics Modelling Lab - Python Not Found",
                    MessageBoxButtons.OK,
                    MessageBoxIcon.Error
                );
                return;
            }

            AppendLog("[OK] Python: " + pythonExe);

            if (!EnsureRequiredModules())
                return;

            StartServer();
        }

        private bool EnsureRequiredModules()
        {
            string[] coreMods = useStreamlit
                ? new[] { "numpy", "scipy", "plotly", "pandas", "streamlit" }
                : new[] { "flask", "numpy", "scipy", "plotly" };

            if (CheckPythonModules(pythonExe, coreMods))
                return true;

            SetStatus("● Installing required packages...", Color.FromArgb(250, 204, 21), "Running pip install (first-time setup)...", false);
            AppendLog("[SETUP] Missing packages detected (" + string.Join(", ", coreMods) + "). Running pip install...");
            RevealLogIfHidden();

            string reqPath = Path.Combine(appDir, "requirements.txt");
            string installArgs = File.Exists(reqPath)
                ? string.Format("-m pip install -r \"{0}\"", reqPath)
                : "-m pip install " + string.Join(" ", coreMods);

            int code = RunAndLogCommand(pythonExe, installArgs, appDir);
            if (code != 0 || !CheckPythonModules(pythonExe, coreMods))
            {
                SetStatus("● Package installation failed", Color.FromArgb(248, 113, 113), "Click Log to inspect pip output.", false);
                AppendLog("[ERROR] Failed to install required Python dependencies.");
                return false;
            }
            AppendLog("[OK] Dependencies verified.");
            return true;
        }

        private void StartServer()
        {
            int myGen = Interlocked.Increment(ref launchGeneration);
            int targetPort = preferredPort > 0 ? preferredPort : (useStreamlit ? 8501 : 8000);
            activePort = FindAvailablePort(targetPort);
            activeUrl = string.Format("http://127.0.0.1:{0}", activePort);

            string modeName = useStreamlit ? "Streamlit UI" : "Flask High-Speed Engine";
            SetStatus("● Starting " + modeName + "...", Color.FromArgb(250, 204, 21), "Binding " + activeUrl + " ...", false);
            AppendLog(string.Format("[LAUNCH] Starting {0} on {1}...", modeName, activeUrl));

            string launchScript = Path.Combine(appDir, "launch.py");
            string args = string.Format("\"{0}\" --no-browser --host 127.0.0.1 --port {1}", launchScript, activePort);
            if (useStreamlit)
                args += " --streamlit";

            ProcessStartInfo psi = new ProcessStartInfo();
            psi.FileName = pythonExe;
            psi.Arguments = args;
            psi.WorkingDirectory = appDir;
            psi.UseShellExecute = false;
            psi.CreateNoWindow = true;
            psi.RedirectStandardOutput = true;
            psi.RedirectStandardError = true;
            psi.StandardOutputEncoding = Encoding.UTF8;
            psi.StandardErrorEncoding = Encoding.UTF8;
            psi.EnvironmentVariables["PYTHONUNBUFFERED"] = "1";
            psi.EnvironmentVariables["PYTHONIOENCODING"] = "utf-8";

            Process proc = new Process();
            proc.StartInfo = psi;
            proc.EnableRaisingEvents = true;
            proc.OutputDataReceived += delegate(object s, DataReceivedEventArgs ev)
            {
                if (!string.IsNullOrEmpty(ev.Data))
                {
                    AppendLog(ev.Data);
                    TryCapturePort(ev.Data);
                }
            };
            proc.ErrorDataReceived += delegate(object s, DataReceivedEventArgs ev)
            {
                if (!string.IsNullOrEmpty(ev.Data))
                    AppendLog(ev.Data);
            };
            proc.Exited += delegate
            {
                if (!isClosing && myGen == launchGeneration)
                {
                    SetStatus("● Server stopped unexpectedly", Color.FromArgb(248, 113, 113), "Click Restart or inspect Log.", false);
                    AppendLog("[WARN] Server process exited.");
                    RevealLogIfHidden();
                }
            };

            try
            {
                proc.Start();
                proc.BeginOutputReadLine();
                proc.BeginErrorReadLine();
                serverProcess = proc;
            }
            catch (Exception ex)
            {
                SetStatus("● Failed to launch server", Color.FromArgb(248, 113, 113), ex.Message, false);
                AppendLog("[ERROR] Process start failed: " + ex.Message);
                RevealLogIfHidden();
                return;
            }

            // Wait for server health endpoint
            bool ready = false;
            string healthPath = useStreamlit ? "/_stcore/health" : "/health";
            int maxWaitIterations = useStreamlit ? 90 : 60;

            for (int i = 0; i < maxWaitIterations; i++)
            {
                if (isClosing || myGen != launchGeneration || proc.HasExited)
                    break;

                if (IsServerHealthy(activePort, healthPath))
                {
                    ready = true;
                    break;
                }
                Thread.Sleep(350);
            }

            if (isClosing || myGen != launchGeneration)
                return;

            if (ready)
            {
                activeUrl = string.Format("http://127.0.0.1:{0}", activePort);
                SetStatus(
                    string.Format("● Running ({0})", modeName),
                    Color.FromArgb(52, 211, 153),
                    "URL: " + activeUrl,
                    true
                );
                AppendLog("[READY] Live at " + activeUrl);

                if (!suppressAutoBrowser)
                {
                    if (useAppWindow)
                        OpenAppWindow();
                    else
                        OpenDefaultBrowser();
                }
            }
            else
            {
                SetStatus("● Startup timed out", Color.FromArgb(248, 113, 113), "Check Log for startup details.", true);
                AppendLog("[WARN] Health check timed out waiting for " + activeUrl + healthPath);
                RevealLogIfHidden();
            }
        }

        private void TryCapturePort(string line)
        {
            Match m = UrlRegex.Match(line);
            if (m.Success)
            {
                int parsed;
                if (int.TryParse(m.Groups[1].Value, out parsed) && parsed > 0 && parsed <= 65535)
                {
                    activePort = parsed;
                    activeUrl = string.Format("http://127.0.0.1:{0}", activePort);
                }
            }
        }

        private void SwitchMode()
        {
            useStreamlit = !useStreamlit;
            preferredPort = useStreamlit ? 8501 : 8000;
            btnToggleMode.Enabled = false;
            btnRestart.Enabled = false;
            btnOpenApp.Enabled = false;
            btnOpenBrowser.Enabled = false;

            ThreadPool.QueueUserWorkItem(delegate
            {
                StopServerProcess();
                Thread.Sleep(300);
                if (!EnsureRequiredModules())
                    return;
                StartServer();
            });
        }

        private void RestartServer()
        {
            btnRestart.Enabled = false;
            btnToggleMode.Enabled = false;
            btnOpenApp.Enabled = false;
            btnOpenBrowser.Enabled = false;

            ThreadPool.QueueUserWorkItem(delegate
            {
                StopServerProcess();
                Thread.Sleep(300);
                StartServer();
            });
        }

        private void OpenAppWindow()
        {
            if (string.IsNullOrEmpty(activeUrl)) return;

            string[] browserCandidates = new[]
            {
                Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFilesX86), @"Microsoft\Edge\Application\msedge.exe"),
                Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), @"Microsoft\Edge\Application\msedge.exe"),
                Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), @"Google\Chrome\Application\chrome.exe"),
                Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFilesX86), @"Google\Chrome\Application\chrome.exe"),
                Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), @"Google\Chrome\Application\chrome.exe")
            };

            foreach (string exePath in browserCandidates)
            {
                if (File.Exists(exePath))
                {
                    try
                    {
                        Process.Start(new ProcessStartInfo
                        {
                            FileName = exePath,
                            Arguments = "--app=\"" + activeUrl + "\" --new-window",
                            UseShellExecute = true
                        });
                        return;
                    }
                    catch { }
                }
            }

            OpenDefaultBrowser();
        }

        private void OpenDefaultBrowser()
        {
            if (string.IsNullOrEmpty(activeUrl)) return;
            try
            {
                Process.Start(new ProcessStartInfo(activeUrl) { UseShellExecute = true });
            }
            catch (Exception ex)
            {
                MessageBox.Show("Could not open browser:\n" + ex.Message, "Physics Modelling Lab", MessageBoxButtons.OK, MessageBoxIcon.Warning);
            }
        }

        private bool IsServerHealthy(int port, string healthPath)
        {
            try
            {
                string url = string.Format("http://127.0.0.1:{0}{1}", port, healthPath);
                HttpWebRequest req = (HttpWebRequest)WebRequest.Create(url);
                req.Timeout = 900;
                req.Method = "GET";
                using (HttpWebResponse resp = (HttpWebResponse)req.GetResponse())
                {
                    return resp.StatusCode == HttpStatusCode.OK;
                }
            }
            catch
            {
                return false;
            }
        }

        private int FindAvailablePort(int startPort)
        {
            for (int port = startPort; port < startPort + 50; port++)
            {
                TcpListener listener = null;
                try
                {
                    listener = new TcpListener(IPAddress.Loopback, port);
                    listener.Start();
                    return port;
                }
                catch { }
                finally
                {
                    if (listener != null)
                    {
                        try { listener.Stop(); } catch { }
                    }
                }
            }
            return startPort;
        }

        private string FindBestPython(string workDir)
        {
            List<string> candidates = new List<string>();
            HashSet<string> seen = new HashSet<string>(StringComparer.OrdinalIgnoreCase);

            Action<string> addCand = delegate(string p)
            {
                if (!string.IsNullOrEmpty(p))
                {
                    string norm = p.Trim().Trim('"');
                    if (File.Exists(norm) && !norm.ToLowerInvariant().Contains("\\windowsapps\\") && !seen.Contains(norm))
                    {
                        seen.Add(norm);
                        candidates.Add(norm);
                    }
                }
            };

            // 1. Local virtual environments inside project directory
            if (!string.IsNullOrEmpty(workDir))
            {
                addCand(Path.Combine(workDir, @".venv\Scripts\python.exe"));
                addCand(Path.Combine(workDir, @"venv\Scripts\python.exe"));
            }

            // 2. PATH via where.exe
            foreach (string p in RunWhere("python.exe"))
                addCand(p);

            // 3. Standard per-user Python installs
            string localApp = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
            string userProfile = Environment.GetFolderPath(Environment.SpecialFolder.UserProfile);
            addCand(Path.Combine(localApp, @"Python\bin\python.exe"));

            string localPyDir = Path.Combine(localApp, "Python");
            if (Directory.Exists(localPyDir))
            {
                try
                {
                    foreach (string d in Directory.GetDirectories(localPyDir, "pythoncore-*"))
                        addCand(Path.Combine(d, "python.exe"));
                }
                catch { }
            }

            string programsPy = Path.Combine(localApp, @"Programs\Python");
            if (Directory.Exists(programsPy))
            {
                try
                {
                    string[] dirs = Directory.GetDirectories(programsPy);
                    Array.Sort(dirs);
                    Array.Reverse(dirs);
                    foreach (string d in dirs)
                        addCand(Path.Combine(d, "python.exe"));
                }
                catch { }
            }

            // 4. System-wide & Conda installs
            try
            {
                string[] dirs = Directory.GetDirectories(@"C:\", "Python*");
                Array.Sort(dirs);
                Array.Reverse(dirs);
                foreach (string d in dirs)
                    addCand(Path.Combine(d, "python.exe"));
            }
            catch { }

            addCand(Path.Combine(userProfile, @"anaconda3\python.exe"));
            addCand(Path.Combine(userProfile, @"miniconda3\python.exe"));
            addCand(Path.Combine(localApp, @"anaconda3\python.exe"));
            addCand(Path.Combine(localApp, @"miniconda3\python.exe"));

            // 5. Windows Registry PythonCore
            ReadRegistryPythonPaths(Registry.CurrentUser, @"SOFTWARE\Python\PythonCore", addCand);
            ReadRegistryPythonPaths(Registry.LocalMachine, @"SOFTWARE\Python\PythonCore", addCand);

            string firstWorkingPython = null;
            string[] targetMods = useStreamlit
                ? new[] { "numpy", "scipy", "plotly", "streamlit" }
                : new[] { "flask", "numpy", "scipy", "plotly" };

            foreach (string cand in candidates)
            {
                if (IsWorkingPython3(cand))
                {
                    if (firstWorkingPython == null)
                        firstWorkingPython = cand;

                    if (CheckPythonModules(cand, targetMods))
                        return cand;
                }
            }
            return firstWorkingPython;
        }

        private void ReadRegistryPythonPaths(RegistryKey root, string subPath, Action<string> addCand)
        {
            try
            {
                using (RegistryKey key = root.OpenSubKey(subPath))
                {
                    if (key == null) return;
                    foreach (string ver in key.GetSubKeyNames())
                    {
                        using (RegistryKey installKey = key.OpenSubKey(ver + @"\InstallPath"))
                        {
                            if (installKey != null)
                            {
                                object exePath = installKey.GetValue("ExecutablePath");
                                if (exePath != null) addCand(exePath.ToString());
                                object dirPath = installKey.GetValue(null);
                                if (dirPath != null) addCand(Path.Combine(dirPath.ToString(), "python.exe"));
                            }
                        }
                    }
                }
            }
            catch { }
        }

        private List<string> RunWhere(string exeName)
        {
            List<string> results = new List<string>();
            try
            {
                ProcessStartInfo psi = new ProcessStartInfo("where.exe", exeName);
                psi.UseShellExecute = false;
                psi.CreateNoWindow = true;
                psi.RedirectStandardOutput = true;
                using (Process p = Process.Start(psi))
                {
                    string output = p.StandardOutput.ReadToEnd();
                    p.WaitForExit(3000);
                    foreach (string line in output.Split(new[] { '\r', '\n' }, StringSplitOptions.RemoveEmptyEntries))
                        results.Add(line.Trim());
                }
            }
            catch { }
            return results;
        }

        private bool IsWorkingPython3(string exePath)
        {
            try
            {
                ProcessStartInfo psi = new ProcessStartInfo(exePath, "-c \"import sys; sys.exit(0 if sys.version_info >= (3, 9) else 1)\"");
                psi.UseShellExecute = false;
                psi.CreateNoWindow = true;
                using (Process p = Process.Start(psi))
                {
                    p.WaitForExit(5000);
                    return p.ExitCode == 0;
                }
            }
            catch
            {
                return false;
            }
        }

        private bool CheckPythonModules(string exePath, string[] moduleNames)
        {
            try
            {
                string joined = string.Join(", ", moduleNames);
                ProcessStartInfo psi = new ProcessStartInfo(exePath, string.Format("-c \"import {0}\"", joined));
                psi.UseShellExecute = false;
                psi.CreateNoWindow = true;
                using (Process p = Process.Start(psi))
                {
                    p.WaitForExit(10000);
                    return p.ExitCode == 0;
                }
            }
            catch
            {
                return false;
            }
        }

        private int RunAndLogCommand(string exePath, string args, string workDir)
        {
            try
            {
                ProcessStartInfo psi = new ProcessStartInfo(exePath, args);
                psi.WorkingDirectory = workDir;
                psi.UseShellExecute = false;
                psi.CreateNoWindow = true;
                psi.RedirectStandardOutput = true;
                psi.RedirectStandardError = true;
                psi.StandardOutputEncoding = Encoding.UTF8;
                psi.StandardErrorEncoding = Encoding.UTF8;
                using (Process p = new Process())
                {
                    p.StartInfo = psi;
                    p.OutputDataReceived += delegate(object s, DataReceivedEventArgs ev)
                    {
                        if (!string.IsNullOrEmpty(ev.Data)) AppendLog(ev.Data);
                    };
                    p.ErrorDataReceived += delegate(object s, DataReceivedEventArgs ev)
                    {
                        if (!string.IsNullOrEmpty(ev.Data)) AppendLog(ev.Data);
                    };
                    p.Start();
                    p.BeginOutputReadLine();
                    p.BeginErrorReadLine();
                    p.WaitForExit();
                    return p.ExitCode;
                }
            }
            catch (Exception ex)
            {
                AppendLog("[ERROR] " + ex.Message);
                return -1;
            }
        }

        private void StopServerProcess()
        {
            Process proc = serverProcess;
            serverProcess = null;
            if (proc == null) return;

            try
            {
                if (!proc.HasExited)
                {
                    int pid = proc.Id;
                    ProcessStartInfo tk = new ProcessStartInfo("taskkill", string.Format("/PID {0} /T /F", pid));
                    tk.UseShellExecute = false;
                    tk.CreateNoWindow = true;
                    using (Process kp = Process.Start(tk))
                    {
                        kp.WaitForExit(3000);
                    }
                }
            }
            catch { }
            finally
            {
                try { proc.Dispose(); } catch { }
            }
        }

        private void OnFormClosing(object sender, FormClosingEventArgs e)
        {
            isClosing = true;
            Interlocked.Increment(ref launchGeneration);
            StopServerProcess();
            if (trayIcon != null)
            {
                trayIcon.Visible = false;
                trayIcon.Dispose();
                trayIcon = null;
            }
        }

        [STAThread]
        public static void Main(string[] args)
        {
            bool noBrowser = false;
            bool streamlit = false;
            bool defaultBrowser = false;
            int portOverride = 0;

            if (args != null)
            {
                for (int i = 0; i < args.Length; i++)
                {
                    string a = args[i];
                    if (string.Equals(a, "--no-browser", StringComparison.OrdinalIgnoreCase))
                        noBrowser = true;
                    else if (string.Equals(a, "--streamlit", StringComparison.OrdinalIgnoreCase))
                        streamlit = true;
                    else if (string.Equals(a, "--browser", StringComparison.OrdinalIgnoreCase))
                        defaultBrowser = true;
                    else if (string.Equals(a, "--port", StringComparison.OrdinalIgnoreCase) && i + 1 < args.Length)
                    {
                        int parsed;
                        if (int.TryParse(args[i + 1], out parsed))
                        {
                            portOverride = parsed;
                            i++;
                        }
                    }
                }
            }

            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            Application.Run(new LauncherForm(noBrowser, streamlit, defaultBrowser, portOverride));
        }
    }
}
