# M3 RECORD RECORD-INT — `uvm_record_int` が呼ぶレコーダーのメソッド

[English](record-int.md) · [パッチ 0026](../patches/0026-record-int-field-route.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 B.2.3.2 によれば、既定の `` `uvm_record_int `` は、属性が有効なら名前と値を `` `uvm_record_attribute `` に、そうでなければ `uvm_recorder::record_field` に渡します。
UVM 2020.3.2 は64ビットを超える大きさだけ `record_field` を呼び、それ以外は `record_field_int` を呼びます（グループ L061）。
フィールドマクロは整数のフィールドを `` `uvm_record_int `` で記録するので、同じ経路を通ります。

修正モードでは、[0026](../patches/0026-record-int-field-route.patch) がどの大きさでもマクロに `record_field` を呼ばせます。
ライブラリのテキストのレコーダーはどちらのメソッドでも同じ行を書くので、変化が見えるのは `do_record_field_int` を `do_record_field` と違うように実装したレコーダーだけです。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの2件のテストは、公式版と互換モードのビルドでは33ビットの値が `record_field_int` に届くので失敗します。`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_RECORD_INT` を定義すると、期待値と一致しました。
[ABORT](abort.ja.md) と [SHOW-MAX](show-max.ja.md) のテストを除き、ソースが記録に触れるスイートのほかの406件は、0001 から 0026 までのビルドでどちらのモードでも同じ結果でした。そのうち27件は kirimasim がまだ対応していない構文を使います。

[`record_int_controls.sv`](record_int_controls.sv) は、8、33、100ビットの整数のフィールドと16ビットの `` `uvm_record_int `` を持つオブジェクトを、`do_record_field` と `do_record_field_int` の呼び出しを数えるテキストのレコーダーで、ライブラリのテキストのデータベースに記録します。そして呼び出しの数とデータベースの属性の行を表示します。
公式版にはほかの経路がないので、この対照には定義がありません。

| ビルド | `record_field` | `record_field_int` |
|---|---|---|
| 公式版と互換モード | 1 | 3 |
| 修正モード | 4 | 0 |

どのビルドも、`NAME:narrow VALUE:5a RADIX:UVM_HEX BITS=8` から `NAME:direct VALUE:beef RADIX:UVM_HEX BITS=16` まで、同じ4行の属性を書きました。
修正モードで公式版の大きさの判定を残す変異は、公式版と同じ数になりました。

Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。
テキストのデータベースはファイルを別のプロセスで閉じるので、対照は待ってからフラッシュし、それからファイルを読みます。

0001 から 0028 までの全件比較の結果は [LINK-FREED](link-freed.ja.md#全件比較) にあります。

## 限界

- 小さな値を `do_record_field_int` で別に記録していたレコーダーは、修正モードではそれを `do_record_field` で、大きさと4096ビットのストリームとして受け取ります。
- `` `uvm_record_attribute `` の4番目の引数（レコーダー）は L007 の未決の判断に含まれるので、変えていません。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリ直下から実行します。対照は現在のディレクトリに `record_int_controls.log` を書きます。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "j26$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-6]-*.patch
done
for lib in 2020.3.2 2020.3.2-j26compat 2020.3.2-j26fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=record_int_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/record_int_controls.sv | grep '^UT:'
done
```

0001 から 0028 までの全件比較の手順は [LINK-FREED](link-freed.ja.md#再現方法) にあります。
