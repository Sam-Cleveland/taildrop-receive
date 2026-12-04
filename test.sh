#!/bin/sh
# Self-check: fake `tailscale`/`notify-send`, verify delivery and the collision branch.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
pid=
trap 'kill ${pid:-} 2>/dev/null || true; rm -rf "$tmp"' EXIT

mkdir -p "$tmp/bin" "$tmp/down"
printf 'hello\n' > "$tmp/payload.txt"
: > "$tmp/down/payload.txt" # pre-existing file, forces the collision branch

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
while [ $i -lt 50 ] && ! ls "$tmp/down"/payload-*.txt >/dev/null 2>&1; do
	sleep 0.1
	i=$((i + 1))
done

if ls "$tmp/down"/payload-*.txt >/dev/null 2>&1; then
	echo "ok: payload.txt kept, new file saved as $(cd "$tmp/down" && ls payload-*.txt)"
else
	echo "FAIL: nothing delivered" >&2
	ls -l "$tmp/down" >&2
	exit 1
fi
