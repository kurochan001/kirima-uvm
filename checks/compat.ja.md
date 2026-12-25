# 互換モードの C0 検査

[English](compat.md) · [C0 の計画](../docs/development-plan.ja.md#互換モードの段階) · [パッチ](../patches/README.ja.md) · [台帳](../docs/compat-ledger.csv)

互換モードは、乱数の結果、実行順、メッセージの行番号を含め、公式版と同じ出力を出さなければなりません。
C0 では、これを確かめる道具を用意し、わざと加えた変更を検出できることを示します。

| 道具 | 確かめること |
|---|---|
| [`check_lines.py`](../tools/check_lines.py) | どの SystemVerilog ファイルも行数が変わらず、`` `__FILE__ `` か `` `__LINE__ `` を含むマクロ（間接的なものを含めて101個）を展開する行が、同じ行番号に同じ内容で残ること。[`prepare_build.py`](../tools/prepare_build.py) はビルドのたびにこれを実行します |
| [`full_output_uvm.py`](../tools/full_output_uvm.py) | スイートの `full_output.py` と `run_with_uvm.py` を使って、別のライブラリでテストの標準出力全体を取り、テストごとに状態、入力、出力が同じであることを求めます。正規化するのはライブラリのディレクトリ名だけです |
| [`compat_probe.sv`](compat_probe.sv) と [`compat_probe.py`](compat_probe.py) | 小さな環境が、コード中の19か所で、実行中のプロセスの乱数状態、作られた UVM オブジェクトの数、時刻を出力します。派生クラスは20種類のユーザーフックの呼び出しを記録し、3つのプロセスが `#0`、イベント、バリアの前後で起床順を出力します。スクリプトは複数のシードで出力全体を比べます |
| [`compare_source.py`](../tools/compare_source.py) | 2つのライブラリの展開後のソースを、DPI の定義5通りで字句ごとに比べること。修正パッチは、ここで互換モードのビルドを変えてはいけません |
| [`ledger.py`](../tools/ledger.py) | `src/` にあるオブジェクト生成、fork、乱数呼び出しを、クラスとルーチン、`get_randstate` と `set_randstate` の間にあるかどうかとともに列挙します |

## 2026年12月24日の結果

M0 で使った macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）と固定スイートを使いました。

### マクロ形式の 0001 と 0002

どちらのパッチも、すべての行番号を保つようになりました。変更の告知と `` `include `` は既存の空行かコメント行を置き換え、
修正後の式と文は `src/kirima/fix_<項目>.svh` で定義したマクロになっています。
`check_lines.py` はどちらのモードでも問題0件でした。行を足していた以前の形では失敗します。
`uvm_field_op.svh` は247行から248行に、`uvm_reg_map.svh` は2,438行から2,453行に増えていました。

### 全件

0001 と 0002 の互換モードのビルドは、2,829件すべてで公式版と判定・理由が同じでした（一致2,314件、不一致381件、未対応134件）。
修正モードのビルドは、2,829件すべてで以前の形の 0001 と 0002 と判定・理由が同じでした（一致2,316件）。
二つのモードの間で変わったのは対象の2件だけで、どちらも一致になりました。
各実行は6並列、既定シード、`UVM_NO_DPI`、各900秒にそろえました。

互換モードのビルドの標準出力全体は、ライブラリのディレクトリ名だけを置き換えたうえで、出力のある2,517件すべてで公式版と一致しました。
残る212件はどちらのライブラリでも何も出力しませんでした。コンパイルエラーを期待する100件は取得の対象外で、その判定と理由は上で一致を確かめています。
取得はどちらも4並列、既定シードで行いました。

### プローブ

既定のシードでは、プローブの行が30行、フックの行が84行、起床の行が12行の計126行でした。
シード73でも126行、シード1では144行でした。シーケンスの長さが乱数で決まるためです。
互換モードと修正モードのビルドは、3つのシードすべてで公式版と同じ出力全体を出しました。
プローブは複数操作のフラグもバイトイネーブル付きのバスも使わないので、どちらの修正にも到達しません。

### わざと互換性を壊したビルド

[対照パッチ](controls/)はどれも行番号を保ち、互換モードでビルドしました。プローブは3つのシードすべてで、それぞれを相違として報告しました。

| 対照 | 変更 | プローブでの見え方 |
|---|---|---|
| [drop-object](controls/drop-object.patch) | `uvm_reg::predict` が、呼び出しごとに `uvm_reg_item` を作らず、静的な1個を使い回す | 静的な初期化子のため、最初のプローブ点でのオブジェクト数が61から65に増え、以降の数と乱数状態も変わった |
| [drop-pound-zero](controls/drop-pound-zero.patch) | `uvm_barrier` に最後に到達したプロセスが `#0` を待たない | バリアでの起床順が b, c, a から a, b, c に変わった |
| [extra-object](controls/extra-object.patch) | `uvm_sequencer_base::wait_for_grant` が要求を2回作る | 要求は UVM オブジェクトではないのでオブジェクト数は変わらなかったが、最初の項目の後でシーケンスの乱数状態が変わった |

3つ目の対照は乱数状態で検出されます。kirimasim は `new` のたびに乱数状態を進めます。
Verilator 5.054 が進めるのは、制約を持つクラスか `randomize()` を呼ぶクラスだけなので、
Verilator ではこの種の変更はオブジェクト数と出力にしか現れません。プローブは両方で実行してください。

`--verilator` を付けると、スクリプトは Verilator 5.054 でライブラリごとに一度プローブをビルドし、`+verilator+seed+N` で実行します。
所要時間を含む最後の統計行は比較から除き、エラーで終わった実行や、プローブの行を1行も出さない実行は失敗とします。
シード1と73で、公式版と 0001 から 0007 までの互換モードのビルドは同じ126行を出しました。
シード1では、kirimasim と同じく drop-object と drop-pound-zero を区別し、extra-object では予想どおり同じ出力になりました。

## 台帳

公式の 2020.3.2 の `src/` に対する[台帳](../docs/compat-ledger.csv)は623行です。
行単位の走査ではすべてのマクロの中までは見えないため、証明ではなく確認の出発点として使ってください。

| 種類 | ルーチン内 | 復元される | `` `define `` 本体 |
|---|---:|---:|---:|
| `new`（クラスの生成） | 276 | 14 | 9 |
| `super.new` | 202 | 0 | 11 |
| `new[...]`（動的配列） | 15 | 0 | 10 |
| `fork` | 28 | 0 | 1 |
| 乱数呼び出し | 19 | 0 | 2 |
| `get_randstate` か `set_randstate` | 35 | | |

乱数状態が復元される14件の生成は、構成データベース、リソースプール、リンク、レコーダー、トランザクションストリーム、
レポートメッセージ、既定のトランザクションデータベースにあります。それ以外の場所でオブジェクトを増減すると、
kirimasim では呼び出したプロセスの乱数状態が変わります。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。
リポジトリ直下から実行し、既にあるビルドは作成を省きます。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "c0$mode" \
    patches/0001-field-op-flags.patch patches/0002-field-write-mask.patch
done
for c in drop-object drop-pound-zero extra-object; do
  python3 tools/prepare_build.py "$SUITE" "ctl-$c" "checks/controls/$c.patch"
done
L="$SUITE/third_party/uvm"
python3 checks/compat_probe.py "$L/2020.3.2" "$L/2020.3.2-c0compat" "$L/2020.3.2-c0fix" \
  "$L/2020.3.2-ctl-drop-object" "$L/2020.3.2-ctl-drop-pound-zero" \
  "$L/2020.3.2-ctl-extra-object" --kirimasim "$KIRIMASIM"
python3 tools/ledger.py "$L/2020.3.2" --csv out/compat-ledger.csv
```

対照が異なるため、プローブのスクリプトは終了コード1になります。対照以外のライブラリはすべて `identical` になるはずです。
Verilator で実行するには、`--kirimasim "$KIRIMASIM"` を `--verilator verilator` に置き換えます。このとき extra-object も `identical` になります。

全件では、`$SUITE/out/a.json` を[準備](../docs/failures.ja.md#再現方法)で得た公式版の結果、
`$SUITE/out/old.json` を[以前のパッチ](https://github.com/kurochan001/kirima-uvm/tree/c30fd19/patches)での結果とします。
不一致が残るためランナーは終了コード1になります。比較は0になるはずです。

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-c0$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 6 --timeout 900 --json "out/c0$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/c0compat.json"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/old.json" "$SUITE/out/c0fix.json"
```

全出力を比べるには、両方のライブラリで出力を取り、比べます。

```sh
python3 tools/full_output_uvm.py capture "$SUITE" -- --simulator kirimasim \
  --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-a" -j 4
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-c0compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-c0compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-c0compat"
```
