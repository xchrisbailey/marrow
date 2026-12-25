---
title: Getting Started
order: 1
chapter: "01"
summary: Install the single native binary, build from source, enable shell completions, and launch your first Marrow site.
next_path: /docs/cli/
next_title: CLI Reference
---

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

## Shell Completions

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

> [!TIP]
> Ready to ship? Run `marrow build --minify --strict --stats` followed by `marrow check --external --strict` to catch broken internal links, missing heading fragments, and dead external URLs before deploying.
