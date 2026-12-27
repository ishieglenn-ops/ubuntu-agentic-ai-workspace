#!/usr/bin/env bash
# ==============================================================================
# Hybrid Ubuntu 26.04.1 AI & Security Workstation — Provisioning Template
# ==============================================================================
# Non-interactive Bash setup template demonstrating:
#   1. Un-sandboxing Firefox via Mozilla's official APT repo (Pin-Priority: 1000)
#   2. Pre-seeding debconf for non-root Wireshark and modular kismet-core
#      (avoiding the obsolete librtlsdr2 dependency in Ubuntu 26.04)
#   3. Creating an isolated Python MCP virtual environment
#      (/home/user/.local/share/ai-mcp-venv) with wireshark-mcp, mcadb, and
#      filesystem-mcp
#   4. Initializing a sandboxed project folder with a progress.md state file
#
# Usage:
#   ./scripts/setup-env.sh [--dry-run] [--skip-apt] [--skip-firefox]
#
# Environment overrides (all default to sanitized /home/user/ paths):
#   TARGET_USER     Non-root Linux user added to capture groups (default: user)
#   WORKSPACE_ROOT  Sandboxed workspace directory
#   MCP_VENV_DIR    Isolated Python MCP virtual environment path
# ==============================================================================

set -euo pipefail

export DEBIAN_FRONTEND=noninteractive

TARGET_USER="${TARGET_USER:-user}"
WORKSPACE_ROOT="${WORKSPACE_ROOT:-/home/user/projects/ubuntu-agentic-ai-workspace}"
MCP_VENV_DIR="${MCP_VENV_DIR:-/home/user/.local/share/ai-mcp-venv}"
CAPTURE_DIR="${CAPTURE_DIR:-/home/user/captures}"

DRY_RUN=false
SKIP_APT=false
SKIP_FIREFOX=false

CORE_APT_PACKAGES=(
  git
  python3
  python3-venv
  python3-pip
  curl
  gpg
  jq
  ripgrep
  arp-scan
  adb
  scrcpy
  usbmuxd
  flatpak
  tshark
  wireshark
  kismet-core
  kismet-capture-linux-wifi
  kismet-capture-linux-bluetooth
)

MCP_PYTHON_PACKAGES=(
  wireshark-mcp
  mcadb
  filesystem-mcp
)

log() {
  printf '[setup-env] %s\n' "$*"
}

run_cmd() {
  if [[ "${DRY_RUN}" == "true" ]]; then
    printf '[dry-run] %s\n' "$*"
  else
    "$@"
  fi
}

usage() {
  cat <<'EOF'
Usage: ./scripts/setup-env.sh [OPTIONS]

Options:
  --dry-run       Print provisioning actions without modifying the system
  --skip-apt      Skip APT package installation and debconf pre-seeding
  --skip-firefox  Skip Mozilla APT repository pinning and Firefox Snap removal
  -h, --help      Show this help message
EOF
}

parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --dry-run)
        DRY_RUN=true
        shift
        ;;
      --skip-apt)
        SKIP_APT=true
        shift
        ;;
      --skip-firefox)
        SKIP_FIREFOX=true
        shift
        ;;
      -h|--help)
        usage
        exit 0
        ;;
      *)
        printf '[setup-env] Unknown option: %s\n' "$1" >&2
        usage >&2
        exit 1
        ;;
    esac
  done
}

unsandbox_firefox_apt() {
  if [[ "${SKIP_FIREFOX}" == "true" || "${SKIP_APT}" == "true" ]]; then
    log "Skipping Mozilla Firefox APT pinning."
    return
  fi

  log "Configuring Mozilla APT repository with Pin-Priority: 1000 to prevent Snap reinstall loops..."
  run_cmd sudo install -d -m 0755 /etc/apt/keyrings

  if [[ "${DRY_RUN}" == "true" ]]; then
    printf '[dry-run] wget -q https://packages.mozilla.org/apt/repo-signing-key.gpg -O- | sudo tee /etc/apt/keyrings/packages.mozilla.org.asc >/dev/null\n'
    printf '[dry-run] write /etc/apt/sources.list.d/mozilla.list (packages.mozilla.org)\n'
    printf '[dry-run] write /etc/apt/preferences.d/mozilla (Pin-Priority: 1000)\n'
  else
    wget -q https://packages.mozilla.org/apt/repo-signing-key.gpg -O- \
      | sudo tee /etc/apt/keyrings/packages.mozilla.org.asc >/dev/null

    cat <<'EOF' | sudo tee /etc/apt/sources.list.d/mozilla.list >/dev/null
deb [signed-by=/etc/apt/keyrings/packages.mozilla.org.asc] https://packages.mozilla.org/apt mozilla main
EOF

    cat <<'EOF' | sudo tee /etc/apt/preferences.d/mozilla >/dev/null
Package: *
Pin: origin packages.mozilla.org
Pin-Priority: 1000
EOF
  fi

  log "Removing Firefox Snap wrapper (if installed) and installing native APT Firefox..."
  if command -v snap >/dev/null 2>&1; then
    run_cmd sudo snap remove --purge firefox || true
  fi
  run_cmd sudo apt-get update -qq
  run_cmd sudo apt-get install -y --no-install-recommends firefox
}

