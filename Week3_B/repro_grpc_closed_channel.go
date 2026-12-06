// ============================================================
// 【Case 4】gRPC-go WriteStatus —— 向已关闭 channel 发送（第四象限补充）
// 文件：repro_grpc_closed_channel.go
// Bug 类型：non-blocking bug（panic，不阻塞）· message passing 根因
// 对应论文：二维分类中原本缺的一格 —— non-blocking × message passing
// 原始修复提交：non-blocking-bugs/grpc-go/22c3f92f5faea8db492fb0f5ae4daf0d2752b19e.txt
//   commit message: "transport: fix racey send to writes channel in WriteStatus (#1546)"
//   日期：2017-10-04
//
// 运行方式（必须用 -version 切补丁前后）：
//   go run repro_grpc_closed_channel.go -version=buggy   ← 修复前：panic: send on closed channel
//   go run repro_grpc_closed_channel.go -version=fixed   ← 修复后：干净退出
//
// 预期：buggy 版触发 panic（exit 1）；fixed 版无 panic（exit 0）。
// 依赖：只用 Go 标准库（flag / fmt / sync / time）。
//
// 原始 bug 机制：
//   多个 WriteStatus 并发调用，各自往 writes channel 发送，最后一个负责 close。
//   修复前 done 标记和 close 都发生在工作完成之后、而且 close 不在锁内，于是：
//     A: 检查 done=false → 开始工作 →（还没发完）
//     B: 检查 done=false → 工作完成 → close(writes)
//     A: writes <- data  → panic: send on closed channel
//   程序不挂起，所以是 non-blocking；根因是 channel 误用，不是 data race，
//   所以 -race 抓不到 —— 正好说明论文"检测器有盲区"的结论。
//
// 官方修复：把 done = true 挪到持锁时、工作开始之前；后续调用一进来就 early return，
//   不会再往已关闭的 channel 发送。本程序 fixed 模式就是照这个顺序写的。
//
// 说明与局限（如实记录）：
//   1. 用 1ms sleep 放大竞争窗口；去掉它触发率会下降，依赖调度。
//   2. 五个 goroutine 同时 panic 时 recover 只救得了一个，进程仍 exit 1；
//      recover 不是这里的正确防御，正确防御是官方的 early return。
//   3. 这是补充案例，强度弱于 C1/C2/C3，不宣称 100% 触发概率。
//   4. 三轮 buggy/fixed 日志在 Week3_B/logs/；官方 patch 在 Week3_B/refs/。
// ============================================================
package main

import (
	"flag"
	"fmt"
	"sync"
	"time"
)

// writeStatus 模拟一次 WriteStatus 调用。
// buggy=true：沿用原始顺序——先干活、后设置 done、无条件 close(writes)。
// buggy=false：按官方补丁——在锁内先把 done 置 true，后续调用直接返回。
func writeStatus(buggy bool, writes chan<- int, mu *sync.Mutex, done *bool, id int) {
	mu.Lock()
	if *done {
		mu.Unlock()
		return
	}
	if !buggy {
		// 官方修复：在工作之前、仍持锁的情况下标记 done。
		*done = true
	}
	mu.Unlock()

	// 模拟工作（writeCommonHeaders 等）；让出一下以便竞争可见。
	time.Sleep(time.Millisecond)
	writes <- id // 这里的发送可能与 close(writes) 竞争

	if buggy {
		// 原始顺序：工作之后才设置 done 并在锁外无条件 close。
		mu.Lock()
		*done = true
		mu.Unlock()
		close(writes)
	}
}

func run(buggy bool) (panicked bool) {
	writes := make(chan int, 64)
	var mu sync.Mutex
	done := false

	defer func() {
		if r := recover(); r != nil {
			fmt.Printf("[%s] PANIC: %v\n", map[bool]string{true: "buggy", false: "fixed"}[buggy], r)
			panicked = true
		}
	}()

	var wg sync.WaitGroup
	for i := 0; i < 5; i++ {
		wg.Add(1)
		go func(id int) {
			defer wg.Done()
			writeStatus(buggy, writes, &mu, &done, id)
		}(i)
	}
	wg.Wait()
	return false
}

func main() {
	version := flag.String("version", "buggy", "buggy or fixed")
	flag.Parse()
	buggy := *version == "buggy"

	fmt.Println("========== Fourth quadrant: non-blocking + message passing ==========")
	fmt.Printf("version=%s  (gRPC-go 22c3f92: send on closed channel)\n", *version)
	p := run(buggy)
	if p {
		fmt.Println("RESULT: panic occurred -> bug reproduced")
	} else {
		fmt.Println("RESULT: no panic -> fixed version")
	}
}
