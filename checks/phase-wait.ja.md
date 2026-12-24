# M3 CORE PHASE-WAIT — UVM_PHASE_UNINITIALIZED との UVM_EQ と UVM_NE

[English](phase-wait.md) · [パッチ 0051](../patches/0051-phase-wait-uninitialized.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 9.3.1.8.3 によれば、`uvm_phase::wait_for_state` は、フェーズが指定した状態と演算子で比べて成り立つまで待ちます。F.2.5.3 によれば、`UVM_EQ` は等しい、`UVM_NE` は等しくないという意味です。
UVM 2020.3.2 は `UVM_EQ` と `UVM_NE` をビットごとの AND で調べます。これにより、複数の状態をまとめたマスクのどれかを待つこともできます。
`UVM_PHASE_UNINITIALIZED` は0なので、`UVM_EQ` でこの状態を待つと戻らず、`UVM_NE` で待つと、フェーズがこの状態にあってもすぐ戻ります（グループ L160）。

修正モードでは、[0051](../patches/0051-phase-wait-uninitialized.patch) により、`UVM_EQ` は状態が等しいときにも戻り、`UVM_NE` は状態が等しいあいだも待ちます。
ほかの状態やマスクの待ちは変わりません。マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループのテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_PHASE_WAIT` を定義すると期待値と一致しました。
フェーズの状態を待つか演算子を使うスイートのほかの215件は、0001 から 0051 までのビルドでどちらのモードでも同じ結果でした。ただし、0048 と 0049 が変える4件は除きます。

[`phase_wait_controls.sv`](phase_wait_controls.sv) は、`UVM_PHASE_UNINITIALIZED` のフェーズで待ちを始め、`set_state` でフェーズを `UVM_PHASE_DORMANT`、続いて `UVM_PHASE_EXECUTING` に進め、各待ちがいつ戻ったかを出します。
公式版と互換モードのビルドは同じ行を出しました。

| 待ち | 公式版 | 修正モード |
|---|---|---|
| `UVM_EQ` で `UVM_PHASE_UNINITIALIZED` | 戻らない | 最初に戻る |
| `UVM_NE` で `UVM_PHASE_UNINITIALIZED` | 最初に戻る | `UVM_PHASE_DORMANT` の後 |
| `UVM_EQ` で `UVM_PHASE_DORMANT` | `UVM_PHASE_DORMANT` の後 | 同じ |
| `UVM_NE` で `UVM_PHASE_DORMANT` | 最初に戻る | 同じ |
| `UVM_EQ` で `UVM_PHASE_STARTED` と `UVM_PHASE_EXECUTING` のマスク | `UVM_PHASE_EXECUTING` の後 | 同じ |
| `UVM_NE` で同じマスク | 最初に戻る | 同じ |
| `UVM_LTE` で `UVM_PHASE_UNINITIALIZED` | 最初に戻る | 同じ |

互換モードのビルドが、元に戻した変更の役を果たします。
修正モードの変異を2つ試し、どちらも捉えました。`UVM_EQ` の条件だけを戻すと1つ目の待ちが戻らず、`UVM_NE` の条件だけを戻すと2つ目の待ちが最初に戻りました。
Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

### 全件比較

4並列、既定シード、`UVM_NO_DPI`、1件あたり900秒で全件を実行しました。0001 から 0051 までの互換モードのビルドは、2,829件すべてで判定と理由が公式版と一致し、出力のある2,517件すべてで出力全体も一致しました。
[CB-NEXT](cb-next.ja.md#全件比較) の 0001 から 0046 までの修正モードのビルドと比べると、0001 から 0051 までの修正モードのビルドで変わったのは7件だけでした。
5件は一致するようになりました。[ABSTRACT-PARENT](abstract-parent.ja.md) の1件、[PHASE-READY-LIMIT](phase-ready-limit.ja.md) の2件、[PHASE-FIND](phase-find.ja.md) の1件、PHASE-WAIT の1件です。
[ROOT-GUARD](root-guard.ja.md) の2件は期待どおりの行を出しますが、入れたエラーをスイートが宣言していないので失敗します。
一致は2,478件、失敗は203件、未対応は148件でした。

## 制限

- `UVM_NE` と `UVM_PHASE_UNINITIALIZED` で待ち、すぐ戻ることを当てにしていた呼び出し側は、フェーズがこの状態を出るまで待つようになります。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "l51$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-9]-*.patch patches/005[01]-*.patch
done
for lib in 2020.3.2 2020.3.2-l51compat 2020.3.2-l51fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=phase_wait_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/phase_wait_controls.sv | grep '^UT:'
done
```

全件比較では、`$SUITE/out/a.json` と `$SUITE/out/cap-a` は[スイートの準備](../docs/failures.ja.md#再現方法)と [C0 の検査](compat.ja.md#再現方法)で作る公式版の実行と出力の記録、`$SUITE/out/f46fix.json` は [CB-NEXT](cb-next.ja.md#再現方法) の 0001 から 0046 までの修正モードの実行です。
失敗が残るので、ランナーは1で終わります。比較はどれも0で終わるはずです。

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-l51$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/l51$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-l51compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-l51compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-l51compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/l51compat.json"
expect=()
for id in $(awk -F, '$1 == "CORE" && $2 ~ /^L(063|075|077|160)$/ {print $3}' docs/failures.csv); do
  expect+=(--expect-fix "$id")
done
for id in $(awk -F, '$1 == "CORE" && $2 == "L066" {print $3}' docs/failures.csv); do
  expect+=(--expect-reason "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/f46fix.json" "$SUITE/out/l51fix.json"
```
