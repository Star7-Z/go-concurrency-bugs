# §5 Extension: Does sleep affect the C2 trigger rate?

## Research question and motivation

This extension asks whether a timing delay changes the trigger rate of the C2 bug (Kubernetes `pkg/watch` Mux deadlock). Our reproduction notes said the 50 ms sleep was needed for the deadlock, but only qualitatively. The paper (Section 4) states that reproducing concurrency bugs sometimes requires "manually add[ing] sleep to a buggy program", without data. This experiment supplies that number for our C2 case.

## Design

We used the same program, hardware (macOS 14.5, Apple ARM64, Go 1.23.4) and workload (`-version=buggy`, one reading watcher A, one non-reading watcher B). The two sources are identical except one line: `with_sleep.go` keeps `time.Sleep(50 * time.Millisecond)` between starting `distribute` and launching `Stop(B)`; `without_sleep.go` comments it out. The code is unchanged from `Week3_A/repro_k8s_mux.go`. Each group was compiled once and run 30 times in separate processes; a run counts as triggered when its log contains `fatal error: all goroutines are asleep - deadlock!`. Logs are in `exention_logs/`.

## Result

| Group | deadlock / 30 |
|---|---|
| with 50ms sleep | 30 / 30 |
| without sleep | 29 / 30 |

## Interpretation

The with-sleep group triggered every run; the without-sleep group triggered 29 of 30, a difference of 1/30 (3.3 points). For this program on this machine, the 50 ms sleep is almost never decisive: removing it still deadlocked 29 times. The exception (round 17) shows why: `Stop(B)` ran before `distribute` took the lock, so B was deleted before the send. The sleep makes the "distribute first, Stop later" order reliable; without it the order depends on the scheduler but is still biased toward deadlock, since `distribute` is started first.

This partially supports the paper's claim. Sleep helps by making the order deterministic, but the claimed drop after removing sleep is weak here (one run). A larger effect would need a workload where both orders are equally likely. With 30 runs we can only resolve differences of about 3%, so a small effect cannot be excluded.
