#!/usr/bin/env bash
# Common environment for the AJK services. Source this file; it locates the
# workspace from its own path, so the workspace may live in any directory.

AJK_WS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export AJK_WS_DIR

# ROS setup scripts may read unset variables, so relax nounset while sourcing.
case $- in *u*) _ajk_nounset=1; set +u ;; *) _ajk_nounset=0 ;; esac
# shellcheck source=/dev/null
source /opt/ros/jazzy/setup.bash
# shellcheck source=/dev/null
source "${AJK_WS_DIR}/install/setup.bash"
[ "$_ajk_nounset" -eq 1 ] && set -u
unset _ajk_nounset

export ROS_AUTOMATIC_DISCOVERY_RANGE=LOCALHOST
export ROS_DOMAIN_ID=0

# Activate the workspace venv (pyproj) for nodes that need it.
activate_venv() {
  # shellcheck source=/dev/null
  source "${AJK_WS_DIR}/.venv/bin/activate"
  local site_packages
  site_packages="$(python3 -c 'import sysconfig; print(sysconfig.get_path("purelib"))')"
  export PYTHONPATH="${site_packages}:${PYTHONPATH:-}"
}
