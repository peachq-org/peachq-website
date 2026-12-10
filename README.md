# peachq-website

This repository generates the public [peachq.org](https://peachq.org) website.

PeachQ itself — the open source implementation of q — lives at
[peachq-org/peachq](https://github.com/peachq-org/peachq).

## How the site is put together

Three different things make up peachq.org:

| Part | What it is | Where it lives |
|---|---|---|
| **Markdown** | [/docs](https://peachq.org/docs/) and [/news](https://peachq.org/news/), built with [Material for MkDocs](https://squidfunk.github.io/mkdocs-material/) | `content/` in this repo |
| **PHP / HTML** | The pages at the site root — landing page, download, roadmap, about, REPL, compatibility and contact | `static/` in this repo |
| **Uploaded JSON** | Release metadata, conformance stats, benchmark results and the WebAssembly runtime | Not in this repo — pushed straight to the server by `make q-upload` when PeachQ is released, and by the benchmark fork's `tools/publish.sh` |

The third part is why the download page always shows the current version and the
compatibility chart always shows current numbers without anyone editing this
repo: a release writes `/file/latest.json`, `/data/qdash/` and `/wasm/latest/`,
and the pages read them. Deploys never touch those paths.

`overrides/` holds Material theme customisations so the docs match the main
site, and `tools/` holds the build and local preview scripts.

## Contributing

**Markdown pull requests are what we are looking for.** Documentation, guides,
worked q examples, migration notes from kdb+ and news posts all live in
`content/` and need nothing but Markdown — no PHP, no Node, no build step. Use
the edit icon at the top of any docs or news page to open a PR in the browser.

We are particularly looking for **tutorial writers, documentation writers, and
people writing articles about using PeachQ**. If you have taught q to anyone, or
worked something out the hard way, that is exactly the material this site needs.

- **Tutorials** — take someone from nothing to doing something useful
- **Documentation** — how a feature actually behaves, with examples
- **Articles** on using PeachQ for real work: analysis, time series, tooling, whatever you built
- **Worked examples** in q, ideally ones that run in the [browser REPL](https://peachq.org/repl)
- **Migration notes** for people arriving from kdb+, particularly where PeachQ differs
- **Gotchas** you hit — the hardest pages to write and the most useful to read

You do not need to be an expert. A page written by someone who just learned
something is often clearer than one written by someone who has known it for
years.

Fixes to the PHP pages are welcome too, they are just a smaller part of the job.

**See [CONTRIBUTING.md](CONTRIBUTING.md)** for the full guide: running the site
locally, adding a news post or documentation page, and how the parts fit
together.

```bash
git clone https://github.com/peachq-org/peachq-website
cd peachq-website
pip install -r requirements.txt
mkdocs serve
```

## How it deploys

Merges to `main` are built by GitHub Actions and published to the `built`
branch. The web server pulls that branch on a schedule — no credentials are
stored here, and nothing pushes to the server from CI.

The server runs its own installed copy of `deploy/pull-peachq.sh` from cron.
Editing the script here does not change the server: copy the new version to
the server as well, before the first deploy that depends on it.

## Licence

This repository — the website content, pages, styles and build scripts — is
licensed **[CC BY 4.0](LICENSE)**, the same licence as the
[kdb+ documentation](https://github.com/KxSystems/docs). Reuse and adapt it
freely, with attribution. Third-party assets retain their individual terms and
credits listed in [Thanks](content/thanks.md#kx-documentation) and the
[image source record](content/docs/img/source.json), including the matrix
multiplication diagram under CC BY-SA 3.0. The bundled asciinema-player uses
the [Apache 2.0 licence](content/recordings/player/LICENSE).

By opening a pull request you agree your contribution is published under that
licence.

PeachQ itself — the [implementation](https://github.com/peachq-org/peachq) — is
licensed under the Business Source License 1.1 from version 0.94, and each
version becomes MIT two years after its release; earlier versions are MIT. See
[peachq.org/license](https://peachq.org/license). That is a separate repository
with separate terms.

"kdb+", "q" and "Kx" are trademarks of their respective owners; nothing here
grants any right to those marks.
