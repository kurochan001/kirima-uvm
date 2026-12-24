# M3 RAL HDL-DEFAULT-INHERIT — ブロックとファイルの既定の抽象度

[English](hdl-default-inherit.md) · [パッチ 0079](../patches/0079-hdl-default-inherit.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 18.1.6.9 によれば、`uvm_reg_block::get_default_hdl_path` は、ブロックに既定の設計の抽象度が指定されていなければ最も近い祖先のブロックの抽象度を返し、どこにも指定されていなければ `"RTL"` を返します。
18.3.4.6 は、`uvm_reg_file` と、最も近い祖先のレジスターファイルかブロックについて同じことを述べています。
公式版の取得のメソッドは既定値が空なら親に尋ねますが、既定値が `"RTL"` で始まるので、ブロックもレジスターファイルも祖先の既定値を受け継ぎません（グループ L046 と L051）。

修正モードでは、[0079](../patches/0079-hdl-default-inherit.patch) により、ブロックとレジスターファイルの既定値が空で始まるので、取得のメソッドは祖先に尋ねます。
ブロックの取得のメソッドは、ブロックにも祖先にも既定値がなければ `"RTL"` を返し、親のないレジスターファイルも `"RTL"` を返します。
`set_default_hdl_path` は変わりません。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

2つのグループの4件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_HDL_DEFAULT_INHERIT` を定義すると期待値と一致しました。

[MEM-LOCATION-OFFSET](mem-location-offset.ja.md) で説明した [`ral_query_controls.sv`](ral_query_controls.sv) では、ルートのブロックにサブブロック `kid` と `peer` が、`kid` にサブブロック `grand` とレジスターファイル `outer` があり、`outer` はレジスターファイル `inner` を持ちます。
各行は、ルート、`kid`、`peer`、`grand`、`outer`、`inner` の既定値を出します。
公式版と互換モードのビルドは同じ行を出しました。

| 手順 | 公式版 | 修正モード |
|---|---|---|
| 既定値を設定しない | 6つとも `RTL` | 同じ |
| ルートが `GATE` を設定する | `GATE RTL RTL RTL RTL RTL` | 6つとも `GATE` |
| `kid` が `TLM` を、続いてルートが `CPU` を設定する | `CPU TLM RTL RTL RTL RTL` | `CPU TLM CPU TLM TLM TLM` |
| `outer` が `NET` を設定する | `CPU TLM RTL RTL NET RTL` | `CPU TLM CPU TLM NET NET` |

親のないレジスターファイルはどちらのビルドでも `RTL` を返し、どの場合もメッセージはありませんでした。
互換モードのビルドが、元に戻した変更の役を果たします。
ルートの `"RTL"` の結果をなくす変異は、1行目で空の既定値を出しました。
Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

### 全件比較

4並列、既定シード、`UVM_NO_DPI`、1件あたり900秒で全件を実行しました。0001 から 0079 までの互換モードのビルドは、2,829件すべてで判定と理由が公式版と一致し、出力のある2,517件すべてで出力全体も一致しました。
[TRY-NEXT-RESET](try-next-reset.ja.md#全件比較) の 0001 から 0067 までの修正モードのビルドと比べると、0001 から 0079 までの修正モードのビルドで変わったのは32件だけで、32件とも一致するようになりました。
[MEM-LOCATION-OFFSET](mem-location-offset.ja.md) の5件、[REG-FIELD-BY-NAME](reg-field-by-name.ja.md) と [COVERAGE-PREVIOUS](coverage-previous.ja.md) の4件ずつ、[RIGHTS-UNMAPPED](rights-unmapped.ja.md)、[MEM-SEQ-NAMES](mem-seq-names.ja.md)、[VREG-N-BYTES](vreg-n-bytes.ja.md) の2件ずつ、[TLM-BUS2REG-BYTES](tlm-bus2reg-bytes.ja.md) と [VREG-REGION](vreg-region.ja.md) の3件ずつ、[MEM-WALK-EXCLUDE](mem-walk-exclude.ja.md)、[REG-ITEM-INDEX](reg-item-index.ja.md)、[BLOCK-MAP-BY-NAME](block-map-by-name.ja.md) の1件ずつと、HDL-DEFAULT-INHERIT の4件です。
一致は2,539件、失敗は142件、未対応は148件でした。

## 制限

- 空の種類を渡す `set_default_hdl_path` は変わりません。ブロックはその時点の親の既定値を写すので、後で親が変えても届きません。ブロックの中のレジスターファイルは、親がないと報告します。小さな検査で、どちらのビルドでもこの2つを確かめました。スイートのテストはこれを扱いません。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。
このビルドは [MEM-LOCATION-OFFSET](mem-location-offset.ja.md) から HDL-DEFAULT-INHERIT までのページで使います。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "x79$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-9]-*.patch patches/005[0-9]-*.patch \
    patches/006[0-9]-*.patch patches/007[0-9]-*.patch
done
for top in ral_query_controls ral_vreg_controls ral_item_controls ral_mem_seq_controls; do
  for lib in 2020.3.2 2020.3.2-x79compat 2020.3.2-x79fix; do
    src="$SUITE/third_party/uvm/$lib/src"
    "$KIRIMASIM" --timescale=1ns/1ps --top="$top" "+incdir+$src" -DUVM_NO_DPI \
      "$src/uvm_pkg.sv" "checks/$top.sv" | grep '^UT:'
  done
done
```

全件比較では、`$SUITE/out/a.json` と `$SUITE/out/cap-a` は[スイートの準備](../docs/failures.ja.md#再現方法)と [C0 の検査](compat.ja.md#再現方法)で作る公式版の実行と出力の記録、`$SUITE/out/v67fix.json` は [TRY-NEXT-RESET](try-next-reset.ja.md#再現方法) の 0001 から 0067 までの修正モードの実行です。
失敗が残るので、ランナーは1で終わります。比較はどれも0で終わるはずです。

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-x79$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/x79$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-x79compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-x79compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-x79compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/x79compat.json"
expect=()
for id in $(awk -F, '$1 == "RAL" && $2 ~ /^L(010|023|046|051|057|060|109|110|112|114|122|123|124|132|134|135|136|139|140|141|152|153|155)$/ {print $3}' docs/failures.csv); do
  expect+=(--expect-fix "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/v67fix.json" "$SUITE/out/x79fix.json"
```
