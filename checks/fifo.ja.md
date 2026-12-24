# M2 FIFO — `new` 直後のレジスタ FIFO、その書き込みとミラーの検査

[English](fifo.md) · [パッチ 0004](../patches/0004-reg-fifo-construction.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 の 18.8 は `uvm_reg_fifo` を定めています。DUT の FIFO を表すレジスタで、期待する値を抽象 FIFO に保持します。

- 18.8.3.1: `new` は、`n_bits` ビットの要素を `size` 個持つ FIFO レジスタを作ります。この節に `build` メソッドはありません。
- 18.8.5.3: `write` は値を DUT の FIFO に入れます。自動予測が有効なら、`write` が戻る前に抽象 FIFO にも入れます。無効なら、予測器が書き込みを観測した時点で入れます。`update` による書き込みは、改めて入れません。
- 18.8.5.1: `get` は抽象 FIFO の先頭を返し、ミラーの期待値を求めるのに使います。

UVM 2020.3.2 は次の3点で異なります。

1. レジスタの唯一のフィールドを、規格にない `build` で作ります。生成と `configure` だけを済ませた FIFO にはフィールドがなく、最初のアクセスで null ハンドルにより実行が止まります。
2. `uvm_reg::write` は、バス転送の前に書き込む値で `set` を呼びます。FIFO の `set` はその値を抽象 FIFO に入れ、`update` を待つ予約として数えます。
   そのため `pre_write` が `Needs Update` を報告し、書き込みはバスに届きません。拒否された値は予約として抽象 FIFO に残り、次の `update` が書き込みます。
   `update` による各書き込みもまた値を入れるため、`update` は抽象 FIFO が満杯になるまで余分な値を書き込みます。
3. `UVM_CHECK` を指定したミラーは、読んだ値を、抽象 FIFO の先頭ではなく、最後に書いた値か読んだ値を保持するフィールドと比べます。

修正モードでは、[0004](../patches/0004-reg-fifo-construction.patch) が `uvm_reg_fifo` だけを変更します。

1. `new` で、`build` と同じようにフィールドを作って設定します。`build` はフィールドがまだない場合だけ作るので、`build` を呼ぶ既存のコードでもフィールドは1つです。
2. `write` は `uvm_reg::write` を呼ぶ前に、自分のプロセスに印を付けます。その書き込みの `set` が届くと、FIFO はフィールドを設定し、抽象 FIFO に入れず予約としても数えずに戻ります。
   値は書き込みの予測が入れるか、呼び出し元の `update` が既に入れています。`uvm_reg::write` は `set` の前にレジスタのロックを待つことがあり、その間に別のプロセスが `set` を呼べるため、印はプロセスごとに持ちます。
3. 抽象 FIFO が空でなければ `get_mirrored_value` はその先頭を返し、検査付きのミラーは読んだ値をそれと比べます。

マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

公式版では、FIFO 課題の12件すべてがフィールドの欠落で止まります。`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_FIFO` を定義すると、そのうち11件が期待値と一致しました。
`build` で FIFO を作る失敗例があと5件あります。RAL 課題の4件（グループ L055 と L056）と、READ 課題の解釈の例1件（I031）です。
RAL の3件と READ の1件も一致しました。READ の例は、期待値の求め方に `get` を挙げる 18.8.5.1 に従っています。

まだ失敗する2件（FIFO と RAL が1件ずつ）は、実行フェーズで `uvm_reg_predictor` を作ります。
公式版の `uvm_component` のコンストラクタが、観測の手順の前に `ILLCRT` で止めます。これはどちらのモードでも同じです。その手順までの修正モードの出力は期待値と一致しました。

`uvm_reg_fifo` かその土台を使うスイートの31件では、公式版で14件、修正モードではその14件を含む29件が一致しました。
互換モードのビルドは、31件すべてで公式版と同じ `UT:` 行を出しました。

[`fifo_controls.sv`](fifo_controls.sv) は、2要素・8ビットの FIFO を、DUT の FIFO を模したドライバと自動予測で動かします。公式版に合わせて、`new` の後に `build` を呼びます。

| 手順 | 公式版、互換モード | 修正モード |
|---|---|---|
| `new` の後、`build` の後のフィールド数 | 0、1 | 1、1 |
| `write 11`、`write 22` | 送られず `Needs Update`。抽象 FIFO は `[11 22]` | 送られる。DUT と抽象 FIFO が `[11 22]` |
| 満杯の FIFO への `write 33` | `Needs Update` | `FIFO Full` |
| `read` の後、一致する検査付き `mirror` | 空の DUT から `ee` を読む。`MIRROR_MISMATCH` が2回 | `11` を読む。報告なし |
| `set 44`、`update` | DUT は `[44 44]` | DUT は `[44]` |
| `write 55` | `FIFO Full` | 送られる。DUT は `[44 55]` |
| 一致しない検査付き `mirror` の後の `get_mirrored_value` | 読んだ値の `99` | 抽象 FIFO の先頭の `55` |
| `set 33`、`write 66`、`update` | `write 66` は拒否。`update` が `33 66` を書く | `write 66` は拒否。`update` が `33` を書く |
| `write 11` の後、2回目の `write 22` がロックを待つ間に別のプロセスが `set 77` を呼ぶ | 両方の書き込みが拒否 | `write 11` は送られ、抽象 FIFO は `[77 11]`。`write 22` は `Needs Update` で拒否 |

修正モードで拒否される2つの書き込みは、`update` を待つ予約がある間の書き込みはエラーという公式版の規則に従っています。
Verilator 5.054 で公式版と修正モードのビルドに対照をビルドすると、どちらも kirimasim と同じ `UT:` 行を出しました。

修正モードのビルドを2通り変えて、対照が修正の各部分を検出できることを確かめました。
すべてのプロセスで印を1つ共有する版では、最後の行の抽象 FIFO が `[11 22]` に変わりました。
`build` の確認を外した版では2つ目のフィールドができて1つ目と重なり、`BUILDERR` で止まりました。

全件比較では、0001 から 0007 までのビルドを公式版、および 0001 から 0003 までの修正モードのビルドと比べました（[詳細](map.ja.md#全件比較)）。
互換モードのビルドは判定、理由、出力全体のすべてで公式版と一致しました。修正モードでは 0004 により FIFO の11件と、ほかのグループの FIFO のテスト4件（RAL の L055 と L056、READ の I031）が合格になりました。
predictor を使う2件は理由だけが変わり、FIFO の手順の後で `ILLCRT` に達するようになりました。

## 限界

- フィールドを `new` で作るため、FIFO の生成より後に登録した `uvm_reg_field` のファクトリ上書きは適用されません。公式版では `build` より前に登録した上書きが適用されていました。
- `uvm_reg_fifo` の `get_mirrored_value` は、抽象 FIFO が空でなければその先頭を返すようになります。最後に書いた値や読んだ値を得るために使っていたコードは、別の値を受け取ります。
- `update` を待つ予約がある間の書き込みに対する公式版のエラーと、読み出しのたびに抽象 FIFO から取り出す動作は変えていません。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリ直下から実行します。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "f4$mode" \
    patches/0001-field-op-flags.patch patches/0002-field-write-mask.patch \
    patches/0003-run-test-abort-order.patch patches/0004-reg-fifo-construction.patch
done
for lib in 2020.3.2 2020.3.2-f4compat 2020.3.2-f4fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=fifo_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/fifo_controls.sv | grep '^UT:'
done
```

0001 から 0007 までの全件比較の手順は [MAP](map.ja.md#再現方法) にあります。
