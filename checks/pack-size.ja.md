# M3 RECORD PACK-SIZE — pack_field と pack_field_int の大きさの上限

[English](pack-size.md) · [パッチ 0025](../patches/0025-packer-field-size-limit.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 16.5.4.8 と 16.5.4.9 によれば、`uvm_packer::pack_field` は大きさが `` `UVM_MAX_STREAMBITS `` を超えるとき、`pack_field_int` は64を超えるときにエラーメッセージを出します。
UVM 2020.3.2 はメッセージを出さずにビットをパックし、値を超えるビットには0を詰めます（グループ L044 と L101）。

修正モードでは、[0025](../patches/0025-packer-field-size-limit.patch) が、2つのメソッドに `pack_bits` が不正な大きさに使う ID `UVM/BASE/PACKER/BAD_SIZE` のエラーを出させ、`pack_bits` と同じく何もパックしないようにします。
ライブラリのどのメッセージも行が変わらないように、このメッセージはファイルと行を示しません。上限内の大きさは変わりません。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの3件のテストは、公式版と互換モードのビルドではエラーが出ないので失敗します。`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_PACK_SIZE` を定義すると、期待値と一致しました。
[UNPACK-ENUM](unpack-enum.ja.md)、[COPIER-NAME](copier-name.ja.md)、[PACK-PAIR](pack-pair.ja.md) のテストを除き、パックかアンパックを使うスイートのほかの71件は、0001 から 0025 までのビルドでどちらのモードでも同じ結果でした。

[`pack_size_controls.sv`](pack_size_controls.sv) は、`pack_field_int` で大きさ64、65、128、`pack_field` で大きさ4096、4097の値をパックし、続けて `8'h5a` をパックして、エラー、パックした大きさ、値の後からアンパックしたバイトを表示します。
公式版にはこのエラーを出させる設定がないので、この対照には定義がありません。異なるのは上限を超える大きさの行だけのはずです。

| 呼び出し | 公式版と互換モード | 修正モード |
|---|---|---|
| `pack_field_int`、64ビット | エラーなし、72ビット | 同じ |
| `pack_field_int`、65または128ビット | エラーなし、73または136ビット | エラー1件、8ビット |
| `pack_field`、4096ビット | エラーなし、4104ビット | 同じ |
| `pack_field`、4097ビット | エラーなし、4105ビット | エラー1件、8ビット |

どの手順でも値の後から `5a` をアンパックしました。修正モードのエラーは、たとえば `pack_field_int called with size '65', which exceeds the maximum of '64'` です。
2種類の変異はどちらも出力を変えました。上限そのものからエラーにすると上限ちょうどの2つの大きさでもエラーが出て、エラーの後もパックすると公式版の大きさのままでした。

Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

### 全件比較

4並列、既定シード、`UVM_NO_DPI`、1件あたり900秒で全件を実行しました。0001 から 0025 までの互換モードのビルドは、2,829件すべてで判定と理由が公式版と一致し、出力のある2,517件すべてで出力全体も一致しました。
[COPIER-NAME](copier-name.ja.md#全件比較) の 0001 から 0020 までの修正モードのビルドと比べると、0001 から 0025 までの修正モードのビルドで変わったのは7件だけでした。[CB-DELETE](cb-delete.ja.md)、[SHOW-MAX](show-max.ja.md)、[MAX-DEPTH](max-depth.ja.md)、[PACK-PAIR](pack-pair.ja.md) のテストと PACK-SIZE の3件が一致するようになりました。
一致は2,419件、失敗は262件、未対応は148件でした。

## 限界

- 規格がアンパックのメソッドには上限を定めていないので、アンパックは公式版の動作のままです。
- このエラーは、パッカーのほかのメッセージと違い、ファイルと行を示しません。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリ直下から実行します。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "i25$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-5]-*.patch
done
for lib in 2020.3.2 2020.3.2-i25compat 2020.3.2-i25fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=pack_size_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/pack_size_controls.sv | grep '^UT:'
done
```

全件比較では、`$SUITE/out/a.json` と `$SUITE/out/cap-a` は[スイートの準備](../docs/failures.ja.md#再現方法)と [C0 の検査](compat.ja.md#再現方法)で作る公式版の実行と出力の記録、`$SUITE/out/c20fix.json` は [COPIER-NAME](copier-name.ja.md#再現方法) の 0001 から 0020 までの修正モードの実行です。
失敗が残るので、ランナーは1で終わります。比較はどれも0で終わるはずです。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "f25$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-5]-*.patch
done
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-f25$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/f25$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-f25compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-f25compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-f25compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/f25compat.json"
expect=()
for id in $(awk -F, '$1 == "RECORD" && $2 ~ /^L(143|098|103|144|044|101)$/ {print $3}' docs/failures.csv); do
  expect+=(--expect-fix "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/c20fix.json" "$SUITE/out/f25fix.json"
```
