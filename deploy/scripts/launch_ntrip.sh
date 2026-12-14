#!/usr/bin/env bash
# NTRIP client (RTK corrections)
set -eo pipefail

source "$(cd "$(dirname "$0")/.." && pwd)/env.sh"

exec ros2 launch ntrip_client ntrip_client.launch.py
