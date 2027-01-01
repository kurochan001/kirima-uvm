# Claude Code への引き継ぎ — kirima-uvm

2027年1月1日 · [Issue #2](https://github.com/kurochan001/kirima-uvm/issues/2) · [Issue #3](https://github.com/kurochan001/kirima-uvm/issues/3) · [検証記録](checks/n5.ja.md) · [再現コマンド](checks/n5.md#reproduction)

## ここから再開

**両 Issue の修正とローカル検証は完了し、[コミット `7fbe950`](https://github.com/kurochan001/kirima-uvm/commit/7fbe950cee3cd540babb88d8bf55af1569995469) にまとめました。**
変更前の基準は `48d262f` です。引き継ぎ時点で Issue へのコメントやクローズは行っていません。

1. [AGENTS.md](AGENTS.md)、[AI_POLICY.md](AI_POLICY.md)、[承認済みツールと用途](docs/OPEN_SOURCE_TOOLS.ja.md) を確認してください。
2. リポジトリ直下で以下を実行し、修正コミットの差分と検証結果を確認してください。変更済み14ファイル、新規5ファイルです。

```sh
rtk proxy git status --short --branch
rtk proxy git show --stat 7fbe950
rtk proxy git diff 48d262f 7fbe950 -- patches/
rtk proxy git diff --check 48d262f 7fbe950
rtk proxy python3 -m unittest discover -s tests
```

## 変更内容とレビューの要点

| 対象 | 変更内容 |
|---|---|
| #2・#3 [0075](patches/0075-tlm-bus2reg-bytes.patch) | TLM アダプターで `(GP).m_length` などを `GP.m_length` に変更。呼び出し側はすべて `gp`。Xezim のアダプター8件とレジスター移動・予測1件が回復。 |
| #2 [0077](patches/0077-vreg-region.patch) | `REGION.XvregX` を直接参照し、`this.region` を渡しても代入左辺が有効になるよう変更。null 判定と右辺の括弧は維持。旧0077と旧0075はそれぞれ単独でも読み込みに失敗した。 |
| #3 [0129](patches/0129-sequence-library-index.patch) | 符号なしの `select_randc` に `<= sequences.size()-1` を使い、派生クラスの `inside {0,2}` と組み合わせても巡回を保つ。制約は有効なまま。互換モードは元の式を維持。 |
| [0130](patches/0130-sequence-library-no-sequencer.patch) | 0129 と同じファイルに適用するため、前後の Git オブジェクト ID と差分の文脈を更新。0130 の動作変更はない。 |

新規ファイルは [レジスターの最小例](checks/ral_handle_selects.sv)、[巡回選択の最小例](checks/randc_subset.sv)、[#3 の対象一覧](checks/n5-xezim.txt)、[日本語の検証記録](checks/n5.ja.md)、[英語の検証記録](checks/n5.md) です。
既存の関連チェック3組、開発計画、TODO も英日両方で更新しました。スイートの期待値は変更していません。

## 検証済みの範囲

macOS arm64、Accellera UVM 2020.3.2、[スイート `2bcfdebf`](https://github.com/kurochan001/kirimasim-uvm-tests/tree/2bcfdebf84a8f8a8ab89328f9851b5f6dfb84c6b)、シード1と73、DPI 無効。両 Issue の実行上限は1件900秒です。Issue 報告時の OS は Ubuntu 24.04 です。

| 検証 | 結果 |
|---|---|
| iverilog-uvm `d199cc16`、全修正 | 両シードとも2,829件中2,576件一致、192件不一致、61件は DPI が必要。#2 の読み込みエラーは0件。 |
| Xezim 0.11.8 `51ef8736`、配布版 v2020.3.2-1 と今回の全修正を比較 | 両シードとも #3 の10件すべてが不一致から一致へ。対象を含む194件で一致が168件から178件に増加。残る12件は不一致、4件は DPI が必要。ほかの判定変更はなし。 |
| Verilator 5.054 と kirimasim 0.7.0 | Verilator の JSON で巡回選択3件が一致。kirimasim は変更前後とも17件中16件一致、1件は連想配列の初期化構文が未対応。 |
| 互換性とオフライン検査 | 互換モードのプリプロセス結果は DPI 設定5通りですべて字句一致。メッセージ行番号のずれなし。全135パッチの逆適用で公式版のダイジェストに復帰。単体テスト72件と `git diff --check` が成功。 |

## 保存済みの結果を確認する

同じマシンでは以下で集計を再確認できます。`out/` は Git 管理外です。別の環境では[再現コマンド](checks/n5.md#reproduction)を使ってください。

```sh
N5="$PWD/out/n5-nzSqp0vj"
SUITE="$N5/suite"
IVERILOG="$N5/iv/bin/iverilog"
XEZIM="$N5/xe/xezim"
rtk proxy python3 "$N5/analyze.py"
```

- `$SUITE/out/iv-final.json` が両シードを統合した最終結果です。`iv-after-*.log` は 0129 の変更前に中断した途中経過です。
- `$SUITE/out/xerelated-{release,final}-{1,73}.json` が194件の比較元です。`$N5/related.txt` に対象を保存しました。
- 全修正の `content_sha256` は `ac13d682faf05d513be7b908df38bebe2390bf9adb0485c52283c825d4d43380` です。パッチを編集した場合は新しい名前でビルドし、結果を区別してください。

## 残る確認事項

- iverilog-uvm の不一致192件には、両シードで時間切れになった `u18/test_coverage_sample_values_recurses_only_through_the_selected_subtree` が含まれます。公式版を同じ環境で全件実行していないため、公式版に対する後退の有無は未確認です。
- Xezim で追加確認したマスクとデータ長の3件は、公式版を含む全ビルドで `ADDRESS` の重複宣言により実行前に停止しました。#3 の対象10件には含まれません。
- [開発計画 N5](docs/development-plan.ja.md#n5-ほかのオープンソースのシミュレータで動かす) では、両シミュレータでの公式版・互換モード・修正モードの全件比較と、互換モードの出力全体の比較が残っています。
- 今回ユーザーが了承した iverilog-uvm と Xezim の用途は、両 Issue の再現・検証での実行結果の比較です。シミュレータのソース調査は対象外です。商用 EDA は使用しないでください。
- 追加の変更をコミットする際は [AI_POLICY.md](AI_POLICY.md) に従い、実際に使用したツールとモデルを `Assisted-by` トレーラーに記録してください。検証ログやビルド成果物は `out/` に残してください。
