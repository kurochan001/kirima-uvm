# M3 CORE CB-NEXT — 最後の callback の後のイテレーター

[English](cb-next.md) · [パッチ 0046](../patches/0046-callback-next-exhausted.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 10.7.2.4.3 によれば、`uvm_callbacks::get_next` は callback がもうないと分かったら、`get_first` がイテレーターを戻すまで null を返し続けます。
UVM 2020.3.2 はイテレーターを最後の callback の後に置き、その後の呼び出しのたびに1つ進めます。そのあと callback を足すと、後の `get_next` がそのどれかを返し、それより前のものを飛ばします（グループ L035）。

修正モードでは、[0046](../patches/0046-callback-next-exhausted.patch) により、`get_next` は callback がもうないと分かるとイテレーターを `int` の最大値にし、その値のイテレーターは進めません。
`get_prev` はそのイテレーターを、`int` の最大値から数え下ろすのではなく、最後の callback から始めます。`get_next` が末尾を1回過ぎたあとの公式版の `get_prev` と同じです。マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの2件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_CB_NEXT` を定義すると期待値と一致しました。
callback を使うスイートのほかの848件は、0001 から 0046 までのビルドでどちらのモードでも同じ結果でした。ただし、0039 と 0044 が直す5件は除きます。

[`cb_next_controls.sv`](cb_next_controls.sv) は、場面ごとに別のオブジェクトを使います。
オブジェクト、空のキュー、`uvm_callback_iter`、typewide のキューについて、`get_next` で最後の callback を過ぎ、callback を足して、もう一度 `get_next` を呼びます。
次に、`get_next` が末尾を過ぎたあとに `get_prev` を呼びます。公式版と互換モードのビルドは同じ行を出しました。

| 場面 | 公式版 | 修正モード |
|---|---|---|
| `a`、`b` の末尾を過ぎ、`c`、`d`、`e` を足して `get_next` を3回 | `d`、`e`、null | null、null、null |
| 空のキューで `get_next` を2回、`e1`〜`e4` を足して2回 | `e4`、null | null、null |
| `uvm_callback_iter` で末尾を過ぎ、2つ足して `next` を2回 | `i3`、null | null、null |
| typewide の `t1` の末尾を過ぎ、`t2`、`t3` を足して1回 | `t3` | null |
| それぞれの後の `get_first` | 最初の callback | 同じ |
| `p1`、`p2` の末尾を過ぎたあと `get_prev` を4回 | `p2`、`p1`、null、null | 同じ |
| `q1`、`q2` の末尾を過ぎ、`q3` を足したあと `get_prev` を2回 | `q2`、`q1` | `q3`、`q2` |
| `r1`〜`r3` の末尾を過ぎ、`r3` を消したあと `get_prev` を2回 | `r2`、`r1` | 同じ |
| `QUEUEGET` の警告 | 1件 | 0件 |
| 6つのオブジェクトの callback を `get_first` のループで数えた数 | 5、4、3、2、3、2 | 同じ |

公式版の警告は最後の場面で出ます。`get_prev` が、消した位置を最初に読むためです。

修正モードのマクロを2通りに変えても試しました。イテレーターを最後の callback の後に残すと、公式版と同じ行に戻りました。`get_prev` を最後の callback の1つ後から始めると、`QUEUEGET` の警告が3件出ました。

Verilator 5.054 は、修正モードのビルドで kirimasim と同じ行を出しました。
公式版では最初の7行を出したあと、callback を消した場面で、`get_prev` の中（`uvm_callback.svh` の 1094 行目）の null ポインター参照で止まりました。
消した位置では `uvm_queue::get` が null を返し、Verilator ではその null の `$cast` が成功して、`get_prev` が null のハンドルで `callback_mode` を呼びます。
kirimasim ではこの `$cast` が失敗し、`get_prev` は先へ進みます。修正モードの `get_prev` はこの位置を読みません。

### 全件比較

4並列、既定シード、`UVM_NO_DPI`、1件あたり900秒で全件を実行しました。0001 から 0046 までの互換モードのビルドは、2,829件すべてで判定と理由が公式版と一致し、出力のある2,517件すべてで出力全体も一致しました。
[STREAM-WARN](stream-warn.ja.md#全件比較) の 0001 から 0038 までの修正モードのビルドと比べると、0001 から 0046 までの修正モードのビルドで変わったのは16件だけで、16件とも一致するようになりました。
[PORT-BASE](port-base.ja.md) の4件、[POOL-LOOKUP](pool-lookup.ja.md) の2件、[FREE-STREAM](free-stream.ja.md) の1件、[FIFO-PEEK](fifo-peek.ja.md) の2件、[POOL-PRECEDENCE](pool-precedence.ja.md) の2件、[REAL-RADIX](real-radix.ja.md) の2件、[DOMAINS-LIST](domains-list.ja.md) の1件、CB-NEXT の2件です。
一致は2,473件、失敗は208件、未対応は148件でした。

## 制限

- `get_next` が末尾を過ぎたあと、修正モードの `get_prev` は、その時点で最後の callback から始めます。
  公式版の `get_prev` はイテレーターの1つ前から始め、イテレーターは末尾を過ぎた `get_next` のたびに1つ進みます。
  そのため、末尾より先の位置を読んで1つごとに `QUEUEGET` の警告を出したり、callback を足したときに前の最後の callback から始めたりします。
- 呼び出し側がイテレーターを `int` の最大値にした場合も、`get_next` が末尾を過ぎたものとして扱います。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "f46$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-6]-*.patch
done
for lib in 2020.3.2 2020.3.2-f46compat 2020.3.2-f46fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=cb_next_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/cb_next_controls.sv | grep '^UT:'
done
```

全件比較では、`$SUITE/out/a.json` と `$SUITE/out/cap-a` は[スイートの準備](../docs/failures.ja.md#再現方法)と [C0 の検査](compat.ja.md#再現方法)で作る公式版の実行と出力の記録、`$SUITE/out/w38fix.json` は [STREAM-WARN](stream-warn.ja.md#再現方法) の 0001 から 0038 までの修正モードの実行です。
失敗が残るので、ランナーは1で終わります。比較はどれも0で終わるはずです。

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-f46$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/f46$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-f46compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-f46compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-f46compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/f46compat.json"
expect=()
for id in $(awk -F, '$1 == "CORE" && $2 ~ /^L(027|035|037|062|065|071|076|084|089|149|150)$/ {print $3}' docs/failures.csv); do
  expect+=(--expect-fix "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/w38fix.json" "$SUITE/out/f46fix.json"
```
