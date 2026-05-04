#!/bin/bash
# ─────────────────────────────────────────────────────────────
# GrocerEase — Run Script
# Starts the FastAPI backend and Flutter frontend together.
# Usage:  ./run.sh [web|chrome|macos|ios|android]
# Default target: chrome
# ─────────────────────────────────────────────────────────────

set -e

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
BACKEND_DIR="$PROJECT_DIR/backend"
BACKEND_PID=""
FLUTTER_PID=""
FLUTTER_TARGET="${1:-chrome}"

# ── Colors ──────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

info()  { echo -e "${CYAN}[INFO]${NC}  $1"; }
ok()    { echo -e "${GREEN}[OK]${NC}    $1"; }
warn()  { echo -e "${YELLOW}[WARN]${NC}  $1"; }
error() { echo -e "${RED}[ERROR]${NC} $1"; }

# ── Cleanup on exit ─────────────────────────────────────────
cleanup() {
    echo ""
    info "Shutting down..."
    if [[ -n "$BACKEND_PID" ]] && kill -0 "$BACKEND_PID" 2>/dev/null; then
        kill "$BACKEND_PID" 2>/dev/null
        ok "Backend stopped (PID $BACKEND_PID)"
    fi
    if [[ -n "$FLUTTER_PID" ]] && kill -0 "$FLUTTER_PID" 2>/dev/null; then
        kill "$FLUTTER_PID" 2>/dev/null
        ok "Flutter stopped (PID $FLUTTER_PID)"
    fi
    exit 0
}
trap cleanup SIGINT SIGTERM EXIT

# ── Pre-flight checks ───────────────────────────────────────
info "Running pre-flight checks..."

if ! command -v flutter &>/dev/null; then
    error "Flutter not found. Please install Flutter and add it to your PATH."
    exit 1
fi

if ! command -v python3 &>/dev/null; then
    error "python3 not found. Please install Python 3."
    exit 1
fi

ok "Flutter and Python3 found"

# ── Start Backend ────────────────────────────────────────────
info "Starting FastAPI backend on port 8001..."
cd "$BACKEND_DIR"
python3 -m uvicorn main:app --host 0.0.0.0 --port 8001 --log-level info &
BACKEND_PID=$!
cd "$PROJECT_DIR"

# Wait briefly and verify backend started
sleep 2
if ! kill -0 "$BACKEND_PID" 2>/dev/null; then
    error "Backend failed to start. Check the logs above."
    exit 1
fi
ok "Backend running (PID $BACKEND_PID)"

# ── Start Flutter ────────────────────────────────────────────
info "Starting Flutter app (target: $FLUTTER_TARGET)..."
cd "$PROJECT_DIR"
flutter run -d "$FLUTTER_TARGET" &
FLUTTER_PID=$!

ok "Flutter running (PID $FLUTTER_PID)"
echo ""
info "Press Ctrl+C to stop both backend and Flutter."
echo ""

# ── Wait for processes ───────────────────────────────────────
wait $FLUTTER_PID 2>/dev/null
