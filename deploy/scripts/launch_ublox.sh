#!/usr/bin/env bash
# u-blox GNSS driver (RTK rover + moving base); needs pyproj
set -eo pipefail

source "$(cd "$(dirname "$0")/.." && pwd)/env.sh"
activate_venv

exec ros2 launch ublox_gnss_driver ublox_gnss.launch.py
