# M3 BUILD CORE-SERVICE-BASE — 規格のメソッドだけのコアサービス

[English](core-service-base.md) · [パッチ 0100](../patches/0100-core-service-base.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 F.4.1.4 は、`uvm_coreservice_t` の純粋仮想メソッドを挙げています。
UVM 2020.3.2 のクラスには、`get_phase_hopper`、`get_test_runner`、`set_core_state`、`initialize` の4つの純粋仮想メソッドが余分にあります。
そのため、`uvm_coreservice_t` を継承して規格のメソッドをすべて実装したコアサービスは、コンパイルできません（グループ L156）。

修正モードでは、[0100](../patches/0100-core-service-base.patch) により、この4つのメソッドに実装が付き、呼び出しを `uvm_default_coreservice_t` の1つのオブジェクトに渡します。
このオブジェクトは最初の呼び出しで作ります。
`uvm_default_coreservice_t` を継承したクラスは変わりません。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月25日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの1件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_CORE_SERVICE_BASE` を定義すると期待値と一致しました。

[`core_service_controls.sv`](core_service_controls.sv) のコアサービスは、`uvm_coreservice_t` を継承し、規格のメソッドだけを実装します。
各メソッドは既定のサービスに処理を渡し、このサービスで小さなテストを動かします。
公式版と互換モードのビルドは、`get_phase_hopper` の実装がないという同じエラーでこのファイルを拒否しました。
修正モードのビルドでは動きました。

| 時点 | 結果 |
|---|---|
| このサービスで `uvm_init` を呼んだ後 | 初期化が終わり、既定のプリンターがある |
| `build_phase` | このサービスが使われ、何度呼んでも同じフェーズホッパーとテストランナーを返す |
| `run_phase` で時間が進んだ後 | 状態は `UVM_CORE_RUNNING` |
| `final_phase` | エラーなし |

互換モードのビルドが、元に戻した変更の役を果たします。
修正の変異は3つとも出力を変え、変わったのは1行から5行ずつでした。
Verilator 5.054 も、修正モードのビルドで kirimasim と同じ5行を出しました。

### 全件比較

4並列、既定シード、`UVM_NO_DPI`、1件あたり900秒で全件を実行しました。0001 から 0100 までの互換モードのビルドは、2,829件すべてで判定と理由が公式版と一致し、出力のある2,517件すべてで出力全体も一致しました。
[FIELD-BYTE-LANES](field-byte-lanes.ja.md#全件比較) の 0001 から 0093 までの修正モードのビルドと比べると、0001 から 0100 までの修正モードのビルドで変わったのは17件だけで、17件とも一致するようになりました。
[FLUSH-SETTINGS](flush-settings.ja.md) の6件、[PRINTER-COLUMNS](printer-columns.ja.md) の4件、[CONFIG-OP](config-op.ja.md) と [COMPONENT-RENAME](component-rename.ja.md) の2件ずつ、[EVENT-WAITERS](event-waiters.ja.md)、[GLOB-PLUS](glob-plus.ja.md)、CORE-SERVICE-BASE の1件ずつです。
一致は2,588件、失敗は93件、未対応は148件でした。

## 制限

- 独自のフェーズホッパーやテストランナーを返すコアサービスは、これまでどおり、これらのメソッドを上書きする必要があります。
- コアの状態と、状態が変わったときのコールバックは、ライブラリーのものです。`set_core_state` を置き換えるサービスは、自分でこれらを更新する必要があります。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。
このビルドは [EVENT-WAITERS](event-waiters.ja.md) から CORE-SERVICE-BASE までのページで使います。
公式版と互換モードのビルドは `core_service_controls.sv` を拒否するので、ループはそこでは何も出しません。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "f100$mode" \
    patches/000[1-9]-*.patch patches/00[1-9][0-9]-*.patch patches/0100-*.patch
done
for top in base_policy_controls base_event_controls core_service_controls; do
  for lib in 2020.3.2 2020.3.2-f100compat 2020.3.2-f100fix; do
    src="$SUITE/third_party/uvm/$lib/src"
    "$KIRIMASIM" --timescale=1ns/1ps --top="$top" "+incdir+$src" -DUVM_NO_DPI \
      "$src/uvm_pkg.sv" "checks/$top.sv" | grep '^UT:'
  done
done
```

全件比較では、`$SUITE/out/a.json` と `$SUITE/out/cap-a` は[スイートの準備](../docs/failures.ja.md#再現方法)と [C0 の検査](compat.ja.md#再現方法)で作る公式版の実行と出力の記録、`$SUITE/out/c93fix.json` は [FIELD-BYTE-LANES](field-byte-lanes.ja.md#再現方法) の 0001 から 0093 までの修正モードの実行です。
失敗が残るので、ランナーは1で終わります。比較はどれも0で終わるはずです。

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-f100$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/f100$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-f100compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-f100compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-f100compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/f100compat.json"
expect=()
for id in $(awk -F, '$1 $2 ~ /^(BUILDL156|CORE(L024|L039|L078)|DPIL157|RECORD(L013|L045|L097|L100|L107|L108))$/ {print $3}' docs/failures.csv); do
  expect+=(--expect-fix "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/c93fix.json" "$SUITE/out/f100fix.json"
```
