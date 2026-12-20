# Kirima UVM のパッチ

[English](README.md) · [開発計画](../docs/development-plan.ja.md) · [第三者のライセンスと出典](../THIRD_PARTY_NOTICES.ja.md)

[Accellera UVM 2020.3.2](https://www.accellera.org/downloads/standards/uvm) に適用するパッチの置き場所です。
[0001](0001-field-op-flags.patch) は `uvm_field_op::set` で COPY を含まない複数操作の見逃しを修正します。[検査手順と結果](../checks/README.ja.md)

[0002](0002-field-write-mask.patch) は 0001 の後に適用します。個別フィールド書き込みのバイトイネーブルと書き込みデータの位置を修正します。[検査手順と結果](../checks/mask.ja.md)

## ライセンス

| 対象 | ライセンス |
|---|---|
| 公式版に由来する行（削除行と前後の文脈を含む） | `Apache-2.0`。LLVM 例外は適用しません |
| Kirima UVM が追加した行 | [本プロジェクトのライセンス](../LICENSE)（`Apache-2.0 WITH LLVM-exception`） |

[LICENSE.txt](LICENSE.txt) と [NOTICE.txt](NOTICE.txt) は公式アーカイブから変更せずに収録しています。

## パッチの書き方

- 変更ごとに1ファイルとし、適用順に `0001-<概要>.patch` のように番号を付けます。動作修正と高速化は分けます。
- 差分の前に、条項、テスト ID、互換性への影響、対応する上流の報告、取り外せる条件、上の表のライセンスを書きます。
- 変更する公式版のファイルの著作権表示とライセンス表示を残し、その直後に、Kirima UVM が変更したことと年、概要を示すコメントを加えます。