preseed_and_install_packages() {
  if [[ "${SKIP_APT}" == "true" ]]; then
    log "Skipping debconf pre-seeding and APT installation (--skip-apt)."
    return
  fi

  if ! command -v apt-get >/dev/null 2>&1; then
    log "apt-get not found; install dependencies manually."
    return
  fi

  log "Pre-seeding debconf selections for non-root Wireshark and modular Kismet..."
  if [[ "${DRY_RUN}" == "true" ]]; then
    printf '[dry-run] debconf-set-selections << wireshark-common/install-setuid=true, kismet-capture-common/install-setuid=true, install-users=%s\n' "${TARGET_USER}"
  else
    sudo debconf-set-selections <<EOF
wireshark-common wireshark-common/install-setuid boolean true
kismet-capture-common kismet-capture-common/install-setuid boolean true
kismet-capture-common kismet-capture-common/install-users string ${TARGET_USER}
EOF
  fi

  log "Installing core dev, mobile forensics, and modular networking packages..."
  run_cmd sudo apt-get update -qq
  run_cmd sudo apt-get install -y --no-install-recommends "${CORE_APT_PACKAGES[@]}"

  log "Adding ${TARGET_USER} to wireshark and kismet capture groups (if present)..."
  run_cmd sudo usermod -aG wireshark,kismet "${TARGET_USER}" || true
}

setup_mcp_venv() {
  log "Creating isolated Python MCP virtual environment at ${MCP_VENV_DIR}..."
  run_cmd mkdir -p "$(dirname "${MCP_VENV_DIR}")"

  if [[ ! -d "${MCP_VENV_DIR}" ]]; then
    run_cmd python3 -m venv "${MCP_VENV_DIR}"
  else
    log "MCP virtual environment already exists; skipping creation."
  fi

  log "Installing MCP servers (${MCP_PYTHON_PACKAGES[*]}) into ${MCP_VENV_DIR}..."
  run_cmd "${MCP_VENV_DIR}/bin/pip" install --quiet --upgrade pip
  run_cmd "${MCP_VENV_DIR}/bin/pip" install --quiet "${MCP_PYTHON_PACKAGES[@]}"
}

init_sandbox_workspace() {
  local progress_file="${WORKSPACE_ROOT}/progress.md"

  log "Initializing sandboxed workspace at ${WORKSPACE_ROOT}..."
  run_cmd mkdir -p \
    "${WORKSPACE_ROOT}" \
    "${WORKSPACE_ROOT}/sandbox" \
    "${WORKSPACE_ROOT}/logs" \
    "${WORKSPACE_ROOT}/.cache" \
    "${CAPTURE_DIR}"

  run_cmd chmod 750 "${WORKSPACE_ROOT}"
  run_cmd chmod 700 "${WORKSPACE_ROOT}/sandbox" "${WORKSPACE_ROOT}/logs" "${WORKSPACE_ROOT}/.cache" "${CAPTURE_DIR}"

  if [[ ! -f "${progress_file}" ]]; then
    log "Creating session handoff ledger at ${progress_file}..."
    if [[ "${DRY_RUN}" == "true" ]]; then
      printf '[dry-run] write starter %s\n' "${progress_file}"
    else
      cat <<'EOF' > "${progress_file}"
# Session Progress & Context Handoff

Use this file to keep AI desktop sessions modular and prevent rolling 5-hour
context bloat. Summarize completed milestones, active blockers, and the exact
next action before opening a fresh thread.

## Active Objective
- Initialize hybrid Ubuntu 26.04.1 AI & defensive security workspace.

## Completed
- [ ] Provisioned native APT Firefox (`Pin-Priority: 1000`)
- [ ] Installed non-root Wireshark and modular `kismet-core`
- [ ] Built isolated MCP venv (`/home/user/.local/share/ai-mcp-venv`)
- [ ] Wired `configs/mcp-config-example.json` and `configs/agent-permissions.json`

## Next Actions
- Run `/usr/bin/firefox --migration` if importing Chrome bookmarks/history.
- Verify MCP bridge connectivity from desktop AI clients.
EOF
    fi
  else
    log "Existing ${progress_file} found; leaving untouched."
  fi
}

main() {
  parse_args "$@"
  unsandbox_firefox_apt
  preseed_and_install_packages
  setup_mcp_venv
  init_sandbox_workspace

  log "Provisioning complete."
  log "Next steps:"
  log "  1. Log out and back in so wireshark/kismet group memberships take effect."
  log "  2. Optionally migrate Chrome data into APT Firefox: /usr/bin/firefox --migration"
  log "  3. Install GPXSee via Flatpak if needed: flatpak install flathub org.gpxsee.GPXSee"
  log "  4. Copy configs/mcp-config-example.json entries into your desktop AI client."
}

main "$@"
