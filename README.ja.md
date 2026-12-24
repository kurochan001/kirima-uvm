# Kirima UVM

[English](README.md)

[検証図解](docs/verification-guide.ja.md) · [用語集](docs/glossary.ja.md) · [FAQ](docs/faq.ja.md) · [開発計画](docs/development-plan.ja.md) · [作業一覧](TODO.ja.md) · [公式版の分析](docs/failures.ja.md) · [パッチ](patches/README.ja.md) · [M1 FLAGS](checks/README.ja.md) · [M2 MASK](checks/mask.ja.md) · [M2 ABORT](checks/abort.ja.md) · [M2 FIFO](checks/fifo.ja.md) · [M2 MAP](checks/map.ja.md) · [M2 ENDIAN](checks/endian.ja.md) · [M3 の検査](TODO.ja.md#項目別の確認内容) · [性能評価](docs/performance.ja.md)

[![License: Apache-2.0 WITH LLVM-exception](https://img.shields.io/badge/license-Apache--2.0%20WITH%20LLVM--exception-blue)](LICENSE)

Kirima UVM は、IEEE 1800.2-2020 への準拠とシミュレーションの高速化を目指す SystemVerilog の
UVM（Universal Verification Methodology）ライブラリの独立開発プロジェクトです。
[Accellera UVM 2020.3.2](https://www.accellera.org/downloads/standards/uvm) を出発点とし、同じソースから二つのモードを作ります。
互換モードは公式版と同じ動作のまま速くする版、修正モードは規格に合わせる修正を加えた版です。

**M3 を続けています。** パッチ 0013 から 0017 は、修正モードでさらに5つのグループのテストをビルドできるようにします。規格が抽象と宣言していないクラス、`uvm_unpack_enum` の列挙型、シーケンサーのインターフェースの既定の型、ライブラリの4つのクラスの `type_id`、レジスタの予測器のバスの型です。
パッチ 0018 から 0028 は、ポリシー、コールバック、記録を直します。最初に印刷するオブジェクトの名前、プリンターの基数の設定と最大の深さ、コピーの名前、コールバックの削除、比較器のメッセージの上限、`UVM_PACK` と大きすぎるフィールドのパック、`` `uvm_record_int `` のレコーダーのメソッド、浅い再帰の方針、解放後のリンクです。
パッチ 0029 から 0055 は、中核のクラスを直します。空のキューからの取り出し、フィールド操作の状態の検査、レポートハンドラーのリセット、異議を出しているオブジェクトの一覧、ハートビート、`uvm_time` の既定の名前、パッケージのレポート関数の既定の冗長度、トランザクションのアクティブ状態、ファクトリーの名前での検索、初期化されていないストリームの警告、ポートの型の名前・接続の検査・既定の番号、リソースプールの検索と優先度、コンポーネントのストリームの解放、FIFO の peek、実数フィールドの基数、ドメインの一覧、最後の callback の後のイテレーター、親のない抽象コンポーネントの生成、`ready_to_end` の繰り返しの既定の上限、ルートのエラー検査、探すフェーズのノードでの `find`、`UVM_PHASE_UNINITIALIZED` の待ち、異議の伝播モード0での中間のオブジェクトの合計、トランザクションの開始時の記録、入れ子の passthrough initiator ソケットの後ろ向きの経路、`phase_ready_to_end` で作ったスレッドです。
パッチ 0056 から 0067 は、シーケンスとシーケンサーを直します。`start_item` と `finish_item` の引数の検査、`finish_item` が呼ぶシーケンスのメソッド、kill したシーケンスの post フック、応答キューの設定、止めたシーケンスの異議、push sequencer、候補が1つのユーザー調停、item の深さ、item の報告、kill したシーケンスの後の `try_next_item` です。
パッチ 0068 から 0079 は、レジスターモデルを直します。メモリーの位置のオフセット、フィールドとマップの名前での検索、`set_coverage` が返す値、メモリーのないマップでのアクセス権、メモリーのシーケンスの名前とウォークの除外、レジスターの item の値の添字、TLM アダプターが変換するバイト、仮想レジスターの幅と領域、受け継ぐ HDL の既定値です。
パッチ 0080 から 0088 は、レジスターモデルのフック、バックドア、予測器を直します。レジスターとフィールドのフックの順、フックが変えるアドレスマップ、メモリーと仮想フィールドの post のフックの順、メモリーのカバレッジの標本化、継承したバックドア、バックドアの読み出しの後のミラー、ユーザーバックドアの符号化、`pre_predict` が選ぶレジスターです。
0001 から 0088 までで修正モードは2,556件が一致し、公式版より242件多くなりました。互換モードのビルドは引き続き、判定、理由、出力全体が公式版と一致しました（[結果](checks/predictor-target.ja.md#全件比較)）。

**M3 を始めました。** パッチ 0009 から 0012 は、`uvm_sequence_library` と `uvm_hdl_path_concat` の規格のアクセサ、`uvm_object` の有効なポリシーのスタック、規格の6つの宣言を加えます。
0001 から 0012 までで修正モードは2,397件が一致し、公式版より83件多くなりました。互換モードのビルドは引き続き、判定、理由、出力全体が公式版と一致しました（[結果](checks/decls.ja.md#全件比較)）。
kirimasim はシーケンスライブラリの2つの構文に対応していないので、その14件は Verilator で確かめました（[SEQ-API](checks/seq-api.ja.md)）。

**M2 を終えました。** [パッチ 0008](checks/endian.ja.md) はビッグエンディアンのバスのデータを値の順のまま渡し、修正モードでさらに17件が期待値と一致しました。
0001 から 0008 までで修正モードは2,370件が一致し、公式版より56件多くなりました。互換モードのビルドは引き続き、判定、理由、出力全体が公式版と一致しました（[結果](checks/endian.ja.md#全件比較)）。

**M2 の FIFO、MAP、EXCLUDE、VIRTUAL を修正しました。** 修正モードでは、パッチ 0004 から 0007 でさらに36件が期待値と一致しました。0001 から 0007 までの互換モードのビルドは、全件で判定、理由、出力全体が引き続き公式版と一致しました（[結果](checks/map.ja.md#全件比較)）。
[0004](checks/fifo.ja.md) は `uvm_reg_fifo` を `new` の直後から使えるようにし、[0005](checks/virtual.ja.md) は `uvm_reg_mem_built_in_seq` を抽象クラスにします。[0006](checks/exclude.ja.md) は複合アクセスシーケンスでブロックの除外を守り、[0007](checks/map.ja.md) は入れ子のマップの実効バス幅とアドレス変換を修正します。

**C0 を終え、M2 の ABORT を修正しました。** 互換モードのビルドは、全件で判定、理由、標準出力の全体が公式版と一致しました（[C0 の検査](checks/compat.ja.md)）。
[パッチ 0003](patches/0003-run-test-abort-order.patch) は、run_test コールバックの `pre_abort` を、F.7.3.2 の順序どおりコンポーネントのフックの後に呼びます（[検査](checks/abort.ja.md)）。

**M2 の MASK を修正しました。** [パッチ 0002](patches/README.ja.md) で、上位バイトを書いたときに下位バイトが消える問題を修正しました。
[Linux での全件比較](checks/mask.ja.md)では [M1](checks/README.ja.md) から1件が改善し、他の2,828件は判定と記録された理由が同じでした。
累計で一致2,281件、不一致378件、未対応170件です。[過去の基準値](docs/failures.ja.md)とはシミュレータのビルドが異なります。
リリースと規格準拠の評価はこれからです。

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
| 手元で結果を確認するには | [オフラインの検査](#オフラインの検査) · [シミュレーションの再現方法](docs/failures.ja.md#再現方法) |

## 開発の動機

[kirimasim-uvm-tests](https://github.com/kurochan001/kirimasim-uvm-tests) で
規格の条文を一つずつテストにしていくうちに、いくつもの疑問が生まれました。
たとえば、二つの操作を同時に指定したとき、組み合わせによってエラーが出たり出なかったりするのはなぜか。
パッカーの最小容量には、内部の管理情報も含まれるのか。

こうした疑問を一つずつ確かめながら、Accellera 公式版をベースに、より規格に忠実な
UVM ライブラリを作りたい。そんな思いから Kirima UVM を始めました。
規格の要求が明確な箇所は小さな単位で修正し、公式版と変更版に同じテストを走らせて効果を確かめます。
複数の読み方ができる箇所は、それぞれの根拠と利用者への影響を残します。

## 互換モードと修正モード

| モード | 動作 | 使い方 |
|---|---|---|
| 互換モード | 公式版と同じ。既知の不具合も再現し、実行時間だけを短くする | 既定（マクロ指定なし） |
| 修正モード | 互換モードに、規格に合わせる修正を加える | `KIRIMA_UVM_FIX_ALL`、または項目ごとの `KIRIMA_UVM_FIX_<項目>` |

互換モードでは、判定だけでなく、標準出力の全体、乱数の結果、実行順まで公式版と同じであることを確かめます。
入力だけで出力が決まる関数を速くするときは、公式版の関数と同じ出力になることをフォーマル検証で確かめます。
修正モードでは、根拠となる条項と利用者への影響を明記し、修正ごとにマクロで有効にできるようにします。
[0001](patches/0001-field-op-flags.patch) から [0088](patches/0088-predictor-target.patch) は修正パッチです。
マクロがなければ公式版のコードがコンパイルされます。[モードの選び方](patches/README.ja.md)と [C0 の検査](checks/compat.ja.md)を見てください。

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

Accellera のライブラリは別途取得し、同ライブラリのライセンスに従います。
テスト別一覧の出典と検証に使う外部資料は[第三者のライセンスと出典](THIRD_PARTY_NOTICES.ja.md)にまとめています。
