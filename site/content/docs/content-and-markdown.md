---
title: Content & Markdown
order: 3
chapter: "03"
summary: Frontmatter, leaf page bundles, incremental builds, syntax highlighting, Mermaid diagrams, LaTeX math, callouts, and footnotes.
prev_path: /docs/cli/
prev_title: CLI Reference
next_path: /docs/templates-and-directives/
next_title: Templates & Directives
---

## Content & Routing

- **Formats**: Markdown (`.md`) and template pages (`.hbs`).
- **Frontmatter**: YAML (`---`) or TOML (`+++`) frontmatter supports standard fields (`title`, `date`, `draft`, `summary`, `tags`, etc.) plus arbitrary custom keys validated against optional `[collections.<section>]` schemas.
- **Leaf page bundles**: Place a page at `content/posts/my-post/index.md` alongside sibling images or files; relative links and images in the page are automatically rewritten through Marrow's `<marrow:image>` / `<marrow:asset>` pipeline.
- **Generated routes**: Supports data-driven pages (`from_data`), section and taxonomy pagination, custom taxonomies (including ordered `series`), related content, and multi-language i18n routing.
- **Incremental builds**: Tracks dependency edges between pages, partials, layouts, data files, and assets in `.marrow/` so single-page edits rebuild only affected outputs.

## Build Pipeline

This diagram is rendered natively by Marrow at build time — zero client-side Mermaid JavaScript is shipped:

```mermaid
flowchart LR
  A[content/ + data/] --> B[Router & Schemas]
  B --> C[Markdown & Math]
  C --> D[Template Engine]
  D --> E[Asset & Image Pipeline]
  E --> F[public/ HTML + WebP + Feeds]
```

## Syntax Highlighting

Native highlighting supports fenced code block options such as line highlights (`{2,4-5}`), `linenos`, and `title="example.rs"`:

```rust title="hello.rs"
fn build_site(pages: usize) -> String {
    let runtime = "zero-js";
    format!("Rendered {pages} pages ({runtime})")
}
```

## LaTeX Math

Inline expressions like $O(n \log n)$ and display equations render natively to SVG:

$$
\text{Throughput} = \frac{1{,}000\text{ pages}}{0.0652\text{ s}} \approx 15{,}341\text{ pages/s}
$$

## Callouts

GitHub and Obsidian-style callouts work out of the box for `[!NOTE]`, `[!TIP]`, `[!IMPORTANT]`, `[!WARNING]`, and `[!CAUTION]`:

> [!NOTE]
> Every callout, diagram, and equation on this page was compiled into static HTML and inline SVG by the native Marrow binary.

> [!TIP]
> Add `<!-- more -->` inside a Markdown post to set an explicit excerpt boundary, and read `$page.word_count` or `$page.reading_time` in your layout.

## Footnotes & Shortcodes

Marrow supports Markdown footnotes[^native] as well as `{{< name key="val" >}}` shortcode expansion inside Markdown content.

GFM tables, task lists, strikethrough, and autolinks are enabled automatically:

- [x] Deterministic slugified heading IDs with deduplication
- [x] Optional anchor links (`none`, `left`, or `right`)
- [x] Automatic table of contents exposed as `$page.toc`

[^native]: Rendered at build time in Blood without spawning Node.js or Python.
