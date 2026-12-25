# Kirima UVM

[English](README.md)

[検証図解](docs/verification-guide.ja.md) · [用語集](docs/glossary.ja.md) · [FAQ](docs/faq.ja.md) · [開発計画](docs/development-plan.ja.md) · [作業一覧](TODO.ja.md) · [公式版の分析](docs/failures.ja.md) · [パッチ](patches/README.ja.md) · [M1 FLAGS](checks/README.ja.md) · [M2 MASK](checks/mask.ja.md) · [M2 ABORT](checks/abort.ja.md) · [M2 FIFO](checks/fifo.ja.md) · [M2 MAP](checks/map.ja.md) · [M2 ENDIAN](checks/endian.ja.md) · [M3 の検査](TODO.ja.md#項目別の確認内容) · [性能評価](docs/performance.ja.md) · [互換モードの評価](docs/compatible-build.ja.md) · [修正モードの評価](docs/fix-build.ja.md)

[![License: Apache-2.0 WITH LLVM-exception](https://img.shields.io/badge/license-Apache--2.0%20WITH%20LLVM--exception-blue)](LICENSE)

Kirima UVM は、IEEE 1800.2-2020 への準拠とシミュレーションの高速化を目指す SystemVerilog の
UVM（Universal Verification Methodology）ライブラリの独立開発プロジェクトです。
[Accellera UVM 2020.3.2](https://www.accellera.org/downloads/standards/uvm) を出発点とし、同じソースから二つのモードを作ります。
互換モードは公式版と同じ動作のまま速くする版、修正モードは規格に合わせる修正を加えた版です。

## 開発の動機

[kirimasim-uvm-tests](https://github.com/kurochan001/kirimasim-uvm-tests) で
規格の条文を一つずつテストにしていくうちに、いくつもの疑問が生まれました。
たとえば、二つの操作を同時に指定したとき、組み合わせによってエラーが出たり出なかったりするのはなぜか。
パッカーの最小容量には、内部の管理情報も含まれるのか。

こうした疑問を一つずつ確かめながら、Accellera 公式版をベースに、より規格に忠実な
UVM ライブラリを作りたい。そんな思いから Kirima UVM を始めました。
規格への忠実さを保ったまま高速化できれば、検証も早く終わってうれしい。そう考えて、高速化も目標にしました。

規格の要求が明確な箇所は小さな単位で修正し、公式版と変更版に同じテストを走らせて効果を確かめます。
複数の読み方ができる箇所は、それぞれの根拠と利用者への影響を残します。

## 現状（2026年12月25日）

| モード | パッチ 0001 から 0135 での結果 | 詳細 |
|---|---|---|
| 互換モード。マクロなし | kirimasim と Verilator でのどの比較でも、出力が公式版と同じ。遅くなった負荷はない | [評価](docs/compatible-build.ja.md) |
| 修正モード。`KIRIMA_UVM_FIX_ALL` を定義 | 2,829件のうち2,620件が一致し、公式版より306件多い。一致していたテストで失敗に変わったものはない。61件はまだ失敗し、148件は kirimasim が対応していない。Verilator でも、公式版で一致する2値のテストはすべて一致する | [評価](docs/fix-build.ja.md) |

これは開発版で、規格への適合を示すものではありません。テストの期待値を、規格と照らして人が承認したわけではないためです。

### 実行時間

表は、公式版を1としたときの時間です。0.5 なら半分の時間で終わります。
高速化のパッチは、両方のモードに入っています。
最初の行は自作ではないテストベンチ、ほかの行は1つの操作を繰り返す負荷です。

| | kirimasim：互換 | 修正 | Verilator：互換 | 修正 |
|---|---:|---:|---:|---:|
| [小さなテストベンチ](docs/load.ja.md#自作ではないテストベンチ)の全体 | 0.99 | 1.05 | 1.00 | 1.06 |
| 新しいスコープへの config_db の set（2,000件の後） | < 0.06 | < 0.05 | 0.02 | 0.02 |
| 256バイトの格納、コピー、復元 | 0.07 | 0.06 | 0.16 | 0.15 |
| オブジェクトの create（オーバーライド64件） | 0.41 | 0.40 | 0.68 | 0.64 |
| 64件の設定からの config_db の get | 0.53 | 0.53 | 0.78 | 0.81 |
| 接続先8個の analysis ポートの write | 0.69 | 0.68 | 0.16 | 0.16 |
| 部品の生成と全フェーズの実行 | 0.85 | 0.85 | 0.95 | 0.96 |
| 64個のうち1つのレジスタの書き込みと読み出し | 1.03 | 1.09 | 0.97 | 1.06 |

どれだけ速くなるかは、テストベンチの内容によります。
設定、オーバーライド、接続先、配列の格納が多ければ、大幅に速くなる可能性があります。この小さなテストベンチにはどれも少なく、短縮はありませんでした。
修正モードは、このテストベンチでは5〜6%長くかかりました。
同じ機械でほかの処理も動いていたので、1つの操作での10%程度までの差は、ぶれの範囲内です。
大きなテストベンチと商用シミュレータでは測っていません。

詳しい結果は、[互換モードの時間](docs/compatible-build.ja.md#時間とメモリ)、[修正モードの時間](docs/fix-build.ja.md#時間)、[シミュレータ側の費用](docs/simulator-costs.ja.md)にあります。

### ライブラリの入手

変更したライブラリは、[リリース](https://github.com/kurochan001/kirima-uvm/releases)から入手できます。1つの配布物で両方のモードを使えます。
コンパイルの方法、モードの選び方、確かめていないことは、[配布物の説明](release/README.ja.md)にあります。
公式版とパッチから[自分で作る](release/BUILD.ja.md)こともできます。

### パッチの内容

| パッチ | 対象 |
|---|---|
| 0001 から 0008 | フィールド操作のフラグ、レジスターの一部への書き込み、中断のコールバックの順序、レジスターの FIFO、抽象の基底シーケンス、ブロックの除外、入れ子のアドレスマップ、ビッグエンディアンのバス |
| 0009 から 0017 | 公式版にない、規格のアクセサと宣言 |
| 0018 から 0028 | プリンター、コピー、比較器、パッカー、コールバック、記録 |
| 0029 から 0055 | 中核のクラス。キュー、レポート、ファクトリー、ポート、リソース、異議、フェーズ、コンポーネント |
| 0056 から 0067 | シーケンスとシーケンサー |
| 0068 から 0093 | レジスターモデル。メモリー、仮想レジスター、フック、バックドア、予測器、バス操作 |
| 0094 から 0117 | 判断や、規格の詳しい読み直しが必要だった問題 |
| 0118 から 0127 | 高速化。両モード |
| 0128 から 0135 | [シーケンスライブラリ](checks/seq-lib.ja.md)など、kirimasim では動かせず Verilator で確かめたもの |

[パッチの一覧](patches/README.ja.md)に、それぞれの説明と検査へのリンクがあります。
段階ごとの経過は[開発計画](docs/development-plan.ja.md#開発の順序)にあります。

![比較計画。同じテストを公式版 A と別のコピー B で実行し、判定と診断を照合する。最初は両者を同じ状態にし、次に B の判定を一つだけ変える。](docs/diagrams/comparison.ja.svg)

## 目的別ガイド

| 知りたいこと | 読むところ |
|---|---|
| ミラーは正しいのに DUT の値が壊れるのはなぜか | [図で読む MASK・FLAGS と全件比較](docs/verification-guide.ja.md) |
| 公式版でどんな差が出たか | [測定結果の内訳](docs/failures.ja.md) · [381件の CSV](docs/failures.csv) |
| 1件の差をどう調べるか | [CSV の読み方](docs/failures.ja.md#csv-の読み方) → [操作フラグのビット図](docs/development-plan.ja.md#m1-で何を確かめるか) |
| フォーマル検証で何が分かるか | [図で読む役割分担](docs/verification-guide.ja.md#フォーマル検証で何が分かるか) · [M1 の判定式モデルと実ライブラリの検査](checks/README.ja.md) · [M2 MASK](checks/mask.ja.md) |
| 互換モードと修正モードはどう違うか | [二つのモード](docs/development-plan.ja.md#目標と二つのモード) · [パッチの種類と切り替え](docs/development-plan.ja.md#パッチの種類とモードの切り替え) |
| 何から着手し、何をもって完了とするか | [作業一覧](TODO.ja.md) · [開発計画と完了条件](docs/development-plan.ja.md#開発の順序) |
| パッカーの高速化はどんな条件で効いたか | [処理時間の比較と測定条件](docs/performance.ja.md) |
| 互換モードのビルドで何が変わり、何が未確認か | [互換モードのビルドの評価](docs/compatible-build.ja.md) · [シミュレータ側の費用](docs/simulator-costs.ja.md) |
| 修正モードで何が直り、何が残っているか | [修正モードのビルドの評価](docs/fix-build.ja.md) |
| 手元で結果を確認するには | [オフラインの検査](#オフラインの検査) · [シミュレーションの再現方法](docs/failures.ja.md#再現方法) |

## 互換モードと修正モード

| モード | 動作 | 使い方 |
|---|---|---|
| 互換モード | 公式版と同じ。既知の不具合も再現し、実行時間だけを短くする | 既定（マクロ指定なし） |
| 修正モード | 互換モードに、規格に合わせる修正を加える | `KIRIMA_UVM_FIX_ALL`、または項目ごとの `KIRIMA_UVM_FIX_<項目>` |

互換モードでは、判定だけでなく、標準出力の全体、乱数の結果、実行順まで公式版と同じであることを確かめます。
入力だけで出力が決まる関数を速くするときは、公式版の関数と同じ出力になることをフォーマル検証で確かめます。
修正モードでは、根拠となる条項と利用者への影響を明記し、修正ごとにマクロで有効にできるようにします。
[0001](patches/0001-field-op-flags.patch) から [0117](patches/0117-event-pool-defaults.patch) と、[0128](patches/0128-sequence-library-static.patch) から [0135](patches/0135-config-field-expression.patch) は修正パッチです。
マクロがなければ公式版のコードがコンパイルされます。[モードの選び方](patches/README.ja.md)と [C0 の検査](checks/compat.ja.md)を見てください。
[0118](patches/0118-oneway-hash.patch) から [0127](patches/0127-packer-arrays.patch) は高速化パッチで、両モードで働きます。

高速化は、移植可能な SystemVerilog で改善し、複数のシミュレータで効果を確かめます。
そのうえで [kirimasim](https://github.com/kurochan001/kirimasim) と連携して、さらに短縮できる処理を調べます。
[パッカーの予備実験](docs/performance.ja.md)では、同じ32ビットの処理でも、繰り返し回数によって効果が変わりました。

## オフラインの検査

一覧と[ツール](tools)の検査には Python 3.10 以降の標準ライブラリと Git だけを使います。
リポジトリ直下で次のコマンドを実行してください。ネット接続やシミュレータは不要です。

```sh
python3 -m unittest discover -s tests
python3 tools/failure_index.py --help
```

最初のコマンドは CSV の件数、日英の作業一覧との整合、入力が変わった場合の検出と、
[変更版の準備と比較](docs/failures.ja.md#変更版との比較)に使うツールを確認します。
次のコマンドは集計に使う2つの JSON の説明を表示します。シミュレーションを再実行して
CSV を作り直す手順は[再現方法](docs/failures.ja.md#再現方法)を参照してください。

## 検証方針

修正モードでは、独立したテストスイートの期待値を規格から導き、複数のシミュレータで照合します。
互換モードでは、同じテストを公式版と互換モードで実行し、出力全体が同じであることを確かめます。
差が見つかったら、条項、テスト、ライブラリとシミュレータの版、実行条件を記録し、
実装、規格の解釈、テスト、実行環境のどこに原因があるかを調べます。

## 開発への参加

動作の違いや修正案を報告するときは[貢献ガイド](CONTRIBUTING.ja.md)を参照してください。
[セキュリティ上の問題](SECURITY.ja.md)は非公開でお知らせください。

## ライセンス

Kirima UVM は LLVM 例外付き Apache License 2.0（`Apache-2.0 WITH LLVM-exception`）を採用しています。
[LICENSE](LICENSE) が正式な許諾文です。[英語の閲覧用文面](LICENSE.md)と[非公式の日本語参照訳](LICENSE.ja.md)もあります。
「The kirima-uvm Authors」は Git 履歴に記録された貢献者を指します。

リリースで配布する変更したライブラリには、Accellera UVM のファイルが入っています。これらには公式版のライセンス（LLVM 例外なしの Apache-2.0）が適用されます。
テスト別一覧の出典と検証に使う外部資料は[第三者のライセンスと出典](THIRD_PARTY_NOTICES.ja.md)にまとめています。
