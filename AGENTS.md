# AGENTS.md

A ~40-line POSIX `sh` receiver for Tailscale's Taildrop, a systemd user unit, and the
packaging around them. No build system, no language runtime, no tests framework.

## Layout

| Path                        | What it is                                                |
| --------------------------- | --------------------------------------------------------- |
| `taildrop-receive`          | The whole program. `tailscale file get --wait` in a loop.  |
| `taildrop-receive.service`  | User unit, `@BINDIR@` substituted at install time.         |
| `taildrop-receive.install`  | AUR `post_install` message (operator + enable commands).  |
| `PKGBUILD`, `.SRCINFO`      | AUR packaging. `.SRCINFO` is generated, never hand-edited. |
| `test.sh`                   | Self-check with fake `tailscale`/`notify-send` on `PATH`.  |
| `Makefile`                  | Non-Arch install (`make install`) and `make test`.         |

## Commands

```sh
make test                 # fake tailscale/notify-send, asserts delivery + rename
makepkg -f                # build the package
makepkg -si               # build and install (Arch)
namcap PKGBUILD *.pkg.tar.zst   # lint; only false positives expected today
updpkgsums                # after bumping pkgver, once the tag is pushed
```

`make install` and `makepkg -si` both install this. Running both leaves a copy in
`~/.local` that shadows the packaged one (same unit name, higher user path wins), so
the machine silently runs stale code. Pick one; remove the other.

## Invariants

- Receiving requires `sudo tailscale set --operator="$USER"`. Nothing else works
  without it, and the unit's only runtime failure mode is that plus tailscaled being down.
- Keep it `/bin/sh` + coreutils. Runtime deps stay `tailscale` and `libnotify`
  (`dolphin` optional); do not add a config file format or a language runtime.
- Never move or delete a published tag. `PKGBUILD` pins the release tarball checksum, so
  re-tagging breaks every existing install.
- Regenerate `.SRCINFO` after any `PKGBUILD` change (`makepkg --printsrcinfo > .SRCINFO`).
  A stale one makes the AUR refuse the push.
- Nothing the notification does may block the receive loop: the `notify-send`/file-manager
  part runs in a backgrounded subshell, because `-A` implies `--wait`.
- Only `PKGBUILD`, `.SRCINFO` and `.install` go to the AUR repo. No tarballs, no `pkg/`,
  no `src/`.

## Release

1. Bump `pkgver` in `PKGBUILD`, commit.
2. `git tag -a v$pkgver -m $pkgver && git push --tags` — before checksums, the source is
   the tag's tarball.
3. `updpkgsums && makepkg -f && namcap PKGBUILD *pkg.tar.zst && make test`.
4. `makepkg --printsrcinfo > .SRCINFO`.
5. Copy `PKGBUILD .SRCINFO taildrop-receive.install` into a clone of
   `ssh://aur@aur.archlinux.org/taildrop-receive.git`, commit, push. The first push creates
   the package; it needs the AUR account's SSH key registered.

## Testing

`test.sh` is the only automated check. New branches in the receiver (conflict handling,
file-manager fallback, notification actions) need a case there, not manual clicking.
