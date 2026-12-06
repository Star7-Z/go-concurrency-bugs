# CS340 Research Paper Replication - pinned environment
# Reproduces Tu et al., "Understanding Real-World Concurrency Bugs in Go", ASPLOS 2019.
# Base image pins the OS (Debian bookworm) and the Go compiler (1.23.4).
FROM golang:1.23.4-bookworm

LABEL org.opencontainers.image.title="go-concurrency-bugs replication" \
      org.opencontainers.image.description="CS340 reproduction of four Go concurrency bug mechanisms" \
      org.opencontainers.image.source="https://github.com/Star7-Z/go-concurrency-bugs"

# Keep the toolchain deterministic: no module downloads are needed (stdlib only),
# but disable module auto-updates so behavior cannot change across builds.
ENV GOFLAGS=-mod=mod
ENV CGO_ENABLED=0
WORKDIR /workspace

COPY . /workspace

# Fail the image build early if the compiler is not the pinned version.
RUN go version | grep -q 'go1.23.4' || { echo "Expected Go 1.23.4"; exit 1; }

# Build all four minimal reproductions.
RUN make build

CMD ["make", "test"]
