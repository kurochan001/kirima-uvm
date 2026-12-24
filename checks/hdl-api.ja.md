# M3 HDL-API — HDL パスのコンストラクタとスライスのアクセサ

[English](hdl-api.md) · [パッチ 0010](../patches/0010-hdl-path-concat-methods.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 17.2.3.3 は、`uvm_hdl_path_concat` に、コンストラクタ `new(string name = "unnamed")`、パスのスライスを初期化する `set_slices`、スライスを返す `get_slices` を定めています。

UVM 2020.3.2 には、引数のない暗黙のコンストラクタ、規格の `set_slices` に当たる `set`、`add_slice`、`add_path`、公開配列 `slices` があります。
インスタンスに名前を付けるコードや、`set_slices` か `get_slices` を呼ぶコードはコンパイルできません。

修正モードでは、[0010](../patches/0010-hdl-path-concat-methods.patch) がこのコンストラクタと2つのメソッドを加えます。
`set_slices` と `get_slices` は配列をコピーして受け渡します。`set`、`add_slice`、`add_path`、公開配列は変えないので、既存のコードはこれまでどおり動きます。
規格には名前を返すメソッドがないので、コンストラクタは名前を local 変数に保持します。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

全件比較では、0001 から 0010 までの互換モードのビルドは、判定、理由、出力全体が公式版と一致しました。
修正モードでは課題の13件のうち12件が一致し、2つの API 課題以外のテストは変わりませんでした（[詳細](seq-api.ja.md#全件比較)）。

13件目の [`test_reg_hdl_full_ancestor_defaults_standard_view79`](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests/u18/test_reg_hdl_full_ancestor_defaults_standard_view79.sv) はコンパイルできるようになり、公開配列を読む対照と同じ行を出します。
この対照は公式版でも期待値と異なり、解釈の分かれるグループ READ I032 に入っています。
種類を省くと、公式版の `uvm_reg::get_full_hdl_path` はレジスタの親の既定の種類を取り、それをすべての祖先に渡します。
テストは、祖先のブロックがそれぞれ自分の既定の種類を使うことを期待しています。これは後に [HDL-ANCESTORS](hdl-ancestors.ja.md) で修正しました。

[`hdl_api_controls.sv`](hdl_api_controls.sv) は、定義なしでビルドすると名前を取るコンストラクタ、`set_slices`、`get_slices` を使い、`-DHDL_API_MEMBERS` を付けてビルドすると引数のないコンストラクタと公開配列を使います。
kirimasim では、公式版、配列を使う互換モードと修正モードのビルド、メソッドを使う修正モードのビルドが、同じ行を出しました。

| 手順 | 結果 |
|---|---|
| 作る | スライスはない |
| 2つのスライスを設定し、同じ2つを別のパスにも設定する | 与えた順の2つのスライス |
| その後、入力の配列と返された配列を書き換える | 保持しているスライスは変わらない |
| 設定の後に `add_slice` | 3つのスライス。別のパスは2つのまま |
| スライスを1つ設定する | そのスライスだけ。別のパスは2つのまま |
| 空の配列を設定してから `add_path` | 加えたパスだけ |
| `uvm_reg::add_hdl_path` に2つのスライスを渡し、`get_hdl_path` で読む | 2つのスライスを持つパスが1つ |

`set_slices` が配列を置き換えずに後ろへ加えるようにすると5番目と6番目の手順で、何もしないようにすると2番目以降の手順で、修正モードのビルドの出力が変わりました。

Verilator 5.054 でも、配列を使う公式版と、メソッドを使う修正モードのビルドで対照をビルドしました。どちらも kirimasim と同じ行を出しました。

## 限界

- 規格に名前を返すメソッドがないので、コンストラクタに渡した名前は読み出せません。
- `set_slices` か `get_slices` を別のシグネチャですでに宣言している派生クラスは、修正モードではコンパイルできなくなります。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリ直下から実行します。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "p10$mode" \
    patches/000[1-9]-*.patch patches/0010-*.patch
done
for run in 2020.3.2:-DHDL_API_MEMBERS 2020.3.2-p10compat:-DHDL_API_MEMBERS \
    2020.3.2-p10fix:-DHDL_API_MEMBERS 2020.3.2-p10fix:-DNONE; do
  src="$SUITE/third_party/uvm/${run%%:*}/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=hdl_api_controls "+incdir+$src" -DUVM_NO_DPI \
    "${run#*:}" "$src/uvm_pkg.sv" checks/hdl_api_controls.sv | grep '^UT:'
done
```

0001 から 0010 までの全件比較のコマンドは [SEQ-API](seq-api.ja.md#全件比較) にあります。
