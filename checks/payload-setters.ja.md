# M3 READ PAYLOAD-SETTERS — アンパックしたペイロードのセッター

[English](payload-setters.md) · [パッチ 0110](../patches/0110-payload-setters.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 12.3.4.2.5 によれば、`uvm_tlm_generic_payload` の `do_unpack` は、9つのセッターを決まった順に呼んでフィールドを設定します。
セッターは仮想メソッドですが、UVM 2020.3.2 の `do_unpack` はメンバーに直接書き込みます。
そのため、オーバーライドしたセッターには値が届きません（グループ I006）。

修正モードでは、[0110](../patches/0110-payload-setters.patch) により、同じビットをアンパックし、それぞれの値を規格の順にセッターへ渡します。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月25日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの2件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_PAYLOAD_SETTERS` を定義すると期待値と一致しました。

[`read_base_controls.sv`](read_base_controls.sv) では、セッターの呼び出しを記録するオブジェクトにペイロードをアンパックします。
公式版と互換モードのビルドは同じ行を出しました。

| アンパック先 | 公式版 | 修正モード |
|---|---|---|
| 空 | セッターを呼ばない | 9つのセッターを規格の順に呼ぶ、値は同じ |
| 長い配列を持つ | セッターを呼ばない、配列の長さはそのまま | 9つのセッターを呼ぶ、値と長さは同じ |
| `set_address` が16ビットだけを残す | 64ビットのアドレス | 16ビットのアドレス |

互換モードのビルドが、元に戻した変更の役を果たします。
セッターを呼ばない変異では、6行が変わりました。
Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

### 全件比較

4並列、既定シード、`UVM_NO_DPI`、1件あたり900秒で全件を実行しました。0001 から 0110 までの互換モードのビルドは、2,829件すべてで判定と理由が公式版と一致し、出力のある2,517件すべてで出力全体も一致しました。
[CORE-SERVICE-BASE](core-service-base.ja.md#全件比較) の 0001 から 0100 までの修正モードのビルドと比べると、0001 から 0110 までの修正モードのビルドで変わったのは17件だけで、17件とも一致するようになりました。
[MEM-MAP-ACCESS](mem-map-access.ja.md) と [TEST-SEQ-SKIPS](test-seq-skips.ja.md) の3件ずつ、[PRINTED-NAMES](printed-names.ja.md)、[HDL-ANCESTORS](hdl-ancestors.ja.md)、PAYLOAD-SETTERS の2件ずつ、[RECORD-COUNTS](record-counts.ja.md)、[EVENT-CB-MODE](event-cb-mode.ja.md)、[REGION-END](region-end.ja.md)、[PREDICTOR-STATUS](predictor-status.ja.md)、[RELEVANT-LIMIT](relevant-limit.ja.md) の1件ずつです。
一致は2,605件、失敗は76件、未対応は148件でした。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)のとおりに用意し、`KIRIMASIM` に絶対パスを設定して、リポジトリーの直下から始めます。
このビルドは、[RECORD-COUNTS](record-counts.ja.md) から PAYLOAD-SETTERS までのページで使います。
公式版と互換モードのビルドは `printed_names_controls.sv` を拒否するので、そこではループは何も出しません。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "k110$mode" \
    patches/000[1-9]-*.patch patches/00[1-9][0-9]-*.patch patches/010[0-9]-*.patch \
    patches/0110-*.patch
done
for top in read_base_controls read_reg_controls printed_names_controls; do
  for lib in 2020.3.2 2020.3.2-k110compat 2020.3.2-k110fix; do
    src="$SUITE/third_party/uvm/$lib/src"
    "$KIRIMASIM" --timescale=1ns/1ps --top="$top" "+incdir+$src" -DUVM_NO_DPI \
      "$src/uvm_pkg.sv" "checks/$top.sv" | grep '^UT:'
  done
done
```

全件の比較では、`$SUITE/out/a.json` と `$SUITE/out/cap-a` に[準備](../docs/failures.ja.md#再現方法)と[C0 の検査](compat.ja.md#再現方法)の公式版の結果と出力を、`$SUITE/out/f100fix.json` に [CORE-SERVICE-BASE](core-service-base.ja.md#再現方法) の 0001 から 0100 までの修正モードの結果を置きます。
失敗が残るので、実行の終了コードは1です。
比較の終了コードは0になります。

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-k110$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/k110$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-k110compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-k110compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-k110compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/k110compat.json"
expect=(--expect-fix u18/test_reg_hdl_full_ancestor_defaults_standard_view79)
for id in $(awk -F, '$1 $2 ~ /^(TEXT(I017|I023|I042|I045)|READ(I006|I008|I020|I025|I029|I030|I032|I035|I043|I044))$/ {print $3}' docs/failures.csv); do
  expect+=(--expect-fix "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/f100fix.json" "$SUITE/out/k110fix.json"
```
