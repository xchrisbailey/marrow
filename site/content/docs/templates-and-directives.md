---
title: Templates & Directives
order: 4
chapter: "04"
summary: Handlebars-inspired expressions, layout inheritance, template globals, 35+ filters, and build-time <marrow:*> directives.
prev_path: /docs/content-and-markdown/
prev_title: Content & Markdown
next_path: /docs/configuration/
next_title: Configuration
---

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

Apply filters with pipes, for example `{{ $sections.posts | sort_by("date", "desc") | first }}`:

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

> [!NOTE]
> The Bone Core logo mark in this site's header and footer is embedded verbatim using `<marrow:inline src="icons/logo-light.svg" />` and `<marrow:inline src="icons/logo-dark.svg" />`.
