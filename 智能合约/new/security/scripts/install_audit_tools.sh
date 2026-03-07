#!/usr/bin/env bash
set -euo pipefail

need_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "missing required command: $1" >&2
    exit 2
  fi
}

install_semgrep() {
  if command -v semgrep >/dev/null 2>&1; then
    echo "[ok] semgrep already installed: $(command -v semgrep)"
    return 0
  fi
  if command -v brew >/dev/null 2>&1; then
    echo "[install] semgrep via homebrew"
    brew install semgrep
    if command -v semgrep >/dev/null 2>&1; then
      return 0
    fi
  fi
  need_cmd python3
  echo "[install] semgrep via pip user install (--break-system-packages)"
  python3 -m pip install --user --break-system-packages --upgrade semgrep
}

install_echidna() {
  if command -v echidna-test >/dev/null 2>&1 || command -v echidna >/dev/null 2>&1; then
    echo "[ok] echidna already installed: $(command -v echidna-test || command -v echidna)"
    return 0
  fi
  if command -v brew >/dev/null 2>&1; then
    echo "[install] echidna via homebrew"
    brew install echidna
    return 0
  fi
  echo "[warn] echidna not installed and brew unavailable; install manually" >&2
  return 1
}

install_mythril() {
  if command -v myth >/dev/null 2>&1; then
    echo "[ok] mythril already installed: $(command -v myth)"
    return 0
  fi
  if command -v brew >/dev/null 2>&1; then
    echo "[install] mythril via homebrew"
    if brew install mythril; then
      if command -v myth >/dev/null 2>&1; then
        return 0
      fi
    fi
  fi
  need_cmd python3
  echo "[install] mythril via pip user install (--break-system-packages)"
  if python3 -m pip install --user --break-system-packages --upgrade mythril; then
    return 0
  fi
  echo "[warn] mythril installation failed; continuing without mythril" >&2
  return 1
}

main() {
  install_semgrep
  install_echidna
  install_mythril || true

  echo "[verify] semgrep: $(command -v semgrep || echo missing)"
  echo "[verify] echidna-test: $(command -v echidna-test || echo missing)"
  echo "[verify] echidna: $(command -v echidna || echo missing)"
  echo "[verify] myth: $(command -v myth || echo missing)"
}

main "$@"
