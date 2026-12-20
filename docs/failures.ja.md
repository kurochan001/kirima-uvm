# 公式版の Fail 分析　2026年12月20日

[English](failures.md) · [開発計画](development-plan.ja.md) · [作業一覧](../TODO.ja.md) · [381件の CSV](failures.csv)

このページは当初の公式版の測定記録です。パッチ 0001 の結果は [M1 の全件比較](../checks/README.ja.md#全件比較)にあります。

## どの差から調べるか

Accellera UVM 2020.3.2 を kirimasim で測った結果は、**全2,829件のうち一致2,314件、Fail 381件、未対応134件**でした。
Kirima UVM の変更前に使う比較基準です。一致には、不正な設計を期待した理由で拒否したテストも含みます。

![上段は全2,829件の判定、下段は Fail 381件だけを対象とした仮分類。実装差候補314件、規格の解釈67件。](diagrams/baseline.ja.svg)

上段は全テストに対する割合、下段は Fail のみを対象とした内訳です。
未対応134件は別に追跡します。たとえば DPI の機能が足りずに実行できなかったテストについては、公式版の動作を判断できません。

最初は [`FLAGS` のビット配置](development-plan.ja.md#m1-で何を確かめるか)から調べます。同じ API に二つのフラグを渡すテストのうち、一方だけが失敗します。
続いて、書き込み成功に見えて別のバイトまで変わる `MASK` を優先します。
件数の多いグループでは、`MAP`、`SEQ-API`、`HDL-API`、`FIFO` の4項目に56件が集まります。
API の違いで止まる場合は、ビルドが通った段階でもう一度実行結果を調べます。

### 実際に観測した症状と原因の候補

| [原因台帳](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/coverage/known_causes.json)の分類 | 出力差（終了0） | 出力差（終了2） | 不正な設計を受理 | 合計 | 同じ説明の組数 |
|---|---:|---:|---:|---:|---:|
| 公式版の実装差候補 `library` | 226 | 87 | 1 | 314 | 161 |
| 規格の解釈 `interpretation` | 52 | 15 | 0 | 67 | 46 |
| 合計 | 278 | 102 | 1 | 381 | 207 |

全 Fail についてテスト ID と `inputs_sha256` が一致しました。台帳のレビュー状態は全件 `ai` です。
分類と日英両方の説明が同じものをまとめると207組です。1つの変更で複数の組に影響する場合も、同じ組に異なる原因が隠れる場合もあります。
**381件や207組から確定した不具合数は分かりません。**

- 台帳の `kind` は主に Verilator 5.054 での分類です。今回の終了2の102件には、台帳上の `build` 76件と `runtime` 26件が含まれます。たとえば `FIFO` は実行中の null 参照です。
- 解釈67件の内訳は、複数の読み方がある56件（`PACK` 3件を含む）、テストが印刷どおりに読んだ10件、ライブラリが印刷どおりに読んだ1件です。根拠は[既知差分の解説](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/docs/known-differences.ja.md)を参照してください。
- 未対応134件のうち、61件はランナーに DPI バックエンドがなく実行されません。残る73件は連想配列など42件、`pre_randomize` 28件、プロパティの参照渡し2件、64ビット超の乱数変数1件です。CSV にはDPI 無効で実行して Fail した `DPI` 担当の3件が別にあります。
- [12月19日の Nightly](https://github.com/kurochan001/kirimasim-uvm-tests/actions/runs/50532782627)で内部エラーとなった344件は、[kirimasim #330](https://github.com/kurochan001/kirimasim/issues/330) の修正を含む版で288件が一致し、56件は以前の差が再び観測できました。終了3は0件です。OS とビルドも異なるため、他の変化は別に扱います。

## 代表8件の再実行

公式版で既定シード、1、73を別々に実行しました。各回とも一致1件、Fail 7件です。
8件すべてで入力の指紋、判定、ランナーが記録した最初の差が元の全件測定と同じでした。

| テスト | 追試で確認したこと | 調査の焦点 |
|---|---|---|
| [FLAGS](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests/u05/test_field_op_rejects_combined_pack_unpack_flags.sv) | PACK と UNPACK の同時指定でエラー数が増えない | 5.7.2.2 の判定が最下位ビットに依存している可能性 |
| [COPY + COMPARE](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests/u05/test_field_op_rejects_combined_copy_compare_flags.sv) | こちらの同時指定はエラーを検出し一致 | 最下位ビットが立つ対照例。変更後も維持する |
| [MASK](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests/u18/test_rtl_field_frontdoor_write_preserves_unmodeled_byte.sv) | 上位バイトのみの書き込みでマスクは期待値 `10` に対して `11` | [#43](https://github.com/accellera-official/uvm-core/issues/43) の読み戻しは期待 `0x435D`、実測 `0x4300`。データが偶然同じでも余分な有効信号を検出する |
| [ABORT](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests/uF/test_run_test_pre_abort_callbacks_follow_component_cleanup_and_precede_final_aborted_state.sv) | 終了処理の順序を含む出力が異なる | [#42](https://github.com/accellera-official/uvm-core/issues/42) の親の集計前にコールバックが走る経路を調べる |
| [PACK](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests/uB/test_packer_byte_snapshot_preserves_payload_at_minimum_capacity.sv) | バイト配列経由で4,089バイト目から差が出る | [#44](https://github.com/accellera-official/uvm-core/issues/44) の最小容量に管理用64ビットを含めるか。4,088、4,089、4,096バイトを比較する |
| [VIRTUAL](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests/uE/test_builtin_dispatcher_virtual_class_rejects_direct_construction.sv) | 直接生成を受理する | E.8.1 の virtual 指定と意図したコンパイル診断を照合する |
| [MAP](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests/u18/test_map_direct_translation_big_fifo_empty_107.sv) | アドレスは2要素だが有効バイト数が期待4に対し0 | 戻り値、配列、入れ子での停止を分ける |
| [FIFO](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests/u18/test_register_fifo_auto_predicted_frontdoor_write_and_read_use_the_original_dut_queue.sv) | null ハンドルを参照して終了2 | 生成直後のフィールド初期化と明示的な `build()` の効果を分ける |

[#42～44 の既存の調査](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/docs/uvm-findings.ja.md)に最小例と版間比較があります。
`PACK` で容量を4,104バイトに増やす実験は、管理領域の影響を調べる対照です。B.6.3 の要求の判断は保留します。

### 大きなグループで確認すること

- **MAP** は先頭条項が18.2.4.16の17件です。直接変換16件のうち、子マップを通る4件で null 参照が生じます。17件目はワード単位の変換です。第2条項にだけ同条項がある1件は `RAL` に入れました。
- **FIFO** の12件は18.8.3.1の生成直後に関するものです。別に `build()` を呼ぶ対照12件では7件が一致し、4件で予測・更新の差（`RAL`）、1件でミラー検査の解釈差（`READ`）が残ります。初期化の変更後も再測定します。
- **SEQ-API と HDL-API** の計27件は台帳上すべて `build` です。14.4.4 の選択・回数制御と17.2.3.3 のスライス操作を別々に扱います。既存の呼び出し方も検査します。

## CSV の読み方

[テスト別一覧](failures.csv) を `task` が `FLAGS` の行に絞ると、1件だけ残ります。
この行から[対象テスト](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests/u05/test_field_op_rejects_combined_pack_unpack_flags.sv)と
[次の確認手順](development-plan.ja.md#m1-で何を確かめるか)をたどれます。

| 確認すること | CSV の列 | `FLAGS` の行から読めること |
|---|---|---|
| 調査の単位 | `task`、`group` | [作業一覧](../TODO.ja.md)の `FLAGS` に属し、説明の組は `L070` |
| 同じ入力か | `test`、`inputs_sha256` | テスト ID と、`ccf5720e` で始まる入力ハッシュの全文を照合 |
| 実際に起きたこと | `symptom` | `output` は終了コード0で出力が期待値と異なったことを示す |
| 台帳上の分類 | `cause`、`ledger_kind`、`basis` | `library` は実装差候補、`runtime` は実行時の差。解釈の根拠欄は空欄 |
| 調べる場所 | `clauses`、`source_files` | 5.7.2.2 と公式版の `src/base/uvm_field_op.svh` |
| 確認状況 | `review` | `ai` のため、人による確認が残っている |

`group` の L は実装、I は解釈です。番号は分類ごとに件数の多い順、同数なら先頭のテスト ID 順で、
この測定内だけで使います。テスト本体は[固定版の tests](https://github.com/kurochan001/kirimasim-uvm-tests/tree/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests) 内の `<test>.sv` です。

`cause`、`ledger_kind`、`basis`、`review` は台帳から、`symptom` は実行結果から取ります。
`clauses` と `source_files` は台帳が挙げる条項と公式版のファイルです。空欄は該当する記載がないことを示します。
調査項目は解釈、既知の公表差異、DPI 条件、先頭条項、ビルド、残る機能分野の順で割り当てています。

## 再現方法

[スイートの固定版](https://github.com/kurochan001/kirimasim-uvm-tests/tree/c033dfd97fdb4ce859d51c1c594e62e55d55aff4)で、[UVM の固定情報](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/third_party/uvm.lock)と
[kirimasim 0.7.0 の検証版](https://github.com/kurochan001/kirimasim/commit/1e4bf8f73a0c08eca301e146588d5ddc4b082501)を使います。測定環境は macOS arm64、AppleClang 21.0.0.21000401、`UVM_NO_DPI`、既定シード、制限900秒です。
Python 3.10 以降を使います。[測定時の版のビルド手順](https://github.com/kurochan001/kirimasim/blob/1e4bf8f73a0c08eca301e146588d5ddc4b082501/README.ja.md#ビルド)に従い、
`KIRIMASIM` に実行ファイルの絶対パスを設定してください。

Kirima UVM 直下から始めます。手元のスイートの作業状態を保つため、`out/` に別のコピーを取得します。

```sh
KIRIMA_UVM="$PWD"
SUITE="$KIRIMA_UVM/out/kirimasim-uvm-tests"
git clone --no-checkout https://github.com/kurochan001/kirimasim-uvm-tests.git "$SUITE"
git -C "$SUITE" checkout --detach c033dfd97fdb4ce859d51c1c594e62e55d55aff4
cd "$SUITE"
python3 tools/fetch_uvm.py
python3 tools/fetch_uvm.py --check
python3 tools/known_causes.py check
```

一覧を再生成するには全件を実行します。今回の測定条件では終了コード 1 が想定されます。

```sh
mkdir -p out
python3 tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 \
  --json out/baseline.json
```

代表8件だけを再実行するコマンドも示します。シード指定時には `--seed 1` または `--seed 73` を加え、JSON 名も変えます。

```sh
python3 tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 \
  --json out/sample-default.json \
  tests/u05/test_field_op_rejects_combined_pack_unpack_flags.sv \
  tests/u05/test_field_op_rejects_combined_copy_compare_flags.sv \
  tests/u18/test_rtl_field_frontdoor_write_preserves_unmodeled_byte.sv \
  tests/uF/test_run_test_pre_abort_callbacks_follow_component_cleanup_and_precede_final_aborted_state.sv \
  tests/uB/test_packer_byte_snapshot_preserves_payload_at_minimum_capacity.sv \
  tests/uE/test_builtin_dispatcher_virtual_class_rejects_direct_construction.sv \
  tests/u18/test_map_direct_translation_big_fifo_empty_107.sv \
  tests/u18/test_register_fifo_auto_predicted_frontdoor_write_and_read_use_the_original_dut_queue.sv
```

ランナーの終了1は Fail または未対応ありを示します。終了2は実行設定などを調べてから再測定します。
同じシェルで Kirima UVM 直下に戻り、全件の JSON から一覧を作ります。

```sh
cd "$KIRIMA_UVM"
mkdir -p out
python3 tools/failure_index.py "$SUITE/out/baseline.json" \
  "$SUITE/coverage/known_causes.json" > out/rebuilt.csv
diff -u docs/failures.csv out/rebuilt.csv
```

[集計スクリプト](../tools/failure_index.py)は未登録の Fail や入力の指紋が異なる Fail を検出すると停止します。
差が出た場合は環境、テストの総数、シード、変更された ID を先に確認します。この CSV は Fail だけを含み、全件の一致は元の JSON 同士で比較します。

### 変更版との比較

公式版の結果 `out/baseline.json` と同じシェルで続けます。[`prepare_build.py`](../tools/prepare_build.py) は公式版のコピーに
パッチを順に適用し、スイートの `out/` に B 用の lock を書き出します。パッチを指定しなければ、公式版と同じ内容の B ができます。
例の `b0` は版名に付ける名前です。パッチを適用するときは別の名前を付け、その後ろにパッチのファイルを並べます。

```sh
python3 tools/prepare_build.py "$SUITE" b0
cd "$SUITE"
python3 tools/fetch_uvm.py --lock out/2020.3.2-b0.lock --check
python3 tools/run_with_uvm.py --lock out/2020.3.2-b0.lock \
  tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 \
  --json out/b0.json
cd "$KIRIMA_UVM"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/baseline.json" "$SUITE/out/b0.json"
```

[`compare_runs.py`](../tools/compare_runs.py) は、条件不一致や比較に必要な指紋の欠落、空の結果、不正な判定を検出すると終了コード2で止まります。
`--expect-count 2829` は両方から同じテストが抜けた場合にも件数不足を検出します。
`--identical` は判定か理由に差があれば1を返します。ライブラリの内容が違っても判定と理由は一致し得るため、
M0 では両方の `configuration.uvm_content_sha256` が下表の公式版と一致し、版名が別であることも確認します。

通常の比較では、一致の喪失、新たな異常終了、期待した診断と合わない新たな拒否・メッセージを検出すると1を返します。
Fail のまま理由だけが変わった場合など、報告だけにとどめる変化もあります。
M1 では、パッチ適用後の結果を `out/b1.json` に保存したら、次の条件で比較します。

```sh
python3 tools/compare_runs.py --expect-count 2829 \
  --expect-fix u05/test_field_op_rejects_combined_pack_unpack_flags \
  "$SUITE/out/baseline.json" "$SUITE/out/b1.json"
```

指定したテストだけが Fail から一致に変わり、他の判定と記録された理由が全て同じなら0を返します。
改善がない場合や他の変化があれば1、指定した ID がなければ2を返します。
複数の改善を予定する場合は `--expect-fix` を繰り返します。
ランナーが記録するのは最初の差です。エラー数や再利用は[別の検査](../checks/README.ja.md)で確認します。

### 測定記録の照合用ハッシュ

元の `all.json` は3回に分けて測った結果をローカルで統合したファイルです。生ログとともにこのリポジトリには収録していません。
再実行では生成時刻などでファイルのハッシュが変わります。

| 対象 | SHA-256 |
|---|---|
| UVM `content_sha256` | `ffba52873952b4a6ecff5518d6cc1b84168d9f5b1ad3838c180dbc80ac1fc8ec` |
| kirimasim | `fccb8b976224770eab072f1acf6e9eeb7f8c08e11f9662de204b5672c54b7db9` |
| `runner_sha256` | `900dd01af6155ba2091af84c714c8910817d98cb62891cc2d951b8a6ce047e54` |
| `coverage/known_causes.json` | `d39d709e0e9356e37cc18bfb8f72907956bb299c9e1cefd241be8b2a7c905b89` |
| `all.json` | `4ca6be222c364720759d3126a132ac2607f617f5bd1d64f452aa22ada15f1283` |
