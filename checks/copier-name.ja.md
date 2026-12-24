# M3 RECORD COPIER-NAME — 既定では名前のないコピー

[English](copier-name.md) · [パッチ 0020](../patches/0020-copier-default-name.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 16.6.2.1 は `uvm_copier` に `new(string name = "")` を宣言しているので、名前なしで作ったコピーは名前を持ちません。
UVM 2020.3.2 はこれを `uvm_copier` と名付けます（グループ L102）。

修正モードでは、[0020](../patches/0020-copier-default-name.patch) が既定値を `""` にします。
コアサービスの既定のコピーは自分の名前 `uvm_default_copier` を渡すので影響を受けません。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループのテストは、公式版と互換モードのビルドではコピーが `uvm_copier` と名付けられるので失敗します。`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_COPIER_NAME` を定義すると、期待値と一致しました。
`uvm_copier` を名指しするスイートのほかの39件のうち、ACTIVE-POLICY の5件は [0011](active-policy.ja.md) のためにモードで結果が異なり、残りはどちらのモードでも同じ結果でした。

[`copier_name_controls.sv`](copier_name_controls.sv) は、名前なしでコピーを作り、それでオブジェクトをコピーして、そのコピーと既定のコピーの名前を表示します。
`-DCOPIER_NAME_OFFICIAL` を付けてビルドすると、名前に `""` を渡します。
定義を付けた公式版と互換モードのビルド、両方の書き方の修正モードのビルドが、同じ行を出しました。空の名前、コピーした値5、`uvm_default_copier` です。
定義なしの公式版は、最初の名前に `uvm_copier` を出します。

既定値を `"copier"` にする変異は、最初の名前を変えました。

Verilator 5.054 も kirimasim と同じ行を出しました。定義を付けた公式版と定義なしの修正モードのビルドは最初の名前が空で、定義なしの公式版は `uvm_copier` でした。

### 全件比較

4並列、既定シード、`UVM_NO_DPI`、1件あたり900秒で全件を実行しました。0001 から 0020 までの互換モードのビルドは、2,829件すべてで判定と理由が公式版と一致し、出力のある2,517件すべてで出力全体も一致しました。
[PREDICTOR-NAME](predictor-name.ja.md#全件比較) の 0001 から 0017 までの修正モードのビルドと比べると、0001 から 0020 までの修正モードのビルドで変わったのは3件だけでした。[ROOT-NAME](root-name.ja.md)、[RADIX-ENABLED](radix-enabled.ja.md)、COPIER-NAME のテストが一致するようになりました。
一致は2,412件、失敗は269件、未対応は148件でした。

## 限界

- 名前なしで作ったコピーの `uvm_copier` という名前をメッセージなどで使っていたコードは、修正モードでは空の名前を出します。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリ直下から実行します。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "c20$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/0020-*.patch
done
for run in 2020.3.2:-DCOPIER_NAME_OFFICIAL 2020.3.2-c20compat:-DCOPIER_NAME_OFFICIAL \
    2020.3.2-c20fix:-DCOPIER_NAME_OFFICIAL 2020.3.2-c20fix:-DNONE; do
  src="$SUITE/third_party/uvm/${run%%:*}/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=copier_name_controls "+incdir+$src" -DUVM_NO_DPI \
    "${run#*:}" "$src/uvm_pkg.sv" checks/copier_name_controls.sv | grep '^UT:'
done
```

全件比較では、`$SUITE/out/a.json` と `$SUITE/out/cap-a` は[スイートの準備](../docs/failures.ja.md#再現方法)と [C0 の検査](compat.ja.md#再現方法)で作る公式版の実行と出力の記録、`$SUITE/out/z17fix.json` は [PREDICTOR-NAME](predictor-name.ja.md#再現方法) の 0001 から 0017 までの修正モードの実行です。
失敗が残るので、ランナーは1で終わります。比較はどれも0で終わるはずです。

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-c20$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/c20$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-c20compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-c20compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-c20compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/c20compat.json"
expect=()
for id in $(awk -F, '$1 == "RECORD" && $2 ~ /^L(106|104|102)$/ {print $3}' docs/failures.csv); do
  expect+=(--expect-fix "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/z17fix.json" "$SUITE/out/c20fix.json"
```
