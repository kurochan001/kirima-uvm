# M2 MAP — アドレス変換と実効バス幅

[English](map.md) · [パッチ 0007](../patches/0007-map-effective-width.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 は、`uvm_reg_map` の次の二つを組み合わせて定めています。

- 18.2.4.5: `get_n_bytes(UVM_HIER)` は実効バス幅、つまりそのマップからルートマップまでで最も狭いバス幅を返します。各バスアクセスはこの幅に制限されます。
- 18.2.4.16: `get_physical_addresses` は、`n_bytes` バイトのために実際にアクセスするアドレスを、ルートマップのアドレス単位で並べます。戻り値は各アクセスの有効なデータのバイト数です。メモリの位置は、メモリのベースアドレスと位置の番号で指定します。

UVM 2020.3.2 は次の4点で異なります。

1. `get_physical_addresses_to_map` は、アドレスを計算する側の分岐で値を返さないため、`get_physical_addresses` は0を返します。
2. マップの実効幅は、そのレジスタとメモリに対するこの関数の戻り値で決まり、0ならマップ自身の幅になります。そのため、ルートマップより広い子マップは自分の幅を返します。
3. アドレスを計算するマップは、自分の幅で転送を分けます。バスアクセスはルートマップを通るので、ルートより狭い子マップでは、アドレスはルートの語ごとに1つですが、アクセスは子の幅で行います。
   4バイトのルートマップの下の2バイトの子マップにある32ビットのレジスタは、16ビットの操作1回で書き込まれ、上位半分が失われます。
4. `get_physical_addresses` にはメモリの引数がありません。番号が0でないと、ルートマップは番号をそのまま足し、子マップは null のメモリハンドルを参照して実行が止まります。

修正モードでは、[0007](../patches/0007-map-effective-width.patch) が `uvm_reg_map` だけを変更します。

1. `get_n_bytes(UVM_HIER)` は、レジスタのないマップでも、ルートマップまでの経路で最も狭い幅を返します。
2. 変換は、変換を始めたマップの経路で最も狭い幅で転送を分けます。子マップは変換を親に渡すときにその幅も渡します。関数はその幅を返します。
3. メモリハンドルがないときは、メモリと同じく `n_bytes` を1つの位置の大きさとみなします。`n_bytes` が1アドレス単位以上なら番号1つで `n_bytes` 進み、そうでなければ1単位進みます。

バスアクセスは、アドレスを変換から、幅を `get_n_bytes` から取るので、両方の修正を使います。マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

MAP 課題の17件は、公式版ではすべて失敗します。13件は転送量0か番号を伸縮しないアドレスを出し、子マップを使う4件は null のメモリハンドルで止まります。
`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_MAP` を定義すると、17件すべてが期待値と一致しました。互換モードのビルドは、同じ行で止まる点も含め、公式版と同じ行を出しました。

実効幅を扱う RAL の2件（グループ L125 と L128）も一致しました。
サブマップ、`get_n_bytes`、変換を使う他の58件のうち、RAL の2件（グループ L052）は失敗のままで、出力が変わりました。実効幅は一致するようになりましたが、同時に確かめる `get_addr_unit_bytes` と `get_n_bytes` の関係が成り立たなくなりました（限界を参照）。
残る54件は 0007 なしと同じ行を出しました。

[`map_controls.sv`](map_controls.sv) は、子マップの32ビットのレジスタに `'h11223344` を書き、バイト単位の DUT モデルから読み戻します。子と同じ幅の、空の子マップももう1つ置きます。

| ルート、子の幅 | ライブラリ | レジスタのマップと空のマップの実効幅、転送量 | バス操作 | 読み戻し |
|---|---|---|---|---|
| 4、4 | すべて | 4 と 4。転送量は修正モードで4、それ以外は0 | 32ビットの書き込みと読み出しが1回ずつ | `11223344` |
| 2、4 | 公式版、互換モード | 4 と 4、0 | 2バイトのバスへの32ビットの書き込みと、空の書き込み | `11223344` |
| 2、4 | 修正モード | 2 と 2、2 | 16ビットの書き込みと読み出しが2回ずつ（`3344` と `1122`） | `11223344` |
| 4、2 | 公式版、互換モード | 2 と 2、0 | 16ビットの書き込みと読み出しが1回ずつ | `00003344` |
| 4、2 | 修正モード | 2 と 2、2 | 16ビットの書き込みと読み出しが2回ずつ（`3344` と `1122`） | `11223344` |

幅の修正の2つの部分を対照が検出することを、2つの変更した修正モードのビルドで確かめました。
`get_n_bytes` で最も狭い幅を返さないと、空のマップは2バイトのルートの下で4を返しました。子の幅を親に渡さないと、4バイトのルートの下の2バイトの子は、再びアドレス1つと16ビットの書き込み1回になりました。
Verilator 5.054 で公式版と修正モードのビルドに対照をビルドすると、どちらも kirimasim と同じ `UT:` 行を出しました。

### 全件比較

4並列、既定シード、`UVM_NO_DPI`、1件900秒の全件実行で、0001 から 0007 までの互換モードのビルドは、2,829件すべてで判定と理由が公式版と一致し、出力のある2,517件すべてで出力全体も一致しました。
[ABORT](abort.ja.md) の 0001 から 0003 までの修正モードのビルドと比べると、修正モードのビルドでは36件が合格に変わり、失敗している4件の理由が変わりました。ほかの判定と理由は変わらず、一致2,353件、失敗342件、未対応134件でした。

| 合格になったテスト | 件数 | パッチ |
|---|---:|---|
| MAP 課題 | 17 | 0007 |
| FIFO 課題 | 11 | [0004](fifo.ja.md) |
| RAL のグループ L055、L056 と READ のグループ I031 にある FIFO のテスト | 4 | [0004](fifo.ja.md) |
| 実効幅を扱う RAL のグループ L125 と L128 | 2 | 0007 |
| VIRTUAL 課題 | 1 | [0005](virtual.ja.md) |
| EXCLUDE 課題 | 1 | [0006](exclude.ja.md) |

理由が変わった4件は、グループ L052 の RAL の2件（限界を参照）と、FIFO の手順の後で `ILLCRT` で止まるようになった FIFO の2件（[FIFO](fifo.ja.md#限界)を参照）です。

## 限界

- 18.2.4.6 は、語アドレスのマップの `get_addr_unit_bytes` が `get_n_bytes` を返すとしており、その既定は `UVM_HIER` です。
  もう一方の読み方では語アドレスの子マップすべてでアドレス単位が変わるため、修正では公式版の単位（マップ自身の幅）を保ちました。実効幅を期待する RAL の2件（グループ L052）は失敗のままです。
- 公式版は、子マップが親より狭いと警告を出します。修正でもこの警告は残します。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリ直下から実行します。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "m7$mode" patches/000[1-7]-*.patch
done
for lib in 2020.3.2 2020.3.2-m7compat 2020.3.2-m7fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=map_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/map_controls.sv | grep '^UT:'
done
```

全件比較では、`$SUITE/out/a.json` と `$SUITE/out/cap-a` は[スイートの準備](../docs/failures.ja.md#再現方法)と [C0 の検査](compat.ja.md#再現方法)で作る公式版の実行と出力の記録、`$SUITE/out/a3fix.json` は [ABORT](abort.ja.md#再現方法) の 0001 から 0003 までの修正モードの実行です。
失敗が残るので、ランナーは1で終わります。比較はどれも0で終わるはずです。

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-m7$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/m7$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-m7compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-m7compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-m7compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/m7compat.json"
expect=()
for id in $(awk -F, '($1 == "MAP" || $1 == "FIFO") && $3 !~ /external_predictor/ {print $3}' docs/failures.csv) \
    u18/test_pinned_fifo_build_control_auto_predicted_transfer \
    u18/test_pinned_fifo_build_control_matching_checked_mirror \
    u18/test_pinned_fifo_build_control_preloaded_update \
    u18/test_pinned_fifo_build_control_repeated_update \
    u18/test_reg_map_byte_addressing_reports_width_before_and_after_lock \
    u18/test_reg_submap_uses_root_base_and_narrowest_bus_width \
    uE/test_builtin_dispatcher_virtual_class_rejects_direct_construction \
    uE/test_combined_access_wrapper_honors_block_exclusion_with_direct_controls; do
  expect+=(--expect-fix "$id")
done
for id in u18/test_map_address_units_distinguish_bytes_and_the_printed_default_effective_word_width \
    u18/test_map_populated_word_addressing_separates_effective_bus_width_from_local_address_units \
    u18/test_pinned_fifo_build_control_external_predictor_observation \
    u18/test_register_fifo_external_predictor_adds_a_write_only_after_observation; do
  expect+=(--expect-reason "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/a3fix.json" "$SUITE/out/m7fix.json"
```
