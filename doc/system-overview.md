# システム構成

## 全体の流れ

```
QGroundControl ──MAVLink UDP──> mavlink_ros2_bridge
                                   │ /mav/mission, /mav/modes
                                   │ /parameter_events (QGC パラメータ)
                                   v
ublox_gnss_driver ──/gnss/solution──> look_ahead_control
   ^                                   │ /rc_pwm [左, 右]  (driver_mix=0)
   │ /ntrip_rtcm                       v
ntrip_client                 ┌─────────┴──────────┐
                             v                    v
                         ajk_driver         roboteq_driver
                             │ TWE-Lite           │ USB シリアル
                             v                    v
                            AJK               試験機（Roboteq）
```

- 制御側は ROS の規約どおり ENU 座標系（東=X、北=Y、ヨーは東=0・反時計回り正）。
- `look_ahead_control` は `driver_mix=0`（ノード内で左右に振り分け）で使い、
  `/rc_pwm` には `[左 PWM, 右 PWM]` を出す。中立 1500us、範囲 1000〜2000us。
- `ajk_driver` と `roboteq_driver` は同じ `/rc_pwm` を受けるので、試験機で確認した
  制御経路とパラメータの意味がそのまま AJK に当てはまる。同時に起動しないこと。

## ajk_driver

詳細は `src/ajk_driver/README.md`。

- `前後進 = (左 + 右) / 2`、`旋回 = (右 − 左) / 2` を正規化値で計算し、512 を中立とした
  AJK の指令値（170〜852）に変換する。右が速い（反時計回り）と左旋回。
- 60ms 周期で 36 バイトのフレームを 1 バイトずつ（0.8ms 間隔）送る。`/rc_pwm` がなくても
  送り続け、1 秒途絶えると中立を送る。
- エンジンは `mavlink_ros2_bridge` の QGC パラメータ `ajk_engine` に従う（`/parameter_events` 経由）。
  起動時・シリアル再接続時は必ず OFF から始まる。
- 終了時（Ctrl+C、systemd の停止）は中立・エンジン OFF を送ってから終わる。

## QGC パラメータ

`mavlink_ros2_bridge` が QGC のパラメータを `~/.ros/mavlink_bridge_params.yaml` に保存し、
`look_ahead_control` は起動時にこのファイルを読む。保存ファイルは PC（ユーザー）ごとに 1 つなので、
ボートなど別の機体と同じ PC で実機制御を行わないこと。

`ajk_engine` は保存しないパラメータとして扱い、`enable_ajk_params:=true` のときだけ QGC に表示する
（deploy の `launch_mavlink.sh` で指定済み）。ブリッジは起動時に必ず 0 から始め、保存ファイルにも書かない。
ajk_driver は `/parameter_events` での即時反映に加え、1 秒ごとにブリッジへ値を問い合わせ、
ブリッジの停止・再起動や `ajk_engine` 未公開のときはエンジン OFF にする。

## 既知の制約

- QGC との通信が切れても自律走行は止まらない（ブリッジに通信途絶の監視がない）。
- `ublox_gnss_driver` はアンテナ位置の補正で roll=pitch=0 を仮定しており、傾斜地では
  アンテナ高に応じて水平位置がずれる。
- 後退走行は look_ahead_control の作業ブランチ `feature/backward` で対応中（`allow_backward:=1.0` は
  `launch_look_ahead.sh` で指定済み。対応前の look_ahead_control では無視され、前進のみ）。
  AJK の旋回値は後退中も左右の意味が変わらないため、ajk_driver が後退中だけ旋回値を反転する
  （`reverse_steering_flip`、既定 true。ROS 1 と同じ動作）。
- 無線は一方向で、AJK からの応答（エンジン状態など）は取得できない。送信が止まったときの
  停止は AJK 側の通信途絶処理に依存する。
