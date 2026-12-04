#!/bin/sh
# Self-check: fake `tailscale`/`notify-send`, verify delivery and the collision branch.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
pid=
trap 'kill ${pid:-} 2>/dev/null || true; rm -rf "$tmp"' EXIT

mkdir -p "$tmp/bin" "$tmp/down"
printf 'hello\n' > "$tmp/payload.txt"
printf 'original\n' > "$tmp/down/payload.txt"
printf 'first duplicate\n' > "$tmp/down/payload (1).txt"

cat > "$tmp/bin/tailscale" <<EOF
#!/bin/sh
# fake tailscale: hand over one file, then block like the real thing
[ -e "$tmp/sent" ] && exec sleep 300
: > "$tmp/sent"
cp "$tmp/payload.txt" "\$4"
EOF
printf '#!/bin/sh\nexit 0\n' > "$tmp/bin/notify-send"
chmod +x "$tmp/bin/tailscale" "$tmp/bin/notify-send"

PATH="$tmp/bin:$PATH" TAILDROP_DIR="$tmp/down" "$here/taildrop-receive" &
pid=$!

i=0
while [ "$i" -lt 50 ] && [ ! -f "$tmp/down/payload (2).txt" ]; do
	sleep 0.1
	i=$((i + 1))
done

if [ "$(cat "$tmp/down/payload.txt")" = original ] &&
	[ "$(cat "$tmp/down/payload (1).txt")" = 'first duplicate' ] &&
	cmp -s "$tmp/payload.txt" "$tmp/down/payload (2).txt"; then
	echo 'ok: both existing files kept, new file saved as payload (2).txt'
else
	echo "FAIL: nothing delivered" >&2
	ls -l "$tmp/down" >&2
	exit 1
fi
