#!/bin/sh
# Serves the built site and asserts both halves work: the PHP root pages keep
# their own design, and /docs + /news are Material styled to match.
#
# Note: no `set -e`. A failing grep is a test result, not a reason to abort the
# run -- an earlier version exited on the first failure and reported nothing.
set -u
cd "$(dirname "$0")/.."

PORT=${PORT:-8901}
failures=0

check() {
  if [ "$2" -eq 0 ]; then echo "PASS  $1"; else echo "FAIL  $1"; failures=$((failures+1)); fi
}

get() { curl -sf "http://127.0.0.1:$PORT$1"; }

# Asserts a URL's body contains a pattern.
has() {
  if get "$2" | grep -q "$3"; then check "$1" 0; else check "$1" 1; fi
}

# Asserts a URL's body does NOT contain a pattern.
lacks() {
  if get "$2" | grep -q "$3"; then check "$1" 1; else check "$1" 0; fi
}

if curl -s -o /dev/null "http://127.0.0.1:$PORT/" 2>/dev/null; then
  echo "error: port $PORT is already in use - a stale preview server would make"
  echo "       these tests pass against the wrong build. Set PORT= to override."
  exit 1
fi

# The router emulates .htaccess so these tests exercise the same extensionless
# URLs Apache serves. Without it the built-in server falls back to index.php for
# any path that does not exist, and every assertion below would pass against the
# home page.
php -S "127.0.0.1:$PORT" -t site tools/preview-router.php >/dev/null 2>&1 &
server=$!
trap 'kill $server 2>/dev/null || true' EXIT
sleep 2

