# systemd による自動起動

`deploy/` の内容で、AJK の 5 つのノードを OS 起動時に自動実行する。
ユニットファイルはインストール時に、実際のワークスペースの場所と実行ユーザーを埋め込んで生成する。
そのためワークスペースはどこに clone してもよい。

## ファイル構成

```
deploy/
├── env.sh                      # 共通環境（自身の場所からワークスペースを特定）
├── setup_services.sh           # インストーラ
├── scripts/
│   ├── launch_ublox.sh         # u-blox GNSS（venv を有効化）
│   ├── launch_ntrip.sh         # NTRIP クライアント
│   ├── launch_mavlink.sh       # MAVLink ブリッジ（enable_ajk_params:=true）
│   ├── launch_look_ahead.sh    # 経路追従制御（venv を有効化）
│   └── launch_ajk_driver.sh    # AJK ドライバ
└── systemd/
    └── ajk-*.service.in        # ユニットのひな形（@WS_DIR@, @USER@ を置換）
```

## サービス一覧

| サービス | 起動スクリプト | ノード |
|---------|--------------|-------|
| `ajk-ublox` | `launch_ublox.sh` | `/rtk_rover_node`, `/moving_base_node` |
| `ajk-ntrip` | `launch_ntrip.sh` | `/ntrip_client_node` |
| `ajk-mavlink` | `launch_mavlink.sh` | `/mavlink_bridge_node` |
| `ajk-look-ahead` | `launch_look_ahead.sh` | `/look_ahead_following` |
| `ajk-driver` | `launch_ajk_driver.sh` | `/ajk_driver_node` |

サービス名は `ajk-` で始まるので、同じ PC にボートの `ros2-*` サービスがあっても名前は衝突しない。
ただし QGC パラメータの保存ファイルは共有されるため、同じ PC で両方を実機制御に使わないこと。

## インストール

```bash
cd ~/ajk_ros2
sudo deploy/setup_services.sh            # 実行ユーザーは sudo を実行したユーザー
sudo deploy/setup_services.sh --user kikai
```

`setup_services.sh` は次を行う（起動はしない）。

1. `env.sh` と `scripts/*.sh` に実行権限を付与
2. `systemd/ajk-*.service.in` からユニットを生成し `/etc/systemd/system/` に書き出す
3. `systemctl daemon-reload` と `enable`
4. 実行ユーザーが `dialout` グループに属しているか確認

生成されるユニットだけ確認したい場合（root 不要）:

```bash
deploy/setup_services.sh --render-only /tmp/ajk-units
```

ワークスペースを移動した場合は、インストールをやり直すこと。

## 操作

```bash
sudo systemctl start ajk-ublox ajk-ntrip ajk-mavlink ajk-look-ahead ajk-driver
sudo systemctl stop  ajk-ublox ajk-ntrip ajk-mavlink ajk-look-ahead ajk-driver
tools/check_services.sh                 # systemd・ノード・トピックの状態一覧
journalctl -u ajk-driver -f             # ログ
sudo systemctl disable ajk-ublox ajk-ntrip ajk-mavlink ajk-look-ahead ajk-driver
```

`ajk-driver` は停止時に中立・エンジン OFF を送ってから終了する。

## 試験機（Roboteq）で使う場合

`ajk-driver` を止め、`roboteq_driver` を手動で起動する。

```bash
sudo systemctl stop ajk-driver
ros2 launch roboteq_driver roboteq_driver.launch.py
```

## u-blox のポート設定

```bash
tools/configure_ublox_ports.py            # 検出結果と変更内容の表示のみ
tools/configure_ublox_ports.py --write    # src/ublox_gnss_driver の launch 既定値を書き換え
```

全シリアルデバイスを開いて UBX を調べるが、TWE-Lite と Roboteq（by-id 名で判定）は開かない。
除外を追加するには `--exclude '/dev/serial/by-id/...'` を指定する。

## 前提条件

- ワークスペースがビルド済み（`install/` が存在）
- `.venv` に pyproj が導入済み（`tools/setup_workspace.sh` で作成）
- 実行ユーザーが `dialout` グループに属している
