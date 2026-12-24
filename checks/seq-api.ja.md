# M3 SEQ-API — シーケンスライブラリのアクセサ

[English](seq-api.md) · [パッチ 0009](../patches/0009-sequence-library-accessors.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 14.4.4.1 から 14.4.4.3 は、`uvm_sequence_library` に、選択モードと乱数による回数の最小値・最大値を読み書きする virtual の `get_` と `set_` のメソッドを定めています。
設定するメソッドを呼ぶまでは、読み出すメソッドは `UVM_SEQ_LIB_RAND`、10、10 を返します。
14.4.4.4 は `get_num_sequences_executed` を加え、実行を終えたシーケンスの数を、実行中のものを除いて返すとしています。

UVM 2020.3.2 には、公開変数 `selection_mode`、`min_random_count`、`max_random_count` と、protected のカウンタ `sequences_executed` しかありません。そのため、アクセサを呼ぶコードはコンパイルできません。

修正モードでは、[0009](../patches/0009-sequence-library-accessors.patch) が7つのメソッドを加えます。
メソッドは同じ変数を読み書きし、変数は公開のままです。そのため、変数を使うコードも、ライブラリが乱数化の前に読む設定も、これまでどおり動きます。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

kirimasim ではこの課題を確かめられません。`uvm_sequence_library` は、kirimasim 0.7.0 が対応していない2つの構文、連想配列の代入パターンと16ビットの `randc` 変数を使うので、このクラスを使うスイートのほかの42件は、どのビルドでも未対応です。
修正モードでは課題の14件がメソッドの不足を越えて同じ構文で止まるので、全件比較では失敗から未対応に変わります（[詳細](#全件比較)）。

代わりに Verilator 5.054 で、スイートの `run_verilator.py` に `--all` を付けて確かめました。
公式版では、メソッドがないため課題の14件すべてがビルドできませんでした。0001 から 0010 までの修正モードのビルドでは、14件すべてが期待どおりの出力を出しました。
`uvm_sequence_library` を直接または共通のフィクスチャを通して使うスイートのほかの42件は、どちらのビルドでも同じ結果でした。33件が一致し、9件が既知の差でした。

[`seq_api_controls.sv`](seq_api_controls.sv) は、定義なしでビルドするとアクセサを呼び、`-DSEQ_API_VARIABLES` を付けてビルドすると変数と protected のカウンタを直接読み書きします。
Verilator では、変数を使う公式版と、両方の書き方の修正モードのビルドが、同じ行を出しました。

| 手順 | 結果 |
|---|---|
| ライブラリを2つ作る | `UVM_SEQ_LIB_RAND`、10、10 で、実行済みは0 |
| 一方に `UVM_SEQ_LIB_USER`、2、3 を設定する | 変数も新しい値になり、もう一方は既定値のまま |
| 変数に直接書く | 読み出すメソッドは書いた値を返す |
| メンバーを1つ持ち、最小値と最大値を3にしたライブラリを実行する | `sequence_count` は3。メンバーは実行中に 0、1、2 を見て、実行後は3が返る |

`set_min_random_count` が変数に書かないようにすると、2行目の最小値が10になり、ライブラリは実行前に `SEQLIB/MIN_GT_MAX` を報告しました。
`get_num_sequences_executed` が1を足すようにすると、最初と最後の行が変わりました。

### 全件比較

4並列、既定シード、`UVM_NO_DPI`、1件900秒の全件実行で、0001 から 0010 までの互換モードのビルドは、2,829件すべてで判定と理由が公式版と一致し、出力のある2,517件すべてで出力全体も一致しました。
[ENDIAN](endian.ja.md#全件比較) の 0001 から 0008 までの修正モードのビルドと比べると、0001 から 0010 までの修正モードのビルドで変わったのは次の27件だけでした。

- [HDL-API](hdl-api.ja.md) の12件が一致するようになった。
- HDL-API の13件目は、`get_slices` がないためではなく、READ I032 と同じ出力の違いで失敗するようになった。
- SEQ-API の14件は、失敗ではなく、上の2つの構文で未対応になった。

一致2,382件、失敗299件、未対応148件です。

## 限界

- 公式版はライブラリを再び開始してもカウンタを0に戻さないので、2回目の実行は1回目の続きから数えます。14.4.4.4 はどちらにすべきかを定めておらず、スイートにもこれを確かめるテストはありません。0009 は公式版のカウンタをそのまま使います。
- 7つのメソッドのどれかを別のシグネチャですでに宣言している派生クラスは、修正モードではコンパイルできなくなります。
- kirimasim は `uvm_sequence_library` の2つの構文に対応していないので、対照も課題のテストも実行できません。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませます。リポジトリ直下から実行します。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "p10$mode" \
    patches/000[1-9]-*.patch patches/0010-*.patch
done
build() {
  (cd "$SUITE/third_party/uvm/$1" && verilator --binary --timescale 1ns/1ps \
    --top-module seq_api_controls +incdir+src -DUVM_NO_DPI $2 src/uvm_pkg.sv \
    "$KIRIMA_UVM/checks/seq_api_controls.sv" --Mdir "$3")
  "$3/Vseq_api_controls" | grep '^UT:'
}
build 2020.3.2 -DSEQ_API_VARIABLES /tmp/seq-official
build 2020.3.2-p10fix -DSEQ_API_VARIABLES /tmp/seq-fix-variables
build 2020.3.2-p10fix "" /tmp/seq-fix
```

課題のスイートのテストを、公式版と修正モードのビルドで Verilator を使って実行します。

```sh
cd "$SUITE"
awk -F, '$1 == "SEQ-API" {print "tests/" $3 ".sv"}' "$KIRIMA_UVM/docs/failures.csv" > /tmp/seq-api-tests
python3 tools/run_verilator.py --all -j 2 $(cat /tmp/seq-api-tests)
python3 tools/run_with_uvm.py --lock out/2020.3.2-p10fix.lock \
  tools/run_verilator.py --all -j 2 $(cat /tmp/seq-api-tests)
```

このクラスを使うほかのテストは `grep` で選びます。

```sh
grep -rlE 'uvm_sequence_library|library_fixture92' tests --include='*.sv' |
  grep -vxF -f /tmp/seq-api-tests > /tmp/seq-lib-others
python3 tools/run_verilator.py --all -j 2 $(cat /tmp/seq-lib-others)
python3 tools/run_with_uvm.py --lock out/2020.3.2-p10fix.lock \
  tools/run_verilator.py --all -j 2 $(cat /tmp/seq-lib-others)
```

全件比較では、`$SUITE/out/a.json` と `$SUITE/out/cap-a` は[スイートの準備](../docs/failures.ja.md#再現方法)と [C0 の検査](compat.ja.md#再現方法)で作る公式版の実行と出力の記録、`$SUITE/out/n8fix.json` は [ENDIAN](endian.ja.md#再現方法) の 0001 から 0008 までの修正モードの実行です。
失敗が残るので、ランナーは1で終わります。比較はどれも0で終わるはずです。

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-p10$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/p10$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-p10compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-p10compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-p10compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/p10compat.json"
expect=()
for id in $(awk -F, '$1 == "HDL-API" && $3 !~ /ancestor_defaults/ {print $3}' docs/failures.csv); do
  expect+=(--expect-fix "$id")
done
for id in $(awk -F, '$1 == "SEQ-API" {print $3}' docs/failures.csv); do
  expect+=(--expect-unsupported "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  --expect-reason u18/test_reg_hdl_full_ancestor_defaults_standard_view79 \
  "$SUITE/out/n8fix.json" "$SUITE/out/p10fix.json"
```
