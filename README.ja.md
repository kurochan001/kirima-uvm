# Kirima UVM

[English](README.md)

[![License: Apache-2.0 WITH LLVM-exception](https://img.shields.io/badge/license-Apache--2.0%20WITH%20LLVM--exception-blue)](LICENSE)

Kirima UVM は、IEEE 1800.2-2020 への準拠とシミュレーションの高速化を目指す SystemVerilog の
UVM（Universal Verification Methodology）ライブラリの独立開発プロジェクトです。
[Accellera UVM 2020.3.2](https://www.accellera.org/downloads/standards/uvm) を出発点とします。

**現在は計画段階です。** このリポジトリには、開発計画、公式版の測定結果の分析、性能の予備実験、
テスト別一覧を作る Python ツールがあります。Kirima UVM の実装・リリースと準拠の評価はこれからです。

## 開発の動機

[kirimasim-uvm-tests](https://github.com/kurochan001/kirimasim-uvm-tests) で
規格の条文を一つずつテストにしていくうちに、いくつもの疑問が生まれました。
たとえば、二つの操作を同時に指定したとき、組み合わせによってエラーが出たり出なかったりするのはなぜか。
パッカーの最小容量には、内部の管理情報も含まれるのか。

こうした疑問を一つずつ確かめながら、Accellera 公式版をベースに、より規格に忠実な
UVM ライブラリを作りたい。そんな思いから Kirima UVM を始めました。
規格の要求が明確な箇所は小さな単位で修正し、公式版と変更版に同じテストを走らせて効果を確かめます。
複数の読み方ができる箇所は、それぞれの根拠と利用者への影響を残します。

## 互換性と高速化

既存のテストベンチをそのまま使えることを重視します。規格に合わせるために動作が変わる場合は、
根拠となる条項と利用者への影響を明記します。高速化では、実際の負荷を測って時間のかかる処理を特定し、
公開 API と実行結果を保ちながら内部実装を一つずつ置き換えます。

まず、移植可能な SystemVerilog で改善し、複数のシミュレータで効果を確かめます。
そのうえで [kirimasim](https://github.com/kurochan001/kirimasim) と連携して、さらに短縮できる処理を調べます。
[パッカーの予備実験](docs/performance.ja.md)では、同じ32ビットの処理でも、繰り返し回数によって効果が変わりました。

## 測定結果の見方

- [開発計画](docs/development-plan.ja.md) で、公式版との比較方法と各段階の完了条件を確認できます。
- [作業一覧](TODO.ja.md) に、最初の変更と優先順位、確認すべき対照例をまとめました。
- [Fail 分析](docs/failures.ja.md) と [381件のテスト別一覧](docs/failures.csv) から、調査対象と根拠をたどれます。

最初の例は一覧の `FLAGS` です。5.7.2.2 のテストで、PACK と UNPACK を同時に指定すると
期待したエラーが出ず、COPY と COMPARE の組み合わせではエラーが出ました。
一覧の381件はテストの期待値との差を記録したもので、原因は調査中です。

一覧と集計ツールの検査には Python 3.10 以降の標準ライブラリだけを使います。
リポジトリ直下で次のコマンドを実行してください。ネット接続やシミュレータは不要です。

```sh
python3 -m unittest discover -s tests
python3 tools/failure_index.py --help
```

シミュレーションを再実行して CSV を作り直す手順は、[再現方法](docs/failures.ja.md#再現方法)を参照してください。

## 検証方針

独立したテストスイートの期待値は規格から導き、複数のシミュレータで照合します。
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
