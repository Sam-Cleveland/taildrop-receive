# taildrop-receive

Every Taildrop file lands in `~/Downloads`, with a notification that has an **Open**
button. Clicking it reveals the file in Dolphin (or opens the containing folder in
whatever file manager `xdg-open` picks).

Tailscale's Linux CLI can receive files (`tailscale file get`) but nothing listens in
the background the way the macOS/Windows tray clients do. This is that missing piece:
about 40 lines of POSIX shell and a systemd user unit.

Part of the *Taildrop* feature of Tailscale, not affiliated with Tailscale Inc.

## Requirements

- `tailscale` with `tailscaled` running
- `notify-send` from `libnotify`, and a notification server that supports actions
  (Plasma, dunst, mako and GNOME all do)
- the Tailscale operator set, so your user (not root) may use `file get`:

  ```sh
  sudo tailscale set --operator="$USER"
  ```

## Install

From the AUR (Arch, EndeavourOS):

```sh
paru -S taildrop-receive
systemctl --user enable --now taildrop-receive
```

Any distro, from a clone:

```sh
make install
sed 's|@BINDIR@|'"$HOME"'/.local/bin|' taildrop-receive.service \
  > ~/.config/systemd/user/taildrop-receive.service
systemctl --user enable --now taildrop-receive
```

Logs: `journalctl --user -u taildrop-receive -f`.

To receive while you are not logged in, also `loginctl enable-linger "$USER"` — the
files still arrive, but the notification appears only once you are logged in.

## Configuration

- `TAILDROP_DIR` — where files go (default `~/Downloads`). Set it in
  `~/.config/systemd/user/taildrop-receive.service.d/override.conf`:

  ```ini
  [Service]
  Environment=TAILDROP_DIR=%h/Documents/taildrop
  ```

Name clashes get a numbered suffix, such as `photo (1).jpg`.

## Notes and limits

- Each file gets its own notification; the receiver keeps draining while one notification
  sits unanswered.
- Revealing the file uses `dolphin --select` when Dolphin is installed, otherwise
  `xdg-open` on the folder. Other file managers that can reveal a file: add a branch to
  the script.
- On Wayland, `notify-send` and the file manager need the session bus and display in the
  user manager. Plasma imports them at login; check with
  `systemctl --user show-environment | grep -E 'WAYLAND|DISPLAY'` if notifications never
  appear.
- If a download fails, the service stops and reports the error in a notification and
  the journal. The error includes the location of any staged files for manual recovery.
  After fixing the issue, run `systemctl --user restart taildrop-receive`.

## See also

Sending *from* this machine: [dolphin-taildrop-git](https://aur.archlinux.org/packages/dolphin-taildrop-git)
adds a "send via Taildrop" entry to Dolphin's context menu.

## Test

```sh
make test
```

Fakes `tailscale` and `notify-send`, checks a file is delivered and that a name clash is
renamed rather than overwritten.

## License

MIT
