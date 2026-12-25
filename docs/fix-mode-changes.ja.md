# 修正モードで変わること

[English](fix-mode-changes.md) · [README](../README.ja.md) · [はじめて使う](getting-started.ja.md) · [修正モードの評価](fix-build.ja.md) · [パッチ](../patches/README.ja.md)

修正モードは、IEEE 1800.2-2020 に合わせる125件の修正を加えます。
このページでは、既存のテストベンチで気付きやすいものと、[すべての修正のマクロ](#マクロの一覧)をまとめます。
マクロを定義しなければ、どの修正も働きません。

![テストベンチの部分ごとの修正の件数。中核のクラス53、レジスタモデル43、シーケンスとシーケンサ22、マクロ7、TLM 6、パターンの照合2、定義済みの部品1。](diagrams/fix-areas.ja.svg)

修正モードでテストベンチの動作が変わったら、下の表から状況を探し、[この手順](getting-started.ja.md#5-修正モードで新しいエラーが出たら)で原因を確かめてください。
最後の列の番号から、条項、テスト、制限を書いたページに進めます。

表の項目は、各パッチに書いた影響を読んで選びました。実際のテストベンチでどれだけ起きるかは測っていません。

## エラーや警告が増える

エラーの数で合否を決めるテストは、失敗に変わることがあります。

| こんなとき | 公式版 | 修正モード | 修正 |
|---|---|---|---|
| `uvm_field_op::set` に、COPY を含まない複数の操作を渡す | 報告なし | `UVM_ERROR` | [0001](../checks/README.ja.md) |
| シーケンスの応答キューがあふれる | 報告なしで捨てる | `UVM_ERROR`。`set_response_queue_error_report_enabled(0)` を呼べば公式版と同じ | [0060](../checks/response-report-default.ja.md) |
| 応答キューの深さを、たまっている応答の数より小さくする | 報告なし | `UVM_ERROR`。深さは変わる | [0061](../checks/response-depth-check.ja.md) |
| 登録されていない型の名前で `create_object_by_name` などを呼ぶ | 警告 `BDTYP` | エラー `BDTYP`。null を返すのは同じ | [0037](../checks/factory-name.ja.md) |
| 既定のシーケンスに、シーケンスではない型を設定する | 警告 `PHASESEQ` | エラー `PHASESEQ` | [0131](../checks/setting-reports.ja.md) |
| `pack_field` か `pack_field_int` に、上限を超える大きさを渡す | 報告なしで格納 | エラーを出し、何も格納しない | [0025](../checks/pack-size.ja.md) |
| トランザクションの途中で `enable_recording` か `disable_recording` を呼ぶ | 報告なしでストリームを変える | エラーを出し、ストリームを変えない | [0036](../checks/tr-state.ja.md) |
| 空の `uvm_queue` から取り出す | UVM は報告しない | 警告 `QUEUEPOP` | [0029](../checks/queue-empty.ja.md) |
| `uvm_reg_item` の値を、範囲外の添字で読み書きする | 報告なし。書くと配列が伸びる | 警告 `RegModel/INDEX`。値は変わらない | [0074](../checks/reg-item-index.ja.md) |
| `+UVM_MAX_QUIT_COUNT` で固定した終了回数を変えようとする | 情報 | 警告。変更を無視するのは同じ | [0133](../checks/setting-reports.ja.md) |

## 止まらずに続く

公式版では、多くの場合シミュレーションが終わります。

| こんなとき | 公式版 | 修正モード | 修正 |
|---|---|---|---|
| `start_item` に null かシーケンスを渡す。またはシーケンサがない | `UVM_FATAL` | `UVM_ERROR` を出して戻る | [0056](../checks/start-item-error.ja.md) |
| `finish_item` で同じことをする | null の参照で止まる。シーケンサがなければ `UVM_FATAL` も出る | `UVM_ERROR` を出して戻る | [0057](../checks/finish-item-check.ja.md) |
| コールバックを一度も加えていないオブジェクトから、コールバックを削除する | null の参照で止まる | 警告 `CBUNREG` | [0021](../checks/cb-delete.ja.md) |
| `uvm_push_sequencer` で2つ目のアイテムを送る | `UVM_FATAL`（`SQRSNDREQGNI`） | 次のアイテムに進む | [0063](../checks/push-sqr-done.ja.md) |
| `uvm_sequence_library` をシーケンサなしで開始する | `UVM_FATAL`（`SEQLIB/VIRT_SEQ`） | 中のシーケンスを実行する | [0130](../checks/seq-lib.ja.md) |
| レジスタの `set_frontdoor` に null を渡す | null の参照で止まる | フロントドアを外す | [0114](../checks/frontdoor-clear.ja.md) |
| `uvm_reg_mem_hdl_paths_seq` が、アクセスできないパスを見つける | エラー | 警告1件。エラーの数で判断していたら、警告も数える | [0132](../checks/hdl-paths.ja.md) |

## 呼び出しの順序が変わる

| こんなとき | 公式版 | 修正モード | 修正 |
|---|---|---|---|
| レジスタとフィールドの両方に `pre_write` か `pre_read` がある | フィールドが先 | レジスタが先 | [0080](../checks/reg-hook-order.ja.md) |
| メモリや仮想フィールドに、post のメソッドとコールバックがある | メモリの `post_write` と、仮想フィールドの `post_write`、`post_read` は、メソッドが先 | コールバックが先 | [0082](../checks/mem-post-write-order.ja.md)、[0087](../checks/vreg-field-post-order.ja.md) |
| `die` で終了する | `uvm_run_test_callback` の `pre_abort` が先 | コンポーネントの `pre_abort` が先 | [0003](../checks/abort.ja.md) |
| ほかの要求が待っているときに `lock` する | すぐに許可する | 処理中のアイテムと、既定の調停では先に要求したアイテムも待つ。`grab` は同じ | [0116](../checks/lock-order.ja.md) |
| シーケンスを `kill` する | post のフックを呼ばない | まだ始めていない `post_body` と `post_start` を呼ぶ | [0059](../checks/kill-post-hooks.ja.md) |
| `phase_ready_to_end` でスレッドを作る | フェーズの終わりに止められる | 動き続ける | [0055](../checks/phase-rte-threads.ja.md) |
| TLM FIFO を `peek` する | `get_ap` に書かない | `peek` のたびに `get_ap` に書く。接続先は同じトランザクションを複数回見る | [0042](../checks/fifo-peek.ja.md) |
| イベントのコールバックを無効にする | それでも呼ぶ | 呼ばない | [0103](../checks/event-cb-mode.ja.md) |

## レジスタ、メモリ、アダプタ

まずアダプタを確かめてください。変更の多くはアダプタから見えます。

| こんなとき | 公式版 | 修正モード | 修正 |
|---|---|---|---|
| レジスタの一部だけを書く | 余分なバイトも有効にすることがある | フィールドのバイトだけを有効にする。[図解](verification-guide.ja.md) | [0002](../checks/mask.ja.md) |
| ほかと共有しないバイトを持つフィールドにアクセスする | 同じバスの語にほかのフィールドがあれば、レジスタ全体を読み書きする | そのフィールドだけを読み書きし、レジスタのフックを呼ばない | [0093](../checks/field-byte-lanes.ja.md) |
| ビッグエンディアンのマップでデータを受け取る | 64ビットの語のバイトを逆順にする | 値の順のまま。逆順に直していたアダプタは、その処理を外す | [0008](../checks/endian.ja.md) |
| メモリのバースト | アダプタに `UVM_BURST_READ` と `UVM_BURST_WRITE` を渡す | `UVM_READ` と `UVM_WRITE` を渡す。ビッグエンディアンでは 0008 と一緒に使う | [0089](../checks/mem-bus-kind.ja.md) |
| 8の倍数ではない幅のレジスタ | `n_bits` に使わないビットも入る | 使うビットだけを数える。バイト数に直すアダプタは切り上げる | [0090](../checks/bus-partial-bits.ja.md) |
| 読むと消えるフィールドをバックドアで読む | ミラーは読んだ値になる | ミラーは、読んだ後に残る値になる | [0085](../checks/backdoor-read-predict.ja.md) |
| メモリのカバレッジをフロントドアで標本化する | 1か所多く標本化する | アクセスした場所ごとに1回 | [0083](../checks/mem-sample-count.ja.md) |
| メモリマネージャーで、解放した後に領域を要求する | 割り当てモードと局所性に従わない | 従う。乱数で決まる場所が変わる | [0092](../checks/mam-policy.ja.md) |

## 印刷と記録

ログが変わるので、ログを読むスクリプトに影響することがあります。

| こんなとき | 公式版 | 修正モード | 修正 |
|---|---|---|---|
| コンポーネントや、シーケンサ上のアイテムを印刷する | 最初の行は短い名前 | 最初の行は完全な名前。`set_root_enabled(0)` を呼べば公式版と同じ | [0018](../checks/root-name.ja.md) |
| ツリーと行のプリンターを使う | 型とサイズを印刷しない | 印刷する | [0097](../checks/printer-columns.ja.md) |
| `UVM_REAL` か `UVM_REAL_EXP` を付けた実数のフィールド | `%f` で印刷 | `%g` か `%e` で印刷 | [0044](../checks/real-radix.ja.md) |
| 比較器で `set_show_max(0)` を呼ぶ | 上限なし | 不一致のメッセージを出さない | [0022](../checks/show-max.ja.md) |
| トランザクションを記録する | 終了時の値だけを記録 | 開始時の値も記録 | [0053](../checks/tr-begin-record.ja.md) |

## 設定とパターン

| こんなとき | 公式版 | 修正モード | 修正 |
|---|---|---|---|
| `uvm_config_db` の `field_name` に `*`、`+`、`?` を使う | `get` では見つからない | 合う名前の `get` で見つかる | [0135](../checks/config-field.ja.md) |
| スコープや名前に `^`、`$`、`\|`、`{`、`}`、`\` を使う | 特別な意味を持つことがある | その文字だけに合う。正規表現は `/…/` で囲む | [0134](../checks/glob-literal.ja.md) |
| DPI なしで、スコープに `+` を使う | `+` そのものだけに合う | 1文字以上に合う。DPI を使うときと同じ | [0095](../checks/glob-plus.ja.md) |
| `uvm_resource_db::read_by_name` に合う資源が複数ある | 優先度が最も低いものを返す | 優先度が最も高いものを返す | [0043](../checks/pool-precedence.ja.md) |
| コンポーネントが `set_local` を上書きし、`super` を呼ばない | フィールドマクロは値を設定しない | 先にフィールドマクロが値を設定する | [0098](../checks/config-op.ja.md) |

## コンパイル

- `uvm_reg_mem_built_in_seq` は抽象クラスになり、直接生成するコードはコンパイルできません。派生クラスを作ってください。（[0005](../checks/virtual.ja.md)）
- `uvm_sequence_library`、`uvm_hdl_path_concat` などのクラスに、公式版にはない規格のメソッドが加わります。（[0009](../checks/seq-api.ja.md)、[0010](../checks/hdl-api.ja.md)、[0012](../checks/decls.ja.md)）

## マクロの一覧

すべての修正を使うなら `KIRIMA_UVM_FIX_ALL` を、一部だけなら表のマクロを定義します。
組み合わせて使う修正もあります。ビッグエンディアンのマップでは、0089 を 0008 と一緒に使ってください。
テストスイートは、すべての修正を有効にして実行しました。あらゆる組み合わせを試したわけではありません。

**0001 から 0008：最初の8件**

| 番号 | マクロ | 内容と検査 |
|---|---|---|
| 0001 | `KIRIMA_UVM_FIX_FLAGS` | [複数の操作フラグの検査](../checks/README.ja.md) |
| 0002 | `KIRIMA_UVM_FIX_MASK` | [フィールドの個別書き込み](../checks/mask.ja.md) |
| 0003 | `KIRIMA_UVM_FIX_ABORT` | [中断時のコールバックの順序](../checks/abort.ja.md) |
| 0004 | `KIRIMA_UVM_FIX_FIFO` | [`new` 直後のレジスタ FIFO、その書き込みとミラーの検査](../checks/fifo.ja.md) |
| 0005 | `KIRIMA_UVM_FIX_VIRTUAL` | [組み込みのレジスタ検査シーケンスは virtual クラス](../checks/virtual.ja.md) |
| 0006 | `KIRIMA_UVM_FIX_EXCLUDE` | [結合アクセスシーケンスでのブロックの除外](../checks/exclude.ja.md) |
| 0007 | `KIRIMA_UVM_FIX_MAP` | [アドレス変換と実効バス幅](../checks/map.ja.md) |
| 0008 | `KIRIMA_UVM_FIX_ENDIAN` | [ビッグエンディアンのデータと読み出しデータの順序](../checks/endian.ja.md) |

**0009 から 0017：規格のアクセサと宣言**

| 番号 | マクロ | 内容と検査 |
|---|---|---|
| 0009 | `KIRIMA_UVM_FIX_SEQ_API` | [シーケンスライブラリのアクセサ](../checks/seq-api.ja.md) |
| 0010 | `KIRIMA_UVM_FIX_HDL_API` | [HDL パスのコンストラクタとスライスのアクセサ](../checks/hdl-api.ja.md) |
| 0011 | `KIRIMA_UVM_FIX_ACTIVE_POLICY` | [オブジェクトのアクティブなポリシー](../checks/active-policy.ja.md) |
| 0012 | `KIRIMA_UVM_FIX_DECLS` | [規格の6つの宣言](../checks/decls.ja.md) |
| 0013 | `KIRIMA_UVM_FIX_ABSTRACT` | [規格のとおりに抽象にするクラス](../checks/abstract.ja.md) |
| 0014 | `KIRIMA_UVM_FIX_UNPACK_ENUM` | [型を渡さない `uvm_unpack_enum`](../checks/unpack-enum.ja.md) |
| 0015 | `KIRIMA_UVM_FIX_SQR_IF_DEFAULT` | [`uvm_sqr_if_base` の既定のアイテム型](../checks/sqr-if-default.ja.md) |
| 0016 | `KIRIMA_UVM_FIX_TYPE_ID` | [4つの抽象クラスのファクトリーのプロキシ](../checks/type-id.ja.md) |
| 0017 | `KIRIMA_UVM_FIX_PREDICTOR_NAME` | [登録のないバス型の予測器](../checks/predictor-name.ja.md) |

**0018 から 0028：印刷、コピー、比較、格納、記録**

| 番号 | マクロ | 内容と検査 |
|---|---|---|
| 0018 | `KIRIMA_UVM_FIX_ROOT_NAME` | [最初に印刷するオブジェクトの完全な名前](../checks/root-name.ja.md) |
| 0019 | `KIRIMA_UVM_FIX_RADIX_ENABLED` | [基数の文字列を付けずに値を印刷する](../checks/radix-enabled.ja.md) |
| 0020 | `KIRIMA_UVM_FIX_COPIER_NAME` | [既定では名前のないコピー](../checks/copier-name.ja.md) |
| 0021 | `KIRIMA_UVM_FIX_CB_DELETE` | [コールバックのないオブジェクトからの削除](../checks/cb-delete.ja.md) |
| 0022 | `KIRIMA_UVM_FIX_SHOW_MAX` | [不一致のメッセージの上限0](../checks/show-max.ja.md) |
| 0023 | `KIRIMA_UVM_FIX_MAX_DEPTH` | [最大の深さを超えた位置での印刷](../checks/max-depth.ja.md) |
| 0024 | `KIRIMA_UVM_FIX_PACK_PAIR` | [UVM_PACK でアンパックも有効にする](../checks/pack-pair.ja.md) |
| 0025 | `KIRIMA_UVM_FIX_PACK_SIZE` | [pack_field と pack_field_int の大きさの上限](../checks/pack-size.ja.md) |
| 0026 | `KIRIMA_UVM_FIX_RECORD_INT` | [`uvm_record_int` が呼ぶレコーダーのメソッド](../checks/record-int.ja.md) |
| 0027 | `KIRIMA_UVM_FIX_SHALLOW` | [浅い再帰の方針](../checks/shallow.ja.md) |
| 0028 | `KIRIMA_UVM_FIX_LINK_FREED` | [解放後のリンク](../checks/link-freed.ja.md) |

**0029 から 0055：中核のクラス**

| 番号 | マクロ | 内容と検査 |
|---|---|---|
| 0029 | `KIRIMA_UVM_FIX_QUEUE_EMPTY` | [空の uvm_queue からの取り出し](../checks/queue-empty.ja.md) |
| 0030 | `KIRIMA_UVM_FIX_FIELD_OP` | [set の前と flush の後の uvm_field_op](../checks/field-op.ja.md) |
| 0031 | `KIRIMA_UVM_FIX_REPORT_RESET` | [重大度と ID の組の設定のリセット](../checks/report-reset.ja.md) |
| 0032 | `KIRIMA_UVM_FIX_OBJECTORS` | [取り下げ後の異議を出しているオブジェクトの一覧](../checks/objectors.ja.md) |
| 0033 | `KIRIMA_UVM_FIX_HEARTBEAT` | [ハートビートの再開と数えるコンポーネント](../checks/heartbeat.ja.md) |
| 0034 | `KIRIMA_UVM_FIX_TIME_NAME` | [uvm_time の既定の名前](../checks/time-name.ja.md) |
| 0035 | `KIRIMA_UVM_FIX_REPORT_VERBOSITY` | [パッケージのレポート関数の既定の冗長度](../checks/report-verbosity.ja.md) |
| 0036 | `KIRIMA_UVM_FIX_TR_STATE` | [受け付けまたは開始から終了までのトランザクションの状態](../checks/tr-state.ja.md) |
| 0037 | `KIRIMA_UVM_FIX_FACTORY_NAME` | [名前による型の作成と検索](../checks/factory-name.ja.md) |
| 0038 | `KIRIMA_UVM_FIX_STREAM_WARN` | [初期化していないストリームの警告](../checks/stream-warn.ja.md) |
| 0039 | `KIRIMA_UVM_FIX_PORT_BASE` | [ポートの型の名前、関係の検査、既定のインデックス](../checks/port-base.ja.md) |
| 0040 | `KIRIMA_UVM_FIX_POOL_LOOKUP` | [リソースプールの検索](../checks/pool-lookup.ja.md) |
| 0041 | `KIRIMA_UVM_FIX_FREE_STREAM` | [コンポーネントのストリームの解放](../checks/free-stream.ja.md) |
| 0042 | `KIRIMA_UVM_FIX_FIFO_PEEK` | [FIFO の取得の分析ポート](../checks/fifo-peek.ja.md) |
| 0043 | `KIRIMA_UVM_FIX_POOL_PRECEDENCE` | [名前での検索の優先度](../checks/pool-precedence.ja.md) |
| 0044 | `KIRIMA_UVM_FIX_REAL_RADIX` | [実数のフィールドの基数](../checks/real-radix.ja.md) |
| 0045 | `KIRIMA_UVM_FIX_DOMAINS_LIST` | [ドメインの一覧](../checks/domains-list.ja.md) |
| 0046 | `KIRIMA_UVM_FIX_CB_NEXT` | [最後の callback の後のイテレーター](../checks/cb-next.ja.md) |
| 0047 | `KIRIMA_UVM_FIX_ABSTRACT_PARENT` | [親のない抽象コンポーネント](../checks/abstract-parent.ja.md) |
| 0048 | `KIRIMA_UVM_FIX_PHASE_READY_LIMIT` | [ready_to_end の繰り返しの既定の上限](../checks/phase-ready-limit.ja.md) |
| 0049 | `KIRIMA_UVM_FIX_ROOT_GUARD` | [エラボレーションの終わりでのルートのエラー検査](../checks/root-guard.ja.md) |
| 0050 | `KIRIMA_UVM_FIX_PHASE_FIND` | [探すフェーズのノードでの find](../checks/phase-find.ja.md) |
| 0051 | `KIRIMA_UVM_FIX_PHASE_WAIT` | [UVM_PHASE_UNINITIALIZED との UVM_EQ と UVM_NE](../checks/phase-wait.ja.md) |
| 0052 | `KIRIMA_UVM_FIX_OBJECTION_TOTALS` | [伝播モード0での中間のオブジェクトの合計](../checks/objection-totals.ja.md) |
| 0053 | `KIRIMA_UVM_FIX_TR_BEGIN_RECORD` | [トランザクションの開始時の記録](../checks/tr-begin-record.ja.md) |
| 0054 | `KIRIMA_UVM_FIX_TLM2_PT_BW` | [入れ子の passthrough initiator ソケットを通る後ろ向きの経路](../checks/tlm2-pt-bw.ja.md) |
| 0055 | `KIRIMA_UVM_FIX_PHASE_RTE_THREADS` | [phase_ready_to_end で作ったスレッド](../checks/phase-rte-threads.ja.md) |

**0056 から 0067：シーケンスとシーケンサ**

| 番号 | マクロ | 内容と検査 |
|---|---|---|
| 0056 | `KIRIMA_UVM_FIX_START_ITEM_ERROR` | [start_item の引数の検査の重大度](../checks/start-item-error.ja.md) |
| 0057 | `KIRIMA_UVM_FIX_FINISH_ITEM_CHECK` | [finish_item の引数の検査](../checks/finish-item-check.ja.md) |
| 0058 | `KIRIMA_UVM_FIX_FINISH_ITEM_CALLS` | [finish_item が呼ぶシーケンスのメソッド](../checks/finish-item-calls.ja.md) |
| 0059 | `KIRIMA_UVM_FIX_KILL_POST_HOOKS` | [kill したシーケンスの post フック](../checks/kill-post-hooks.ja.md) |
| 0060 | `KIRIMA_UVM_FIX_RESPONSE_REPORT_DEFAULT` | [応答キューのエラー報告の既定値](../checks/response-report-default.ja.md) |
| 0061 | `KIRIMA_UVM_FIX_RESPONSE_DEPTH_CHECK` | [キューの応答の数より小さい応答キューの深さ](../checks/response-depth-check.ja.md) |
| 0062 | `KIRIMA_UVM_FIX_STOP_SEQ_OBJECTION` | [止めたシーケンスの自動のフェーズの異議](../checks/stop-seq-objection.ja.md) |
| 0063 | `KIRIMA_UVM_FIX_PUSH_SQR_DONE` | [push sequencer の要求の FIFO](../checks/push-sqr-done.ja.md) |
| 0064 | `KIRIMA_UVM_FIX_ARB_USER_ONE` | [候補が1つのときのユーザー調停](../checks/arb-user-one.ja.md) |
| 0065 | `KIRIMA_UVM_FIX_SEQ_DEPTH` | [sequence item の計算した深さ](../checks/seq-depth.ja.md) |
| 0066 | `KIRIMA_UVM_FIX_ITEM_REPORT_FILTER` | [有効でない sequence item の報告](../checks/item-report-filter.ja.md) |
| 0067 | `KIRIMA_UVM_FIX_TRY_NEXT_RESET` | [選んだシーケンスが終わった後の try_next_item](../checks/try-next-reset.ja.md) |

**0068 から 0093：レジスタモデル**

| 番号 | マクロ | 内容と検査 |
|---|---|---|
| 0068 | `KIRIMA_UVM_FIX_MEM_LOCATION_OFFSET` | [メモリーの位置のオフセット](../checks/mem-location-offset.ja.md) |
| 0069 | `KIRIMA_UVM_FIX_REG_FIELD_BY_NAME` | [レジスターのフィールドを名前で探す](../checks/reg-field-by-name.ja.md) |
| 0070 | `KIRIMA_UVM_FIX_COVERAGE_PREVIOUS` | [set_coverage が返す値](../checks/coverage-previous.ja.md) |
| 0071 | `KIRIMA_UVM_FIX_RIGHTS_UNMAPPED` | [メモリーのないマップでのアクセス権](../checks/rights-unmapped.ja.md) |
| 0072 | `KIRIMA_UVM_FIX_MEM_SEQ_NAMES` | [1つのメモリーのシーケンスの既定の名前](../checks/mem-seq-names.ja.md) |
| 0073 | `KIRIMA_UVM_FIX_MEM_WALK_EXCLUDE` | [ブロックをウォークから外すリソース](../checks/mem-walk-exclude.ja.md) |
| 0074 | `KIRIMA_UVM_FIX_REG_ITEM_INDEX` | [レジスターの item の値の外の添字](../checks/reg-item-index.ja.md) |
| 0075 | `KIRIMA_UVM_FIX_TLM_BUS2REG_BYTES` | [TLM アダプターの bus2reg が変換するバイト](../checks/tlm-bus2reg-bytes.ja.md) |
| 0076 | `KIRIMA_UVM_FIX_VREG_N_BYTES` | [仮想レジスターのバイト幅](../checks/vreg-n-bytes.ja.md) |
| 0077 | `KIRIMA_UVM_FIX_VREG_REGION` | [動的な仮想レジスター配列のメモリー領域](../checks/vreg-region.ja.md) |
| 0078 | `KIRIMA_UVM_FIX_BLOCK_MAP_BY_NAME` | [サブブロックのマップを名前で探す](../checks/block-map-by-name.ja.md) |
| 0079 | `KIRIMA_UVM_FIX_HDL_DEFAULT_INHERIT` | [ブロックとファイルの既定の抽象度](../checks/hdl-default-inherit.ja.md) |
| 0080 | `KIRIMA_UVM_FIX_REG_HOOK_ORDER` | [フィールドより先に呼ぶレジスターのフック](../checks/reg-hook-order.ja.md) |
| 0081 | `KIRIMA_UVM_FIX_HOOK_MAP` | [pre のフックが変えるアドレスマップ](../checks/hook-map.ja.md) |
| 0082 | `KIRIMA_UVM_FIX_MEM_POST_WRITE_ORDER` | [コールバックの後に呼ぶメモリーの post_write](../checks/mem-post-write-order.ja.md) |
| 0083 | `KIRIMA_UVM_FIX_MEM_SAMPLE_COUNT` | [メモリーの位置ごとに1回のカバレッジの標本化](../checks/mem-sample-count.ja.md) |
| 0084 | `KIRIMA_UVM_FIX_BACKDOOR_INHERIT` | [保存しない継承したバックドア](../checks/backdoor-inherit.ja.md) |
| 0085 | `KIRIMA_UVM_FIX_BACKDOOR_READ_PREDICT` | [バックドアの読み出しの後のミラー](../checks/backdoor-read-predict.ja.md) |
| 0086 | `KIRIMA_UVM_FIX_BACKDOOR_CODEC` | [ユーザーバックドアの encode と decode](../checks/backdoor-codec.ja.md) |
| 0087 | `KIRIMA_UVM_FIX_VREG_FIELD_POST_ORDER` | [仮想フィールドの post のメソッド](../checks/vreg-field-post-order.ja.md) |
| 0088 | `KIRIMA_UVM_FIX_PREDICTOR_TARGET` | [pre_predict が選ぶレジスター](../checks/predictor-target.ja.md) |
| 0089 | `KIRIMA_UVM_FIX_MEM_BUS_KIND` | [バーストのバス操作の種類](../checks/mem-bus-kind.ja.md) |
| 0090 | `KIRIMA_UVM_FIX_BUS_PARTIAL_BITS` | [バス操作が転送するビット数](../checks/bus-partial-bits.ja.md) |
| 0091 | `KIRIMA_UVM_FIX_PREDICTOR_BYTE_ENABLES` | [幅の広いレジスターのバイトイネーブル](../checks/predictor-byte-enables.ja.md) |
| 0092 | `KIRIMA_UVM_FIX_MAM_POLICY` | [メモリー領域の割り当てモードと局所性](../checks/mam-policy.ja.md) |
| 0093 | `KIRIMA_UVM_FIX_FIELD_BYTE_LANES` | [バスで自分のバイトを持つフィールド](../checks/field-byte-lanes.ja.md) |

**0094 から 0117：判断や読み直しが必要だった問題**

| 番号 | マクロ | 内容と検査 |
|---|---|---|
| 0094 | `KIRIMA_UVM_FIX_EVENT_WAITERS` | [リセットしたイベントを待つプロセス](../checks/event-waiters.ja.md) |
| 0095 | `KIRIMA_UVM_FIX_GLOB_PLUS` | [DPI なしでの簡易パターンの +](../checks/glob-plus.ja.md) |
| 0096 | `KIRIMA_UVM_FIX_FLUSH_SETTINGS` | [flush が戻す設定](../checks/flush-settings.ja.md) |
| 0097 | `KIRIMA_UVM_FIX_PRINTER_COLUMNS` | [ツリーと行のプリンターの型とサイズ](../checks/printer-columns.ja.md) |
| 0098 | `KIRIMA_UVM_FIX_CONFIG_OP` | [自動設定の操作](../checks/config-op.ja.md) |
| 0099 | `KIRIMA_UVM_FIX_COMPONENT_RENAME` | [コンポーネントの改名](../checks/component-rename.ja.md) |
| 0100 | `KIRIMA_UVM_FIX_CORE_SERVICE_BASE` | [規格のメソッドだけのコアサービス](../checks/core-service-base.ja.md) |
| 0101 | `KIRIMA_UVM_FIX_RECORD_COUNTS` | [ストリームとレコーダーの数](../checks/record-counts.ja.md) |
| 0102 | `KIRIMA_UVM_FIX_PRINTED_NAMES` | [規格に印刷された2つの名前](../checks/printed-names.ja.md) |
| 0103 | `KIRIMA_UVM_FIX_EVENT_CB_MODE` | [無効にしたイベントのコールバック](../checks/event-cb-mode.ja.md) |
| 0104 | `KIRIMA_UVM_FIX_MEM_MAP_ACCESS` | [1つのマップにあるメモリーのアクセス](../checks/mem-map-access.ja.md) |
| 0105 | `KIRIMA_UVM_FIX_REGION_END` | [メモリー領域の直後のオフセット](../checks/region-end.ja.md) |
| 0106 | `KIRIMA_UVM_FIX_PREDICTOR_STATUS` | [幅の広いレジスターで失敗したワード](../checks/predictor-status.ja.md) |
| 0107 | `KIRIMA_UVM_FIX_RELEVANT_LIMIT` | [wait_for_relevant の回数の上限](../checks/relevant-limit.ja.md) |
| 0108 | `KIRIMA_UVM_FIX_TEST_SEQ_SKIPS` | [レジスターのシーケンスが飛ばすもの](../checks/test-seq-skips.ja.md) |
| 0109 | `KIRIMA_UVM_FIX_HDL_ANCESTORS` | [上位ブロックの既定の設計抽象](../checks/hdl-ancestors.ja.md) |
| 0110 | `KIRIMA_UVM_FIX_PAYLOAD_SETTERS` | [アンパックしたペイロードのセッター](../checks/payload-setters.ja.md) |
| 0111 | `KIRIMA_UVM_FIX_NONE_VERBOSITY` | [止められないレポート](../checks/none-verbosity.ja.md) |
| 0112 | `KIRIMA_UVM_FIX_ROOT_SEQUENCE` | [親のないシーケンスのルート](../checks/root-sequence.ja.md) |
| 0113 | `KIRIMA_UVM_FIX_PACKER_CAPACITY` | [パッカーのビット数](../checks/packer-capacity.ja.md) |
| 0114 | `KIRIMA_UVM_FIX_FRONTDOOR_CLEAR` | [レジスターのフロントドアの解除](../checks/frontdoor-clear.ja.md) |
| 0115 | `KIRIMA_UVM_FIX_PHASE_SCHEDULE_FIND` | [find が探すスケジュール](../checks/phase-schedule-find.ja.md) |
| 0116 | `KIRIMA_UVM_FIX_LOCK_ORDER` | [ロックを許可する順序と時刻](../checks/lock-order.ja.md) |
| 0117 | `KIRIMA_UVM_FIX_EVENT_POOL_DEFAULTS` | [どのイベントプールにもあるイベント](../checks/event-pool-defaults.ja.md) |

**0128 から 0135：Verilator で確かめた修正**

| 番号 | マクロ | 内容と検査 |
|---|---|---|
| 0128 | `KIRIMA_UVM_FIX_SEQ_LIB_STATIC` | [静的に登録したシーケンス](../checks/seq-lib.ja.md) |
| 0129 | `KIRIMA_UVM_FIX_SEQ_LIB_INDEX` | [ライブラリの添字の変数](../checks/seq-lib.ja.md) |
| 0130 | `KIRIMA_UVM_FIX_SEQ_LIB_NO_SEQUENCER` | [シーケンサーのないシーケンスライブラリ](../checks/seq-lib.ja.md) |
| 0131 | `KIRIMA_UVM_FIX_DEFAULT_SEQ_ERROR` | [シーケンスではない既定のシーケンス](../checks/setting-reports.ja.md) |
| 0132 | `KIRIMA_UVM_FIX_HDL_PATHS_WARNING` | [アクセスできない HDL のパス](../checks/hdl-paths.ja.md) |
| 0133 | `KIRIMA_UVM_FIX_QUIT_COUNT_WARNING` | [固定した終了回数の変更](../checks/setting-reports.ja.md) |
| 0134 | `KIRIMA_UVM_FIX_GLOB_LITERAL` | [パターンの普通の文字](../checks/glob-literal.ja.md) |
| 0135 | `KIRIMA_UVM_FIX_CONFIG_FIELD` | [フィールド名の式](../checks/config-field.ja.md) |
