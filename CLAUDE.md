# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

ROS2 Jazzy workspace for driving the AJK autonomously with RTK-GNSS positioning. This repository holds workspace-level configuration only (vcstool `ajk.repos`, deploy, tools, docs); source packages live in `src/` (gitignored) and are imported with vcstool. The workspace may be cloned into any directory (e.g. `~/ajk_ros2`); scripts derive paths from their own location.

Do not write the manufacturer name or the machine category of the AJK in this repository or its packages; refer to it only as "AJK".

## Build Commands

```bash
# Full setup (apt, vcs import, .venv with pyproj, build)
tools/setup_workspace.sh            # --no-build / --skip-apt available

# Manual
vcs import --recursive src < ajk.repos
source /opt/ros/jazzy/setup.bash
source .venv/bin/activate
colcon build --symlink-install --packages-select bme_common_msgs   # must be first
source install/setup.bash
colcon build --symlink-install
```

## Running

```bash
ros2 launch ublox_gnss_driver ublox_gnss.launch.py
ros2 launch ntrip_client ntrip_client.launch.py
ros2 launch mavlink_ros2_bridge mavlink_bridge.launch.py enable_ajk_params:=true
ros2 launch look_ahead_control look_ahead_following.launch.py
ros2 launch ajk_driver ajk_driver.launch.py        # or roboteq_driver on the test rig
```

Auto start: `sudo deploy/setup_services.sh` renders `deploy/systemd/ajk-*.service.in` with the real workspace path and user. Status: `tools/check_services.sh`.

## Lint / Test

```bash
colcon test --packages-select <package_name>
colcon test-result --verbose
```

## Repository Structure

- `ajk.repos` — bme_common_msgs, ublox_gnss_driver, ntrip_client, mavlink_ros2_bridge, look_ahead_control, ajk_driver, roboteq_driver
- `deploy/` — `env.sh` (locates the workspace, `activate_venv`), launch scripts, systemd unit templates, installer
- `tools/` — workspace setup, service health check, u-blox port detection (never opens TWE-Lite/Roboteq ports)
- `doc/` — system-overview.md, deployment.md, operation.md

## Key Conventions

- **Motor command interface**: `/rc_pwm` (`UInt16MultiArray`) is `[left_pwm, right_pwm]` for both `ajk_driver` and `roboteq_driver`; keep `look_ahead_control` at `driver_mix=0`. Center 1500us, range 1000-2000us. Never run both drivers at once.
- **Engine**: `ajk_driver` follows the bridge parameter `ajk_engine` via `/parameter_events`; it must start OFF and must not be persisted.
- **Coordinate frame**: ENU per REP-103 (East=X, North=Y, yaw East=0, CCW positive).
- **pyproj / venv**: in `<workspace>/.venv`, not via rosdep. Do not add pyproj to package.xml.
- **QGC parameters**: persisted per user in `~/.ros/mavlink_bridge_params.yaml` (shared with any other workspace on the same PC).
- **Message naming (ROS2 Jazzy)**: files PascalCase, fields snake_case.
- **Documentation language**: Japanese.
