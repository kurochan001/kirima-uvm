# 第三者のライセンスと出典

[English](THIRD_PARTY_NOTICES.md) · [README](README.ja.md) · [本プロジェクトのライセンス](LICENSE)

## このリポジトリに含めたもの

- [`docs/failures.csv`](docs/failures.csv) は、kirimasim での測定結果に
  [kirimasim-uvm-tests の原因台帳](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/coverage/known_causes.json)
  （[Apache-2.0 WITH LLVM-exception](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/LICENSE)）の
  テスト ID、入力の指紋、分類、参照先を組み合わせたものです。
  [`failure_index.py`](tools/failure_index.py) で Fail を抽出し、分類と説明が同じものをまとめて調査項目を割り当てました。
  入力の識別には[測定記録の照合用ハッシュ](docs/failures.ja.md#測定記録の照合用ハッシュ)を使えます。
- [LICENSE](LICENSE)、[英語の閲覧用文面](LICENSE.md)、[日本語参照訳](LICENSE.ja.md) は、
  [kirimasim](https://github.com/kurochan001/kirimasim/tree/1e4bf8f73a0c08eca301e146588d5ddc4b082501) から変更せずに収録しました。

[`patches/`](patches/README.ja.md) と[対照パッチ](checks/controls)に含まれる公式版に由来する行には LLVM 例外なしの `Apache-2.0` を適用します。公式版の [LICENSE.txt](patches/LICENSE.txt) と [NOTICE.txt](patches/NOTICE.txt) を同梱しています。

## リリースに含まれるもの

[変更したライブラリの配布物](release/README.ja.md)には、Accellera UVM 2020.3.2 の `src/`、`compat/`、`LICENSE.txt`、`NOTICE.txt`、`DEVIATIONS.md`、README が入っています。
これらには、変更したものを含めて、LLVM 例外なしの `Apache-2.0` を適用します。変更したファイルには注記があります。
`src/kirima/` のファイルは独自のもので、[本プロジェクトのライセンス](LICENSE)を適用します。

## 別途取得するもの

[テストスイート](https://github.com/kurochan001/kirimasim-uvm-tests/tree/c033dfd97fdb4ce859d51c1c594e62e55d55aff4) は
[版とハッシュの固定情報](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/third_party/uvm.lock) に従って
[Accellera UVM 2020.3.2](https://www.accellera.org/downloads/standards/uvm) を取得します。
公式アーカイブには Apache-2.0 の許諾文（`LICENSE.txt`）と `NOTICE.txt` が付属します。
本プロジェクトの LLVM 例外は公式アーカイブには適用しません。

公式アーカイブ、シミュレータ、テストスイート、IEEE 1800.2-2020 の規格本文、生ログはこのリポジトリに含めていません。
記載した条項番号は同規格の 2020 年版を参照しています。
