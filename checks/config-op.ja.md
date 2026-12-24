# M3 CORE CONFIG-OP — 自動設定の操作

[English](config-op.md) · [パッチ 0098](../patches/0098-config-op.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 13.1.5.1 によれば、`apply_config_settings` は、一致するリソースを1つずつ `UVM_SET` の操作として `do_execute_op` に渡し、操作のユーザーフックがまだ有効なら `set_local` にも渡します。
UVM 2020.3.2 は `set_local` だけを呼び、その既定の実装が `do_execute_op` を呼びます。
そのため、`set_local` を上書きしたコンポーネントには操作が届かず、`disable_user_hook` も効きません（グループ L039）。

修正モードでは、[0098](../patches/0098-config-op.patch) により、両方の手順に従います。
`apply_config_settings` が `set_local` を呼ぶ間、既定の実装は操作を重ねて実行しません。
`set_local` を直接呼んだときは、これまでどおり操作を実行します。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月25日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの2件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_CONFIG_OP` を定義すると期待値と一致しました。

[`base_event_controls.sv`](base_event_controls.sv) では、値が3のフィールドに41を設定します。
公式版と互換モードのビルドは同じ行を出しました。

| コンポーネント | 公式版：操作、`set_local`、値 | 修正モード：操作、`set_local`、値 |
|---|---|---|
| `super.set_local` を呼ぶ上書き | 1、1、41 | 同じ |
| 呼ばない上書き | 0、1、3 | 1、1、41 |
| フックを止める操作 | 1、1、41 | 1、0、41 |
| `set_local` の直接の呼び出し | 1、1、41 | 同じ |

互換モードのビルドが、元に戻した変更の役を果たします。
修正の変異では、`set_local` で操作を重ねて実行すると3行、フックの状態を無視するか、適用したリソースを忘れないようにすると1行ずつ変わりました。
Verilator 5.054 も、修正モードのビルドで kirimasim と同じ48行を出しました。

0001 から 0100 までの全件の結果は [CORE-SERVICE-BASE](core-service-base.ja.md#全件比較) にあります。

## 制限

- DEVIATION の L038 の2件は、まだ失敗します。そのコンポーネントにはフィールドマクロがありません。UVM 2020.3.2 は既定では登録したフィールドの名前だけを探し、これは文書に書かれた規格との違いです。`+define+UVM_COMPONENT_CONFIG_MODE_DEFAULT=CONFIG_STRICT` とこの修正を合わせると、2件とも一致します。L039 の2件は、このマクロを付けてビルドします。
- フィールドを変えないために `super` を呼ばずに `set_local` を上書きしたコンポーネントは、操作の方も扱う必要があります。

## 再現方法

ビルドは [CORE-SERVICE-BASE](core-service-base.ja.md#再現方法) のとおりに用意します。`base_event_controls.sv` の手順もそこにあります。
