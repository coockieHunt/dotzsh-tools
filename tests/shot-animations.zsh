#!/usr/bin/env zsh
emulate -L zsh
setopt errexit nounset

local root=${0:A:h:h}
local lib=${XDG_DATA_HOME:-$HOME/.local/share}/shot
[[ -f "$lib/.ready" && -f "$lib/node_modules/playwright/package.json" ]] || {
    print -u2 -- "Install shot's Playwright browsers before running this test."
    exit 1
}
command -v magick >/dev/null || {
    print -u2 -- "ImageMagick is required for this test."
    exit 1
}

local tmp=$(mktemp -d)
local server_pid=''
trap '
    if [[ -n $server_pid ]]; then
        kill "$server_pid" 2>/dev/null || true
        wait "$server_pid" 2>/dev/null || true
    fi
    rm -f -- "$tmp/port" "$tmp/out/chromium-320x240.png" "$tmp/out/firefox-320x240.png"
    rmdir -- "$tmp/out" "$tmp" 2>/dev/null || true
' EXIT

node - "$tmp/port" <<'JS' &
const fs = require('fs');
const http = require('http');
const server = http.createServer((req, res) => {
  res.writeHead(200, {'Content-Type': 'text/html'});
  res.end(`<!doctype html>
    <style>
      body { margin: 0; background: red; animation: fade 60s linear forwards; }
      @keyframes fade { from { background: red } to { background: lime } }
    </style>`);
});
server.listen(0, '127.0.0.1', () => fs.writeFileSync(process.argv[2], String(server.address().port)));
JS
server_pid=$!
for i in {1..50}; do
    [[ -s "$tmp/port" ]] && break
    sleep 0.1
done
[[ -s "$tmp/port" ]] || { print -u2 -- "Test server did not start."; exit 1 }

source "$root/func/shot.zsh"
(
    shot -t 0 -b all -v 320x240 -o "$tmp/out" "http://127.0.0.1:$(<"$tmp/port")/"
)
for browser in chromium firefox; do
    color=$(magick "$tmp/out/$browser-320x240.png" -format '%[pixel:p{10,10}]' info:)
    [[ $color == 'srgb(0,255,0)' || $color == 'srgba(0,255,0,1)' ]] || {
        print -u2 -- "$browser captured an unfinished animation: $color"
        exit 1
    }
done
print 'shot animation test passed'
