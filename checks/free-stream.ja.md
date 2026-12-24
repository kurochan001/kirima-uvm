# M3 CORE FREE-STREAM — コンポーネントのストリームの解放

[English](free-stream.md) · [パッチ 0041](../patches/0041-component-free-stream.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 13.1.7.10 によれば、`uvm_component::free_tr_stream` の後、次の `get_tr_stream` の呼び出しは新しいストリームを作ります。
UVM 2020.3.2 は、ストリームを名前とストリームの型の名前で探しますが、項目はストリームのクラスの名前である `get_type_name` で消します。
キャッシュの項目が残るので、`get_tr_stream` は解放したストリームを再び返します（グループ L089）。

修正モードでは、[0041](../patches/0041-component-free-stream.patch) により、ストリームの型の名前で項目を消します。マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループのテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_FREE_STREAM` を定義すると期待値と一致しました。
コンポーネントのストリームとデータベースのメソッドを使うスイートのほかの6件は、0001 から 0041 までのビルドでどちらのモードでも同じ結果でした。

[`free_stream_controls.sv`](free_stream_controls.sv) は、開いたストリームを数えるデータベースから、コンポーネントのストリームを2つ取ります。
1つを解放して両方をもう一度取り、最後にコンポーネントが持っていないストリームを解放します。公式版と互換モードのビルドは同じ行を出しました。

| 手順 | 公式版 | 修正モード |
|---|---|---|
| 2つのストリーム | 2つ開く | 2つ開く |
| 1つ解放した後の `get_tr_stream` | 解放したストリームを再び返す | 新しいストリーム、開いたのは3つ |
| もう1つのストリーム | 同じストリーム | 同じストリーム |
| コンポーネントが持っていないストリームの解放 | 開いたまま、キャッシュも同じ | 同じ |

Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0046 までの全件比較の結果は [CB-NEXT](cb-next.ja.md#全件比較) にあります。

## 制限

- 知られている制限はありません。`get_tr_stream` から解放済みのストリームを受け取って使い続けていたコードは、修正モードでは新しく開いたストリームを受け取ります。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "z41$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-1]-*.patch
done
for lib in 2020.3.2 2020.3.2-z41compat 2020.3.2-z41fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=free_stream_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/free_stream_controls.sv | grep '^UT:'
done
```

0001 から 0046 までの全件比較の手順は [CB-NEXT](cb-next.ja.md#再現方法) にあります。
