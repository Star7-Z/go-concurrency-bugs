# go-concurrency-bugs — CS340 replication

Reproduction of **Understanding Real-World Concurrency Bugs in Go** (Tu et al., ASPLOS 2019).
Course: CS340 Operating Systems, 2026–2027, Group 9.

## Purpose

We reproduce four real concurrency-bug mechanisms from the paper's dataset using **equivalent
minimal programs**: each uses only the Go standard library and isolates the exact bug logic
from the official fix commit, rather than building the full historical Docker / Kubernetes / gRPC-go
projects. Together the four cases cover all four quadrants of the paper's two-axis taxonomy.

| Case | Quadrant (behaviour × cause) | Project | Fix commit | Program |
|---|---|---|---|---|
| C1 | blocking × message passing | Docker | `4d2d2ea39336aade783c5c415b83d129bdd339bb` | `repro_docker_wait.go` |
| C2 | blocking × message passing + shared memory | Kubernetes | `435e0b73bb99862f9dedf56a50260ff3dfef14ff` | `repro_k8s_mux.go` |
| C3 | non-blocking × shared memory | gRPC-go | `40e7a759a035a36611d6c9a3c2acb11ce1497727` | `repro_grpc_race.go` |
| C4 (supplement) | non-blocking × message passing | gRPC-go | `22c3f92f5faea8db492fb0f5ae4daf0d2752b19e` | `Week3_B/repro_grpc_closed_channel.go` |

The starting code is the paper's official dataset,
[system-pclub/go-concurrency-bugs](https://github.com/system-pclub/go-concurrency-bugs).
**Starting commit of this repository:** `27e8083` (`Initial commit`).

## Repository layout

```
README.md, Makefile, Dockerfile, .gitignore, THIRD_PARTY_NOTICES.md
repro_*.go (root)          C1/C2/C3 minimal reproductions
Week3_A/                   C2 logs/, screenshots/, analysis notes, demo script
Week2_B/                   C3 test_logs/, environment setup, weekly notes
Week3_B/                   C4 repro, logs/, refs/ (official patch), analysis notes
Week2/                     Week 1-2 selection and process notes
(root *.md/.docx/pdf)      analysis and process documents
```

## Environment (pinned)

| Item | Version |
|---|---|
| OS | macOS 14.5 (Darwin 23.5.0), Apple Silicon arm64 |
| Kernel | Darwin 23.5.0 |
| Go compiler | go1.23.4 darwin/arm64 |
| C compiler (only for `-race`) | MinGW-Builds GCC 14.2.0 on Windows; clang/Xcode CLT on macOS |
| Dependencies | Go standard library only (C1/C2/C4); C3 has a `go.mod` for its race test |

The same toolchain is pinned in the `Dockerfile` (`golang:1.23.4-bookworm`) for a clean,
reproducible build. Settings that affect results: C3 uses `N = 10000` read/write iterations;
C4 adds a 1 ms sleep to widen the scheduling window. Both are recorded in the source comments.

## Setup

Option A — local Go toolchain:

```bash
# install Go 1.23.4 from https://go.dev/dl/ and add it to PATH
go version          # must print go1.23.4
git clone https://github.com/Star7-Z/go-concurrency-bugs.git
cd go-concurrency-bugs
```

Option B — container (no local Go needed):

```bash
docker build -t go-bug-repro .
docker run --rm go-bug-repro      # runs `make test`
```

No workload download is required: inputs are constants in the source (`N = 10000` in C3;
the 1 ms sleep in C4), documented in each file's header comment.

## Build and run

```bash
make build          # compiles all four programs into bin/ (bin/ is gitignored)
make test           # builds and runs all four cases
```

Individual commands — version switches differ per program (verified against source):

```bash
go run repro_docker_wait.go    # C1: buggy THEN fixed, no flag
go run repro_k8s_mux.go            # C2: fixed THEN buggy (fatal), no flag
go run -race repro_grpc_race.go              # C3 buggy: positional arg omitted
go run -race repro_grpc_race.go fixed        # C3 fixed: positional arg "fixed"
cd Week3_B && go run repro_grpc_closed_channel.go -version=buggy   # panic
cd Week3_B && go run repro_grpc_closed_channel.go -version=fixed   # no panic
```

## Expected outputs and runtimes

| Case | Expected buggy output | Expected fixed output | Runtime (single run, measured) |
|---|---|---|---|
| C1 | child goroutine blocked forever on `errC <- err` (silent leak) | returns normally | ~160 ms |
| C2 | `fatal error: all goroutines are asleep - deadlock!`, exit status 2 | normal exit, ~52 ms observed | ~135 ms |
| C3 | `WARNING: DATA RACE` under `-race` | zero race warnings | ~150 ms |
| C4 | `panic: send on closed channel` | `no panic -> fixed version` | ~95 ms |

A buggy failure is the **expected** result, not a broken run. `make test` prefixes these commands
with `-` so a non-zero exit does not stop the suite.

## Evidence and traceability

Every number in the report traces to a file here; each case was run three times:

- `Week3_A/logs/` — C2 buggy/fixed ×3 plus race-detector runs
- `Week3_A/screenshots/` — 3 real terminal screenshots
- `Week2_B/test_logs/` — C3 race/safe logs for two fields
- `Week3_B/logs/` — C4 buggy/fixed ×3
- `Week3_B/refs/22c3f92_official_patch.txt` — original patch text for C4

Per-case analysis: `docs/analysis/Technical_Mechanism_Analysis.md` (C1/C3),
`Week3_A/C2_代码分析与复现说明.md` (C2),
`Week3_B/C4_第四象限_补充说明.md` (C4).

## Modified files (relative to starting commit `27e8083`)

- Added: the four `repro_*.go` programs (root and `Week3_B/`), plus `README.md`, `Makefile`,
  `Dockerfile`, `.gitignore`, `THIRD_PARTY_NOTICES.md`
- Added: all files under `Week3_A/logs/`, `Week3_A/screenshots/`, `Week3_B/logs/`, `Week3_B/refs/`
- Added: all files under `docs/selection/`, `docs/analysis/`, `docs/weekly/`
- Added on 2026-12-06: `Makefile`, `Dockerfile`, `THIRD_PARTY_NOTICES.md`; README expanded with pinned environment, expected outputs and runtimes.

## Known limitations

- Minimal reproductions, not full project builds — isolated mechanism, less realism.
- Single platform (macOS arm64, Go 1.23.4); cross-version behaviour unverified.
- C4's panic depends on goroutine scheduling; a 1 ms sleep widens the window, so it is a
  mechanism demonstration, not a measured failure rate.
- No `mean±std`: time is a single observation, not the measured variable; the outcome is
  reported as 3/3 occurrence counts instead.

## Original code credit and license

Bug patches and the dataset come from
[system-pclub/go-concurrency-bugs](https://github.com/system-pclub/go-concurrency-bugs),
associated with Tu et al., ASPLOS 2019. That upstream repository does **not** declare a license;
we therefore credit it here and include the paper reference rather than claiming a license it
does not grant. Our own reproduction code and notes are provided for course use under the terms
in `THIRD_PARTY_NOTICES.md`.

Paper: https://songlh.github.io/paper/go-study.pdf