echo "--- extensionless URLs route to the right page ---"
has "/compatibility is the compat page"  /compatibility 'id="compatHeat"'
has "/benchmark is the benchmark page"   /benchmark     'id="benchTable"'
has "/repl is the REPL page"             /repl          'id="replEditor"'
has "/contact is the contact page"       /contact       'name="formtoken"'
has "/download is the download page"     /download      'download-grid'
has "/roadmap is the roadmap page"       /roadmap       'roadmap-page'
has "/about is the about page"           /about         'about-grid'
has "/license is the license page"       /license       'Open source, on a delay'
loc=$(curl -s -o /dev/null -w '%{http_code} %{redirect_url}' "http://127.0.0.1:$PORT/download/beta")
[ "$loc" = "301 http://127.0.0.1:$PORT/download" ]; check "/download/beta redirects to /download" $?
# Falling back to the home page was the original bug; assert it cannot return.
lacks "/compatibility is not the home page" /compatibility 'hero-grid'
code=$(curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1:$PORT/no-such-page")
[ "$code" = "404" ]; check "unknown path 404s" $?

echo "--- root pages use the PeachQ design ---"
for page in "" repl compatibility benchmark contact download roadmap about license; do
  label=${page:-home}
  has "$label has <html>"           "/$page" '<html'
  has "$label has </html>"          "/$page" '</html>'
  has "$label loads styles.css"     "/$page" 'href="css/styles.css"'
  has "$label has PeachQ header"    "/$page" 'class="brand"'
  has "$label links to news"        "/$page" 'href="news/"'
  # Unexecuted PHP would mean template.php leaked through as text.
  lacks "$label has no raw PHP"     "/$page" '<?php'
  # The root pages must NOT pick up Material's chrome.
  lacks "$label is free of Material" "/$page" 'md-header'
  has "$label links to docs"        "/$page" 'href="docs/"'
done

echo "--- root page functionality survives ---"
has "repl keeps its editor"          /repl          'id="replEditor"'
has "repl loads repl.js"             /repl          'src="repl.js"'
has "compatibility keeps heatmap"    /compatibility 'id="compatHeat"'
has "contact keeps its form token"   /contact       'name="formtoken"'
has "repl examples are served"       /examples/example-first-open.q 'a + b'
# Held in data- attributes and fetched from JS, so the href/src checks above
# never see them -- they were absolute and 404'd on the subdirectory copy.
has "repl example paths are relative" /repl 'data-editor-example="examples/'

echo "--- docs and news are Material, themed to match ---"
has "docs has Material chrome"       /docs/ 'md-header'
has "news has Material chrome"       /news/ 'md-header'
has "news index lists posts"      /news/ 'md-post--excerpt'
has "an older post still renders"   /news/2026/07/20-the-peachq-website-is-now-open-source/ 'website is now open source'
has "docs loads PeachQ theming"      /docs/ 'css/extra.css'
# The wordmark must render the Q separately so it can take --peach-strong,
# matching template.php, and link home the way .brand does.
has "news wordmark has a peach Q"    /news/ 'peachq-wordmark__q'
has "docs wordmark has a peach Q"    /docs/ 'peachq-wordmark__q'
has "wordmark links to the site root" /docs/ 'class="md-ellipsis peachq-wordmark" href="\.\./"'
# Docs expose search; the source widget remains replaced by a plain GitHub link.
has "docs header has search"         /docs/ 'data-md-component="search-query"'
lacks "docs header has no source"    /docs/ 'md-header__source'
has "docs footer links to GitHub"    /docs/ 'rel="noreferrer">GitHub'
# The nav is rendered inline in the header, not in a tabs row.
lacks "docs has no tabs row"         /docs/ 'md-tabs'
has "docs nav is inline"             /docs/ 'peachq-nav__link'

echo "--- docs nav mirrors the root nav ---"
# Every entry in template.php's nav must appear in the Material header too, or
# the two halves present different menus.
# Match the nav link itself, not just the URL. An earlier version searched for
# the bare path, which also matched links in the page body -- so four of these
# passed without the nav containing anything at all.
# The hrefs are relative and carry Material's per-page base_url, so from /docs/
# they read "../repl". That is the property under test: a root-relative "/repl"
# here would break the copy installed at timestored.com/peachq.
for target in ../repl ../download ../docs/ ../compatibility ../news/ ../migration ../about; do
  has "docs nav has $target" /docs/ "peachq-nav__link[^\"]*\" href=\"$target\""
done
has "docs nav has GitHub" /docs/ 'peachq-nav__link" href="https://github.com/peachq-org/peachq"'
# The nav must contain exactly the root nav's entries plus GitHub.
count=$(get /docs/ | grep -oc 'class="peachq-nav__link')
[ "$count" = "8" ]; check "docs nav has 8 entries (7 + GitHub), got $count" $?

echo "--- shared light/dark preference ---"
# Material owns the state; the PHP pages follow it. script.js must therefore
# read and write Material's own localStorage entry, and Material's theme code
# must be left untouched.
# The shared script lives at the site root, including on nested API pages.
has "root pages use Material's palette key" /script.js 'document\.currentScript\.src'
has "palette key keeps Material's suffix"   /script.js '"\.__palette"'
has "root pages map slate to dark"          /script.js 'slate'
lacks "no override of Material's palette"   /docs/     'peachq-theme'
# Material computes the storage scope per page depth; all pages must land on
# the same site-root scope or the choice would not persist between them.
for page in /docs/ /news/; do
  has "$page scopes palette to site root" "$page" '__md_scope=new URL("\.\."'
done
# The toggle is icon-only.
lacks "toggle has no Light text" /script.js '☀ Light'
lacks "toggle has no Dark text"  /script.js '◐ Dark'

echo "--- Matomo runs on both halves of the site ---"
# The snippet is duplicated in static/template.php and overrides/main.html, so
# assert every kind of page has it: dropping one half loses half the traffic.
for page in "" repl compatibility benchmark contact download roadmap about /docs/ /news/; do
  case $page in /*) url=$page ;; *) url=/$page ;; esac
  has "${page:-home} loads matomo.js"  "$url" "timestored\.com/mat/"
  has "${page:-home} tracks page view" "$url" "trackPageView"
  # Site 4 is "peachq". Site 1 is TimeStored's own site, and this said 1 for a
  # while -- tracking worked perfectly and filed every visit under TimeStored,
  # so the peachq site read zero. The snippet is duplicated across the two
  # halves, which is exactly how the ids drift apart.
  has "${page:-home} reports to site 4" "$url" "setSiteId', *'4'"
done

echo "--- legacy .html URLs redirect to a clean URL ---"
# The redirect must be a URL path. An earlier version substituted a relative
# path in a per-directory rewrite, and Apache prepended the filesystem path --
# /repl.html sent visitors to /srv/rsync/peachq.org/public_html/repl.
for page in index download repl compatibility roadmap about; do
  location=$(curl -s -o /dev/null -w '%{redirect_url}' "http://127.0.0.1:$PORT/$page.html")
  code=$(curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1:$PORT/$page.html")
  [ "$code" = "301" ]; check "/$page.html is a 301 (got $code)" $?
  case "$location" in
    */"$page") check "/$page.html redirects to $location" 0 ;;
    *) check "/$page.html redirects somewhere wrong: $location" 1 ;;
  esac
