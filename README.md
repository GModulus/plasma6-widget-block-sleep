# Block Sleep

A tiny system-tray widget for **KDE Plasma 6** that blocks **suspend and
hibernation only** — without touching screen locking.

KDE's built-in "Block sleep" tray option couples sleep *and* screen lock,
so you can't have one without the other. This widget gives you the sleep
half alone: your screen can still blank and lock normally while the machine
itself refuses to suspend.

## Features

- **One click, one job** – holds a systemd-logind *sleep* inhibitor in
  `block` mode; suspend, hibernate and hybrid-sleep are refused (manual
  *and* automatic), while screen lock, screensaver and DPMS keep working.
- **Clear state** – crescent moon: gray = sleep allowed, **red = sleep blocked**.
- **No root, no daemons** – the lock is a transient systemd *user* unit
  (`io.github.gmodulus.blocksleep.service`), created on demand and collected on stop
  or logout. Nothing runs when the toggle is off.
- **Optional notifier** – a small watcher (needs root, see below) shows a
  desktop notification when a suspend request is refused, because Plasma
  itself fails silently.

## How it works

| Piece | Mechanism |
|---|---|
| Lock (on) | `systemd-run --user --unit=io.github.gmodulus.blocksleep --collect -- sh contents/scripts/blocksleep.sh` → runs `systemd-inhibit --what=sleep --mode=block` |
| Lock (off) | `systemctl --user stop io.github.gmodulus.blocksleep.service` |
| State | `systemctl --user is-active io.github.gmodulus.blocksleep` |
| Refusal notifier | `contents/scripts/blocksleep-watch.sh` eavesdrops on `systemd-logind` D-Bus traffic |

The plasmoid is pure QML and uses `org.kde.plasma.plasma5support`'s
`"executable"` data engine — the maintained, official way for Plasma 6
declarative applets to run commands.

## Install

Requires Plasma 6 (tested on 6.8) and systemd.

```bash
kpackagetool6 --type Plasma/Applet --install .
```

Or copy the repo contents to `~/.local/share/plasma/plasmoids/io.github.gmodulus.blocksleep/`.

Then add it to a panel via **Add Widgets → "Block Sleep"**. To dock it
inside the system tray, enter panel edit mode and drag it onto the tray's
icon grid.

> Note: on the panel a click toggles directly; inside the tray grid a click
> opens a popup with a **Block sleep** switch (that's how Plasma tray
> popups work for applets).

## Usage

- Click the moon to toggle. Gray = sleep allowed, red = sleep blocked.
- While blocked, Start menu → *Sleep* is refused with an
  "operation inhibited" error — that's by design.
- Verify from a terminal: `systemd-inhibit --list` should show a
  `Block Sleep … sleep … block` line.

## Optional: notification on refused suspend

By default you won't see anything when a suspend attempt is refused —
logind emits no signal and logs nothing, and unprivileged D-Bus eavesdropping
is denied, so detecting refusals requires a root-side watcher.

```bash
sudo install -m755 contents/scripts/blocksleep-watch.sh /var/usrlocal/bin/blocksleep-watch.sh
sudo install -m644 contents/scripts/blocksleep-watch.service /etc/systemd/system/blocksleep-watch.service
sudo systemctl daemon-reload
sudo systemctl enable --now blocksleep-watch
```

That installs it as a regular (root) systemd service that starts automatically on
boot. It notifies with a 30 s cooldown and only while the block is actually held.
To turn it off again:

```bash
sudo systemctl disable --now blocksleep-watch
sudo rm /etc/systemd/system/blocksleep-watch.service /var/usrlocal/bin/blocksleep-watch.sh
```

## Uninstall

```bash
kpackagetool6 --type Plasma/Applet --remove io.github.gmodulus.blocksleep
```

## Development notes

- After editing `contents/ui/main.qml`, Qt may serve stale compiled QML:
  `rm -rf ~/.cache/plasmashell/qmlcache && systemctl --user restart plasma-plasmashell.service`
- Plasma 6 API gotchas learned the hard way: `PlasmoidItem` has no `icon`
  property (use `Plasmoid.icon:`), and Kirigami has no `Label` type (use `Text`).

## License & credits

- Code: MIT (see [LICENSE](LICENSE)).
- Icon based on the *sleep* icon from [Standard Icons](https://standardicons.com) (CC0).
