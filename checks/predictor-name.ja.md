# M3 BUILD PREDICTOR-NAME — 登録のないバス型の予測器

[English](predictor-name.md) · [パッチ 0017](../patches/0017-predictor-bus-type.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 19.3.1 は `uvm_reg_predictor #(type BUSTYPE = int)` と宣言し、`BUSTYPE` がファクトリーに登録されていることを求めていません。
UVM 2020.3.2 は型名を作るために、`BUSTYPE::type_id` で `BUSTYPE` を作り、`BUSTYPE` のハンドルに入れます。
自分の登録マクロを持たないバス型は上のクラスの `type_id` を受け継ぎ、それは上のクラスを作るので、代入がコンパイルできず、その型の予測器は宣言できません（グループ L014）。

修正モードでは、[0017](../patches/0017-predictor-bus-type.patch) が作ったオブジェクトを `uvm_object` のハンドルに入れます。
登録されたバス型では、オブジェクトも名前もこれまでと同じです。マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの4件は登録のないパケットの予測器を宣言し、公式版と互換モードのビルドではコンパイルできません。`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_PREDICTOR_NAME` を定義すると、4件とも期待値と一致しました。
`uvm_reg_predictor` を名指しするスイートのほかの21件は、マクロの有無で同じ結果でした。それ以前の修正パッチが2件を変えるので、0001 から 0016 までと 0001 から 0017 までの修正モードのビルドを比べました。

[`predictor_name_controls.sv`](predictor_name_controls.sv) は、登録されたパケットの予測器を宣言し、その型名を表示して、8ビットのレジスターへの書き込みを1回予測します。
`-DPREDICTOR_NAME_OFFICIAL` なしでビルドすると、自分の登録を持たないパケットクラスの予測器も宣言します。
定義を付けた公式版と互換モードのビルド、両方の書き方の修正モードのビルドが、同じ1行目を出しました。

| 手順 | 結果 |
|---|---|
| 登録されたパケット | `uvm_reg_predictor #(packet)`、ミラーは `'h5a` |
| 登録のないパケット（定義なしの修正モードのビルド） | `uvm_reg_predictor #(packet)`、ミラーは `'hc3` |

登録のないパケットの予測器は、その上の登録されたクラスの名前になります。公式版は定義なしの対照をコンパイルできません。

Verilator 5.054 でも、定義を付けた公式版と定義なしの修正モードのビルドが kirimasim と同じ行を出しました。

### 全件比較

4並列、既定シード、`UVM_NO_DPI`、1件あたり900秒で全件を実行しました。0001 から 0017 までの互換モードのビルドは、2,829件すべてで判定と理由が公式版と一致し、出力のある2,517件すべてで出力全体も一致しました。
[DECLS](decls.ja.md#全件比較) の 0001 から 0012 までの修正モードのビルドと比べると、0001 から 0017 までの修正モードのビルドで変わったのは15件だけでした。

- [ABSTRACT](abstract.ja.md)、[UNPACK-ENUM](unpack-enum.ja.md)、[SQR-IF-DEFAULT](sqr-if-default.ja.md)、[TYPE-ID](type-id.ja.md)、PREDICTOR-NAME の BUILD の12件が一致するようになりました。
- どちらのビルドでも失敗する `uvm_mem_mam` の MAM の3件が、別の割り当てで失敗するようになりました。0013 以降の修正モードのビルドごとに実行すると、[0016](type-id.ja.md#限界) がこれを変えていました。0016 のレジストリが、後に作られるオブジェクトの乱数の値を変えるためです。公式版に自前の登録クラスを1つ足しても、そのうち1件の割り当てが変わりました。

一致は2,409件、失敗は272件、未対応は148件でした。

## 限界

- 登録のないバス型の予測器の名前は、表のとおりバス型の上の登録されたクラスの名前になります。公式版ではコンパイルできないので、比べる名前はありません。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリ直下から実行します。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "z17$mode" \
    patches/000[1-9]-*.patch patches/001[0-7]-*.patch
done
for run in 2020.3.2:-DPREDICTOR_NAME_OFFICIAL 2020.3.2-z17compat:-DPREDICTOR_NAME_OFFICIAL \
    2020.3.2-z17fix:-DPREDICTOR_NAME_OFFICIAL 2020.3.2-z17fix:-DNONE; do
  src="$SUITE/third_party/uvm/${run%%:*}/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=predictor_name_controls "+incdir+$src" \
    -DUVM_NO_DPI "${run#*:}" "$src/uvm_pkg.sv" checks/predictor_name_controls.sv |
    grep '^UT:'
done
```

全件比較では、`$SUITE/out/a.json` と `$SUITE/out/cap-a` は[スイートの準備](../docs/failures.ja.md#再現方法)と [C0 の検査](compat.ja.md#再現方法)で作る公式版の実行と出力の記録、`$SUITE/out/r12fix.json` は [DECLS](decls.ja.md#再現方法) の 0001 から 0012 までの修正モードの実行です。
失敗が残るので、ランナーは1で終わります。比較はどれも0で終わるはずです。

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-z17$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/z17$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-z17compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-z17compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-z17compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/z17compat.json"
expect=()
for id in $(awk -F, '$1 == "BUILD" && $2 ~ /^L(131|148|147|093|011|014)$/ {print $3}' docs/failures.csv); do
  expect+=(--expect-fix "$id")
done
for id in u18/test_mam_greedy_fresh_high_history_89 \
    u18/test_mam_nearby_uses_adjacent_space_after_reconfiguration \
    u18/test_mam_thrifty_reuses_released_space_after_reconfiguration; do
  expect+=(--expect-reason "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/r12fix.json" "$SUITE/out/z17fix.json"
```
