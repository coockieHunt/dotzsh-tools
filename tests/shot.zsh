#!/usr/bin/env zsh
emulate -L zsh
setopt errexit nounset

local root=${0:A:h:h}
local tmp=$(mktemp -d)
trap '
    rm -f -- "$tmp/data/shot/.ready" "$tmp/data/shot/node_modules/playwright/package.json" \
        "$tmp/data/shot/node_modules/playwright/index.js" "$tmp/log" \
        "$tmp/custom/chromium-320x240.png" \
        "$tmp/default/chromium-375x667.png" "$tmp/default/chromium-768x1024.png" \
        "$tmp/default/chromium-1920x1080.png" "$tmp/default/firefox-375x667.png" \
        "$tmp/default/firefox-768x1024.png" "$tmp/default/firefox-1920x1080.png"
    rmdir -- "$tmp/custom" "$tmp/default" "$tmp/failure" \
        "$tmp/data/shot/node_modules/playwright" "$tmp/data/shot/node_modules" \
        "$tmp/data/shot" "$tmp/data" "$tmp" 2>/dev/null || true
' EXIT

mkdir -p -- "$tmp/data/shot/node_modules/playwright" "$tmp/custom" "$tmp/default" "$tmp/failure"
touch "$tmp/data/shot/.ready"
print -r -- '{"name":"playwright","main":"index.js"}' > "$tmp/data/shot/node_modules/playwright/package.json"
cat > "$tmp/data/shot/node_modules/playwright/index.js" <<'JS'
const fs = require('fs');
const log = message => fs.appendFileSync(process.env.SHOT_TEST_LOG, `${message}\n`);
const browser = name => ({
  launch: async () => ({
    newPage: async ({viewport}) => ({
      goto: async () => {
        if (process.env.SHOT_TEST_FAIL) throw new Error('navigation failed');
      },
      evaluate: async () => { log('scroll'); return true; },
      waitForTimeout: async () => {},
      screenshot: async ({path}) => {
        log(`${name} ${viewport.width}x${viewport.height}`);
        fs.writeFileSync(path, 'screenshot');
      }
    }),
    close: async () => {}
  })
});
exports.chromium = browser('chromium');
exports.firefox = browser('firefox');
JS
export XDG_DATA_HOME="$tmp/data" SHOT_TEST_LOG="$tmp/log"
source "$root/func/shot.zsh"

shot -h >/dev/null
for args in \
    '-b invalid example.com' '-v 0x720 example.com' '-v 99999x1 example.com' \
    '-t 2147484 example.com' '-s -o /tmp/example example.com' \
    'ftp://example.com' '-o'
do
    if shot ${=args} >/dev/null 2>&1; then
        print -u2 -- "Expected failure: $args"
        exit 1
    fi
done
if shot -o '' example.com >/dev/null 2>&1 || shot -v '' example.com >/dev/null 2>&1; then
    print -u2 -- 'Expected empty option arguments to fail'
    exit 1
fi

(
    shot -t 0 -f -b chromium -v 320x240 -o "$tmp/custom" example.com >/dev/null
    [[ $PWD == "$tmp/custom" && -f chromium-320x240.png ]]
)
grep -q '^scroll$' "$tmp/log"
grep -q '^chromium 320x240$' "$tmp/log"
(
    shot -t 0 -o "$tmp/default" example.com >/dev/null
    local -a captures=( "$tmp/default"/*.png(N) )
    (( ${#captures} == 6 ))
)
(
    export SHOT_TEST_FAIL=1
    local before=$PWD
    if shot -t 0 -b firefox -v 320x240 -o "$tmp/failure" example.com >/dev/null 2>&1; then
        exit 1
    fi
    [[ $PWD == "$before" ]]
)
print 'shot tests passed'
