# M3 CORE PHASE-READY-LIMIT — ready_to_end の繰り返しの既定の上限

[English](phase-ready-limit.md) · [パッチ 0048](../patches/0048-core-phase-ready-limit.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 F.4.1.4.10 と F.4.1.4.11 によれば、core service の `set_phase_max_ready_to_end` と `get_phase_max_ready_to_end` は、すべてのフェーズの `ready_to_end` の繰り返しの既定の上限を設定・取得します。9.3.1.3.5 はこの値を 20 とします。
UVM 2020.3.2 はこれを2つの別々の値で持っています。既定の core service は自分の値を持ちますが、どのフェーズもそれを読みません。各フェーズは作られた時点で `uvm_phase` の既定値を写します。
最初の `uvm_coreservice_t::get` の呼び出しが UVM のスケジュールを作るので、そのフェーズは、あとでどちらの既定値を変えても 20 のままです（グループ L063）。

修正モードでは、[0048](../patches/0048-core-phase-ready-limit.patch) により、既定の core service が `uvm_phase` の既定値を設定して返すので、2つは1つの値を指します。
フェーズは、`set_max_ready_to_end_iterations` で自分の上限を与えられるまで、`get_max_ready_to_end_iterations` でその時点の既定値を返します。マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの2件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_PHASE_READY_LIMIT` を定義すると期待値と一致しました。
`ready_to_end` かその上限を使うスイートのほかの220件は、0001 から 0048 までのビルドでどちらのモードでも同じ結果でした。

[`phase_ready_limit_controls.sv`](phase_ready_limit_controls.sv) は、既定値を core service から、次に `uvm_phase` から変え、変えるたびに値を出します。
最後に、既定値 4 で、メインフェーズの `phase_ready_to_end` のたびに異議を出すテストを動かします。公式版と互換モードのビルドは同じ行を出しました。

| 時点 | 公式版：core service、`uvm_phase` の既定値、メインのノード、新しいフェーズ、自分の上限 | 修正モード |
|---|---|---|
| 最初 | 20、20、20、20、2 | 同じ |
| core service で 5 に | 5、20、20、20、2 | 5、5、5、5、2 |
| `uvm_phase` の既定値を 8 に | 5、8、20、8、2 | 8、8、8、8、2 |
| 両方を 4 に | 4、4、20、4、2 | 4、4、4、4、2 |
| `run_test` でのメインフェーズの `phase_ready_to_end` の呼び出し | 20回 | 4回 |

修正モードのマクロを2通りに変えても試しました。`set_max_ready_to_end_iterations` が残す印をなくすと、自分の上限 2 を持つフェーズが既定値に従いました。
core service が自分の値を返すようにすると、`uvm_phase` の既定値を 8 にしたあとも 5 を返しました。

Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0051 までの全件比較の結果は [PHASE-WAIT](phase-wait.ja.md#全件比較) にあります。

## 制限

- 修正モードでは、フェーズは自分の上限を与えられるまで、あとからの既定値の変更に従います。公式版では、フェーズは作られた時点の既定値を保ちます。
- 既定の core service を置き換えた core service は、自分の `set_phase_max_ready_to_end` と `get_phase_max_ready_to_end` を使います。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "i48$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-8]-*.patch
done
for lib in 2020.3.2 2020.3.2-i48compat 2020.3.2-i48fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=phase_ready_limit_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/phase_ready_limit_controls.sv | grep '^UT:'
done
```

0001 から 0051 までの全件比較の手順は [PHASE-WAIT](phase-wait.ja.md#再現方法) にあります。
