# M3 CORE FIELD-OP — set の前と flush の後の uvm_field_op

[English](field-op.md) · [パッチ 0030](../patches/0030-field-op-state-checks.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 5.7.2.3 によれば、`uvm_field_op::get_op_name` は、`set` が一度も呼ばれていないか、`set` より後に `flush` が呼ばれたときにエラーを出します。
UVM 2020.3.2 は最後の操作の種類の名前をメッセージなしで返し、`flush` もその種類を残します（グループ L025、2件）。
5.7.2.7 によれば、`user_hook_enabled` はユーザーフックのビットを返し、そのビットの既定値は1で、`disable_user_hook` だけが0にします。UVM 2020.3.2 は `set` の前と `flush` の後に `UVM/FIELD_OP/GET_USER_HOOK` をエラーとして出し、0を返します（グループ L026、2件）。

修正モードでは、[0030](../patches/0030-field-op-state-checks.patch) により、操作が設定されていないとき、`get_op_name` は `get_op_type`、`get_policy`、`get_rhs` のエラーと同じように `UVM/FIELD_OP/GET_OP_NAME` をエラーとして出し、空の名前を返します。`user_hook_enabled` はメッセージなしでビットを返します。
ライブラリが `user_hook_enabled` を呼ぶのは `set` の後だけです。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの4件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_FIELD_OP` を定義すると期待値と一致しました。
`uvm_field_op` か `do_execute_op` を使うスイートのほかの38件は、0001 から 0030 までのビルドでどちらのモードでも同じ結果でした。

[`field_op_controls.sv`](field_op_controls.sv) は、`set` の前、`set(UVM_PRINT)` の後、`disable_user_hook` の後、`flush` の後、`set(UVM_COPY)` の後に、`uvm_field_op` の名前とユーザーフックのビットを問い合わせます。キャッチャーがエラーをそれぞれ ID を示す行にします。
公式版では修正を再現できないので、対照に定義はありません。公式版と互換モードのビルドは同じ行を出しました。修正モードのビルドが異なったのは、`set` の前と `flush` の後だけでした。

| 状態 | 公式版 | 修正モード |
|---|---|---|
| `set` の前 | `GET_USER_HOOK` のエラー、名前 `''`、フック 0 | `GET_OP_NAME` のエラー、名前 `''`、フック 1 |
| `set(UVM_PRINT)` の後 | 名前 `print`、フック 1 | 同じ |
| `disable_user_hook` の後 | 名前 `print`、フック 0 | 同じ |
| `flush` の後 | `GET_USER_HOOK` のエラー、名前 `print`、フック 0 | `GET_OP_NAME` のエラー、名前 `''`、フック 1 |
| `set(UVM_COPY)` の後 | 名前 `copy`、フック 1 | 同じ |

2種類の変異はどちらも出力を変えました。`user_hook_enabled` の公式版の条件を残すとそのエラーとフックの0が戻り、空の名前を返さずにエラーだけを出すと `flush` の後に `print` を返しました。

Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0033 までの全件比較の結果は [HEARTBEAT](heartbeat.ja.md#全件比較) にあります。

## 制限

- 修正モードでは、設定されていない操作の `get_op_name` を呼ぶコードにエラーが出ます。公式版が最後の操作の名前を返していたところでは、空の名前が返ります。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "o30$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/0030-*.patch
done
for lib in 2020.3.2 2020.3.2-o30compat 2020.3.2-o30fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=field_op_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/field_op_controls.sv | grep '^UT:'
done
```

0001 から 0033 までの全件比較の手順は [HEARTBEAT](heartbeat.ja.md#再現方法) にあります。
