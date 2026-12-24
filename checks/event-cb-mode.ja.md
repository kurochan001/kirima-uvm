# M3 READ EVENT-CB-MODE — 無効にしたイベントのコールバック

[English](event-cb-mode.md) · [パッチ 0103](../patches/0103-event-cb-mode.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 10.7.1.2.2 によれば、`callback_mode` でコールバックの有効と無効を切り替えます。
UVM 2020.3.2 の `uvm_event` の `trigger` は、イベントに加えたコールバックの `pre_trigger` と `post_trigger` を、この設定を見ずに呼びます。
そのため、無効にしたコールバックも動き、トリガーを止めることもできます（グループ I020）。

修正モードでは、[0103](../patches/0103-event-cb-mode.patch) により、順番が来たときに無効なコールバックを飛ばします。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月25日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの1件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_EVENT_CB_MODE` を定義すると期待値と一致しました。

[`read_base_controls.sv`](read_base_controls.sv) では、2つのコールバック `a` と `b` を持つイベントをトリガーします。
公式版と互換モードのビルドは同じ行を出しました。

| コールバック | 公式版 | 修正モード |
|---|---|---|
| 両方とも有効 | 両方が動く | 同じ |
| `a` が無効 | 両方が動く | `b` だけが動く |
| `a` が無効で、その `pre_trigger` は1を返す | トリガーが止まる | `b` だけが動き、トリガーされる |
| `a` が有効で、その `pre_trigger` は1を返す | トリガーが止まる | 同じ |
| `a` が `pre_trigger` で `b` を無効にする | 両方が動く | `a` だけが動く |

互換モードのビルドが、元に戻した変更の役を果たします。
設定を無視する変異では、4行が変わりました。
Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0110 までの全件の結果は [PAYLOAD-SETTERS](payload-setters.ja.md#全件比較) にあります。

## 再現方法

ビルドは [PAYLOAD-SETTERS](payload-setters.ja.md#再現方法) のとおりに用意します。`read_base_controls.sv` の手順もそこにあります。
