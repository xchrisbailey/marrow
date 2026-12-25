---
title: Benchmarks
order: 6
chapter: "06"
summary: Apple Silicon wall-clock and peak RSS measurements comparing Marrow against Zola 0.23.6 and Hugo 0.172.3.
prev_path: /docs/configuration/
prev_title: Configuration
---

## Methodology

Measured on Apple Silicon (`blood build --release --opt 3 --lto full`, 2 warmups + 9 runs, median wall clock and peak RSS via `/usr/bin/time -l`) against Zola `0.23.6` and Hugo `0.172.3`.

## Results

| Benchmark | Marrow | Zola `0.23.6` | Hugo `0.172.3` | Marrow Peak RSS |
| --- | --- | --- | --- | --- |
| **100 Posts (cold)** | **13.0 ms** (7,706 p/s) | 22.1 ms | 57.9 ms | **8.6 MB** (vs 18.9 / 72.1 MB) |
| **500 Posts (cold)** | **34.9 ms** (14,309 p/s) | 48.2 ms | 92.5 ms | **10.8 MB** (vs 27.0 / 83.5 MB) |
| **1,000 Posts (cold)** | **65.2 ms** (15,341 p/s) | 87.8 ms | 140.8 ms | **13.2 MB** (vs 36.2 / 97.2 MB) |
| **2,500 Posts (cold)** | **191.3 ms** (13,068 p/s) | 222.8 ms | 313.9 ms | **24.3 MB** (vs 60.8 / 138.6 MB) |
| **Rich Blog 500 (cold)** | **51.7 ms** (9,669 p/s) | 66.3 ms | 150.6 ms | **27.7 MB** (vs 28.9 / 189.8 MB) |
| **Incremental 1,000 (1 edit)** | **18.0 ms** | — | 118.7 ms | **14.8 MB** (vs 98.2 MB) |

> [!NOTE]
> **Rich Blog 500** includes 2 syntax-highlighted code blocks per post, 20 tags, and RSS feed generation.

## Reproducing Locally

Build Marrow in release mode with full LTO:

```sh
blood build --release --opt 3 --lto full -o marrow
./marrow build -r site --minify --strict --stats
```

Passing `--stats` prints per-stage timings and the largest emitted files so you can profile your own site directly.
