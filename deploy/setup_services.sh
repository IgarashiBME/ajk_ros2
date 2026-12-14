#!/usr/bin/env bash
# Install the AJK systemd services for this workspace.
#
# The unit files are generated from systemd/*.service.in with the actual
# workspace path and user, so the workspace may be cloned anywhere.
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage:
  sudo deploy/setup_services.sh [--user NAME]
      Generate the units into /etc/systemd/system, reload systemd and
      enable them (they are not started).
  deploy/setup_services.sh --render-only DIR [--user NAME]
      Only write the generated unit files into DIR (no root needed).

Options:
  --user NAME   User that runs the services (default: the sudo caller)
  -h, --help    Show this help
USAGE
}

DEPLOY_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WS_DIR="$(cd "${DEPLOY_DIR}/.." && pwd)"
SERVICES=(ajk-ublox ajk-ntrip ajk-mavlink ajk-look-ahead ajk-driver)

RUN_USER="${SUDO_USER:-$(id -un)}"
RENDER_DIR=""

while [ $# -gt 0 ]; do
  case "$1" in
    --user)
      RUN_USER="${2:?--user needs a value}"
      shift 2
      ;;
    --render-only)
      RENDER_DIR="${2:?--render-only needs a directory}"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if ! id "$RUN_USER" >/dev/null 2>&1; then
  echo "Error: user '$RUN_USER' does not exist" >&2
  exit 1
fi
if [ "$RUN_USER" = "root" ]; then
  echo "Error: refusing to run the services as root; pass --user NAME" >&2
  exit 1
fi

render() {
  local dest_dir="$1"
  local svc
  for svc in "${SERVICES[@]}"; do
    sed -e "s|@WS_DIR@|${WS_DIR}|g" -e "s|@USER@|${RUN_USER}|g" \
      "${DEPLOY_DIR}/systemd/${svc}.service.in" > "${dest_dir}/${svc}.service"
    echo "  wrote ${dest_dir}/${svc}.service"
  done
}

chmod +x "${DEPLOY_DIR}/env.sh" "${DEPLOY_DIR}"/scripts/*.sh

if [ -n "$RENDER_DIR" ]; then
  mkdir -p "$RENDER_DIR"
  render "$RENDER_DIR"
  exit 0
fi

if [[ $EUID -ne 0 ]]; then
  echo "Error: run with sudo (or use --render-only DIR)" >&2
  exit 1
fi

echo "=== AJK service installer ==="
echo "Workspace: ${WS_DIR}"
echo "User:      ${RUN_USER}"

if [ ! -f "${WS_DIR}/install/setup.bash" ]; then
  echo "WARNING: ${WS_DIR}/install/setup.bash not found; build the workspace first."
fi

render /etc/systemd/system
systemctl daemon-reload
systemctl enable "${SERVICES[@]}"

if id -nG "$RUN_USER" | grep -qw dialout; then
  echo "User '$RUN_USER' is in the dialout group."
else
  echo "WARNING: User '$RUN_USER' is NOT in the dialout group."
  echo "  Serial ports (u-blox, TWE-Lite, Roboteq) will not work."
  echo "  Fix with: sudo usermod -aG dialout $RUN_USER  (then log in again)"
fi

echo ""
echo "=== Installation complete ==="
echo "  Start all:    sudo systemctl start ${SERVICES[*]}"
echo "  Stop all:     sudo systemctl stop ${SERVICES[*]}"
echo "  Status:       tools/check_services.sh"
echo "  View logs:    journalctl -u ajk-driver -f"
echo "  Disable all:  sudo systemctl disable ${SERVICES[*]}"
