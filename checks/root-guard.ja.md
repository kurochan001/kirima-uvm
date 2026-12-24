# M3 CORE ROOT-GUARD — エラボレーションの終わりでのルートのエラー検査

[English](root-guard.md) · [パッチ 0049](../patches/0049-root-end-of-elaboration-guard.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 F.7.3.6 によれば、`uvm_root` の `end_of_elaboration_phase` は、既定のレポートサーバーがエラーを数えていないかを確かめ、数えていれば致命的エラーを出して、シミュレーションを `start_of_simulation` に進めません。
UVM 2020.3.2 はこの検査を、どの `end_of_elaboration_phase` よりも前の、`end_of_elaboration` の `phase_started` で行います。
このため、コンポーネントの `end_of_elaboration_phase` で出たエラーは検査されず、ビルドでエラーが出ると、どの `end_of_elaboration_phase` も動く前に致命的エラーになります（グループ L066）。

修正モードでは、[0049](../patches/0049-root-end-of-elaboration-guard.patch) により、同じ `BUILDERR` のメッセージの検査を、ルートの `end_of_elaboration_phase` の先頭に移します。
このフェーズは下から上へ実行されるので、その前にすべてのコンポーネントの `end_of_elaboration_phase` が動いています。マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの2件のテストは、公式版と互換モードのビルドでは失敗します。`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_ROOT_GUARD` を定義すると、2件とも期待どおりの行を出しました。
ただし、どちらも自分で入れたエラーを出し、スイートの `coverage/uvm_reports.json` はこれらのテストのエラーを宣言していません。このためランナーは、出力の違いではなく `undeclared UVM_ERROR` で失敗とします。
エラーを数えるか、`phase_started` かエラボレーションの終わりを使うスイートのほかの315件は、0001 から 0049 までのビルドでどちらのモードでも同じ結果でした。ただし、0048 が直す2件は除きます。

[`root_guard_controls.sv`](root_guard_controls.sv) では、子のコンポーネントが `build_phase` で、`-DROOT_GUARD_IN_EOE` でビルドしたときは `end_of_elaboration_phase` でエラーを出します。
公式版と互換モードのビルドは同じ行を出しました。

| エラー | 公式版 | 修正モード |
|---|---|---|
| `build_phase` で | どの `end_of_elaboration_phase` よりも前に `BUILDERR` | 子とテストの `end_of_elaboration_phase` のあとに `BUILDERR` |
| 子の `end_of_elaboration_phase` で | 致命的エラーにならず、`start_of_simulation_phase` と `report_phase` まで動く | 2つの `end_of_elaboration_phase` のあとに `BUILDERR` |

修正モードのマクロを2通りに変えても試しました。検査を `phase_started` に残すと、`build_phase` のエラーで公式版と同じ行になりました。
`end_of_elaboration_phase` の検査をなくすと、どちらの実行も `report_phase` まで進みました。

Verilator 5.054 も、どちらの場合も公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0051 までの全件比較の結果は [PHASE-WAIT](phase-wait.ja.md#全件比較) にあります。

## 制限

- ビルドのフェーズでエラーが出たあと、修正モードは致命的エラーの前に、すべてのコンポーネントの `end_of_elaboration_phase` を動かします。そこで完全なビルドを前提にするコードは、不完全なビルドを見ることがあります。
- ルート自身が `end_of_elaboration_phase` で出すエラー（コンポーネント名の検査など）は検査のあとなので、公式版と同じくシミュレーションを止めません。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "j49$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-9]-*.patch
done
for define in -DROOT_GUARD_IN_BUILD -DROOT_GUARD_IN_EOE; do
  for lib in 2020.3.2 2020.3.2-j49compat 2020.3.2-j49fix; do
    src="$SUITE/third_party/uvm/$lib/src"
    "$KIRIMASIM" --timescale=1ns/1ps --top=root_guard_controls "+incdir+$src" -DUVM_NO_DPI \
      "$define" "$src/uvm_pkg.sv" checks/root_guard_controls.sv | grep '^UT:'
  done
done
```

0001 から 0051 までの全件比較の手順は [PHASE-WAIT](phase-wait.ja.md#再現方法) にあります。
