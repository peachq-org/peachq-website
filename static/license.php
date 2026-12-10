<?php
include 'template.php';
peachq_page_start('PeachQ license', 'PeachQ is licensed under the Business Source License 1.1: free for non-production use and personal production use, and MIT open source two years after each release.', 'license');
$mitRelease = 'https://github.com/peachq-org/peachq/releases/tag/v0.92.20261125';
?>
<main><section class="page-hero"><div class="container"><span class="tag">License</span><h1>Open source, on a delay.</h1><p>PeachQ 0.94 and later use the Business Source License 1.1 (BSL). Every version becomes MIT open source two years after it is published, so all PeachQ code ends up under MIT.</p><p class="release-meta">Latest MIT release: <strong>v0.92.20261125</strong>. <a href="<?= $mitRelease ?>">Download it from GitHub</a>.</p></div></section>
<section class="section"><div class="container">
<div class="grid-3">
  <div class="card"><h3>Free for everyone, outside production</h3><p>Anyone may copy, modify and redistribute PeachQ, and use it for anything other than production. Development, testing, CI and evaluation are not production use.</p></div>
  <div class="card"><h3>Free for personal production use</h3><p>The license's Additional Use Grant reads: "You may make production use of the Licensed Work if you are an individual using it for your own personal purposes, and not on behalf of or for the benefit of any company, organisation, government body or other legal entity."</p></div>
  <div class="card"><h3>Commercial license for company production</h3><p>Production use by or for a company or other organisation needs a commercial license from TimeStored Ltd.</p><div class="actions"><a class="button peach-button" href="contact">Contact TimeStored</a></div></div>
</div>

<div class="changelog">
<h2>Production or not?</h2>
<p>Examples of use that needs no commercial license:</p>
<ul>
  <li>Running your firm's q test suite on PeachQ in CI.</li>
  <li>Evaluating PeachQ against a copy of a kdb+ database.</li>
  <li>Developing and debugging q code on a laptop.</li>
  <li>Analysing your own data for a personal project.</li>
</ul>
<p>Examples of production use by a company, which needs a commercial license:</p>
<ul>
  <li>A tickerplant, RDB or HDB serving a firm's users or systems.</li>
  <li>A gateway or report that a business relies on.</li>
  <li>A service run for a client.</li>
</ul>
</div>

<div class="changelog">
<h2>When each version becomes MIT</h2>
<p>The license's Change Date is two years from the date a version is published. From that date the version is available under the MIT license.</p>
<div class="compat-table-wrap"><table class="compat-table"><thead><tr><th>Version</th><th>License today</th><th>MIT from</th></tr></thead><tbody>
<tr><td>Before 0.94</td><td>MIT</td><td>Already MIT</td></tr>
<tr><td>0.94 and later</td><td>BSL 1.1</td><td>Two years after each version's release date</td></tr>
</tbody></table></div>
</div>

<div class="changelog">
<h2>Full text</h2>
<p>Read <a href="https://github.com/peachq-org/peachq/blob/main/LICENSE">PeachQ's LICENSE</a> for the parameters that apply to PeachQ, and the <a href="https://mariadb.com/bsl11/">Business Source License 1.1</a> for the full terms. This page is a summary; the LICENSE file is what applies.</p>
</div>
</div></section></main>
<?php peachq_page_end(); ?>