done
# Everything above exercises tools/preview-router.php, which emulates .htaccess
# -- it cannot reproduce the Apache behaviour that caused the bug (a relative
# substitution in a per-directory external redirect gets DOCUMENT_ROOT's
# filesystem path prepended). So assert the shape of the rule itself, which is
# the part that has to stay right.
grep -q 'RewriteCond %{REQUEST_URI} \^(\.\*)/(index|download' site/.htaccess
check "the .html rule matches on REQUEST_URI" $?
grep -q 'RewriteRule \^ %1/%2 \[R=301,L\]' site/.htaccess
check "the .html rule substitutes a URL path, not a relative one" $?
if grep -qE 'RewriteRule \^\(index\|download.*\[R=301' site/.htaccess; then
  check "the relative-substitution form is gone" 1
else
  check "the relative-substitution form is gone" 0
fi

# The specific shape of the old bug: a filesystem path in the redirect target.
location=$(curl -s -o /dev/null -w '%{redirect_url}' "http://127.0.0.1:$PORT/repl.html")
case "$location" in
  *srv/*|*public_html*|*/home/*) check "redirect leaks a filesystem path: $location" 1 ;;
  *) check "redirect contains no filesystem path" 0 ;;
esac

echo "--- moved Cookbook articles and examples redirect to Interfaces ---"
for old in docs/cookbook/java-api docs/cookbook/java-api/ docs/cookbook/c-extensions/ \
           docs/cookbook/examples/java-api-server.q docs/cookbook/examples/add.c; do
  new=$(echo "$old" | sed 's#docs/cookbook/#docs/interfaces/#; s#^\(docs/interfaces/[a-z-]*\)/*$#\1/#')
  code=$(curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1:$PORT/$old")
  location=$(curl -s -o /dev/null -w '%{redirect_url}' "http://127.0.0.1:$PORT/$old")
  [ "$code" = "301" ]; check "/$old is a 301 (got $code)" $?
  case "$location" in
    */"$new") check "/$old redirects to $location" 0 ;;
    *) check "/$old redirects somewhere wrong: $location" 1 ;;
  esac
  code=$(curl -sL -o /dev/null -w '%{http_code}' "http://127.0.0.1:$PORT/$old")
  [ "$code" = "200" ]; check "/$old ends in 200 (got $code)" $?
done

echo "--- every page tells search engines peachq.org is the original ---"
# The same build is also served from timestored.com/peachq. Without these the
# mirror competes with this site for its own content. Self-referencing here,
# which is the recommended form and is what lets one rule cover both copies.
for page in "" repl compatibility benchmark contact download roadmap about license; do
  label=${page:-home}
  target="https://peachq.org/$page"
  has "$label points rel=canonical at peachq.org" "/$page" "<link rel=\"canonical\" href=\"$target\">"
