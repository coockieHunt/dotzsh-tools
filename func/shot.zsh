shot() {
    emulate -L zsh

    local usage="Usage: shot [-t seconds] [-f] [-s | -o directory] [-b browser] [-v widthxheight] <url>
  -t N   wait before capture (default: 5)
  -f     scroll through the whole page first (loads lazy content)
  -s     save to /mnt/users/$USER/Pictures/playwright/<url>
  -o DIR save to DIR instead of the default directory
  -b NAME browser: chromium, firefox, or all (default: all)
  -v WxH capture only this viewport (default: 375x667, 768x1024, 1920x1080)
  -h     show this help"

    local -i delay=5 save=0 scroll=0 rc=0
    local opt OPTARG output='' browser=all viewport=''
    local -i OPTIND=1

    while getopts ':t:fso:b:v:h' opt; do
        case $opt in
            t) [[ $OPTARG == <-> && ${#OPTARG} -le 7 ]] &&
                   (( 10#$OPTARG <= 2147483 )) || {
                   print -u2 -- "shot: -t expects a whole number between 0 and 2147483"
                   return 1
               }
               delay=$(( 10#$OPTARG )) ;;
            f) scroll=1 ;;
            s) save=1 ;;
            o) [[ -n $OPTARG ]] || { print -u2 -- "shot: -o requires a non-empty directory"; return 1 }
               output=$OPTARG ;;
            b) browser=$OPTARG ;;
            v) [[ -n $OPTARG ]] || { print -u2 -- "shot: -v requires a viewport"; return 1 }
               viewport=$OPTARG ;;
            h) echo $usage; return 0 ;;
            :) print -u2 -- "shot: -$OPTARG requires an argument"; return 1 ;;
            \?) print -u2 -- "shot: unknown option -$OPTARG"; print -u2 -- "$usage"; return 1 ;;
        esac
    done
    shift $(( OPTIND - 1 ))

    (( $# == 1 )) || { print -u2 -- "$usage"; return 1 }
    [[ $browser == (all|chromium|firefox) ]] || {
        print -u2 -- "shot: -b must be chromium, firefox, or all"
        return 1
    }
    if [[ -n $viewport ]]; then
        [[ $viewport =~ '^([0-9]{1,5})x([0-9]{1,5})$' ]] &&
            (( 10#${match[1]} >= 1 && 10#${match[1]} <= 16384 &&
               10#${match[2]} >= 1 && 10#${match[2]} <= 16384 )) || {
            print -u2 -- "shot: -v expects WIDTHxHEIGHT (each between 1 and 16384)"
            return 1
        }
    fi
    (( ! save )) || [[ -z $output ]] || {
        print -u2 -- "shot: -s and -o cannot be combined"
        return 1
    }

    local url=$1
    [[ $url == *://* ]] || url="https://$url"
    command -v node >/dev/null || { print -u2 -- "shot: node is required"; return 1 }
    command node -e '
        try {
            const url = new URL(process.argv[1]);
            if (!["http:", "https:"].includes(url.protocol)) throw new Error();
        } catch {
            console.error("shot: URL must be a valid HTTP or HTTPS URL");
            process.exitCode = 1;
        }
    ' "$url" || return 1

    local site=${url#*://}
    site=${site%/}
    site=${site//[^A-Za-z0-9._-]/_}
    [[ -n $site && $site != . && $site != .. ]] || {
        print -u2 -- "shot: URL cannot be used as a directory name"
        return 1
    }

    local dir=/tmp/playwright/$site
    (( save )) && dir=/mnt/users/$USER/Pictures/playwright/$site
    [[ -n $output ]] && dir=$output
    mkdir -p -- "$dir" || return 1

    local lib=${XDG_DATA_HOME:-$HOME/.local/share}/shot
    if [[ ! -f $lib/.ready || ! -f $lib/node_modules/playwright/package.json ]]; then
        command -v npm >/dev/null || { print -u2 -- "shot: npm is required"; return 1 }
        rm -f -- "$lib/.ready" || return 1
        echo "First run: installing Playwright..."
        npm install --prefix "$lib" playwright \
            && "$lib/node_modules/.bin/playwright" install chromium firefox \
            && touch "$lib/.ready" || return 1
    fi

    NODE_PATH=$lib/node_modules node - "$url" "$dir" "$delay" "$scroll" "$browser" "$viewport" <<'JS'
const playwright = require('playwright');
const [url, dir, delay, scroll, selectedBrowser, viewport] = process.argv.slice(2);
const sizes = viewport
  ? [viewport.split('x').map(Number)]
  : [[375, 667], [768, 1024], [1920, 1080]];
const browsers = selectedBrowser === 'all' ? ['chromium', 'firefox'] : [selectedBrowser];

async function scrollPage(page) {
  // capped at 100 steps so infinite-scroll pages still finish
  for (let i = 0; i < 100; i++) {
    const done = await page.evaluate(() => {
      window.scrollBy({ top: window.innerHeight, behavior: 'instant' });
      return window.scrollY + window.innerHeight >= document.documentElement.scrollHeight - 2;
    });
    await page.waitForTimeout(250);
    if (done) break;
  }
  await page.evaluate(() => window.scrollTo({ top: 0, behavior: 'instant' }));
}

(async () => {
  let failed = 0;
  for (const name of browsers) {
    for (const [width, height] of sizes) {
      const label = `${name}-${width}x${height}`;
      let browser;
      try {
        console.log(label);
        browser = await playwright[name].launch();
        const page = await browser.newPage({ viewport: { width, height } });
        await page.goto(url);
        if (scroll === '1') await scrollPage(page);
        await page.waitForTimeout(Number(delay) * 1000);
        await page.screenshot({ path: `${dir}/${label}.png`, fullPage: true, animations: 'disabled' });
      } catch (err) {
        failed++;
        console.error(`${label} failed: ${err.message}`);
      } finally {
        if (browser) {
          try {
            await browser.close();
          } catch (err) {
            failed++;
            console.error(`${label} cleanup failed: ${err.message}`);
          }
        }
      }
    }
  }
  if (failed) console.error(`${failed} capture(s) failed`);
  process.exitCode = failed ? 1 : 0;
})();
JS
    rc=$?

    (( rc == 0 )) || return $rc
    echo "Folder: $dir"
    cd -- "$dir"
}

if (( $+functions[compdef] )); then
    compdef '_arguments "-t[wait in seconds]:seconds:" "-f[scroll the whole page]" "-s[save to Pictures]" "-o[output directory]:directory:_directories" "-b[browser]:browser:(all chromium firefox)" "-v[viewport widthxheight]:viewport:" "-h[help]" "1:url:_urls"' shot
fi
