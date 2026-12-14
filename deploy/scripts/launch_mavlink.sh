#!/usr/bin/env bash
# MAVLink bridge for QGC. enable_ajk_params exposes the AJK-only
# parameters (ajk_engine); bridges without that argument simply ignore it.
set -eo pipefail

source "$(cd "$(dirname "$0")/.." && pwd)/env.sh"

exec ros2 launch mavlink_ros2_bridge mavlink_bridge.launch.py enable_ajk_params:=true
