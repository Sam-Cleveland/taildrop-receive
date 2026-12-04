# taildrop-receive

A Linux desktop receiver for Tailscale's Taildrop. It runs as a systemd user
service, saves incoming files to `~/Downloads`, and shows a notification with
an **Open** button.

## Requirements

- Linux with systemd, GNU coreutils, and a running, signed-in Tailscale instance
- `notify-send` from libnotify and a desktop notification server that supports actions
- Dolphin or `xdg-open` from xdg-utils for the **Open** button. Dolphin selects
  the file. With xdg-utils, the button opens the containing folder.
- `make` to install from source

## Install

Run these commands from the repository directory as your normal user:

```sh
make install
sudo tailscale set --operator="$USER"
systemctl --user enable --now taildrop-receive
```

The operator command gives your user permission to retrieve files from the
Tailscale inbox.

## Configuration

To change the download folder, run `systemctl --user edit taildrop-receive`
and add this override:

```ini
[Service]
Environment=TAILDROP_DIR=%h/Documents/taildrop
```

Save it, then run `systemctl --user restart taildrop-receive`.

## If a download fails

The service reports the error and stops. If you missed the notification or the
desktop couldn't show it, read the error with:

```sh
journalctl --user -u taildrop-receive -n 30
```

If the error lists a staging folder, check it for files that were set aside.
Some may be incomplete. After fixing the issue, run
`systemctl --user restart taildrop-receive` to resume receiving.

## License

[MIT](LICENSE). This is an independent project and is not affiliated with
Tailscale Inc.
