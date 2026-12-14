# AJK ROS2 ワークスペース

RTK-GNSS による測位と Pure Pursuit 経路追従で AJK を自律走行させる ROS2 Jazzy ワークスペース。
このリポジトリはワークスペース全体の構成（vcstool の `ajk.repos`、deploy、ツール、ドキュメント）を管理し、
各パッケージのソースは `src/` に `vcs import` で取得する。

システム構成は [doc/system-overview.md](doc/system-overview.md)、自動起動は
[doc/deployment.md](doc/deployment.md)、QGC での運用は [doc/operation.md](doc/operation.md) を参照。

## 必要環境

| 項目 | バージョン |
|------|-----------|
| ROS2 | Jazzy |
| OS | Ubuntu 24.04 |
| Python | 3（`pyproj` はワークスペースの `.venv` に導入） |

## 取得とセットアップ

ワークスペースはどのディレクトリに置いてもよい（スクリプトは自身の場所からパスを求める）。
以下では `~/ajk_ros2` とする。

```bash
git clone https://github.com/IgarashiBME/ajk_ros2.git ~/ajk_ros2
cd ~/ajk_ros2
tools/setup_workspace.sh            # apt、vcs import、.venv 作成、pyproj、ビルド
tools/setup_workspace.sh --no-build # ビルドを後で行う場合
```

手動で取得する場合:

```bash
cd ~/ajk_ros2
vcs import --recursive src < ajk.repos
```

## ビルド

```bash
source /opt/ros/jazzy/setup.bash
source ~/ajk_ros2/.venv/bin/activate
cd ~/ajk_ros2
colcon build --symlink-install --packages-select bme_common_msgs
source install/setup.bash
colcon build --symlink-install
source install/setup.bash
```

## 起動（手動）

```bash
ros2 launch ublox_gnss_driver ublox_gnss.launch.py
ros2 launch ntrip_client ntrip_client.launch.py
ros2 launch mavlink_ros2_bridge mavlink_bridge.launch.py enable_ajk_params:=true
ros2 launch look_ahead_control look_ahead_following.launch.py
ros2 launch ajk_driver ajk_driver.launch.py
```

試験機（Roboteq）で動かす場合は、最後の `ajk_driver` の代わりに
`ros2 launch roboteq_driver roboteq_driver.launch.py` を起動する。
`/rc_pwm` の意味（`[左, 右]`）は両ドライバで共通。

## 自動起動

```bash
cd ~/ajk_ros2
sudo deploy/setup_services.sh
sudo systemctl start ajk-ublox ajk-ntrip ajk-mavlink ajk-look-ahead ajk-driver
tools/check_services.sh
```

詳細は [doc/deployment.md](doc/deployment.md)。

## パッケージ

| パッケージ | 役割 |
|-----------|------|
| `bme_common_msgs` | カスタムメッセージ |
| `ublox_gnss_driver` | u-blox GNSS ドライバ（RTK ローバー + Moving Base） |
| `ntrip_client` | NTRIP クライアント（RTK 補正） |
| `mavlink_ros2_bridge` | QGroundControl との MAVLink ブリッジ |
| `look_ahead_control` | Pure Pursuit 経路追従制御 |
| `ajk_driver` | `/rc_pwm` を AJK の指令に変換し TWE-Lite で送信 |
| `roboteq_driver` | 試験機用 Roboteq モータードライバ（デバッグ用） |
