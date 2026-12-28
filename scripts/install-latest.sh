#!/usr/bin/env bash
# Install or upgrade pdfannex-fixture from the latest GitHub release into TEXMFHOME.
set -euo pipefail

confirm() {
  local answer
  if ! { : < /dev/tty; } 2>/dev/null; then
    echo "install-latest.sh: no terminal to confirm on; pass --yes to skip" >&2
    exit 1
  fi
  # Shown from memory, because a piped script has no file to open.
  declare -f main confirm check_prerequisites | if command -v less >/dev/null; then less; else cat; fi
  printf 'Install the latest pdfannex-fixture release as shown? [y/N] ' > /dev/tty
  read -r answer < /dev/tty
  [[ "$answer" == [yY] ]] || { echo "Nothing was changed."; exit 1; }
}

# Names everything that is missing at once, before anything is changed.
check_prerequisites() {
  local tool missing=0
  local core='curl -fsSL https://github.com/nocona71/pdfannex/releases/latest/download/install-latest.sh | bash'
  for tool in curl unzip zipinfo; do
    command -v "$tool" >/dev/null || { missing=1; printf 'Missing: %s\n' "$tool"; }
  done
  for tool in kpsewhich mktexlsr texlua; do
    command -v "$tool" >/dev/null || { missing=1; printf 'Missing: %s (part of TeX Live)\n' "$tool"; }
  done
  if command -v kpsewhich >/dev/null && ! kpsewhich pdfannex.sty >/dev/null; then
    missing=1
    printf 'Missing: pdfannex. To install it, run:\n  %s\n' "$core"
  fi
  if ((missing)); then
    echo "pdfannex-fixture needs these. Install them, then run this command again. Nothing was changed."
    return 1
  fi
}

# Keep execution inside a function so a truncated piped download cannot run it.
main() {
  local base=https://github.com/nocona71/pdfannex-adapter-template/releases/latest/download
  local file
  check_prerequisites >&2 || exit 1
  case "$#:${1:-}" in
    0:) confirm ;;
    1:--yes) ;;
    *) echo "usage: install-latest.sh [--yes]" >&2; exit 2 ;;
  esac

  tmp="$(mktemp -d)"
  trap 'rm -rf -- "$tmp"' EXIT
  for file in pdfannex-fixture.tds.zip install-texmfhome-tds.sh; do
    curl -fsSL -o "$tmp/$file" "$base/$file"
  done
  # Check the archive before removing a working installation.
  unzip -tqq "$tmp/pdfannex-fixture.tds.zip"
  # "no recorded installation" is expected the first time.
  bash "$tmp/install-texmfhome-tds.sh" uninstall pdfannex-fixture || true
  bash "$tmp/install-texmfhome-tds.sh" install "$tmp/pdfannex-fixture.tds.zip"
}

main "$@"
