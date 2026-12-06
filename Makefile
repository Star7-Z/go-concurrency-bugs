# CS340 Research Paper Replication — one-command build and run
# Pinned toolchain: Go 1.23.4 (see README and Dockerfile).
#
# Layout: C1/C2/C3 at repository root; C4 in Week3_B/.
# Version switches (verified against source, not the old README):
#   C1 repro_docker_wait.go (root)            - no flag; runs buggy then fixed
#   C2 repro_k8s_mux.go (root)                - no flag; runs fixed then buggy (fatal)
#   C3 repro_grpc_race.go (root)              - positional arg "fixed" for fixed
#   C4 Week3_B/repro_grpc_closed_channel.go   - flag -version=buggy|fixed

GO := go
BIN := bin
C1 := repro_docker_wait.go
C2 := repro_k8s_mux.go
C3 := repro_grpc_race.go
C4DIR := Week3_B
C4 := repro_grpc_closed_channel.go

.PHONY: all build run-c1 run-c2 run-c3-buggy run-c3-fixed \
        run-c4-buggy run-c4-fixed test clean help

all: build

build: $(BIN)
	$(GO) build -o $(BIN)/repro_docker_wait $(C1)
	$(GO) build -o $(BIN)/repro_k8s_mux $(C2)
	$(GO) build -o $(BIN)/repro_grpc_race $(C3)
	$(GO) build -o $(BIN)/repro_grpc_closed_channel $(C4)

$(BIN):
	mkdir -p $(BIN)

run-c1:
	$(GO) run $(C1)

run-c2:
	$(GO) run $(C2)

run-c3-buggy:
	$(GO) run -race $(C3)

run-c3-fixed:
	$(GO) run -race $(C3) fixed

run-c4-buggy:
	cd $(C4DIR) && $(GO) run repro_grpc_closed_channel.go -version=buggy

run-c4-fixed:
	cd $(C4DIR) && $(GO) run repro_grpc_closed_channel.go -version=fixed

# Run all four cases. Some failures are EXPECTED (buggy versions),
# so commands are allowed to return non-zero; read the logs for the verdict.
test: build
	@echo "=== C1 Docker: buggy leaks / fixed returns ==="
	-./$(BIN)/repro_docker_wait
	@echo "=== C2 Kubernetes mux: fixed exits / buggy fatal deadlock ==="
	-./$(BIN)/repro_k8s_mux
	@echo "=== C3 gRPC race: race detector warning (buggy) ==="
	-$(GO) run -race $(C3)
	@echo "=== C4 gRPC closed channel: panic / no panic ==="
	-(cd $(C4DIR) && $(GO) run repro_grpc_closed_channel.go -version=buggy)
	-(cd $(C4DIR) && $(GO) run repro_grpc_closed_channel.go -version=fixed)
	@echo "=== done: inspect logs directories for saved three-run results ==="

clean:
	rm -rf $(BIN)

help:
	@echo "make build         - compile all four programs into bin/"
	@echo "make test          - build and run all four cases (expected failures shown)"
	@echo "make run-c1        - Docker ContainerWait (buggy then fixed, no flag)"
	@echo "make run-c2        - Kubernetes mux (fixed then buggy, fatal at end, no flag)"
	@echo "make run-c3-buggy  - gRPC data race under -race (default positional arg)"
	@echo "make run-c3-fixed  - gRPC data race fixed (positional arg 'fixed')"
	@echo "make run-c4-buggy  - send on closed channel panic (-version=buggy)"
	@echo "make run-c4-fixed  - no panic (-version=fixed)"
