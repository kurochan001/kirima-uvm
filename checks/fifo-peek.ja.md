# M3 CORE FIFO-PEEK — FIFO の取得の分析ポート

[English](fifo-peek.md) · [パッチ 0042](../patches/0042-fifo-peek-get-ap.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 12.2.8.1.6 によれば、`uvm_tlm_fifo` の `get`、`try_get`、`peek`、`try_peek` を通ったトランザクションは `get_ap` に書き込まれます。
UVM 2020.3.2 は `get` と `try_get` のときだけ書き込みます（グループ L037）。

修正モードでは、[0042](../patches/0042-fifo-peek-get-ap.patch) により、`peek` は返すトランザクションをすべて `get_ap` に書き込み、`try_peek` は成功したときに書き込みます。
そのため `get_ap` の購読者は、トランザクションを peek のたびに1回、取得したときにもう1回受け取ります。マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの2件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_FIFO_PEEK` を定義すると期待値と一致しました。
TLM の FIFO か `get_ap` を使うスイートのほかの57件は、0001 から 0042 までのビルドでどちらのモードでも同じ結果でした。

[`fifo_peek_controls.sv`](fifo_peek_controls.sv) は、FIFO の `get_ap` を、書き込まれたトランザクションをすべて保持する分析 FIFO につなぎます。
`peek`、`try_peek`、`get`、`try_get` を順に呼び、空の FIFO で `try_peek` を、後の put を待つ `peek` を呼びます。
各手順の後に、`get_ap` に書き込まれたトランザクションと FIFO に残る数を出します。公式版と互換モードのビルドは同じ行を出しました。

| 手順 | 公式版 | 修正モード |
|---|---|---|
| 11 の `peek` | 書き込みなし、残り2 | 11 を書き込み、残り2 |
| 11 の `try_peek` | 書き込みなし、残り2 | 11 を書き込み、残り2 |
| 11 の `get` | 11 を書き込み、残り1 | 同じ |
| 22 の `try_get` | 22 を書き込み、残り0 | 同じ |
| 空の FIFO での `try_peek` | 失敗、書き込みなし | 同じ |
| 33 を待つ `peek` | 5 ns で戻り、書き込みなし | 5 ns で戻り、33 を書き込み |

`put_ap` に書き込む変異では、3つの peek で `get_ap` に何も書き込まれませんでした。

Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0046 までの全件比較の結果は [CB-NEXT](cb-next.ja.md#全件比較) にあります。

## 制限

- `get_ap` のトランザクションを数えるコードは、修正モードでは成功した peek ごとに1つ多く数えます。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "a42$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-2]-*.patch
done
for lib in 2020.3.2 2020.3.2-a42compat 2020.3.2-a42fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=fifo_peek_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/fifo_peek_controls.sv | grep '^UT:'
done
```

0001 から 0046 までの全件比較の手順は [CB-NEXT](cb-next.ja.md#再現方法) にあります。
