# Marrow

Marrow is a fast, native static site generator written in [Blood](https://blood-lang.org). It compiles to a single binary with no JavaScript runtime requirement, renders Markdown, syntax highlighting, Mermaid diagrams, LaTeX math, templates, feeds, search indexes, and responsive images natively, and supports incremental builds and SSE live reload.

## Highlights

- **Single native binary** — built in Blood (`0.3.1`), with zero Node.js/Python runtime dependencies.
- **Faster than Hugo and Zola** across cold, rich-content, and incremental builds with low peak memory usage.
- **Batteries-included Markdown** — GFM, native syntax highlighting (with line highlighting, line numbers, and titles), Mermaid SVG diagrams, LaTeX math to SVG, GitHub/Obsidian callouts, footnotes, excerpts, auto-TOC, reading time, and shortcodes.
- **Expressive templates** — `{{ expr }}`, raw `{{{ expr }}}`, conditionals, loops, variables, partials, layout inheritance (`#block`/`#override`/`#fill`), `#expect` assertions, i18n, and 35+ filters.
- **Asset & media pipeline** — CSS/JS bundling, fingerprinted assets, inline assets, responsive `<picture>` images (`webp` / original + LQIP placeholders), dynamic OG images, SEO meta tags, RSS/Atom/JSON feeds, sitemaps, `robots.txt`, client-side search index, and `.gz`/`.zst` pre-compression.
- **Developer-friendly CLI** — starter templates (`minimal`, `blog`, `docs`), leaf page bundles, `publish`/`unpublish`, route inspection, link/fragment checking (internal & external), live-reload dev server, production preview server, upward `marrow.toml` discovery, `--json` output, colorized TTY output (`NO_COLOR`-aware), and shell completions.

## Benchmarks

Measured on Apple Silicon (`blood build --release --opt 3 --lto full`, 2 warmups + 9 runs, median wall clock and peak RSS via `/usr/bin/time -l`) against Zola `0.23.6` and Hugo `0.172.3`:

| Benchmark | Marrow | Zola `0.23.6` | Hugo `0.172.3` | Marrow Peak RSS |
| --- | --- | --- | --- | --- |
| **100 Posts (cold)** | **13.0 ms** (7,706 p/s) | 22.1 ms | 57.9 ms | **8.6 MB** (vs 18.9 / 72.1 MB) |
| **500 Posts (cold)** | **34.9 ms** (14,309 p/s) | 48.2 ms | 92.5 ms | **10.8 MB** (vs 27.0 / 83.5 MB) |
| **1,000 Posts (cold)** | **65.2 ms** (15,341 p/s) | 87.8 ms | 140.8 ms | **13.2 MB** (vs 36.2 / 97.2 MB) |
| **2,500 Posts (cold)** | **191.3 ms** (13,068 p/s) | 222.8 ms | 313.9 ms | **24.3 MB** (vs 60.8 / 138.6 MB) |
| **Rich Blog 500 (cold)**\* | **51.7 ms** (9,669 p/s) | 66.3 ms | 150.6 ms | **27.7 MB** (vs 28.9 / 189.8 MB) |
| **Incremental 1,000 (1 edit)** | **18.0 ms** | — | 118.7 ms | **14.8 MB** (vs 98.2 MB) |

\* Rich Blog 500 includes 2 syntax-highlighted code blocks per post, 20 tags, and RSS feed generation.

## Installation

Install the latest prebuilt binary (adds `~/.marrow/bin` to your `PATH` and enables completions for `zsh`, `bash`, or `fish`):

```sh
curl -fsSL https://raw.githubusercontent.com/xchrisbailey/marrow/main/install.sh | sh
```

If installing from a private repository, pass `GITHUB_TOKEN` (or `GH_TOKEN`). Supported environment variables and flags:

| Variable / Flag | Default | Description |
| --- | --- | --- |
| `MARROW_VERSION` / `--version` | `latest` | Pin a specific release tag (e.g. `v0.3.0`) |
| `MARROW_HOME` | `~/.marrow` | Base install directory (completions stored under `$MARROW_HOME/completions`) |
| `MARROW_INSTALL_DIR` / `--dir` | `$MARROW_HOME/bin` | Binary install directory |
| `MARROW_SHELL` / `--shell` | `$SHELL` | Override detected shell (`zsh`, `bash`, `fish`, `sh`) |
| `MARROW_NO_MODIFY_PATH` / `--no-modify-path` | `0` | Skip editing shell rc files for `PATH` |
| `MARROW_NO_COMPLETIONS` / `--no-completions` | `0` | Skip installing shell completions |
| `GITHUB_TOKEN` / `GH_TOKEN` | — | Auth token for private GitHub Releases |

## Building from Source

Requires the Blood toolchain (`blood`). From the repository root:

```sh
blood build --release --opt 3 --lto full -o marrow
```

Place `./marrow` somewhere on your `PATH` (for example `/usr/local/bin/marrow`).

### Shell Completions

Marrow generates completions for `bash`, `zsh`, and `fish`:

```sh
# zsh
marrow completions zsh > "${fpath[1]}/_marrow"

# bash
marrow completions bash > /etc/bash_completion.d/marrow

# fish
marrow completions fish > ~/.config/fish/completions/marrow.fish
```

## Quick Start

```sh
# Scaffold a new blog site and initialize git
marrow init my-site --template blog --git
cd my-site

# Start the live-reload dev server and open it in your browser
marrow dev --open

# Create a draft post (add --bundle for posts/hello-world/index.md, --edit to open in $VISUAL/$EDITOR)
marrow new posts/hello-world --tags "blood,ssg"

# Flip draft: false and set date to today (UTC)
marrow publish posts/hello-world --bump-date

# Build with minification and strict link checking
marrow build --minify --strict --stats

# Preview the production output locally (default port 4173)
marrow preview --open
```

## Project Layout

A Marrow project is anchored by `marrow.toml`. When `--root` / `-r` is omitted, Marrow searches upward from the current working directory to find `marrow.toml`, so CLI commands work from any subdirectory.

```text
my-site/
├── marrow.toml         # Site and build configuration
├── content/            # Markdown (.md) and template (.hbs) pages and page bundles
├── layouts/            # Outer HTML shell (html.hbs) and section/single/list layouts
├── partials/           # Reusable template snippets included via {{#partial src="..."}}
├── archetypes/         # Frontmatter/content templates used by `marrow new`
├── data/               # JSON/TOML/YAML data exposed globally as $data
├── assets/             # Processed CSS, JS, images, and inline assets
├── static/             # Copied verbatim into the output directory
├── public/             # Generated site output (configurable via build.out_dir)
└── .marrow/            # Incremental build cache and external link check cache
```

## CLI Reference

All commands that accept `--root` / `-r` automatically discover `marrow.toml` upward if omitted. Output uses ANSI color when attached to a TTY and honors `NO_COLOR`.

### `marrow init [dir]`

Scaffold a starter Marrow project. Refuses to write into a non-empty directory unless `--force` is passed (hidden dotfiles are ignored).

| Flag | Default | Description |
| --- | --- | --- |
| `--template` | `minimal` | Starter template: `minimal`, `blog`, or `docs` |
| `-t, --title` | Directory name | Site title (defaults to humanized directory name) |
| `--git` | `false` | Initialize a git repository in the new project |
| `--force` | `false` | Allow writing into a non-empty directory |

### `marrow new <target>`

Create a new content file from an archetype in `archetypes/` (for example `marrow new posts/my-post` creates `content/posts/my-post.md`).

| Flag | Default | Description |
| --- | --- | --- |
| `-r, --root` | Auto-discover | Project root directory |
| `-t, --title` | Humanized slug | Page title |
| `--tags` | `""` | Comma-separated tags (e.g. `blood,perf`) |
| `--archetype` | Section match | Explicit archetype name override |
| `--bundle` | `false` | Create a leaf page bundle (`<target>/index.md`) |
| `--publish` | `false` | Create with `draft: false` instead of `draft: true` |
| `--edit` | `false` | Open the created file in `$VISUAL` or `$EDITOR` |
| `--force` | `false` | Overwrite an existing file |

### `marrow publish <target>`

Flip a content file's frontmatter `draft` flag while preserving the body verbatim. Handles both single files (`posts/my-post` → `content/posts/my-post.md`) and leaf bundles (`posts/my-bundle` → `content/posts/my-bundle/index.md`).

| Flag | Default | Description |
| --- | --- | --- |
| `-r, --root` | Auto-discover | Project root directory |
| `--unpublish` | `false` | Set `draft: true` instead of `draft: false` |
| `--bump-date` (alias `--today`) | `false` | Update frontmatter `date` to today (UTC) |

### `marrow build`

Build the static site into the configured output directory.

| Flag | Default | Description |
| --- | --- | --- |
| `-r, --root` | Auto-discover | Project root directory |
| `-o, --out` | Config `build.out_dir` | Override output directory |
| `--minify` | Config | Minify CSS and JS outputs |
| `--drafts` | Config | Include draft pages |
| `--clean` | `false` | Clean output directory before building |
| `--strict` | `false` | Fail build on broken internal links or fragments |
| `--compress` | Config | Emit `.gz` and `.zst` pre-compressed sibling files |
| `--stats` | `false` | Print per-stage timings and largest output files |
| `-w, --watch` | `false` | Watch for changes and rebuild incrementally (no HTTP server) |
| `--json` | `false` | Emit build report as JSON |

### `marrow routes` (alias: `list`)

Inspect resolved site URLs, layout chains, dates, draft status, and source paths without writing output.

| Flag | Default | Description |
| --- | --- | --- |
| `-r, --root` | Auto-discover | Project root directory |
| `--drafts` | `false` | Include draft pages |
| `--section` | `""` | Filter routes by section name |
| `--json` | `false` | Emit routes report as JSON |

### `marrow check`

Validate internal links, images, and heading fragments (and optionally external links).

| Flag | Default | Description |
| --- | --- | --- |
| `-r, --root` | Auto-discover | Project root directory |
| `-o, --out` | Config `build.out_dir` | Override output directory |
| `--drafts` | `false` | Include draft pages |
| `--strict` | `false` | Exit non-zero on any broken link or fragment |
| `--external` | `false` | Also validate external `http://` and `https://` links (cached in `.marrow/`) |
| `--no-build` | `false` | Check existing output directory without rebuilding |
| `--ignore` | `""` | Comma-separated URL/path glob patterns to ignore (merged with `[check].ignore`) |
| `--json` | `false` | Emit check report as JSON |

### `marrow dev`

Serve the site locally with file watching, incremental rebuilds, and SSE live reload. Respects `base_path` by redirecting `/` and `<base_path>` to `<base_path>/`.

| Flag | Default | Description |
| --- | --- | --- |
| `-r, --root` | Auto-discover | Project root directory |
| `--host` | `127.0.0.1` | Bind address |
| `-p, --port` | `3000` | Listen port |
| `--drafts` | `true` | Include draft pages |
| `--no-drafts` | `false` | Exclude draft pages in dev mode |
| `--no-live-reload` | `false` | Disable SSE live-reload script injection |
| `--open` | `false` | Open the dev server URL in the default browser |

### `marrow preview`

Build in production mode (drafts excluded, live reload disabled) and serve the generated output locally.

| Flag | Default | Description |
| --- | --- | --- |
| `-r, --root` | Auto-discover | Project root directory |
| `-o, --out` | Config `build.out_dir` | Override output directory |
| `--host` | `127.0.0.1` | Bind address |
| `-p, --port` | `4173` | Listen port |
| `--minify` | `false` | Minify CSS and JS outputs |
| `--compress` | `false` | Emit `.gz` and `.zst` pre-compressed sibling files |
| `--drafts` | `false` | Include draft pages |
| `--clean` | `false` | Clean output directory before building |
| `--no-build` | `false` | Serve existing output directory without rebuilding |
| `--open` | `false` | Open the preview server URL in the default browser |

### `marrow clean`

Remove the generated output directory (`build.out_dir`) and incremental cache (`.marrow/`). Accepts `-r, --root`.

### `marrow completions <shell>`

Print shell completion script for `bash`, `zsh`, or `fish`.

### `marrow update`

Check for and install Marrow updates from GitHub Releases, verifying SHA-256 checksums, replacing the binary atomically, and refreshing any installed shell completions.

| Flag | Default | Description |
| --- | --- | --- |
| `--check` | `false` | Check without installing (exit `0` if current, `1` if update available, `2` on error) |
| `--version` | latest | Install a specific release tag (e.g. `v0.3.0`) |
| `--force` | `false` | Reinstall even if already on the target version |
| `--json` | `false` | Emit update status as JSON |

Respects `GITHUB_TOKEN` / `GH_TOKEN` (or `MARROW_GITHUB_TOKEN`) for private repositories, and `MARROW_REPO` / `MARROW_API_URL` overrides.

## Content & Routing

- **Formats**: Markdown (`.md`) and template pages (`.hbs`).
- **Frontmatter**: YAML (`---`) or TOML (`+++`) frontmatter supports standard fields (`title`, `date`, `draft`, `summary`, `tags`, etc.) plus arbitrary custom keys validated against optional `[collections.<section>]` schemas.
- **Leaf page bundles**: Place a page at `content/posts/my-post/index.md` alongside sibling images or files; relative links and images in the page are automatically rewritten through Marrow's `<marrow:image>` / `<marrow:asset>` pipeline.
- **Generated routes**: Supports data-driven pages (`from_data`), section and taxonomy pagination, custom taxonomies (including ordered `series`), related content, and multi-language i18n routing.
- **Incremental builds**: Tracks dependency edges between pages, partials, layouts, data files, and assets in `.marrow/` so single-page edits rebuild only affected outputs.

## Markdown Features

- **GFM**: tables, task lists, strikethrough, and autolinks.
- **Headings**: deterministic slugified IDs with deduplication and optional anchor links (`none`, `left`, or `right`).
- **Syntax highlighting**: native highlighting with fenced code block options such as line highlights (`{2,4-5}`), `linenos`, and `title="example.blood"`.
- **Mermaid diagrams**: fenced `mermaid` blocks render inline as scoped SVG.
- **LaTeX math**: inline `$...$` and display `$$...$$` expressions render to SVG.
- **Callouts**: GitHub/Obsidian-style blockquotes (`> [!NOTE]`, `[!TIP]`, `[!IMPORTANT]`, `[!WARNING]`, `[!CAUTION]`).
- **Footnotes**: `[^id]` references and definitions.
- **Excerpts & metadata**: `<!-- more -->` summary markers, automatic table of contents, `word_count`, and `reading_time`.
- **Shortcodes**: `{{< name key="val" >}}` expansion inside Markdown content.

## Template Language

Templates use a concise Handlebars-inspired syntax with expression pipes and layout inheritance:

- **Output**: `{{ expr }}` (HTML-escaped), `{{{ expr }}}` (raw unescaped HTML)
- **Control flow**: `#if`, `#elif`, `#else`, `/if`, `#each list as item`, `/each`
- **Bindings & checks**: `#var name = expr`, `#expect`
- **Composition**: `#partial src="name"`, `#block` / `/block`, `#override` / `/override`, `#fill` / `/fill`

### Globals

| Global | Description |
| --- | --- |
| `$site` | Site config (`title`, `url`, `base_path`, `lang`, `description`, plus custom keys under `[site]`) |
| `$page` | Current page fields (`title`, `path`, `date`, `content`, frontmatter, bundle metadata, etc.) |
| `$pages` | All published pages in the site |
| `$section` | Pages in the current section |
| `$sections` | Map of section names to their page lists |
| `$tags` | Tag index (when enabled) |
| `$taxonomies` / `$taxonomy` / `$term` / `$terms` | Configured taxonomy collections and current term context |
| `$data` | Parsed JSON/TOML/YAML files from `data/` |
| `$build` | Build metadata |
| `$paginator` | Pagination state for paginated list/taxonomy pages |
| `$item` | Current item in data-driven routes (`from_data`) |

### Filters

Apply filters with pipes, e.g. `{{ $sections.posts | sort_by("date", "desc") | first }}`.

- **Strings & formatting**: `lower`, `upper`, `trim`, `str`, `html_escape`, `xml_escape`, `slugify`, `rfc822`, `rfc3339`, `iso_date`, `replace`, `pad_start`, `starts_with`, `ends_with`, `split`, `default`, `t` (i18n lookup)
- **Collections & queries**: `len`, `join`, `first`, `last`, `reverse`, `slice`, `uniq`, `contains`, `where`, `where_not`, `where_eq`, `where_ne`, `where_prefix`, `where_lte`, `where_gte`, `where_lt`, `where_gt`, `where_contains`, `sort_by`, `pluck`, `map_lookup`, `map_lower`

## `<marrow:*>` Directives

Directives can be used inside layouts, partials, and rendered HTML pages:

| Directive | Key Attributes | Output |
| --- | --- | --- |
| `<marrow:asset>` | `src` | Emits fingerprinted static asset and outputs its URL |
| `<marrow:inline>` | `src` | Inlines file contents verbatim (e.g. inline SVG icons) |
| `<marrow:style>` | `src`, `inline="true"` | Bundles CSS and emits `<link rel="stylesheet">` (or `<style>` when `inline="true"`) |
| `<marrow:script>` | `src`, `type="classic"` | Bundles JS and emits `<script type="module">` (or classic `<script>`) |
| `<marrow:image>` | `src`, `widths`, `formats`, `placeholder`, `alt`, etc. | Generates responsive image variants and emits `<picture>` HTML (with optional LQIP placeholder) |
| `<marrow:feed-link>` | `path` | Emits `<link rel="alternate">` pointing to the configured feed |
| `<marrow:search>` | widget attributes | Renders client-side search widget bound to the generated search index |
| `<marrow:seo>` | meta attributes | Emits canonical, Open Graph, and Twitter Card meta tags |
| `<marrow:og-image>` | `template` (or `src`), `as="meta\|url\|rel\|img"`, `alt` | Renders a template-driven OG image and emits meta tag, URL, or `<img>` |

## Configuration (`marrow.toml`)

Marrow warns on unrecognized config keys across known sections so typos are caught early. Custom keys under `[site]`, `[collections]`, `[taxonomies]`, and `[pagination.sections]` are unrestricted.

```toml
base_path = "" # Optional subpath prefix (e.g. "/docs")

[site]
title = "My Marrow Site"
url = "https://example.com/"
lang = "en"
description = "Built with Marrow in Blood."
# Any extra keys are exposed on $site.<key>

[build]
out_dir = "public"
base_path = ""
minify = false
drafts = false
compress = false # Emit .gz and .zst sibling files

[markdown]
heading_ids = true
unsafe_html = true
highlight = true
mermaid = true
math = true
anchor_links = "none" # "none" | "left" | "right"

[images]
widths = [400, 800, 1200]
formats = ["webp", "original"]
jpeg_quality = 82
webp_quality = 80
avif_quality = 65
encoder = "native" # "auto" | "native" | "cwebp"

[assets.js]
bundler = "auto" # "auto" | "esbuild" | "bun" | "native"

[[feeds]]
path = "/posts/feed.xml"
format = "rss" # "rss" | "atom" | "json"
title = "Posts"
description = ""
section = "posts"
tag = ""
exclude_drafts = true
exclude_future = true
limit = 50

[pagination]
paginate_by = 0 # 0 disables global pagination

[pagination.sections]
posts = 10

[taxonomies]
tags = true
paginate_by = 0
names = ["categories", "series"]

[taxonomies.series]
ordered = true
paginate_by = 0

[collections.posts]
required = ["title", "date"]
[collections.posts.fields]
title = "string"       # string | date | bool | int | list<string>
date = "date"
draft = "bool?"        # Trailing '?' marks a field optional
tags = "list<string>?"

[related]
limit = 5

[search]
enabled = true
path = "/search-index.json"
excerpt_len = 300

[i18n]
default_lang = "en"
prefix_default = false
languages = ["en", "fr"]

[dev]
spa_fallback = false

[redirects]
file = false # Also accepts `cloudflare = true` to emit _redirects

[sitemap]
enabled = true
path = "/sitemap.xml"

[robots]
enabled = true
sitemap = true
allow = ["/"]
disallow = []

[check]
ignore = ["/drafts/*", "https://example.com/private/*"]
```

## Architecture & Contributing

### Source Layout

- `src/main.blood` — CLI definitions (`cli.Command`), output formatting, JSON reporting, and completions.
- `src/config.blood` — `marrow.toml` parsing, validation, and unknown-key warnings.
- `src/scaffold.blood` — `init`, `new`, `publish`, and `clean`.
- `src/util/` — zero-dependency leaf namespace (`date`, `fs`, `path`, `term`, `text`).
- `src/content/` — routing, layout resolution, collections, and schema validation.
- `src/markdown/` — Markdown rendering, footnotes, math, shortcodes, and caching.
- `src/template/` — lexer, parser, evaluator, and filters.
- `src/assets/` — CSS/JS bundling, images, `<picture>`, LQIP, OG images, and registry.
- `src/emit/` — feeds, search index, HTML minification, pre-compression, SEO, and sitemaps.
- `src/build/` — build orchestrator, dependency graph, route expansion, and page rendering.
- `src/check/` — internal link/fragment checker and cached external link checker.
- `src/server/` — live-reload dev server, watch-only rebuild loop, and preview server.

### Guardrails & Verification

- Keep `marrow.util` (`src/util/`) a **zero-dependency leaf namespace** (no `marrow.*` imports).
- Keep the `marrow.*` namespace dependency graph **strictly acyclic (DAG)**.
- Run all three checks before opening a PR:

```sh
blood check
blood test
blood lint src/
```

See [AGENTS.md](AGENTS.md) for repository workflow conventions.

## License

MIT — see [LICENSE](LICENSE).
