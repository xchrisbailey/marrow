---
title: Configuration
order: 5
chapter: "05"
summary: Annotated marrow.toml reference covering site metadata, Markdown, images, feeds, taxonomies, collections, search, and checks.
prev_path: /docs/templates-and-directives/
prev_title: Templates & Directives
next_path: /docs/benchmarks/
next_title: Benchmarks
---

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
