# M3 RAL PREDICTOR-TARGET — pre_predict が選ぶレジスター

[English](predictor-target.md) · [パッチ 0088](../patches/0088-predictor-target.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 19.3.3.2 によれば、`uvm_reg_predictor` の `pre_predict` は、値を変えたり対象のレジスターを別のレジスターに向けたりするために上書きできます。
UVM 2020.3.2 は変更後の値を使いますが、`pre_predict` が項目の要素に別のレジスターを設定しても、観測したアドレスのレジスターを標本化し、予測します（グループ L137）。

修正モードでは、[0088](../patches/0088-predictor-target.patch) により、`pre_predict` の後で項目が示すレジスターを標本化し、予測します。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月25日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの1件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_PREDICTOR_TARGET` を定義すると期待値と一致しました。

[BACKDOOR-INHERIT](backdoor-inherit.ja.md) で説明した [`ral_backdoor_controls.sv`](ral_backdoor_controls.sv) では、プレディクターがレジスター `from` のアドレスのトランザクションを観測し、`pre_predict` がレジスター `to` を示すことがあります。
初めの値は、`from` が `55`、`to` が `66` です。
公式版と互換モードのビルドは同じ行を出しました。

| `from` のアドレスでの観測 | 公式版：`from`、`to` | 修正モード：`from`、`to` |
|---|---|---|
| `11` の書き込み | `11`、`66` | 同じ |
| `77` に変える `12` の書き込み | `77`、`66` | 同じ |
| `to` に向ける `13` の書き込み | `13`、`66`、`from` を標本化 | `77`、`13`、`to` を標本化 |
| `to` に向ける `14` の読み出し | `14`、`66`、`from` を標本化 | `77`、`14`、`to` を標本化 |
| `to` のフィールドを要素にする `15` の書き込み | `15`、`66` | `15`、`14` |
| 向きを変えない `16` の書き込み | `16`、`66` | `16`、`14` |

互換モードのビルドが、元に戻した変更の役を果たします。
修正を変異させ、観測したアドレスのレジスターを標本化すると2行、そのレジスターを予測すると4行が変わりました。
Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

### 全件比較

4並列、既定シード、`UVM_NO_DPI`、1件あたり900秒で全件を実行しました。0001 から 0088 までの互換モードのビルドは、2,829件すべてで判定と理由が公式版と一致し、出力のある2,517件すべてで出力全体も一致しました。
[HDL-DEFAULT-INHERIT](hdl-default-inherit.ja.md#全件比較) の 0001 から 0079 までの修正モードのビルドと比べると、0001 から 0088 までの修正モードのビルドで変わったのは17件だけで、17件とも一致するようになりました。
[REG-HOOK-ORDER](reg-hook-order.ja.md) と [BACKDOOR-CODEC](backdoor-codec.ja.md) の4件ずつ、[HOOK-MAP](hook-map.ja.md) の3件、[MEM-POST-WRITE-ORDER](mem-post-write-order.ja.md)、[MEM-SAMPLE-COUNT](mem-sample-count.ja.md)、[BACKDOOR-INHERIT](backdoor-inherit.ja.md)、[BACKDOOR-READ-PREDICT](backdoor-read-predict.ja.md)、[VREG-FIELD-POST-ORDER](vreg-field-post-order.ja.md)、PREDICTOR-TARGET の1件ずつです。
一致は2,556件、失敗は125件、未対応は148件でした。

## 制限

- ブロックは観測したアドレスを標本化し、プレディクターのメッセージはそのアドレスのレジスターの名前を出します。どちらもこれまでどおりです。
- 読み出し時の検査は、`pre_predict` の前に、値を観測したアドレスのレジスターのミラーと比べます。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。
このビルドは [REG-HOOK-ORDER](reg-hook-order.ja.md) から PREDICTOR-TARGET までのページで使います。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "y88$mode" \
    patches/000[1-9]-*.patch patches/00[1-7][0-9]-*.patch patches/008[0-8]-*.patch
done
for top in ral_hook_controls ral_backdoor_controls; do
  for lib in 2020.3.2 2020.3.2-y88compat 2020.3.2-y88fix; do
    src="$SUITE/third_party/uvm/$lib/src"
    "$KIRIMASIM" --timescale=1ns/1ps --top="$top" "+incdir+$src" -DUVM_NO_DPI \
      "$src/uvm_pkg.sv" "checks/$top.sv" | grep '^UT:'
  done
done
```

全件比較では、`$SUITE/out/a.json` と `$SUITE/out/cap-a` は[スイートの準備](../docs/failures.ja.md#再現方法)と [C0 の検査](compat.ja.md#再現方法)で作る公式版の実行と出力の記録、`$SUITE/out/x79fix.json` は [HDL-DEFAULT-INHERIT](hdl-default-inherit.ja.md#再現方法) の 0001 から 0079 までの修正モードの実行です。
失敗が残るので、ランナーは1で終わります。比較はどれも0で終わるはずです。

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-y88$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/y88$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-y88compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-y88compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-y88compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/y88compat.json"
expect=()
for id in $(awk -F, '$1 == "RAL" && $2 ~ /^L(048|049|050|058|059|111|118|119|120|133|137|142)$/ {print $3}' docs/failures.csv); do
  expect+=(--expect-fix "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/x79fix.json" "$SUITE/out/y88fix.json"
```
