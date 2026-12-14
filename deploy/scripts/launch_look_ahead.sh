#!/usr/bin/env bash
# Path following (look_ahead_control, driver_mix=0 => /rc_pwm [L, R]); needs pyproj
# allow_backward: back up instead of pivoting when the target is behind
# (look_ahead_control feature/backward; older versions ignore the argument).
set -eo pipefail

source "$(cd "$(dirname "$0")/.." && pwd)/env.sh"
activate_venv

exec ros2 launch look_ahead_control look_ahead_following.launch.py allow_backward:=1.0
