# M3 BUILD ABSTRACT — 規格のとおりに抽象にするクラス

[English](abstract.md) · [パッチ 0013](../patches/0013-abstract-classes.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 18.9.2.1 は、`uvm_vreg_cbs` をインスタンスを作れるクラスとして宣言しています。
UVM 2020.3.2 はこれを `virtual` で宣言し、`` `uvm_object_abstract_utils `` で登録しているので、これを作るコードはコンパイルできません（グループ L131）。

C.2.3 は、`uvm_resource_base` の純粋仮想メソッドを `get_type_handle` の1つだけにしています。
UVM 2020.3.2 はさらに3つを加えています。リソースの表示に使う `m_value_type_name` と `m_value_as_string`、UVM 1.2 との互換のための `set_priority` です。
規格どおりに `get_type_handle` だけを実装した派生クラスは、インスタンスを作れません（グループ L148）。

修正モードでは、[0013](../patches/0013-abstract-classes.patch) が `uvm_vreg_cbs` を `virtual` なしで宣言し、`` `uvm_object_utils `` で登録します。
`uvm_resource_base` の3つのメソッドは、既定の本体を持つ virtual のメソッドになります。表示用の2つは、公式版の `convert2string` のコメントにあるとおり `"?"` を返し、`set_priority` は `uvm_resource` と同じくリソースプールで優先度を設定します。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

2つのグループの2件は、公式版と互換モードのビルドではコンパイルできません。`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_ABSTRACT` を定義すると、2件とも期待値と一致しました。
`uvm_vreg_cbs` を使うか `uvm_resource_base` から派生するスイートのほかの11件は、どちらのモードでも同じ出力でした。そのうちフィールドのコールバックの順序を扱う1件は、公式版でも失敗します。

[`abstract_controls.sv`](abstract_controls.sv) は、定義なしでビルドすると `uvm_vreg_cbs` を作り、`get_type_handle` だけを実装したリソースを派生させます。
`-DABSTRACT_OFFICIAL` を付けてビルドすると、派生したコールバッククラスと、修正モードが与えるのと同じ本体で3つのメソッドも実装したリソースを使います。
定義を付けた公式版と互換モードのビルド、両方の書き方の修正モードのビルドが、同じ行を出しました。

| 手順 | 結果 |
|---|---|
| コールバックを作り、ファクトリでも作り、`uvm_callback` として見る | 3つとも成功 |
| `convert2string` でリソースを表示する | `(?) ?` |
| 同じ名前の2つのリソースをプールに入れる | 先に入れたものが先に見つかる |
| 2つ目の優先度を高くする | 2つ目が先に見つかる |

3種類の変異はどれも出力を変えました。`set_priority` が何もしないと1つ目が先のままになり、`uvm_vreg_cbs` を抽象のまま登録するとファクトリが `CREATE_ABSTRACT_OBJ` を報告し、`m_value_type_name` が空文字列を返すとリソースの表示が変わりました。

Verilator 5.054 でも、定義を付けた公式版と定義なしの修正モードのビルドが同じ行を出しました。

0001 から 0017 までの全件比較の結果は [PREDICTOR-NAME](predictor-name.ja.md#全件比較) にあります。

## 限界

- 修正モードでは、ファクトリが型や名前から `uvm_vreg_cbs` を作れるようになります。公式版ではエラーを報告して `null` を返します。
- ほかの規格外の純粋仮想メソッド、特に `uvm_coreservice_t` がフェーズホッパー、テストランナー、コアの状態のために加えたもの（グループ L156）は変えていません。これらの既定の本体は UVM の起動に関わるので、別に設計が必要です。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリ直下から実行します。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "s13$mode" \
    patches/000[1-9]-*.patch patches/001[0-3]-*.patch
done
for run in 2020.3.2:-DABSTRACT_OFFICIAL 2020.3.2-s13compat:-DABSTRACT_OFFICIAL \
    2020.3.2-s13fix:-DABSTRACT_OFFICIAL 2020.3.2-s13fix:-DNONE; do
  src="$SUITE/third_party/uvm/${run%%:*}/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=abstract_controls "+incdir+$src" -DUVM_NO_DPI \
    "${run#*:}" "$src/uvm_pkg.sv" checks/abstract_controls.sv | grep '^UT:'
done
```

0001 から 0017 までの全件比較の手順は [PREDICTOR-NAME](predictor-name.ja.md#再現方法) にあります。
