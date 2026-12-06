# Third-party notices and licensing

## Upstream dataset and bug patches

Source: [system-pclub/go-concurrency-bugs](https://github.com/system-pclub/go-concurrency-bugs)
("Collected Concurrency Bugs in Our ASPLOS Paper"), by Tengfei Tu, Xiaoyu Liu, Linhai Song
and Yiying Zhang, ASPLOS 2019.

The four bug mechanisms reproduced here are derived from these upstream fix commits:

| Case | Commit | Project |
|---|---|---|
| C1 | `4d2d2ea39336aade783c5c415b83d129bdd339bb` | Docker |
| C2 | `435e0b73bb99862f9dedf56a50260ff3dfef14ff` | Kubernetes |
| C3 | `40e7a759a035a36611d6c9a3c2acb11ce1497727` | gRPC-go |
| C4 | `22c3f92f5faea8db492fb0f5ae4daf0d2752b19e` | gRPC-go |

The upstream repository does not ship a LICENSE file and its GitHub metadata reports no
license. We therefore do not assert one on its behalf. Only the *ideas* and short fix patterns
are used, each rewritten as an independent minimal program with Go's standard library; no
upstream source file is copied verbatim. Paper: https://songlh.github.io/paper/go-study.pdf

## Our reproduction code

The four `repro_*.go` programs, the `Makefile`, the `Dockerfile`, analysis notes, logs and
screenshots in this repository were written by Group 9 for CS340 Operating Systems
(2026–2027). They are supplied for academic, non-commercial use. Reuse with attribution.

## Go toolchain

The Go standard library is used under the Go project's BSD-style license
(https://go.dev/LICENSE). No third-party Go modules are imported.
