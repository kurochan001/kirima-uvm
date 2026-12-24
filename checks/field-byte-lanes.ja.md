# M3 RAL FIELD-BYTE-LANES — バスで自分のバイトを持つフィールド

[English](field-byte-lanes.md) · [パッチ 0093](../patches/0093-field-byte-lanes.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 18.5.5.16 によれば、フィールドがマップのデータ幅に収まり、レジスターのほかのフィールドに影響せずにアクセスできれば、そのフィールドは単独でアクセスできます。
UVM 2020.3.2 はバスのワード全体で比べます。
そのため、アダプターがバイトイネーブルに対応していても、バイトを共有せずバスのワードだけを共有するフィールドを、単独でアクセスできないとします（グループ L047）。
公式版のコードには、単独でアクセスするフィールドについても誤りが2つあります。
フィールドがワードの特定のビットから始まるときのほかは、読み出した値が正しいとは限りません。
後のワードにあるフィールドのアドレスには、アドレス単位の数ではなくワードの数を足します。

修正モードでは、[0093](../patches/0093-field-byte-lanes.patch) により、フィールドが1つのワードに収まり、ほかのフィールドとバイトを共有しなければ単独でアクセスし、共有すればレジスター全体をアクセスします。
単独のアクセスは、フィールドのバイトだけを有効にし、そのワードのアドレスを使います。読み出しは、フィールドのビットから値を取ります。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月25日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの2件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_FIELD_BYTE_LANES` を定義すると期待値と一致しました。

[MEM-BUS-KIND](mem-bus-kind.ja.md) で説明した [`ral_bus_controls.sv`](ral_bus_controls.sv) では、32ビットのレジスターに、ビット0から7のフィールド `low`、ビット8から11の `left`、ビット12から15の `right`、ビット18から27の `cross` があります。
バスのバイトの初めの値は `55667788` で、ミラーの上位のビットはこれと違う値です。
公式版と互換モードのビルドは同じ行を出しました。

| バイトイネーブルを使うアクセス | 公式版 | 修正モード |
|---|---|---|
| `low`、4バイトのバス | レジスター全体 | 単独、バイト0 |
| `cross`、4バイトのバス | レジスター全体 | 単独、バイト2と3 |
| `low`、2バイトのバス | レジスター全体、2つの操作 | 単独、バイト0 |
| `cross`、2バイトのバス | 単独、アドレス `1`。バイト1と2に書き、`14` を読む | 単独、アドレス `2`。バイト2と3に書き、`54` を読む |
| `left` と `right` | レジスター全体 | 同じ |

バイトイネーブルのないアダプターでは、どちらのビルドも、どのフィールドでもレジスター全体をアクセスしました。
このマクロだけを使っても、フィールドの行はすべての修正を有効にしたときと同じでした。
互換モードのビルドが、元に戻した変更の役を果たします。
修正の変異では、共有するバイトを無視すると10行、ワード全体を有効にすると4行、アドレスにワードの数を足すと2行、最初のバイトから読むと1行が変わりました。
Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

### 全件比較

4並列、既定シード、`UVM_NO_DPI`、1件あたり900秒で全件を実行しました。0001 から 0093 までの互換モードのビルドは、2,829件すべてで判定と理由が公式版と一致し、出力のある2,517件すべてで出力全体も一致しました。
[PREDICTOR-TARGET](predictor-target.ja.md#全件比較) の 0001 から 0088 までの修正モードのビルドと比べると、0001 から 0093 までの修正モードのビルドで変わったのは15件だけで、15件とも一致するようになりました。
[MAM-POLICY](mam-policy.ja.md) の8件、[MEM-BUS-KIND](mem-bus-kind.ja.md)、[BUS-PARTIAL-BITS](bus-partial-bits.ja.md)、FIELD-BYTE-LANES の2件ずつ、[PREDICTOR-BYTE-ENABLES](predictor-byte-enables.ja.md) の1件です。
一致は2,571件、失敗は110件、未対応は148件でした。

## 制限

- フィールドだけのアクセスは、公式版と同じく、レジスターのフックを動かさず、レジスターを標本化しません。修正モードでは、これが当てはまるフィールドが増えます。
- バスのワードをまたぎ、バイトを共有しないフィールドは、公式版の規則に従います。テストと制御は、この場合と、ビッグエンディアンのマップで同じワードにほかのフィールドがある場合を調べていません。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。
このビルドは [MEM-BUS-KIND](mem-bus-kind.ja.md) から FIELD-BYTE-LANES までのページで使います。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "c93$mode" \
    patches/000[1-9]-*.patch patches/00[1-8][0-9]-*.patch patches/009[0-3]-*.patch
done
for top in ral_bus_controls ral_mam_controls; do
  for lib in 2020.3.2 2020.3.2-c93compat 2020.3.2-c93fix; do
    src="$SUITE/third_party/uvm/$lib/src"
    "$KIRIMASIM" --timescale=1ns/1ps --top="$top" "+incdir+$src" -DUVM_NO_DPI \
      "$src/uvm_pkg.sv" "checks/$top.sv" | grep -E '^(UT|DETAIL):'
  done
done
```

全件比較では、`$SUITE/out/a.json` と `$SUITE/out/cap-a` は[スイートの準備](../docs/failures.ja.md#再現方法)と [C0 の検査](compat.ja.md#再現方法)で作る公式版の実行と出力の記録、`$SUITE/out/y88fix.json` は [PREDICTOR-TARGET](predictor-target.ja.md#再現方法) の 0001 から 0088 までの修正モードの実行です。
失敗が残るので、ランナーは1で終わります。比較はどれも0で終わるはずです。

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-c93$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/c93$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-c93compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-c93compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-c93compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/c93compat.json"
expect=()
for id in $(awk -F, '$1 == "RAL" && $2 ~ /^L(009|047|053|054|115|116|117|138)$/ {print $3}' docs/failures.csv); do
  expect+=(--expect-fix "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/y88fix.json" "$SUITE/out/c93fix.json"
```
