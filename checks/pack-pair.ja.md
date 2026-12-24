# M3 RECORD PACK-PAIR — UVM_PACK でアンパックも有効にする

[English](pack-pair.md) · [パッチ 0024](../patches/0024-field-pack-enables-unpack.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 B.2.2 によれば、フィールドマクロはパックとアンパックを対にします。`UVM_PACK` は両方を有効にし、`UVM_NOPACK` は両方を無効にします。
UVM 2020.3.2 はフラグに `UVM_UNPACK` があるときだけフィールドをアンパックします。このため `UVM_PACK` だけのフィールドはパックされてもアンパックされず、`unpack` はストリームの残りをずれた位置から読みます（グループ L144）。

修正モードでは、[0024](../patches/0024-field-pack-enables-unpack.patch) が、フラグに `UVM_PACK` があるときもフィールドマクロのアンパックの処理を実行します。
`UVM_NOPACK` は引き続き両方を無効にし、`UVM_DEFAULT` や `UVM_ALL_ON` のように両方を含むフラグは変わりません。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループのテストは、公式版と互換モードのビルドでは `UVM_PACK` のフィールドが元の値のままで、アンパックしたビット数がパックしたビット数より少ないので失敗します。`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_PACK_PAIR` を定義すると、期待値と一致しました。
[0001](../patches/0001-field-op-flags.patch) のテスト1件を除き、フィールドマクロとパックを使うスイートのほかの61件は、0001 から 0024 までのビルドでどちらのモードでも同じ結果でした。

[`pack_pair_controls.sv`](pack_pair_controls.sv) は、`UVM_PACK` だけのフィールド、`UVM_DEFAULT` のフィールド、`UVM_NOPACK` のフィールド、最後の `UVM_DEFAULT` のフィールドを持つオブジェクトをパックし、別の値を持つオブジェクトにアンパックして、ビット数とフィールドを表示します。
`-DPACK_PAIR_OFFICIAL` を付けてビルドすると、最初のフィールドのフラグは `UVM_PACK | UVM_UNPACK` になります。
定義を付けた公式版と互換モードのビルド、両方の書き方の修正モードのビルドが、同じ行を出しました。パックとアンパックはどちらも36ビットで、`UVM_NOPACK` のフィールドは自分の値のまま、ほかのフィールドは元のオブジェクトの値になりました。

定義なしの公式版は28ビットをアンパックします。最初のフィールドは自分の値のままで、続くフィールドは前のフィールドのビットを受け取ります。修正モードで公式版のフラグの判定を残す変異も、同じ行を出しました。

Verilator 5.054 も、定義を付けた公式版、定義なしの修正モードのビルド、定義なしの公式版で kirimasim と同じ行を出しました。

0001 から 0025 までの全件比較の結果は [PACK-SIZE](pack-size.ja.md#全件比較) にあります。

## 限界

- `UVM_UNPACK` だけのフィールドは、公式版と同じく、アンパックされてもパックされません。規格が2つを対にしているのは `UVM_PACK` と `UVM_NOPACK` だけです。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリ直下から実行します。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "h24$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-4]-*.patch
done
for run in 2020.3.2:-DPACK_PAIR_OFFICIAL 2020.3.2-h24compat:-DPACK_PAIR_OFFICIAL \
    2020.3.2-h24fix:-DPACK_PAIR_OFFICIAL 2020.3.2-h24fix:-DNONE; do
  src="$SUITE/third_party/uvm/${run%%:*}/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=pack_pair_controls "+incdir+$src" -DUVM_NO_DPI \
    "${run#*:}" "$src/uvm_pkg.sv" checks/pack_pair_controls.sv | grep '^UT:'
done
```

0001 から 0025 までの全件比較の手順は [PACK-SIZE](pack-size.ja.md#再現方法) にあります。
