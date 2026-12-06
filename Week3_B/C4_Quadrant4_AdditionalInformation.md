# C4 · 第四象限补充：non-blocking + message passing

> 补做的动机：论文四象限里我们原来缺 non-blocking × message passing 这一格（论文样本约 10%）。
> 这份是**补充案例**，不是核心案例——深度不如 C1/C2/C3，但让覆盖从 3/4 变成 4/4。
> 所有结论来自本目录真实运行，日志在 `logs/`。

## 1. 选的是哪个 bug

- 官方 patch：`non-blocking-bugs/grpc-go/22c3f92f5faea8db492fb0f5ae4daf0d2752b19e.txt`
- 原始提交 message：*transport: fix racey send to writes channel in WriteStatus (#1546)*
- 日期：2017-10-04
- 分类：**non-blocking + message passing**
  - 非阻塞：程序不挂起，也不被 deadlock detector 管；它是在运行中 `panic: send on closed channel`
  - message passing：根因是 channel 的关闭与发送没有协调，不是共享变量的 data race

## 2. 原始 bug 机制

`WriteStatus` 被多个 goroutine 并发调用。每个调用都往 `writes` channel 发数据，最后一次调用负责 `close(writes)`。修复前的问题在于：设置 `streamDone` 标记和 `close(writes)` 都发生在**工作做完之后**，而且 `close` 不在锁内，于是出现这个交错：

```
goroutine A: 检查 streamDone=false → 开始工作 → （还没发完）
goroutine B: 检查 streamDone=false → 工作完成 → close(writes)
goroutine A: writes <- data   →  panic: send on closed channel
```

官方修复把 `streamDone = true` 挪到**持有 mu 时、工作开始之前**，后续的 `WriteStatus` 一进来就 early return，不会再往已关闭的 channel 发送。

## 3. 最小复现程序

`repro_grpc_closed_channel.go`，只有标准库（flag / fmt / sync / time），用 `-version=buggy|fixed` 一个开关切补丁前后：

- **buggy**：沿用原始顺序——先干活、后设置 done、`close(writes)` 裸调用
- **fixed**：按官方补丁——在锁内先把 done 置 true，后续调用直接返回

## 4. 运行结果（三轮）

| 轮次 | buggy | fixed |
|---|---|---|
| 1 | `panic: send on closed channel`，exit 1 | 无 panic，exit 0 |
| 2 | `panic: send on closed channel`，exit 1 | 无 panic，exit 0 |
| 3 | `panic: send on closed channel`，exit 1 | 无 panic，exit 0 |

日志：`logs/buggy_round1.txt` .. `logs/fixed_round3.txt`，共 6 个文件，panic 的完整 goroutine 栈都在里面。

诚实记录两个细节：

1. panic 出现后，程序里虽然写了 `recover`，但五个 goroutine 并发 panic 时只救得了一个，进程仍以 exit 1 结束。这不影响"bug 被触发"的结论，但说明 recover 不是这里的正确防御——正确防御是官方那个 early return。
2. 这个 bug 不是每次运行都 100% 触发（并发交错依赖调度），当前 3/3 都触发是因为加了 `time.Sleep(1ms)` 放大窗口。去掉 sleep 触发率会下降。这点比 C1/C2/C3 的稳定性弱，属于补充案例的局限。

## 5. 这一格对整篇汇报的意义

- 覆盖：从 3/4 象限变成 **4/4 象限**，不再有"未覆盖"的格子
- 对照：C3 是共享内存的 data race（-race 抓得到），C4 是 message passing 的错误行为（-race 抓不到，因为不是 data race），正好说明论文"检测器有盲区"的结论
- 但仍要说清楚：这是**机制验证**，不是统计验证；四象限全覆盖也只是四个案例，不等于论文 171 个 bug 的分布被复现

## 6. 报告和 PPT 里怎么提

一句话版本（放报告的 limitations 或 extension 段）：

> We additionally reproduced one non-blocking message-passing bug (gRPC-go 22c3f92), completing coverage of all four taxonomy quadrants. The buggy version panics with `send on closed channel` in 3/3 runs; the official fix eliminates it. This case is a lightweight supplement, not a core case.

中文：我们另外补了一个 non-blocking + message passing 的 bug（gRPC-go 22c3f92），使四个象限全部覆盖。buggy 版 3/3 触发 `send on closed channel` panic，官方修复后消失。这是轻量补充，不是核心案例。

PPT 里如果要加，挂在 Slide 10 的 coverage 那张四象限图上，把空格改成 "C4 (supplement)"，不要新开一页——时间和篇幅都不够。
