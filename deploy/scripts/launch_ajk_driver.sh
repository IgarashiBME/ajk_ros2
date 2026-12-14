#!/usr/bin/env bash
# AJK driver: /rc_pwm [L, R] -> TWE-Lite
set -eo pipefail

source "$(cd "$(dirname "$0")/.." && pwd)/env.sh"

exec ros2 launch ajk_driver ajk_driver.launch.py
