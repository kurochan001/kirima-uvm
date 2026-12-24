# M3 CORE PORT-BASE — ポートの型の名前、関係の検査、既定のインデックス

[English](port-base.md) · [パッチ 0039](../patches/0039-port-base-names-checks-index.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 5.5.2.5 によれば、派生クラスが具体的な型を返さないとき、`uvm_port_base::get_type_name` は汎用の名前 `"uvm_port"`、`"uvm_export"`、`"uvm_implementation"` を返します。
UVM 2020.3.2 は `"port"`、`"export"`、`"implementation"` を返します（グループ L027）。

5.5.2.14 によれば、`check_connection_relationships` の設定が0なら関係の検査は無効になり、それ以外の値なら有効になります。
UVM 2020.3.2 は、値にかかわらず設定があれば検査を有効にします（グループ L071）。

5.5.2.13 によれば、`set_default_index` はインターフェースのメソッドを呼ぶときに使う実装を選びます。
UVM 2020.3.2 はインデックスを保存しますが、インターフェースのメソッドは、バインディングを解決したときに選んだ実装を呼び続けます（グループ L084）。

修正モードでは、[0039](../patches/0039-port-base-names-checks-index.patch) により、汎用の名前を返し、設定0を無効として扱い、`set_default_index` はインデックスが範囲内なら実装も選びます。
TLM のポート、エクスポート、imp のクラスは具体的な名前を返すので、それらの名前は変わりません。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの4件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_PORT_BASE` を定義すると期待値と一致しました。
`uvm_port_base`、エクスポート、`get_if`、関係の設定、接続のデバッグのメソッドを使うスイートのほかの52件は、0001 から 0039 までのビルドでどちらのモードでも同じ結果でした。

[`port_base_controls.sv`](port_base_controls.sv) は、`uvm_port_base` を直接継承したクラスのポート、エクスポート、実装と、TLM のエクスポートの型の名前を表示します。
3つのポートを、設定なし、0、1 で離れた実装に接続し、レポートサーバーが数えた接続の警告を数えます。
最後にエクスポートを2つの実装に接続し、`set_default_index(1)` と `set_default_index(0)` の後で `put` を呼びます。公式版と互換モードのビルドは同じ行を出しました。

| 手順 | 公式版 | 修正モード |
|---|---|---|
| 派生クラスの名前 | `port`、`export`、`implementation` | `uvm_port`、`uvm_export`、`uvm_implementation` |
| TLM のエクスポートの名前 | `uvm_blocking_put_export` | `uvm_blocking_put_export` |
| 設定なしの接続 | 警告0件 | 警告0件 |
| 設定0の接続 | 警告1件 | 警告0件 |
| 設定1の接続 | 警告1件 | 警告1件 |
| インデックス1での `put` | 1つ目の実装を呼ぶ | 2つ目を呼ぶ |
| インデックス0に戻した `put` | 1つ目の実装を呼ぶ | 1つ目を呼ぶ |

設定の値を無視する変異では0の行だけが変わり、インデックスを保存するだけの変異では `put` の2行だけが変わりました。

Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0046 までの全件比較の結果は [CB-NEXT](cb-next.ja.md#全件比較) にあります。

## 制限

- 単純なポートの型の名前を `"port"`、`"export"`、`"implementation"` と比べるコードは、修正モードでは汎用の名前を見ます。
- 範囲外のインデックスを渡した `set_default_index` は、これまでどおり保存するだけです。呼び出しは最後に選んだ実装に行きます。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "x39$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch
done
for lib in 2020.3.2 2020.3.2-x39compat 2020.3.2-x39fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=port_base_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/port_base_controls.sv | grep '^UT:'
done
```

0001 から 0046 までの全件比較の手順は [CB-NEXT](cb-next.ja.md#再現方法) にあります。
