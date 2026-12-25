---
title: CLI Reference
order: 2
chapter: "02"
summary: Every Marrow subcommand and flag — from scaffolding and publishing to strict link checks, live reload, and self-updates.
prev_path: /docs/getting-started/
prev_title: Getting Started
next_path: /docs/content-and-markdown/
next_title: Content & Markdown
---

All commands that accept `--root` / `-r` automatically discover `marrow.toml` upward if omitted. Output uses ANSI color when attached to a TTY and honors `NO_COLOR`.

## `marrow init [dir]`

Scaffold a starter Marrow project. Refuses to write into a non-empty directory unless `--force` is passed (hidden dotfiles are ignored).

| Flag | Default | Description |
| --- | --- | --- |
| `--template` | `minimal` | Starter template: `minimal`, `blog`, or `docs` |
| `-t, --title` | Directory name | Site title (defaults to humanized directory name) |
| `--git` | `false` | Initialize a git repository in the new project |
| `--force` | `false` | Allow writing into a non-empty directory |

## `marrow new <target>`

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

## `marrow publish <target>`

Flip a content file's frontmatter `draft` flag while preserving the body verbatim. Handles both single files (`posts/my-post` → `content/posts/my-post.md`) and leaf bundles (`posts/my-bundle` → `content/posts/my-bundle/index.md`).

| Flag | Default | Description |
| --- | --- | --- |
| `-r, --root` | Auto-discover | Project root directory |
| `--unpublish` | `false` | Set `draft: true` instead of `draft: false` |
| `--bump-date` (alias `--today`) | `false` | Update frontmatter `date` to today (UTC) |

## `marrow build`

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

## `marrow routes` (alias: `list`)

Inspect resolved site URLs, layout chains, dates, draft status, and source paths without writing output.

| Flag | Default | Description |
| --- | --- | --- |
| `-r, --root` | Auto-discover | Project root directory |
| `--drafts` | `false` | Include draft pages |
| `--section` | `""` | Filter routes by section name |
| `--json` | `false` | Emit routes report as JSON |

## `marrow check`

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

## `marrow dev`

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

## `marrow preview`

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

## `marrow clean`

Remove the generated output directory (`build.out_dir`) and incremental cache (`.marrow/`). Accepts `-r, --root`.

## `marrow completions <shell>`

Print shell completion script for `bash`, `zsh`, or `fish`.

## `marrow update`

Check for and install Marrow updates from GitHub Releases, verifying SHA-256 checksums, replacing the binary atomically, and refreshing any installed shell completions.

| Flag | Default | Description |
| --- | --- | --- |
| `--check` | `false` | Check without installing (exit `0` if current, `1` if update available, `2` on error) |
| `--version` | latest | Install a specific release tag (e.g. `v0.3.0`) |
| `--force` | `false` | Reinstall even if already on the target version |
| `--json` | `false` | Emit update status as JSON |

Respects `GITHUB_TOKEN` / `GH_TOKEN` (or `MARROW_GITHUB_TOKEN`) for private repositories, and `MARROW_REPO` / `MARROW_API_URL` overrides.