done
# Material derives these from site_url; they are the reason it stays absolute.
has "docs points rel=canonical at peachq.org" /docs/ '<link rel="canonical" href="https://peachq.org/docs/">'
has "news points rel=canonical at peachq.org" /news/ '<link rel="canonical" href="https://peachq.org/news/">'
# A 404 is served for whatever was asked for, so it has no canonical URL.
lacks "the error page has no canonical" /no-such-page 'rel="canonical"'

echo "--- header links are root-relative ---"
has  "logo links to /"      /docs/ 'class="md-header__button md-logo"'
lacks "no absolute site URL in docs header" /docs/ 'href="https://peachq.org/"'
lacks "no absolute site URL in news header" /news/ 'href="https://peachq.org/"'
has  "footer about is relative"   /docs/ 'href="\.\./about"'
has  "footer contact is relative" /docs/ 'href="\.\./contact"'

echo "--- release-uploaded data files are referenced correctly ---"
# A PeachQ release uploads JSON into file/, wasm/ and data/, which live only on
# the server. The pages that consume them must still ask for the right paths.
has "download.js fetches latest.json" /download.js '"file/latest.json"'
has "download page loads download.js" /download    'src="download.js"'
has "repl fetches the wasm manifest"  /repl.js     '"wasm/latest/manifest.json"'
has "compatibility loads qdash data"  /compatibility 'src="data/qdash/data.js"'
has "benchmark loads its data"        /benchmark     'src="data/benchmark/data.js"'
# The deploy must never delete those directories.
for dir in file wasm data video; do
  grep -q -- "--exclude $dir/" deploy/pull-peachq.sh
  check "deploy excludes $dir/ from --delete" $?
done

echo "--- download page follows latest.json ---"
# `make q-upload` writes /file/latest.json last, so it is the release source of
# truth. download.php must render from it, or every release needs a repo edit.
#
# tools/dev-fixtures.sh may have left a real latest.json in site/. Move it aside
# so these assertions test the code rather than whatever is currently published.
if [ -e site/file ]; then mv site/file site/.file-testbak; fi
has "download explains missing release metadata" /download 'Release information is unavailable'
lacks "download has no hardcoded release fallback" /download 'peachq-v0.41.0'
mkdir -p site/file
cat > site/file/latest.json <<'JSON'
{
  "version": "v9.9.9",
  "uploaded": "2099-01-02",
  "files": {
    "windows": { "name": "peachq-v9.9.9-windows-x86_64.zip",  "bytes": 1, "sha256": "x" },
    "mac":     { "name": "peachq-v9.9.9-darwin-arm64.tar.gz", "bytes": 1, "sha256": "x" },
    "linux":   { "name": "peachq-v9.9.9-linux-x86_64.tar.gz", "bytes": 1, "sha256": "x" },
    "linux_arm64": { "name": "peachq-v9.9.9-linux-arm64.tar.gz", "bytes": 1, "sha256": "x" }
  }
}
JSON
has "download shows latest.json version"  /download 'v9.9'
has "download shows latest.json date"     /download '2099-01-02'
has "download shows latest.json filename" /download 'peachq-v9.9.9-linux-x86_64.tar.gz'
has "download links the Linux ARM64 build" /download 'href="file/peachq-v9.9.9-linux-arm64.tar.gz"'
has "Linux command downloads the stable alias" /download 'curl -fLO https://peachq.org/download/peachq-linux-x64.tar.gz'
has "Linux command extracts the short filename" /download 'tar -xzf peachq-linux-x64.tar.gz'
has "PowerShell command downloads the stable alias" /download 'Invoke-WebRequest https://peachq.org/download/peachq.zip -OutFile peachq.zip'
lacks "stale hardcoded version is gone"   /download 'peachq-v0.41.0-linux'
rm -rf site/file
if [ -e site/.file-testbak ]; then mv site/.file-testbak site/file; fi

