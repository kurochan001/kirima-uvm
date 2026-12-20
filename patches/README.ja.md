# Kirima UVM のパッチ

[English](README.md) · [開発計画](../docs/development-plan.ja.md) · [第三者のライセンスと出典](../THIRD_PARTY_NOTICES.ja.md)

[Accellera UVM 2020.3.2](https://www.accellera.org/downloads/standards/uvm) に適用するパッチの置き場所です。
**まだパッチはありません。** 最初のパッチは [M1](../docs/development-plan.ja.md#m1-で何を確かめるか) で追加します。

## ライセンス

| 対象 | ライセンス |
|---|---|
| 公式版に由来する行（削除行と前後の文脈を含む） | `Apache-2.0`。LLVM 例外は適用しません |
| Kirima UVM が追加した行 | [本プロジェクトのライセンス](../LICENSE)（`Apache-2.0 WITH LLVM-exception`） |

最初のパッチと一緒に、公式アーカイブの `LICENSE.txt` と `NOTICE.txt` を変更せずにこのディレクトリへ加えます。

## パッチの書き方

- 変更ごとに1ファイルとし、適用順に `0001-<概要>.patch` のように番号を付けます。動作修正と高速化は分けます。
- 差分の前に、条項、テスト ID、互換性への影響、対応する上流の報告、取り外せる条件、上の表のライセンスを書きます。
- 変更する公式版のファイルの著作権表示とライセンス表示を残し、その直後に、Kirima UVM が変更したことと年、概要を示すコメントを加えます。
