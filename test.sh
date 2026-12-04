#!/bin/sh
# Self-check: fake Taildrop delivery and failures without a daemon or desktop.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

mkdir -p "$tmp/bin" "$tmp/down"
printf 'hello\n' > "$tmp/payload.txt"
printf 'original\n' > "$tmp/down/payload.txt"
printf 'first duplicate\n' > "$tmp/down/payload (1).txt"

cat > "$tmp/bin/tailscale" <<EOF
#!/bin/sh
printf 'get\n' >> "$tmp/calls"
if [ -e "$tmp/sent" ]; then
	cp "$tmp/payload.txt" "\$4/partial.txt"
	echo 'write partial.txt: No space left on device' >&2
	exit 1
fi
: > "$tmp/sent"
cp "$tmp/payload.txt" "\$4/.hidden"
cp "$tmp/payload.txt" "\$4"
EOF
cat > "$tmp/bin/notify-send" <<EOF
#!/bin/sh
printf '%s\n' "\$*" >> "$tmp/notifications"
EOF
chmod +x "$tmp/bin/tailscale" "$tmp/bin/notify-send"

export PATH="$tmp/bin:$PATH" TAILDROP_DIR="$tmp/down" XDG_STATE_HOME="$tmp/state"

expect_pause() {
	status=0
	timeout 5 "$here/taildrop-receive" 2> "$tmp/journal" || status=$?
	if [ "$status" -ne 78 ]; then
		printf 'FAIL: expected pause status 78, got %s\n' "$status" >&2
		cat "$tmp/journal" >&2
		exit 1
	fi
}

expect_pause

if [ "$(cat "$tmp/down/payload.txt")" = original ] &&
	[ "$(cat "$tmp/down/payload (1).txt")" = 'first duplicate' ] &&
	cmp -s "$tmp/payload.txt" "$tmp/down/payload (2).txt"; then
	echo 'ok: both existing files kept, new file saved as payload (2).txt'
else
	echo "FAIL: nothing delivered" >&2
	ls -l "$tmp/down" >&2
	exit 1
fi

cmp "$tmp/payload.txt" "$tmp/down/.hidden"
cmp "$tmp/payload.txt" "$tmp/state"/taildrop-receive/incoming.*/partial.txt
[ ! -e "$tmp/down/partial.txt" ]
[ "$(wc -l < "$tmp/calls")" -eq 2 ]
[ "$(grep -c 'Taildrop download failed' "$tmp/notifications")" -eq 1 ]
grep -q 'write partial.txt: No space left on device' "$tmp/journal"
grep -q 'write partial.txt: No space left on device' "$tmp/notifications"
echo 'ok: failed batch stops, reports the original error, and keeps staged files'

cat > "$tmp/bin/mv" <<'EOF'
#!/bin/sh
echo 'mv: Read-only file system' >&2
exit 1
EOF
chmod +x "$tmp/bin/mv"
rm "$tmp/sent" "$tmp/calls" "$tmp/notifications"
export XDG_STATE_HOME="$tmp/move-state"
expect_pause
[ "$(wc -l < "$tmp/calls")" -eq 1 ]
[ "$(grep -c 'Taildrop download failed' "$tmp/notifications")" -eq 1 ]
grep -q 'Read-only file system' "$tmp/journal"
cmp "$tmp/payload.txt" "$tmp/move-state"/taildrop-receive/incoming.*/payload.txt
echo 'ok: destination move failure stops before another receive and preserves the file'
