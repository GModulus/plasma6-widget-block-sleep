# Block Sleep

A tiny system-tray widget for **KDE Plasma 6** that blocks **suspend and
hibernation only** — without touching screen locking.

KDE's built-in "Block sleep" tray option couples sleep *and* screen lock,
so you can't have one without the other. This widget gives you the sleep
half alone: your screen can still blank and lock normally while the machine
itself refuses to suspend.

| Sleep allowed (gray moon) | Sleep blocked (red moon) |
| :---: | :---: |
| ![Tray icon, gray moon](screenshots/tray-allowed.png) | ![Tray icon, red moon](screenshots/tray-blocked.png) |

## Features

- **One click, one job** – holds a systemd-logind *sleep* inhibitor in
  `block` mode; suspend, hibernate and hybrid-sleep are refused (manual
  *and* automatic), while screen lock, screensaver and DPMS keep working.
- **Clear state** – crescent moon: gray = sleep allowed, **red = sleep blocked**.
- **No daemons** – the lock is a transient systemd *user* unit
  (`io.github.gmodulus.blocksleep.service`), created on demand and collected on stop
  or logout. Nothing runs when the toggle is off.
- **Optional notifier** – a small watcher (needs root, see below) shows a
  desktop notification when a suspend request is refused, because Plasma
  itself fails silently.

## Installation

**Requirements:** KDE Plasma 6 (tested on 6.8) and systemd. No build step —
the widget is pure QML.

**1. Download this repository**

```bash
git clone https://github.com/GModulus/plasma6-widget-block-sleep
cd plasma6-widget-block-sleep
```

(Or use **Code → Download ZIP** on GitHub and extract it.)

**2. Install the widget package**

```bash
kpackagetool6 --type Plasma/Applet --install .
```

You should see `Successfully installed ...`. No root needed.

**3. Make it appear in the system tray**

1. Open **System Tray Settings → Entries** (gear icon in the tray's popup)
2. Find **Block Sleep** in the list and set it to **Always**
   (or **When relevant** / **Never** — that's your choice)

With **When relevant** the moon only appears in the tray while sleep is
actually blocked; when it's off it stays tucked away in the tray's overflow
popup.

The moon icon now lives inside the system tray and a single click toggles
the block. No panel fiddling needed.

> Prefer a widget directly on the panel instead? Right-click the panel →
> **Enter Edit Mode** → **Add Widgets** → search "Block Sleep" → drag it
> onto the panel. On the panel a click toggles directly; inside the tray's
> applet grid a click opens a popup with a **Block sleep** switch.

> **Tip:** if "Block Sleep" doesn't appear yet, restart the shell once:
> `systemctl --user restart plasma-plasmashell.service`

## Usage

- **Toggle:** click the moon. Gray = sleep allowed, red = sleep blocked.
- **While blocked:** Start menu → *Sleep* is refused with an
  "operation inhibited" error — that's by design.
- **Check from a terminal (optional):**

  ```bash
  systemd-inhibit --list
  ```

  A `Block Sleep … sleep … block` line means the lock is held.

## Optional: notification when a suspend is refused

Normally you won't see anything when a suspend attempt is refused —
logind emits no signal and logs nothing, and unprivileged D-Bus eavesdropping
is denied, so detecting refusals requires a small root-side watcher.

**1. Install the watcher script and its service** (from the repo directory):

```bash
sudo install -m755 contents/scripts/blocksleep-watch.sh /var/usrlocal/bin/blocksleep-watch.sh
sudo install -m644 contents/scripts/blocksleep-watch.service /etc/systemd/system/blocksleep-watch.service
```

**2. Start it — and make it start on every future boot:**

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now blocksleep-watch
```

From now on you'll get a "Sleep is blocked" desktop notification whenever a
suspend request is refused (30 s cooldown, only while the block is held):

![A refused suspend shows this notification](screenshots/notification.png)

To remove the notifier again:

```bash
sudo systemctl disable --now blocksleep-watch
sudo rm /etc/systemd/system/blocksleep-watch.service /var/usrlocal/bin/blocksleep-watch.sh
```

## Uninstall

1. Right-click the moon widget → **Remove this Widget**
2. Remove the package:

   ```bash
   kpackagetool6 --type Plasma/Applet --remove io.github.gmodulus.blocksleep
   ```

3. If you installed the optional notifier, remove it too (see above).

## Development notes

- If you edit `contents/ui/main.qml`, Qt may serve stale compiled QML:
  `rm -rf ~/.cache/plasmashell/qmlcache && systemctl --user restart plasma-plasmashell.service`
- **Not on Fedora?** The notifier installs to `/var/usrlocal/bin` (Fedora's
  admin-script directory, and writable on immutable Fedoras like Bazzite). On
  Arch, Debian and friends use `/usr/local/bin` instead: adjust the two
  `install` commands and the `ExecStart`/`Documentation` paths in
  `blocksleep-watch.service` accordingly.

## License & credits

- Code: MIT (see [LICENSE](LICENSE)).
- Icon based on the *sleep* icon from [Standard Icons](https://standardicons.com) (CC0).