echo "--- every script a root page references resolves ---"
# download.js was missed in the initial port: the page referenced it, it 404'd,
# and the release-driven version override silently stopped working. Nothing
# caught it, because a missing script still renders a perfectly good page.
for page in "" repl compatibility benchmark contact download roadmap about license; do
  for ref in $(get "/$page" | grep -oE 'src="/[^"]+\.js"' | sed 's/src="//;s/"//'); do
    case "$ref" in
      /data/*|/wasm/*|/file/*) continue ;;  # server-only, absent from the build
    esac
    code=$(curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1:$PORT$ref")
    [ "$code" = "200" ]; check "${page:-home} script resolves: $ref" $?
  done
done

echo "--- the benchmark page carries peachq's design, not KX's ---"
# Unlinked until the owner is happy with it: reachable only by typing /benchmark.
linked=$(grep -rlE 'href="(\.\./)*benchmark/?"' site --include='*.php' --include='*.html' | grep -v '^site/benchmark\.php$')
[ -z "$linked" ]; check "no page links to /benchmark${linked:+ (linked from: $linked)}" $?
has "benchmark links the full results"  /benchmark 'href="data/benchmark/full/"'
has "benchmark has an empty state"      /benchmark 'id="benchEmpty"'
has "benchmark has the speedometer"     /benchmark 'id="benchGauge"'
has "benchmark has the MPH trend"       /benchmark 'id="benchTrend"'
has "benchmark credits KX's benchmark"  /benchmark 'href="https://github.com/KxSystems/NYSETAQBenchmarks"'
# The one KX link allowed is the GitHub credit above; any kx.com link, logo,
# tag manager, trademark line or KX brand colour fails here.
for mark in 'kx-logo' 'GTM-' 'KX®' 'kx\.com/' '#FFCB22' '#D5A600' '#2159B2' '#3272D9' '#A8C5F0'; do
  for file in site/benchmark.php site/benchmark.js site/css/styles.css; do
    if grep -qi -- "$mark" "$file"; then check "$file has no $mark" 1; else check "$file has no $mark" 0; fi
  done
done
lacks "rendered benchmark has no kx.com link" /benchmark 'kx\.com/'

echo "--- assets ---"
# Dotfiles are easy to lose in a copy step, and every extensionless URL on the
# site depends on this one surviving into the build output.
[ -f site/.htaccess ]; check "htaccess survives the build" $?
for ref in /css/styles.css /script.js /img/peachq-logo.svg; do
  code=$(curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1:$PORT$ref")
  [ "$code" = "200" ]; check "asset 200: $ref" $?
done

echo "--- thanks replaces the unpublished attribution page ---"
has "thanks page renders" /thanks/ 'id="kx-documentation"'
has "thanks credits the adapted system-command guide" /thanks/ 'System commands in the kdb+ and q documentation'
lacks "system-command guide omits repeated attribution" /docs/basics/syscmds/ 'Adapted from'
has "thanks Markdown is published" /thanks.md '^# Thanks'
for old in /docs/attribution/ /docs/attribution.md; do
  code=$(curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1:$PORT$old")
  [ "$code" = "404" ]; check "old attribution URL removed: $old" $?
done

echo "--- imported documentation serves as HTML and Markdown ---"
has "datatypes renders through Material" /docs/basics/datatypes/ 'class="md-content"'
has "datatypes renders its typewriter block" /docs/basics/datatypes/ '<p><strong>Basic datatypes</strong>'
has "datatypes renders a collapsible infinity note" /docs/basics/datatypes/ '<summary>To infinity and beyond</summary>'
has "datatypes keeps the infinity note body" /docs/basics/datatypes/ 'Floating-point arithmetic follows'
for page in basics/datatypes basics/cmdline basics/implicit-iteration ref/wj ref/cast ref/differ ref/fby ref/uj; do
  has "$page renders collapsible notes" "/docs/$page/" '<details class='
  lacks "$page has no literal details markup" "/docs/$page/" '??? '
done
lacks "imported basics page omits repeated attribution" /docs/basics/datatypes/ 'Thanks and documentation attribution'
has "asc renders through Material"       /docs/ref/asc/             'class="md-content"'
lacks "imported ref page omits repeated attribution" /docs/ref/asc/            'Thanks and documentation attribution'
lacks "PeachQ-authored docs omit import attribution" /docs/         'Thanks and documentation attribution'
has "datatypes Markdown is published"    /docs/basics/datatypes.md  '^# Datatypes'
has "asc Markdown is published"          /docs/ref/asc.md            '^# `asc`, `iasc`, `xasc`'
has "help index includes heading aliases" /docs/help-index.json      '"iasc": {'
location=$(curl -s -o /dev/null -w '%{redirect_url}' "http://127.0.0.1:$PORT/help?q=datatypes")
[ "$location" = "http://127.0.0.1:$PORT/docs/basics/datatypes/" ]; check "help resolves datatypes (got $location)" $?
location=$(curl -s -o /dev/null -w '%{redirect_url}' "http://127.0.0.1:$PORT/help?q=iasc")
[ "$location" = "http://127.0.0.1:$PORT/docs/ref/asc/#iasc" ]; check "help resolves iasc alias (got $location)" $?
location=$(curl -s -o /dev/null -w '%{redirect_url}' --get --data-urlencode 'q=.Q.en' "http://127.0.0.1:$PORT/help")
[ "$location" = "http://127.0.0.1:$PORT/docs/ref/dotq/#en-enumerate-varchar-cols" ]; check "help resolves .Q.en (got $location)" $?
location=$(curl -s -o /dev/null -w '%{redirect_url}' --get --data-urlencode 'q=system-d' "http://127.0.0.1:$PORT/help")
[ "$location" = "http://127.0.0.1:$PORT/docs/basics/syscmds/#d-directory" ]; check "help resolves system-d (got $location)" $?
body=$(curl -s --get --data-urlencode 'q=.h.hu' "http://127.0.0.1:$PORT/help.md")
echo "$body" | grep -q '^## `.h.hu` (URI escape)'; check "help.md returns only the indexed section" $?
echo "$body" | grep -q '^## `.h.hug`'; check "help.md stops before the next peer section" $((! $?))
body=$(curl -s --get --data-urlencode 'q=.Q.en' "http://127.0.0.1:$PORT/help.md")
echo "$body" | grep -q '^\.Q\.en\[dir;table\]'; check "consecutive .Q.en/.Q.ens headings share their body" $?
body=$(curl -s --get --data-urlencode 'q=asc' "http://127.0.0.1:$PORT/help.md")
echo "$body" | grep -q '^## `asc`'; check "page-name lookup selects the matching callable section" $?
echo "$body" | grep -q '^## `iasc`'; check "callable section stops before its sibling" $((! $?))
echo "$body" | sed -n '1p' | grep -q '^## `asc`$'; check "help.md strips source front matter" $?
body=$(curl -s --get --data-urlencode 'q=.Q.fpn' "http://127.0.0.1:$PORT/help.md")
echo "$body" | grep -q '^\.Q\.fpn\[x;y;z\]'; check "empty sibling headings share the following namespace body" $?
echo "$body" | grep -q 'https://code.kx.com/q/kb/named-pipes/#streaming'; check "out-of-scope help links point to their upstream page" $?
echo "$body" | grep -q 'https://peachq.org/docs/ref/dotq/#fs-file-streaming'; check "same-page anchors point to the rendered source page" $?
echo "$body" | grep -q '^> \*\*Tip'; check "help.md converts admonitions to blockquotes" $?
echo "$body" | grep -q '^>$'; check "single-line admonitions add no empty quote tail" $((! $?))
echo "$body" | grep -q '^\[\](.*{#'; check "help.md strips invisible anchor helpers" $((! $?))
body=$(curl -s --get --data-urlencode 'q=maps' "http://127.0.0.1:$PORT/help.md")
echo "$body" | grep -q '^```text$'; check "help.md preserves typewriter layout in a text fence" $?
if grep -qE 'str_(contains|starts_with|ends_with)\(' static/module-help-markdown.php; then
    check "help.md transformer supports the production PHP runtime" 1
else
    check "help.md transformer supports the production PHP runtime" 0
fi
echo "$body" | grep -q '^\[Image: each-both\](https://peachq.org/docs/basics/svg/each-both.svg)$'; check "help.md gives images a terminal-friendly linked label" $?
echo "$body" | grep -q '<div'; check "help.md removes presentation divs" $((! $?))
body=$(curl -s --get --data-urlencode 'q=less-than' "http://127.0.0.1:$PORT/help.md")
echo "$body" | grep -q '\[Greater Than, At Least\](https://peachq.org/docs/ref/greater-than/)'; check "imported relative links point to PeachQ" $?
echo "$body" | grep -q '^<br */*>$'; check "help.md removes standalone br lines" $((! $?))
body=$(curl -s --get --data-urlencode 'q=datatypes' "http://127.0.0.1:$PORT/help.md")
echo "$body" | grep -q '^!!!'; check "admonitions with quoted q literals are converted" $((! $?))
echo "$body" | grep -q '^```text$'; check "datatype tables retain their line layout" $?
has "help.csv has parseable headers" /help.csv '^pagepath,qname,kind'
has "help.csv lists .Q.en" /help.csv 'docs/ref/dotq/#en-enumerate-varchar-cols,.Q.en'
has "help.csv lists qualified .Q.fpn" /help.csv 'docs/ref/dotq/#fpn-pipe-streaming,.Q.fpn'
lacks "help.csv omits bare namespace members" /help.csv 'docs/ref/dotq/#fpn-pipe-streaming,fpn'
has "help.csv strips internal-function arguments" /help.csv 'docs/basics/internal/#21-x-compression-encryption-stats,-21!,internal'
lacks "help.csv omits internal-function arguments" /help.csv 'docs/basics/internal/#21-x-compression-encryption-stats,-21!x'
has "help.csv maps dot to Apply" /help.csv 'docs/ref/apply/,.,glyph'
has "help.csv maps at to Apply At" /help.csv 'docs/ref/apply/#apply-at-index-at,@,glyph'
has "help.csv maps colon to Assign" /help.csv 'docs/ref/assign/,:,glyph'
has "help.csv maps plus to Add" /help.csv 'docs/ref/add/,+,glyph'
has "help.csv maps plus-colon to assignment" /help.csv 'docs/ref/assign/#assign-through-operator,+:,glyph'
has "help.csv indexes iterator glyphs" /help.csv 'docs/ref/maps/#each-left-and-each-right,/:'
has "help.csv indexes qSQL phrases" /help.csv 'docs/basics/qsql/#where-phrase,where,qsql'
has "help.csv indexes datatype names" /help.csv 'docs/basics/datatypes/#temporal,timestamp,datatype'
has "help.csv indexes literal errors" /help.csv "docs/basics/errors/#type,'type,error"
has "help.csv preserves 0N case" /help.csv 'docs/basics/datatypes/#infinities,0N,datatype'
has "help.csv preserves 0n case" /help.csv 'docs/basics/datatypes/#infinities,0n,datatype'
location=$(curl -s -o /dev/null -w '%{redirect_url}' --get --data-urlencode 'q=docs/ref/dotq/#en-enumerate-varchar-cols' "http://127.0.0.1:$PORT/help")
[ "$location" = "http://127.0.0.1:$PORT/docs/ref/dotq/#en-enumerate-varchar-cols" ]; check "CSV pagepath is accepted as q (got $location)" $?
code=$(curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1:$PORT/help?q=not-a-topic")
[ "$code" = "404" ]; check "unknown help topic 404s (got $code)" $?
result=$(curl -s -o /dev/null -w '%{http_code} %{content_type} %{size_download}' "http://127.0.0.1:$PORT/help.md?q=not-a-topic")
[ "$result" = "404 text/markdown; charset=UTF-8 0" ]; check "unknown help.md topic is an empty Markdown 404 (got $result)" $?
for ref in $(get /docs/ | grep -oE 'href="[^"]*\.css"' | sed 's/href="//;s/"//' | grep -v '^http'); do
  code=$(curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1:$PORT/docs/$ref")
  [ "$code" = "200" ]; check "docs css resolves: $ref" $?
done

echo "--- PeachQ documentation ---"
has "library API nav links directly to generated docs" /docs/ 'href="../docs/api/"'
lacks "library API nav stays in the same tab" /docs/ 'href="../docs/api/"[^>]*target="_blank"'
has "library API uses the site header" /docs/api/ 'class="nav"'
has "library API uses the site footer" /docs/api/ 'aria-label="Footer"'
has "library API uses the shared theme script" /docs/api/ 'src="../../script.js"'
has "library API offers mobile navigation" /docs/api/ 'data-api-menu'
has "regexp API examples preload the REPL" /docs/api/regexp.q.html 'href=.*../../repl?code='
has "CSV examples offer clipboard copying" /docs/api/csv.q.html 'data-copy-example'
lacks "CSV examples do not link to the REPL" /docs/api/csv.q.html 'href=.*../../repl?code='
lacks "library API has no load-the-library notice" /docs/api/ 'load-standard-library'
lacks "library pages omit generation report links" /docs/api/csv.q.html 'peachq-api-reports'
lacks "API examples do not claim checker verification" /docs/api/csv.q.html 'autorun=1'
has "generated API index is published" /docs/api/ 'Library API'
has "DuckDB API contains function documentation" /docs/api/duckdb.q.html '.duckdb.exec'
has "CSV API is also published" /docs/api/csv.q.html '.csv.read'
has "regular expression API is also published" /docs/api/regexp.q.html '.regexp'
for report in lint.html lint.csv metrics.html metrics.csv; do
  has "API links to generation report: $report" /docs/api/ "href=\"$report\""
  code=$(curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1:$PORT/docs/api/$report")
  [ "$code" = "200" ]; check "generation report is published: $report" $?
done
[ ! -e site/docs/api/man.q ]; check "generated man.q is not published" $?
has "generated API links back to docs" /docs/api/duckdb.q.html 'href="../"'
has "generated API records source provenance" /docs/api/source.json '"repository"\|"source_type"'
has "PeachQ guides are published" /docs/peachq/csv/ 'Reading CSV'
has "REPL guide explains table display" /docs/peachq/repl/ 'Reading tables'
has "docs examples preload the REPL" /docs/peachq/getting-started/ 'repl?code='
has "source Markdown retains example title" /docs/peachq/getting-started.md 'peachq: title="Calculating with lists"'
lacks "unverified getting-started examples do not execute automatically" /docs/peachq/getting-started/ 'autorun=1'
has "unmarked reference examples have play controls" /docs/ref/asc/ 'peachq-repl-link'
has "new help alias serves PeachQ Markdown" '/help.md?q=.csv.read' 'Reading CSV'
has "PeachQ help links stay on PeachQ" '/help.md?q=.csv.read' 'https://peachq.org/docs/peachq/loading/'
lacks "roadmap is absent from docs header" /docs/ 'peachq-nav__link[^\"]*\" href="../roadmap"'
lacks "contact is absent from docs header" /docs/ 'peachq-nav__link[^\"]*\" href="../contact"'
has "roadmap remains in the footer" /docs/ 'href="../roadmap"'

echo ""
[ "$failures" -eq 0 ] && echo "All passed" || echo "$failures failed"
exit "$failures"
