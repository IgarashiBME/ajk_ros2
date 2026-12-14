# 運用手順

QGroundControl (QGC) を使った AJK の自律走行の手順。

## 自律走行の流れ

1. 全ノードを起動する（手動起動は [README.md](../README.md)、自動起動は [deployment.md](deployment.md)）。
2. QGC の Plan ビューでウェイポイントミッションを作成し、アップロードする
   （コマンドは `MAV_CMD_NAV_WAYPOINT`）。
3. 必要ならエンジンを ON にする（次節）。
4. QGC でモードを Auto にし、ARM する。ウェイポイントを順に追従する。
5. 全ウェイポイントに到達すると停止し、自動で DISARM される。

## エンジンの ON / OFF

QGC の Parameters 画面で `ajk_engine` を変更する（1 = ON、0 = OFF）。

- `ajk_engine` は保存されず、ブリッジの起動時は必ず 0。
- `ajk_driver` は起動時・シリアル再接続時に必ず OFF から始まる。
- 本体を再起動すると、QGC の表示が 1 のまま残ることがある（実際は OFF）。
  その場合は **一度 0 にしてから 1 にする**。表示を確かめたいときは、パラメータ画面で
  全体の再読み込み（Refresh）を行う。
- QGC の「パラメータをファイルから読み込む」機能で `ajk_engine=1` を含むファイルを読み込むと、
  その時点でエンジン ON が送られる。保存ファイルから `ajk_engine` を除外すること。
- QGC の値は指令値であり、実際のエンジン状態は取得できない。
- ブリッジが停止・応答しなくなると、ajk_driver は約 2〜4 秒でエンジン OFF にする。
  ブリッジだけが再起動した場合も OFF になるので、必要なら再度 0→1 で ON にする。

## QGC パラメータ（主なもの）

変更値は `~/.ros/mavlink_bridge_params.yaml` に保存される（`ajk_engine` を除く）。

| パラメータ | 説明 |
|-----------|------|
| `Kp`, `Kcte`, `Ki`, `Kd` | ステアリングのゲイン |
| `look_ahead` | Look-ahead 距離 (m) |
| `pivot_threshold` | その場旋回に切り替える角度誤差 (度) |
| `wp_arrival_dist` | ウェイポイント到達判定距離 (m) |
| `throttle_range` | 直進時の PWM 幅 (us) |
| `pivot_range` | その場旋回時の PWM 幅 (us) |
| `driver_mix` | **0 のまま使う**（`/rc_pwm` を `[左, 右]` にする） |
| `pwm_center`, `pwm_min`, `pwm_max` | PWM の中立と上下限 (us) |

AJK の指令値への換算（最大時の 512 からの差、既定 前後進 300・旋回 288）は
`ajk_driver` の launch 引数 `translation_max`、`steering_max` で調整する。

## 安全上の注意

- QGC との通信が切れても自律走行は止まらない。手元で停止できる手段を必ず用意する。
- 初めての動作確認は、機体を浮かせるなど走り出しても安全な状態で行う。
- `ajk_driver` と `roboteq_driver` を同時に起動しない。
