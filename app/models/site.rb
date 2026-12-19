# Everything the site says about the product that is not a release: one place,
# so the pages, the meta tags and the FAQ structured data cannot disagree.
module Site
  NAME = "mssh"
  REPO = "https://github.com/thanhhai45/mssh"
  RELEASES = "#{REPO}/releases"
  ISSUES = "#{REPO}/issues"
  AUTHOR = "HaNo"
  TAGLINE = "The SSH client for the servers you can’t SSH into."
  DESCRIPTION = "A free desktop app for macOS, Linux and Windows that keeps every server you look after in one window: " \
                "plain SSH, your ~/.ssh/config and EC2 instances behind AWS Session Manager, with live metrics, logs, " \
                "Docker, files and an encrypted vault. Nothing leaves your computer."
  DONATE = { bank: "Techcombank", name: "LE THANH HAI", account: "19031683284010" }.freeze

  NAV = [
    { label: "Home", path: :root_path },
    { label: "Releases", path: :releases_path },
    { label: "Features", path: :features_path },
    { label: "Security", path: :security_path },
    { label: "Donate", path: :donate_path },
    { label: "Feedback", path: :new_feedback_path }
  ].freeze

  # One section per feature on /features. `shots` are files in
  # app/assets/images/features/<id>/, captured by script/screenshots/capture-v2.mjs.
  FEATURES = [
    {
      id: "workspaces", icon: "layers", title: "Workspaces",
      lead: "One workspace per account, environment or customer — each with its own colour and AWS defaults.",
      points: [
        "The home screen picks up where you left off: the machines you used last, across every workspace.",
        "A workspace can use the AWS CLI’s own profiles and SSO, or keep a key pair of its own for machines without the CLI set up.",
        "⌘P jumps to any machine by name, host or workspace. ⌘B hides the sidebar when you want the whole width."
      ],
      shots: [
        [ "01-home", "Home: recent machines and every workspace" ],
        [ "02-new-workspace", "A workspace with its own colour, AWS profile and region" ],
        [ "03-palette", "⌘P — jump anywhere in three keystrokes" ],
        [ "04-sidebar-hidden", "Sidebar hidden, terminal full width" ]
      ]
    },
    {
      id: "connections", icon: "plug", title: "Four ways in",
      lead: "Plain SSH, your existing ~/.ssh/config, AWS Session Manager, and SSH tunnelled through Session Manager.",
      points: [
        "System SSH takes a Host alias and nothing else: OpenSSH supplies the user, key, ProxyCommand and jump hosts.",
        "AWS SSM reaches EC2 instances with no open port and no public IP.",
        "SSH over SSM runs a real SSH handshake inside the tunnel — your own user, and files over the same connection.",
        "Paste an ssh command and mssh fills in host, user and port for you."
      ],
      shots: [
        [ "01-system-ssh", "System SSH: just the alias from ~/.ssh/config" ],
        [ "02-direct-ssh", "Direct SSH with ssh-agent, a key file or a saved password" ],
        [ "03-aws-ssm", "AWS SSM: an instance id, the workspace supplies profile and region" ],
        [ "04-ssh-over-ssm", "SSH over SSM: your own user through the tunnel" ]
      ]
    },
    {
      id: "terminal", icon: "terminal", title: "A real terminal that stays alive",
      lead: "A full pty with xterm-256color. vim, htop and colours all work — and the session keeps running while you look elsewhere.",
      points: [
        "Several terminals per machine: ⌘T opens a tab, ⌘W closes one.",
        "Switch to another machine and back: scrollback, working directory and a running top are still there.",
        "⌘F searches the scrollback with every match highlighted and a running count.",
        "Nine terminal themes or Auto, which follows the system between light and dark — applied live, no reconnect."
      ],
      shots: [
        [ "01-terminal", "Connected over SSH-over-SSM, live metrics underneath" ],
        [ "02-find", "⌘F — every match highlighted, 1 of 3" ],
        [ "03-dracula", "Dracula, applied to a live session" ],
        [ "04-light", "Auto theme in light mode" ],
        [ "05-themes", "Appearance: themes, font, size and cursor" ]
      ]
    },
    {
      id: "server", icon: "gauge", title: "Server at a glance",
      lead: "Open a machine and see whether it is healthy before you type a single command.",
      points: [
        "A metrics bar under every tab: CPU, memory, disk, network, load and uptime, every 3 seconds.",
        "The Server tab: per-core CPU, memory split into apps, cache and swap, every disk with inode use and when it will be full.",
        "Top processes, installed runtimes, OS, kernel, instance type, pending and security updates, and whether a reboot is needed.",
        "A week of history at one point a minute, kept locally. Read-only commands, never sudo."
      ],
      shots: [
        [ "01-metrics-bar", "The metrics bar, live under every tab" ],
        [ "02-server", "Server tab: CPU, memory, disks, network, load" ],
        [ "03-six-hours", "Six hours of history" ],
        [ "04-processes-runtimes", "Top processes, runtimes and system details" ]
      ]
    },
    {
      id: "logs", icon: "scroll-text", title: "Logs that come to you",
      lead: "Follow files, journald units and Docker containers side by side, with errors and warnings picked out.",
      points: [
        "Presets for nginx, Rails, Passenger, syslog, systemd units and containers.",
        "Filter by text or /regex/, show only errors or warnings, wrap long lines.",
        "Read with sudo -n for root-only logs: a clear message instead of a hidden password prompt.",
        "A preview of the last three lines before you save a source. Error counts show as a badge on the Logs tab."
      ],
      shots: [
        [ "01-follow", "Following a systemd unit, errors and warnings highlighted" ],
        [ "02-errors-only", "Only the errors" ],
        [ "03-filter", "Filter by text or /regex/" ],
        [ "04-add-source", "Add a source from a preset, with a live preview" ]
      ]
    },
    {
      id: "docker", icon: "container", title: "Docker without the commands",
      lead: "Every container on the machine with its status, CPU, memory and ports — and the one that keeps restarting flagged in yellow.",
      points: [
        "Running, restarting and exited counts at the top; compose projects grouped.",
        "Details: image, restart policy, restart count, networks, mounts, a CPU chart and the last log lines.",
        "Start, Stop and Restart — Stop and Restart ask first. Open a shell inside a container in a new terminal tab.",
        "Stats are only collected while the tab is open, so a closed tab costs the server nothing."
      ],
      shots: [
        [ "01-containers", "Containers with live CPU and memory" ],
        [ "02-details", "Details, mounts and recent output" ],
        [ "03-confirm", "Restart asks first" ],
        [ "04-restarting", "The container that keeps restarting" ]
      ]
    },
    {
      id: "files", icon: "folder", title: "Files over the same connection",
      lead: "⌘E opens a drawer to browse, upload and download over SFTP on the terminal’s own connection — through Session Manager too.",
      points: [
        "No second login, no second 2FA prompt, no second tunnel.",
        "Transfers show progress, can be cancelled, and keep going while you move around the app.",
        "A file is never left half-written under its real name.",
        "Create an empty file or delete one without leaving the drawer."
      ],
      shots: [
        [ "01-drawer", "The files drawer with transfers in progress" ],
        [ "02-new-file", "Create a file in place" ]
      ]
    },
    {
      id: "history", icon: "history", title: "Session history",
      lead: "Every session: which machine, which workspace and AWS profile, when, for how long, and how it ended.",
      points: [
        "Filter by workspace, machine and date. Export to CSV or JSON.",
        "The record stays when a machine is renamed or deleted — it is evidence, not a cache.",
        "It never holds a secret: only where credentials came from, never a password or a key."
      ],
      shots: [
        [ "01-history", "Session history, with short, readable end reasons" ]
      ]
    },
    {
      id: "security", icon: "shield", title: "Vault and app lock",
      lead: "Every saved password and AWS key encrypted with XChaCha20-Poly1305. Optional app lock with a passphrase and a recovery code.",
      points: [
        "The key never leaves your computer. No account, no sync, no telemetry.",
        "Lock now, or automatically after a while idle and when the computer sleeps.",
        "Sessions keep running behind the lock screen, so a long tail -f or an upload survives it.",
        "Wrong tries make you wait longer each time. Nothing is ever wiped automatically."
      ],
      shots: [
        [ "01-off", "Security: the vault is on from the first start" ],
        [ "02-turn-on", "Choose a passphrase" ],
        [ "03-recovery-code", "A recovery code, shown once" ],
        [ "04-on", "Passphrase, recovery code and auto-lock" ],
        [ "05-lock-screen", "Locked — sessions still running behind it" ]
      ]
    }
  ].freeze

  FAQS = [
    [ "Is mssh free?",
     "Yes. There is no account, no subscription and no telemetry in the app. Download it from the Releases page; the code is on GitHub." ],
    [ "How does mssh reach an EC2 instance with no open port and no public IP?",
     "Through AWS Systems Manager Session Manager, the same way aws ssm start-session does. The instance needs the SSM Agent and an IAM role with AmazonSSMManagedInstanceCore; your computer needs the AWS CLI v2 and the Session Manager plugin. With SSH over SSM, mssh then runs a real SSH handshake through that tunnel, so you log in as your own user and can transfer files." ],
    [ "Where are my connections and passwords stored?",
     "In a local SQLite database on your computer, readable by you alone (0600 in a 0700 directory). Since 2.0 every password and AWS key in it is encrypted with XChaCha20-Poly1305, and the key stays on your computer. Nothing is synced or sent anywhere." ],
    [ "Which version should I download?",
     "The newest 2.0 build for your system: since 2.0.1, macOS, Linux and Windows all have the vault, app lock and the Server, Logs and Docker tabs. Windows is still a preview. The Releases page lists the right file for each system, down to your Linux distribution." ],
    [ "I am on 1.x. Is upgrading to 2.0 safe?",
     "Yes, but it is one-way: 2.0 encrypts the secrets 1.x saved, and 1.x cannot read them afterwards. If you might want to go back, copy the mssh folder first: ~/Library/Application Support/mssh on macOS, ~/.config/mssh on Linux, %AppData%\\mssh on Windows. Keep device.key next to mssh.db." ],
    [ "Why does macOS or Windows warn me the first time?",
     "The builds are not signed with an Apple Developer ID or a code-signing certificate yet. On macOS 15+, open mssh once, then System Settings → Privacy & Security → Open Anyway. On Windows choose More info → Run anyway. Every file has a SHA256SUMS line and a GitHub build attestation so you can check it is genuine." ],
    [ "Can I keep using my ~/.ssh/config?",
     "Yes. The System SSH kind takes a Host alias and nothing else: OpenSSH supplies the user, the key, ProxyCommand, jump hosts and host-key checking, exactly as on the command line." ],
    [ "Does mssh install anything on my servers?",
     "No. Metrics, logs and Docker use ordinary read-only commands over the session you already opened, with your user’s rights. Nothing is installed, no agent runs, and mssh never asks for sudo on its own." ]
  ].freeze
end
