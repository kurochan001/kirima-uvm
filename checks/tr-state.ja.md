# M3 CORE TR-STATE — 受け付けまたは開始から終了までのトランザクションの状態

[English](tr-state.md) · [パッチ 0036](../patches/0036-transaction-active-state.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 5.4.2.12 によれば、`uvm_transaction::is_active` が1を返すのは `begin_tr` から `end_tr` までの間だけです。
UVM 2020.3.2 は終了時刻が未設定の間は1を返すので、一度も開始していないトランザクションも動作中になります（グループ L029）。

5.4.2.9 と 5.4.2.10 によれば、`accept_tr` か `begin_tr` の後、`end_tr` の前に `enable_recording` か `disable_recording` を呼ぶとエラーになります。
UVM 2020.3.2 はメッセージなしでストリームを変えます（グループ L028、L030）。`begin_tr` と `end_tr` の間で記録を無効にすると、`end_tr` は開いているレコーダーを閉じも解放もしません。

修正モードでは、[0036](../patches/0036-transaction-active-state.patch) により、`is_active` は開始時刻も条件にします。
トランザクションは、最後の `end_tr` 以降に `accept_tr` か `begin_tr` が呼ばれたかを覚えます。
呼ばれていれば、`enable_recording` と `disable_recording` は `UVM/TR/RECORDING` をエラーとして出し、今のストリームを保つので、`end_tr` は開いているレコーダーを引き続き閉じて解放します。
ライブラリ自身はこの2つのメソッドを呼びません。マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの6件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_TR_STATE` を定義すると期待値と一致しました。
`is_active`、記録のメソッド、`accept_tr`、`begin_tr`、`end_tr` を呼ぶスイートのほかの58件は、0001 から 0036 までのビルドでどちらのモードでも同じ結果でした。

[`tr_state_controls.sv`](tr_state_controls.sv) は、1つのトランザクションで `accept_tr`、`begin_tr`、`end_tr` を2回繰り返します。
各段階で `is_active` を表示し、`disable_recording` と `enable_recording` を呼んで、`UVM/TR/RECORDING` のエラーを数えます。
2つ目のトランザクションはレコーダーを数えるストリームに記録し、`begin_tr` と `end_tr` の間で記録を無効にします。公式版と互換モードのビルドは同じ行を出しました。

| 段階 | 公式版 | 修正モード |
|---|---|---|
| 作成直後 | 動作中、エラー0件 | 停止中、エラー0件 |
| 受け付け後 | 動作中、エラー0件 | 停止中、エラー2件 |
| 開始後 | 動作中、エラー0件 | 動作中、エラー2件 |
| 終了後 | 停止中、エラー0件 | 停止中、エラー0件 |
| 2回目の受け付け後 | 停止中、エラー0件 | 停止中、エラー2件 |
| 2回目の開始後 | 動作中、エラー0件 | 動作中、エラー2件 |
| 2回目の終了後 | 停止中、エラー0件 | 停止中、エラー0件 |
| 開始後に無効にした記録 | オフ | オン |
| `end_tr` の後のレコーダー | 開いたまま | 閉じて解放済み |

3つの変異はどれも検出されました。公式版の `is_active` では作成直後と受け付け後が再び動作中になり、`end_tr` の後も状態を開いたままにするとどの終了後もエラーが出て、エラーの後もストリームを変えるとレコーダーが開いたまま残りました。

Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0038 までの全件比較の結果は [STREAM-WARN](stream-warn.ja.md#全件比較) にあります。

## 制限

- トランザクションの受け付け後または開始後に記録を切り替えるコードは、修正モードではエラーになり、ストリームは変わりません。
- `do_copy` は時刻をコピーしますが、覚えた状態はコピーしません。受け付けたトランザクションのコピーは、自身の `accept_tr` か `begin_tr` までは記録の切り替えを受け付けます。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "u36$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-6]-*.patch
done
for lib in 2020.3.2 2020.3.2-u36compat 2020.3.2-u36fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=tr_state_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/tr_state_controls.sv | grep '^UT:'
done
```

0001 から 0038 までの全件比較の手順は [STREAM-WARN](stream-warn.ja.md#再現方法) にあります。
