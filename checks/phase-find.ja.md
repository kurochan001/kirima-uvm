# M3 CORE PHASE-FIND — 探すフェーズのノードでの find

[English](phase-find.md) · [パッチ 0050](../patches/0050-phase-find-own-node.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 9.3.1.4.4 によれば、`uvm_phase::find` は、指定したフェーズの実装を持つノードを探してそのハンドルを返します。
UVM 2020.3.2 は、ノードに対してそのノード自身の実装で `find` を呼ぶと、ノードではなく実装を返します（グループ L077）。

修正モードでは、[0050](../patches/0050-phase-find-own-node.patch) により、この場合 `find` は呼ばれたノードを返します。
自分の実装を持たないスケジュールやドメインからの検索と、ほかのフェーズの検索は変わりません。マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループのテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_PHASE_FIND` を定義すると期待値と一致しました。
フェーズを探すスイートのほかの260件は、0001 から 0050 までのビルドでどちらのモードでも同じ結果でした。ただし、0048 と 0049 が変える4件は除きます。

[`phase_find_controls.sv`](phase_find_controls.sv) は、build と connect のフェーズを持つスケジュールを作り、スケジュール、その build のノード、共通のドメインの run のノードからフェーズを探します。
公式版と互換モードのビルドは同じ行を出しました。

| 検索 | 公式版 | 修正モード |
|---|---|---|
| スケジュールから build の実装 | build のノード | 同じ |
| build のノードから build の実装 | build の実装 | build のノード |
| build のノードから自分自身 | build のノード | 同じ |
| build のノードから connect の実装、connect のノードから build の実装 | もう一方のノード | 同じ |
| 別のスケジュールの build のノードから run の実装 | null | 同じ |
| 共通のドメインから run の実装 | run のノード | 同じ |
| run のノードから run の実装 | run の実装 | run のノード |

変更は返すハンドル1つで、互換モードのビルドは公式版のハンドルをコンパイルするので、元に戻した変更の役を果たします。

Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0051 までの全件比較の結果は [PHASE-WAIT](phase-wait.ja.md#全件比較) にあります。

## 制限

- ノードに対して自分の実装で `find` を呼び、結果を実装として使っていたコードは、ノードを受け取るようになります。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "k50$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-9]-*.patch patches/0050-*.patch
done
for lib in 2020.3.2 2020.3.2-k50compat 2020.3.2-k50fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=phase_find_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/phase_find_controls.sv | grep '^UT:'
done
```

0001 から 0051 までの全件比較の手順は [PHASE-WAIT](phase-wait.ja.md#再現方法) にあります。
