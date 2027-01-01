# kirima-uvm が認めているオープンソースツールと用途

[English](OPEN_SOURCE_TOOLS.md) · [README](../README.ja.md) · [AI 開発方針](../AI_POLICY.ja.md)

互換モードは指定の Accellera リリースと照合します。修正モードは意図した変更の根拠を規格に沿って説明し、結果を分けて記録します。

表では最低要件（≥）、固定版、動作確認例を区別します。ツールは記載した用途に限って使います。

| ツール | 認められている用途 | 利用条件と制限 | 根拠 |
| --- | --- | --- | --- |
| Accellera UVM | 互換性と性能の比較基準に使います。 | リリースと原著者表示を残します。修正の規格適合性は IEEE 1800.2 に照らして判断します。 | [互換性の検証](compatible-build.ja.md) · [AI 開発方針](../AI_POLICY.ja.md) |
| kirimasim、Verilator | ライブラリを切り替えて同じテストベンチを実行し、負荷を測定します。 | 比較する組ごとにシミュレータと入力をそろえ、`KIRIMA_UVM_FIX_ALL` の有無を記録します。 | [互換性の検証](compatible-build.ja.md) · [README](../README.ja.md) |
| kirimasim-uvm-tests | 適合性を調べ、モード間の退行を確認します。 | 未対応と不一致を分け、試験群が定めた期待値を維持します。 | [README](../README.ja.md) |
| Python ≥ 3.12、unittest | プロジェクトの検査を実行します。 | CI の検査範囲とシミュレータでの実行範囲を分けて報告します。 | [check.yml](../.github/workflows/check.yml) |

## 一覧にない用途とソースコードの扱い

一覧にないツールや用途は、名前、版、目的、根拠にしたい情報を添えて事前に[保守者に確認](https://github.com/kurochan001/kirima-uvm/issues/new/choose)してください。CI で使用した実績だけで、出力を期待値の根拠にはできません。

ツールの実行許可はソースの閲覧や移植の許可を含みません。実装担当には GPL・LGPL のソースを渡しません。[商用 EDA ツールの制限と承認手順](../AI_POLICY.ja.md)に従ってください。
