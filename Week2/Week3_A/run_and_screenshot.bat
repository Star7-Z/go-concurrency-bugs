@echo off
rem Week3 C2 demo: run the Kubernetes mux reproduction and pause for screenshots.
rem C2 has NO -version switch: main() runs fixed first, then buggy (fatal at end).
rem Uses `go` from PATH. Install Go 1.23.4 and add it to PATH (see README).
cd /d %~dp0
set GOEXE=go

echo ============================================
echo  Kubernetes mux: fixed then buggy in one run
echo  fixed exits cleanly; buggy fatal deadlock is EXPECTED
echo ============================================
"%GOEXE%" run repro_k8s_mux.go
echo.
echo [expect: "fatal error: all goroutines are asleep - deadlock!" at the end]
pause
