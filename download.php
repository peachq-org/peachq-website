<?php
include 'template.php';
peachq_page_start('Download PeachQ', 'Download PeachQ for Windows, macOS and Linux, or try it in the browser.', 'download');
// `make q-upload` writes /file/latest.json last, once every binary is in place,
// which makes it the release source of truth. Reading it here means a release
// updates this page with no repo change, and the correct version is in the
// server-rendered HTML rather than only appearing once download.js runs.
// Missing metadata must not present an old release as current.
$release = '';
$releaseDisplay = '';
$uploaded = '';
$files = array_fill_keys(['windows', 'mac', 'linux', 'windows_duckdb',
                         'macos_duckdb', 'linux_glibc_duckdb', 'linux_arm64', 'linux_glibc',
                         'linux_arm64_glibc', 'linux_arm64_glibc_duckdb'], '');
$releasesUrl = 'https://github.com/peachq-org/peachq/releases';

$latestPath = __DIR__ . '/file/latest.json';
if (is_readable($latestPath)) {
    $latest = json_decode((string)file_get_contents($latestPath), true);
    if (is_array($latest)) {
        if (!empty($latest['version']) && is_string($latest['version'])) {
            $release = $latest['version'];
            // Display the short version while retaining the manifest's release tag.
            $releaseDisplay = preg_replace('/^(v\d+\.\d+)\.\d+$/', '$1', $release) ?? $release;
        }
        if (!empty($latest['uploaded']) && is_string($latest['uploaded'])) {
            $uploaded = $latest['uploaded'];
        }
        foreach (array_keys($files) as $platform) {
            $name = $latest['files'][$platform]['name'] ?? null;
            if (is_string($name) && $name !== '') {
                $files[$platform] = $name;
            }
        }
    }
}
$commands = [
    'linux' => "curl -fLO https://peachq.org/download/peachq-linux-x64.tar.gz\nmkdir -p peachq\ntar -xzf peachq-linux-x64.tar.gz -C peachq\ncd peachq\n./q",
    'mac' => "curl -fLO https://peachq.org/download/peachq-mac-arm64.tar.gz\nmkdir -p peachq\ntar -xzf peachq-mac-arm64.tar.gz -C peachq\ncd peachq\n./q",
    'windows' => "Invoke-WebRequest https://peachq.org/download/peachq.zip -OutFile peachq.zip\nExpand-Archive peachq.zip -DestinationPath peachq\ncd peachq\n.\\q.exe",
];
?>
<main><section class="page-hero"><div class="container"><span class="tag">Downloads</span><h1>Download Peach<span class="peach">Q</span>.</h1><p>Native packages for the current release, plus the browser REPL for a no-install first look.</p><p class="release-meta" data-release-summary<?= $release === '' ? ' hidden' : '' ?>>Current release <strong data-release-version><?= htmlspecialchars($releaseDisplay, ENT_QUOTES, 'UTF-8') ?></strong> uploaded <time data-release-uploaded datetime="<?= htmlspecialchars($uploaded, ENT_QUOTES, 'UTF-8') ?>"><?= htmlspecialchars($uploaded, ENT_QUOTES, 'UTF-8') ?></time>.</p><p data-release-unavailable<?= $release !== '' ? ' hidden' : '' ?>>Release information is unavailable. See <a href="<?= $releasesUrl ?>">published releases</a>.</p></div></section>
<section class="section"><div class="container">
<div class="download-grid" data-platform-downloads>
<div class="card download-card" data-platform-card="windows"><div class="os">⊞</div><span class="tag">Windows x64</span><h3>Windows</h3><p>Standalone archive for 64-bit Windows.</p><div class="file-name" data-release-file="windows"><?= htmlspecialchars($files['windows'], ENT_QUOTES, 'UTF-8') ?></div><div class="file-meta" data-release-meta="windows" hidden></div><div class="actions"><a class="button peach-button" data-release-link="windows" href="<?= $files['windows'] !== '' ? 'file/' . rawurlencode($files['windows']) : $releasesUrl ?>">Download Windows</a></div>
<p class="download-alternative" data-release-optional="windows_duckdb"<?= $files['windows_duckdb'] === '' ? ' hidden' : '' ?>><small><a data-release-link="windows_duckdb" href="<?= $files['windows_duckdb'] !== '' ? 'file/' . rawurlencode($files['windows_duckdb']) : $releasesUrl ?>">Download with DuckDB</a></small></p></div>
<div class="card download-card" data-platform-card="mac"><div class="os">◉</div><span class="tag">macOS arm64</span><h3>macOS</h3><p>Apple silicon archive with the PeachQ command-line binary.</p><div class="file-name" data-release-file="mac"><?= htmlspecialchars($files['mac'], ENT_QUOTES, 'UTF-8') ?></div><div class="file-meta" data-release-meta="mac" hidden></div><div class="actions"><a class="button peach-button" data-release-link="mac" href="<?= $files['mac'] !== '' ? 'file/' . rawurlencode($files['mac']) : $releasesUrl ?>">Download macOS</a></div>
<p class="download-alternative" data-release-optional="macos_duckdb"<?= $files['macos_duckdb'] === '' ? ' hidden' : '' ?>><small><a data-release-link="macos_duckdb" href="<?= $files['macos_duckdb'] !== '' ? 'file/' . rawurlencode($files['macos_duckdb']) : $releasesUrl ?>">Download with DuckDB</a></small></p></div>
<div class="card download-card" data-platform-card="linux"><div class="os">🐧</div><span class="tag">Linux x86_64</span><h3>Linux</h3><p>Portable x86_64 tarball for current Linux distributions.</p><div class="file-name" data-release-file="linux"><?= htmlspecialchars($files['linux'], ENT_QUOTES, 'UTF-8') ?></div><div class="file-meta" data-release-meta="linux" hidden></div><div class="actions"><a class="button peach-button" data-release-link="linux" href="<?= $files['linux'] !== '' ? 'file/' . rawurlencode($files['linux']) : $releasesUrl ?>">Download Linux</a></div>
<p class="download-alternative" data-release-optional="linux_arm64"<?= $files['linux_arm64'] === '' ? ' hidden' : '' ?>><small><a data-release-link="linux_arm64" href="<?= $files['linux_arm64'] !== '' ? 'file/' . rawurlencode($files['linux_arm64']) : $releasesUrl ?>">Download for ARM64</a></small></p>
<p class="download-alternative" data-release-optional="linux_glibc"<?= $files['linux_glibc'] === '' ? ' hidden' : '' ?>><small><a data-release-link="linux_glibc" href="<?= $files['linux_glibc'] !== '' ? 'file/' . rawurlencode($files['linux_glibc']) : $releasesUrl ?>">Download glibc build</a></small></p>
<p class="download-alternative" data-release-optional="linux_arm64_glibc"<?= $files['linux_arm64_glibc'] === '' ? ' hidden' : '' ?>><small><a data-release-link="linux_arm64_glibc" href="<?= $files['linux_arm64_glibc'] !== '' ? 'file/' . rawurlencode($files['linux_arm64_glibc']) : $releasesUrl ?>">Download glibc build for ARM64</a></small></p>
<p class="download-alternative" data-release-optional="linux_glibc_duckdb"<?= $files['linux_glibc_duckdb'] === '' ? ' hidden' : '' ?>><small><a data-release-link="linux_glibc_duckdb" href="<?= $files['linux_glibc_duckdb'] !== '' ? 'file/' . rawurlencode($files['linux_glibc_duckdb']) : $releasesUrl ?>">Download with DuckDB (glibc)</a></small></p>
<p class="download-alternative" data-release-optional="linux_arm64_glibc_duckdb"<?= $files['linux_arm64_glibc_duckdb'] === '' ? ' hidden' : '' ?>><small><a data-release-link="linux_arm64_glibc_duckdb" href="<?= $files['linux_arm64_glibc_duckdb'] !== '' ? 'file/' . rawurlencode($files['linux_arm64_glibc_duckdb']) : $releasesUrl ?>">Download with DuckDB (glibc, ARM64)</a></small></p></div>
<div class="card download-card download-card-secondary"><div class="os">🌐</div><span class="tag">Browser</span><h3>Browser REPL</h3><p>No install. Useful for a quick compatibility check before downloading.</p><div class="actions"><a class="button" href="repl">Launch REPL</a></div></div>
<div class="card download-card download-card-secondary"><div class="os">⌘</div><span class="tag">Developers</span><h3>Build from source</h3><p>Follow development, inspect the implementation and contribute fixes.</p><div class="actions"><a class="button" href="https://github.com/peachq-org/peachq">Open GitHub ↗</a></div></div>
<!--
<div class="card download-card"><div class="os">📦</div><span class="tag">Roadmap</span><h3>Containers</h3><p>Small reproducible images for CI, services and hosted workloads.</p><div class="actions"><a class="button" href="roadmap">See roadmap</a></div></div>
-->
</div>
<div class="download-cli" data-platform-instructions>
<div class="platform-instructions">
<h2>Linux / bash</h2>
<pre><code data-release-command="linux"><?= htmlspecialchars($commands['linux'], ENT_QUOTES, 'UTF-8') ?></code></pre>
</div>
<div class="platform-instructions">
<h2>macOS command line</h2>
<pre><code data-release-command="mac"><?= htmlspecialchars($commands['mac'], ENT_QUOTES, 'UTF-8') ?></code></pre>
</div>
<div class="platform-instructions">
<h2>Windows PowerShell</h2>
<pre><code data-release-command="windows"><?= htmlspecialchars($commands['windows'], ENT_QUOTES, 'UTF-8') ?></code></pre>
</div>
</div>
<div class="changelog">
<h2>Release notes</h2>
<p>See <a data-release-notes href="<?= $release !== '' ? $releasesUrl . '/tag/' . rawurlencode($release) : $releasesUrl ?>">notes for the current release</a> and <a href="<?= $releasesUrl ?>">all releases</a> for changes and earlier versions.</p>
<p class="rm-note">Open-source edition: PeachQ v0.92.20261125 is MIT licensed. <a href="https://github.com/peachq-org/peachq/releases/tag/v0.92.20261125">Download it from GitHub</a>. Every later version becomes MIT two years after its release; see <a href="license">license</a>.</p>
</div>
</div></section></main>
<?php peachq_page_end(['download.js']); ?>
