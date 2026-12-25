# Kirima UVM のパッチ

[English](README.md) · [開発計画](../docs/development-plan.ja.md) · [第三者のライセンスと出典](../THIRD_PARTY_NOTICES.ja.md)

[Accellera UVM 2020.3.2](https://www.accellera.org/downloads/standards/uvm) に適用するパッチの置き場所です。
[0001](0001-field-op-flags.patch) は `uvm_field_op::set` で COPY を含まない複数操作の見逃しを修正します。[検査手順と結果](../checks/README.ja.md)

[0002](0002-field-write-mask.patch) は 0001 の後に適用します。個別フィールド書き込みのバイトイネーブルと書き込みデータの位置を修正します。[検査手順と結果](../checks/mask.ja.md)

[0003](0003-run-test-abort-order.patch) は 0002 の後に適用します。`die` で、run_test コールバックの `pre_abort` をコンポーネントのフックの後に呼ぶよう修正します。[検査手順と結果](../checks/abort.ja.md)

[0004](0004-reg-fifo-construction.patch) は 0003 の後に適用します。`uvm_reg_fifo` を `new` の後すぐ使えるようにし、`write` と、検査付きミラーの期待値を修正します。[検査手順と結果](../checks/fifo.ja.md)

[0005](0005-built-in-seq-virtual.patch) は 0004 の後に適用します。`uvm_reg_mem_built_in_seq` を抽象クラスとして宣言します。修正モードでは、このクラスを直接生成するコードはコンパイルできなくなります。[検査手順と結果](../checks/virtual.ja.md)

[0006](0006-access-seq-block-exclusion.patch) は 0005 の後に適用します。レジスタアクセス検査を除外したブロックのメモリを、`uvm_reg_mem_access_seq` が検査しないよう修正します。[検査手順と結果](../checks/exclude.ja.md)

[0007](0007-map-effective-width.patch) は 0006 の後に適用します。`uvm_reg_map` の実効バス幅とアドレス変換を修正します。[検査手順と結果](../checks/map.ja.md)

[0008](0008-big-endian-data.patch) は 0007 の後に適用します。ビッグエンディアンのバスのデータを値の順のまま渡し、読み出しをアドレスの順で組み立てます。64ビットのビッグエンディアンのバスで公式版のデータを反転していたアダプタは、修正モードでは異なるデータを受け取ります。[検査手順と結果](../checks/endian.ja.md)

[0009](0009-sequence-library-accessors.patch) は 0001 の後に適用します。`uvm_sequence_library` に規格のアクセサを加えます。kirimasim はこのクラスを展開できないので、テストは Verilator で確かめました。[検査手順と結果](../checks/seq-api.ja.md)

[0010](0010-hdl-path-concat-methods.patch) は 0001 の後に適用します。`uvm_hdl_path_concat` に名前を取るコンストラクタ、`set_slices`、`get_slices` を加えます。[検査手順と結果](../checks/hdl-api.ja.md)

[0011](0011-active-policy-stack.patch) は 0001 の後に適用します。各 `uvm_object` にアクティブなポリシーのスタックを持たせ、ポリシーはオブジェクトに作用するたびにそれを更新します。[検査手順と結果](../checks/active-policy.ja.md)

[0012](0012-standard-declarations.patch) は 0001 の後に適用します。`uvm_time::set_default_time_resolution` や public の `uvm_mem::backdoor_read` など、6つの項目を規格どおりに宣言します。[検査手順と結果](../checks/decls.ja.md)

[0013](0013-abstract-classes.patch) は 0001 の後に適用します。`uvm_vreg_cbs` をインスタンスを作れるクラスにし、`uvm_resource_base` の純粋仮想メソッドを規格の1つだけにします。[検査手順と結果](../checks/abstract.ja.md)

[0014](0014-unpack-enum-type.patch) は 0001 の後に適用します。`` `uvm_unpack_enum `` の型の引数を省略できるようにします。[検査手順と結果](../checks/unpack-enum.ja.md)

[0015](0015-sequencer-interface-default.patch) は 0001 の後に適用します。`uvm_sqr_if_base` の既定のアイテム型を `uvm_sequence_item` にします。[検査手順と結果](../checks/sqr-if-default.ja.md)

[0016](0016-abstract-type-ids.patch) は 0001 の後に適用します。`uvm_transaction`、`uvm_report_server`、`uvm_subscriber`、`uvm_sequence` に `type_id` を宣言します。[検査手順と結果](../checks/type-id.ja.md)

[0017](0017-predictor-bus-type.patch) は 0001 の後に適用します。自分の登録を持たないバス型でも `uvm_reg_predictor` を使えるようにします。[検査手順と結果](../checks/predictor-name.ja.md)

[0018](0018-printer-root-name.patch) は 0001 の後に適用します。既定で最初のオブジェクトを完全な名前で印刷します。[検査手順と結果](../checks/root-name.ja.md)

[0019](0019-printer-radix-enabled.patch) は、同じファイルを変える 0018 の後に適用します。プリンターの基数の設定が無効のとき基数の文字列を付けません。[検査手順と結果](../checks/radix-enabled.ja.md)

[0020](0020-copier-default-name.patch) は 0001 の後に適用します。名前なしで作った `uvm_copier` を名前のないままにします。[検査手順と結果](../checks/copier-name.ja.md)

[0021](0021-callback-delete-null-queue.patch) は 0001 の後に適用します。コールバックを持ったことのないオブジェクトからコールバックを削除したとき、止まらずに警告を出します。[検査手順と結果](../checks/cb-delete.ja.md)

[0022](0022-comparer-zero-message-limit.patch) は 0001 の後に適用します。比較器のメッセージの上限が0のとき、不一致のメッセージを出しません。[検査手順と結果](../checks/show-max.ja.md)

[0023](0023-printer-depth-above-maximum.patch) は、同じファイルを変える 0019 の後に適用します。有効なオブジェクトの深さがすでにプリンターの最大を超えているとき、オブジェクトを参照として印刷します。[検査手順と結果](../checks/max-depth.ja.md)

[0024](0024-field-pack-enables-unpack.patch) は 0001 の後に適用します。マクロのフラグに `UVM_PACK` があるフィールドをアンパックします。[検査手順と結果](../checks/pack-pair.ja.md)

[0025](0025-packer-field-size-limit.patch) は 0001 の後に適用します。`pack_field` と `pack_field_int` に上限を超える大きさを渡すとエラーを出します。[検査手順と結果](../checks/pack-size.ja.md)

[0026](0026-record-int-field-route.patch) は 0001 の後に適用します。属性が無効なとき、`` `uvm_record_int `` がどの大きさでも `record_field` を呼ぶようにします。[検査手順と結果](../checks/record-int.ja.md)

[0027](0027-policy-shallow-recursion.patch) は、同じファイルを変える 0011、0020、0022、0023 の後に適用します。印刷、比較、記録、コピーで、`UVM_SHALLOW` で入ったオブジェクトのオブジェクト型のフィールドを参照として扱います。[検査手順と結果](../checks/shallow.ja.md)

[0028](0028-tr-database-link-after-free.patch) は 0001 の後に適用します。解放したレコーダーやストリームへのリンクを張らずにエラーを出します。[検査手順と結果](../checks/link-freed.ja.md)

[0029](0029-queue-pop-empty-warning.patch) は 0001 の後に適用します。空の `uvm_queue` の `pop_front` と `pop_back` が警告を出して既定値を返すようにします。[検査手順と結果](../checks/queue-empty.ja.md)

[0030](0030-field-op-state-checks.patch) は 0001 の後に適用します。`set` の前の `get_op_name` でエラーを出し、`set` の前と `flush` の後でも、`user_hook_enabled` がエラーを出さずにユーザーフックのビットを返すようにします。[検査手順と結果](../checks/field-op.ja.md)

[0031](0031-report-handler-reset-pairs.patch) は 0001 の後に適用します。レポートハンドラーのリセットで、重大度と ID の組の設定も消します。[検査手順と結果](../checks/report-reset.ja.md)

[0032](0032-objection-objectors-held.patch) は 0001 の後に適用します。`get_objectors` が、まだ異議を出しているオブジェクトだけを並べるようにします。[検査手順と結果](../checks/objectors.ja.md)

[0033](0033-heartbeat-restart-tracked.patch) は 0001 の後に適用します。動いているハートビートを null のイベントで再開できるようにし、ハートビートが追跡するコンポーネントだけを数えます。[検査手順と結果](../checks/heartbeat.ja.md)

[0034](0034-time-default-name.patch) は、同じファイルを変える 0012 の後に適用します。`uvm_time` の既定の名前を `uvm_time` にします。[検査手順と結果](../checks/time-name.ja.md)

[0035](0035-global-report-verbosity.patch) は 0001 の後に適用します。パッケージの関数 `uvm_report` と `uvm_report_warning` の既定の冗長度を規格どおりにします。[検査手順と結果](../checks/report-verbosity.ja.md)

[0036](0036-transaction-active-state.patch) は、同じファイルを変える 0016 の後に適用します。トランザクションを `begin_tr` から `end_tr` までの間だけアクティブとし、トランザクションが受理または開始されている間に記録を切り替えるとエラーを出します。[検査手順と結果](../checks/tr-state.ja.md)

[0037](0037-factory-name-lookup.patch) は 0001 の後に適用します。ファクトリーの生成メソッドで不明な型の名前にエラーを出し、オーバーライドがないとき `find_override_by_name` が要求された型を返すようにします。[検査手順と結果](../checks/factory-name.ja.md)

[0038](0038-stream-uninitialized-warning.patch) は 0001 の後に適用します。初期化されていないトランザクションストリームへの問い合わせのたびに警告を出します。[検査手順と結果](../checks/stream-warn.ja.md)

[0039](0039-port-base-names-checks-index.patch) は 0001 の後に適用します。ポートの一般的な型の名前を返し、`check_connection_relationships` の設定が 0 なら接続の検査をしないようにし、`set_default_index` で実装を選べるようにします。[検査手順と結果](../checks/port-base.ja.md)

[0040](0040-resource-pool-lookups.patch) は 0001 の後に適用します。`uvm_resource_pool` の検索を virtual にし、`lookup_name` で一致がないとき警告を出します。[検査手順と結果](../checks/pool-lookup.ja.md)

[0041](0041-component-free-stream.patch) は 0001 の後に適用します。`free_tr_stream` が、キャッシュしたストリームをストリームの型の名前で消し、`get_tr_stream` が新しいストリームを作るようにします。[検査手順と結果](../checks/free-stream.ja.md)

[0042](0042-fifo-peek-get-ap.patch) は 0001 の後に適用します。`uvm_tlm_fifo` が `peek` と `try_peek` で返すトランザクションを `get_ap` に書きます。[検査手順と結果](../checks/fifo-peek.ja.md)

[0043](0043-resource-pool-precedence.patch) は、同じファイルを変える 0040 の後に適用します。`uvm_resource_pool` の `get_by_name` が、一致するリソースのうち優先度が最も高いものを返すようにします。[検査手順と結果](../checks/pool-precedence.ja.md)

[0044](0044-field-real-radix.patch) は、同じファイルを変える 0024 の後に適用します。実数のフィールドを、フィールドマクロが選んだ基数で表示します。[検査手順と結果](../checks/real-radix.ja.md)

[0045](0045-domains-list-builtin.patch) は 0001 の後に適用します。`uvm_domain::get_domains` の一覧に、常に `common` と `uvm` のドメインがあるようにします。[検査手順と結果](../checks/domains-list.ja.md)

[0046](0046-callback-next-exhausted.patch) は、同じファイルを変える 0022 の後に適用します。`uvm_callbacks::get_next` が最後の callback の後、`get_first` がイテレーターを戻すまで null を返し続けるようにします。[検査手順と結果](../checks/cb-next.ja.md)

[0047](0047-abstract-component-null-parent.patch) は 0001 の後に適用します。親が null のとき、`uvm_abstract_component_registry` の `create_component` がエラーを出して null を返すようにします。[検査手順と結果](../checks/abstract-parent.ja.md)

[0048](0048-core-phase-ready-limit.patch) は 0001 の後に適用します。既定の core service が `uvm_phase` の `ready_to_end` の繰り返しの既定の上限を設定して返し、自分の上限を持たないフェーズがその時点の既定値を使うようにします。[検査手順と結果](../checks/phase-ready-limit.ja.md)

[0049](0049-root-end-of-elaboration-guard.patch) は 0001 の後に適用します。ルートがエラーの検査を、`phase_started` ではなく、すべてのコンポーネントのあとに動く自分の `end_of_elaboration_phase` の先頭で行うようにします。[検査手順と結果](../checks/root-guard.ja.md)

[0050](0050-phase-find-own-node.patch) は、同じファイルを変える 0048 の後に適用します。フェーズのノードの `find` が、そのノード自身の実装を探されたときにそのノードを返すようにします。[検査手順と結果](../checks/phase-find.ja.md)

[0051](0051-phase-wait-uninitialized.patch) は、同じファイルを変える 0050 の後に適用します。`wait_for_state` の `UVM_EQ` と `UVM_NE` が、0 である `UVM_PHASE_UNINITIALIZED` と比べられるようにします。[検査手順と結果](../checks/phase-wait.ja.md)

[0052](0052-objection-skipped-totals.patch) は、同じファイルを変える 0032 の後に適用します。伝播モードが0のとき、ソースとトップのあいだのオブジェクトの合計が子孫の objection を数えるようにします。[検査手順と結果](../checks/objection-totals.ja.md)

[0053](0053-transaction-begin-record.patch) は、同じファイルを変える 0016 と 0036 の後に適用します。`begin_tr` が recorder を開いた直後にトランザクションを記録するようにします。[検査手順と結果](../checks/tr-begin-record.ja.md)

[0054](0054-tlm2-nested-passthrough-backward.patch) は 0001 の後に適用します。入れ子のノンブロッキングの passthrough initiator ソケットの後ろ向きの export を、後ろ向きの呼び出しの向きにつなぎます。[検査手順と結果](../checks/tlm2-pt-bw.ja.md)

[0055](0055-phase-ready-to-end-threads.patch) は 0001 の後に適用します。`phase_ready_to_end` で作ったスレッドが、フェーズが終わった後も動き続けるようにします。[検査手順と結果](../checks/phase-rte-threads.ja.md)

[0056](0056-start-item-argument-errors.patch) は 0001 の後に適用します。`start_item` は、null の item、シーケンス、シーケンサーがないことを、fatal ではなくエラーとして報告します。[検査手順と結果](../checks/start-item-error.ja.md)

[0057](0057-finish-item-argument-checks.patch) は、同じファイルを変える 0056 の後に適用します。`finish_item` は、null の item、シーケンス、シーケンサーがないことをエラーとして報告し、`mid_do` の前に戻ります。[検査手順と結果](../checks/finish-item-check.ja.md)

[0058](0058-finish-item-sequence-calls.patch) は、同じファイルを変える 0057 の後に適用します。`finish_item` は、シーケンスの `send_request` と `wait_for_item_done` を item のトランザクション番号で呼びます。[検査手順と結果](../checks/finish-item-calls.ja.md)

[0059](0059-sequence-kill-post-hooks.patch) は、同じファイルを変える 0058 の後に適用します。kill したシーケンスが、まだ始めていない `post_body` と `post_start` のフックを呼びます。[検査手順と結果](../checks/kill-post-hooks.ja.md)

[0060](0060-response-report-default.patch) は、同じファイルを変える 0059 の後に適用します。シーケンスは既定で応答キューのあふれを報告します。[検査手順と結果](../checks/response-report-default.ja.md)

[0061](0061-response-depth-check.patch) は、同じファイルを変える 0060 の後に適用します。`set_response_queue_depth` は、キューの応答の数より小さい深さを報告します。[検査手順と結果](../checks/response-depth-check.ja.md)

[0062](0062-stop-sequences-objection.patch) は 0001 の後に適用します。`stop_sequences` は、kill した各シーケンスの自動のフェーズの異議を下ろします。[検査手順と結果](../checks/stop-seq-objection.ja.md)

[0063](0063-push-sequencer-item-done.patch) は 0001 の後に適用します。push sequencer は、`req_port` への put が戻ったとき、各 item を要求の FIFO から取り出します。[検査手順と結果](../checks/push-sqr-done.ja.md)

[0064](0064-user-arbitration-one-sequence.patch) は、同じファイルを変える 0062 の後に適用します。ユーザー調停は、候補のシーケンスが1つでも `user_priority_arbitration` を呼びます。[検査手順と結果](../checks/arb-user-one.ja.md)

[0065](0065-sequence-item-depth.patch) は 0001 の後に適用します。`get_depth` は、`set_depth` を呼ぶまで今の親に従います。[検査手順と結果](../checks/seq-depth.ja.md)

[0066](0066-sequence-item-report-filter.patch) は、同じファイルを変える 0065 の後に適用します。sequence item の報告のメソッドは、どの重大度でも `uvm_report_enabled` を確かめます。[検査手順と結果](../checks/item-report-filter.ja.md)

[0067](0067-try-next-item-reset.patch) は 0001 の後に適用します。選んだシーケンスが終わり、ほかに待つシーケンスがないとき、`try_next_item` は未処理の item の印を消します。[検査手順と結果](../checks/try-next-reset.ja.md)

[0068](0068-memory-location-offset.patch) は、同じファイルを変える 0012 の後に適用します。`uvm_mem::get_offset` は、マップでの指定した位置のアドレス単位を足します。[検査手順と結果](../checks/mem-location-offset.ja.md)

[0069](0069-register-field-by-name.patch) は 0001 の後に適用します。`uvm_reg::get_field_by_name` は、モデルをロックする前でもレジスターのフィールドを見つけます。[検査手順と結果](../checks/reg-field-by-name.ja.md)

[0070](0070-coverage-previous-models.patch) は、同じファイルを変える 0068 と 0069 の後に適用します。ブロック、レジスター、メモリーの `set_coverage` は、呼び出しの前に有効だったモデルを返します。[検査手順と結果](../checks/coverage-previous.ja.md)

[0071](0071-rights-unmapped.patch) は、同じファイルを変える 0070 と 0013 の後に適用します。メモリーのないマップに対して、メモリーの `get_rights` は警告し、仮想レジスターの `get_rights` はエラーを報告します。[検査手順と結果](../checks/rights-unmapped.ja.md)

[0072](0072-memory-sequence-names.patch) は 0001 の後に適用します。1つのメモリーのアクセスとウォークのシーケンスに、規格の既定の名前を与えます。[検査手順と結果](../checks/mem-seq-names.ja.md)

[0073](0073-memory-walk-exclusion.patch) は、同じファイルを変える 0072 の後に適用します。`uvm_mem_walk_seq` は、`NO_MEM_WALK_TEST` で外したブロックを飛ばします。[検査手順と結果](../checks/mem-walk-exclude.ja.md)

[0074](0074-register-item-index.patch) は 0001 の後に適用します。`uvm_reg_item` の `set_value` と `get_value` は、値の外の添字について警告し、配列を伸ばしません。[検査手順と結果](../checks/reg-item-index.ja.md)

[0075](0075-tlm-bus2reg-bytes.patch) は 0001 の後に適用します。`uvm_reg_tlm_adapter` の `bus2reg` は、データ長の分だけ変換し、バイトイネーブルがなければすべてのバイトを有効にし、短いバイトイネーブルの模様を繰り返します。[検査手順と結果](../checks/tlm-bus2reg-bytes.ja.md)

[0076](0076-vreg-byte-width.patch) は、同じファイルを変える 0071 の後に適用します。`uvm_vreg::get_n_bytes` を、メモリーの位置のバイト数の倍数にします。[検査手順と結果](../checks/vreg-n-bytes.ja.md)

[0077](0077-vreg-region.patch) は、同じファイルを変える 0076 の後に適用します。仮想レジスター配列をメモリー領域に記録し、メモリーマネージャーがその領域を解放しないようにし、メモリーを渡さない `implement` がその場で配列の大きさを変えるようにします。[検査手順と結果](../checks/vreg-region.ja.md)

[0078](0078-block-map-by-name.patch) は、同じファイルを変える 0070 の後に適用します。`uvm_reg_block::get_map_by_name` は、サブブロックのマップも見つけます。[検査手順と結果](../checks/block-map-by-name.ja.md)

[0079](0079-hdl-default-inherit.patch) は、同じファイルを変える 0078 の後に適用します。ブロックとレジスターファイルは、祖先の既定の設計の抽象度を受け継ぎます。[検査手順と結果](../checks/hdl-default-inherit.ja.md)

[0080](0080-reg-hook-order.patch) は、同じファイルを変える 0070 の後に適用します。レジスターの `pre_write` と `pre_read` のフックを、フィールドのフックより先に呼びます。[検査手順と結果](../checks/reg-hook-order.ja.md)

[0081](0081-hook-map.patch) は、同じファイルを変える 0080 と 0071 の後に適用します。フロントドアのアクセスは、pre のフックが設定したアドレスマップを使います。[検査手順と結果](../checks/hook-map.ja.md)

[0082](0082-memory-post-write-order.patch) は、同じファイルを変える 0081 の後に適用します。メモリーの `post_write` を、コールバックの後に呼びます。[検査手順と結果](../checks/mem-post-write-order.ja.md)

[0083](0083-memory-sample-count.patch) は、同じファイルを変える 0082 の後に適用します。メモリーのアクセスでは、アクセスした位置だけを標本化します。[検査手順と結果](../checks/mem-sample-count.ja.md)

[0084](0084-backdoor-inherit.patch) は、同じファイルを変える 0083 と 0081 の後に適用します。`get_backdoor` は、継承したバックドアをレジスターやメモリーに保存しません。[検査手順と結果](../checks/backdoor-inherit.ja.md)

[0085](0085-backdoor-read-predict.patch) は、同じファイルを変える 0084 の後に適用します。バックドアの読み出しが設計に残す値から、ミラーを予測します。[検査手順と結果](../checks/backdoor-read-predict.ja.md)

[0086](0086-backdoor-codec.patch) は 0001 の後に適用します。ユーザーバックドアの `encode` と `decode` のコールバックが返した値を使います。[検査手順と結果](../checks/backdoor-codec.ja.md)

[0087](0087-vreg-field-post-order.patch) は 0001 の後に適用します。仮想フィールドの post のメソッドを、コールバックの後に呼びます。[検査手順と結果](../checks/vreg-field-post-order.ja.md)

[0088](0088-predictor-target.patch) は、同じファイルを変える 0017 の後に適用します。`pre_predict` が選んだレジスターを標本化し、予測します。[検査手順と結果](../checks/predictor-target.ja.md)

[0089](0089-memory-bus-kind.patch) は、同じファイルを変える 0008 の後に適用します。メモリーのバーストのバス操作の種類を、READ か WRITE にします。[検査手順と結果](../checks/mem-bus-kind.ja.md)

[0090](0090-bus-partial-bits.patch) は、同じファイルを変える 0089 の後に適用します。バス操作の `n_bits` は、レジスターやメモリーの位置のビットだけを数えます。[検査手順と結果](../checks/bus-partial-bits.ja.md)

[0091](0091-predictor-byte-enables.patch) は、同じファイルを変える 0088 の後に適用します。幅の広いレジスターを、各バス操作のバイトイネーブルを使って予測します。[検査手順と結果](../checks/predictor-byte-enables.ja.md)

[0092](0092-memory-manager-policy.patch) は、同じファイルを変える 0077 の後に適用します。メモリーマネージャーは、割り当てモードと局所性に従います。[検査手順と結果](../checks/mam-policy.ja.md)

[0093](0093-field-byte-lanes.patch) は、同じファイルを変える 0002、0008、0090 の後に適用します。ほかのフィールドとバイトを共有しないフィールドを、単独でアクセスします。[検査手順と結果](../checks/field-byte-lanes.ja.md)

[0094](0094-event-waiters.patch) を適用すると、イベントのリセットで動かさなかったプロセスが、次のトリガーで進みます。[検査手順と結果](../checks/event-waiters.ja.md)

[0095](0095-glob-plus.patch) を適用すると、DPI なしでも、パターンの `+` が1文字以上に一致します。[検査手順と結果](../checks/glob-plus.ja.md)

[0096](0096-flush-settings.patch) は、同じファイルを変える 0011、0019、0020、0022、0023、0027、0043 の後に適用します。利用者が `flush` を呼ぶと、ポリシーの設定が既定値に戻ります。[検査手順と結果](../checks/flush-settings.ja.md)

[0097](0097-printer-columns.patch) は、同じファイルを変える 0096 の後に適用します。ツリーと行のプリンターが、型とサイズを印刷します。[検査手順と結果](../checks/printer-columns.ja.md)

[0098](0098-config-op.patch) は、同じファイルを変える 0041 の後に適用します。設定ごとに、値を設定する操作を実行します。[検査手順と結果](../checks/config-op.ja.md)

[0099](0099-component-rename.patch) は、同じファイルを変える 0098 の後に適用します。`set_name` でコンポーネントを改名できます。[検査手順と結果](../checks/component-rename.ja.md)

[0100](0100-core-service-base.patch) は、同じファイルを変える 0048 の後に適用します。規格のメソッドだけを実装したコアサービスを使えます。[検査手順と結果](../checks/core-service-base.ja.md)

[0101](0101-record-counts.patch) は、同じファイルを変える 0028、0038 の後に適用します。ストリームとレコーダーの数を正しく返します。[検査手順と結果](../checks/record-counts.ja.md)

[0102](0102-printed-names.patch) は、同じファイルを変える 0012、0062、0064 の後に適用します。規格に印刷された2つの名前を加えます。[検査手順と結果](../checks/printed-names.ja.md)

[0103](0103-event-cb-mode.patch) は、同じファイルを変える 0094 の後に適用します。イベントの無効なコールバックを飛ばします。[検査手順と結果](../checks/event-cb-mode.ja.md)

[0104](0104-mem-map-access.patch) は、同じファイルを変える 0012、0068、0070、0071、0081 から 0084 の後に適用します。1つのマップにあるメモリーにも、マップの権限が効きます。[検査手順と結果](../checks/mem-map-access.ja.md)

[0105](0105-region-end.patch) は、同じファイルを変える 0077、0092 の後に適用します。メモリー領域の直後のオフセットを拒否します。[検査手順と結果](../checks/region-end.ja.md)

[0106](0106-predictor-status.patch) は、同じファイルを変える 0017、0088、0091 の後に適用します。予測器が、すべてのバスワードの状態を見ます。[検査手順と結果](../checks/predictor-status.ja.md)

[0107](0107-relevant-limit.patch) は、同じファイルを変える 0062、0064、0102 の後に適用します。同じ時刻の `wait_for_relevant` の呼び出しをすべて数えます。[検査手順と結果](../checks/relevant-limit.ja.md)

[0108](0108-test-seq-skips.patch) は、同じファイルを変える 0072 の後に適用します。レジスターのシーケンスが飛ばすものを、規格に合わせます。[検査手順と結果](../checks/test-seq-skips.ja.md)

[0109](0109-hdl-ancestors.patch) は、同じファイルを変える 0012、0068 から 0071、0078 から 0085、0104 の後に適用します。上位ブロックごとに、その既定の設計抽象を使います。[検査手順と結果](../checks/hdl-ancestors.ja.md)

[0110](0110-payload-setters.patch) を適用すると、汎用ペイロードをセッターを通してアンパックします。[検査手順と結果](../checks/payload-setters.ja.md)

[0111](0111-none-verbosity.patch) を適用すると、冗長度 `UVM_NONE` のレポートを常に出します。[検査手順と結果](../checks/none-verbosity.ja.md)

[0112](0112-root-sequence.patch) は、同じファイルを変える 0065、0066 の後に適用します。親のないシーケンスは、自分自身をルートとして返します。[検査手順と結果](../checks/root-sequence.ja.md)

[0113](0113-packer-capacity.patch) は、同じファイルを変える 0025 の後に適用します。規格が定めるビット数を、パッカーにすべて詰められます。[検査手順と結果](../checks/packer-capacity.ja.md)

[0114](0114-frontdoor-clear.patch) は、同じファイルを変える 0069、0070、0080、0081、0084、0085、0109 の後に適用します。null を渡すと、レジスターのフロントドアが外れます。[検査手順と結果](../checks/frontdoor-clear.ja.md)

[0115](0115-phase-schedule-find.patch) は、同じファイルを変える 0048、0050、0051 の後に適用します。フェーズを、そのスケジュールから先に探します。[検査手順と結果](../checks/phase-schedule-find.ja.md)

[0116](0116-lock-order.patch) は、同じファイルを変える 0062 から 0064、0067、0102、0107 の後に適用します。ロックを、要求の順に許可します。[検査手順と結果](../checks/lock-order.ja.md)

[0117](0117-event-pool-defaults.patch) を適用すると、どのイベントプールにも `begin`、`accept`、`end` のイベントが見えます。[検査手順と結果](../checks/event-pool-defaults.ja.md)

[0118](0118-oneway-hash.patch) を適用すると、`uvm_oneway_hash` を表で計算します。[検査手順と結果](../checks/fast-functions.ja.md)

[0119](0119-glob-match.patch) は、マクロを移す元の 0095 の後に適用します。DPI なしの `uvm_re_match` で、式の先頭をまとめて比べます。[検査手順と結果](../checks/fast-functions.ja.md)

[0120](0120-packer-words.patch) は、同じファイルを変える 0025 の後に適用します。64ビットまでを一度に格納し、復元します。[検査手順と結果](../checks/fast-functions.ja.md)

[0121](0121-port-list.patch) は、同じファイルを変える 0039 の後に適用します。ポートの先の実装をリストに保存し、接続先の多い write を速くします。[検査手順と結果](../checks/fast-state.ja.md)

[0122](0122-lock-scan.patch) は、同じファイルを変える 0116 の後に適用します。ロックの要求がなければ、`grant_queued_locks` からすぐに戻ります。[検査手順と結果](../checks/fast-state.ja.md)

[0123](0123-callback-list.patch) は、同じファイルを変える 0021、0046 の後に適用します。コールバックがなければ、`get_all` からすぐに戻ります。[検査手順と結果](../checks/fast-state.ja.md)

[0124](0124-phase-domain.patch) は、同じファイルを変える 0048、0050、0051、0115 の後に適用します。呼び出しのたびに親をたどらず、フェーズのドメインを保存します。[検査手順と結果](../checks/fast-state.ja.md)

[0125](0125-resource-set.patch) は、同じファイルを変える 0013、0040、0043、0096、0097 の後に適用します。同じ名前のリソースを検索せずに、新しいリソースをプールに加えます。[検査手順と結果](../checks/fast-state.ja.md)

[0126](0126-override-scan.patch) は、同じファイルを変える 0037 の後に適用します。型も名前も違うファクトリのオーバーライドを、関数を呼ばずに飛ばします。[検査手順と結果](../checks/fast-state.ja.md)

[0127](0127-packer-arrays.patch) は、マクロを使う 0120 の後に適用します。配列、幅の広いフィールド、文字列、列全体を64ビットの語の単位で写します。[検査手順と結果](../checks/fast-functions.ja.md)

[0128](0128-sequence-library-static.patch) は、同じファイルを変える 0009 の後に適用します。シーケンスライブラリのサブタイプに登録したシーケンスが入り、静的に登録した型の削除がすべてのインスタンスに及びます。[検査手順と結果](../checks/seq-lib.ja.md)

[0129](0129-sequence-library-index.patch) は、同じファイルを変える 0009、0128 の後に適用します。シーケンスライブラリの添字の変数を、登録したシーケンスの範囲に制約します。[検査手順と結果](../checks/seq-lib.ja.md)

[0130](0130-sequence-library-no-sequencer.patch) は、同じファイルを変える 0009、0128、0129 の後に適用します。シーケンスライブラリをシーケンサーなしでも実行します。[検査手順と結果](../checks/seq-lib.ja.md)

[0131](0131-default-sequence-error.patch) は、同じファイルを変える 0062、0064、0102、0107、0116、0122 の後に適用します。シーケンスではない既定のシーケンスをエラーにします。[検査手順と結果](../checks/setting-reports.ja.md)

[0132](0132-hdl-paths-warning.patch) を適用すると、アクセスできない HDL のパスに、読み出しをせずに警告を1件出します。[検査手順と結果](../checks/hdl-paths.ja.md)

[0133](0133-quit-count-warning.patch) は、同じファイルを変える 0016 の後に適用します。固定した終了回数を変えようとすると警告します。[検査手順と結果](../checks/setting-reports.ja.md)

[0134](0134-glob-literal.patch) は、同じファイルを変える 0095、0119 の後に適用します。簡易記法で `*`、`+`、`?` のほかの文字をその文字として扱います。[検査手順と結果](../checks/glob-literal.ja.md)

[0135](0135-config-field-expression.patch) は、同じファイルを変える 0013、0125 の後に適用します。フィールド名が式の設定を見つけます。[検査手順と結果](../checks/config-field.ja.md)

0118 から 0127 は高速化パッチです。両モードで公式版のコードを置き換え、マクロはありません。

0001 から 0117 と 0128 から 0135 は修正パッチです。マクロがなければ公式版のコードがコンパイルされ、互換モードのビルドになります。
すべての修正を有効にするには `KIRIMA_UVM_FIX_ALL` を、一つだけなら `KIRIMA_UVM_FIX_FLAGS`、`KIRIMA_UVM_FIX_MASK`、`KIRIMA_UVM_FIX_ABORT`、`KIRIMA_UVM_FIX_FIFO`、`KIRIMA_UVM_FIX_VIRTUAL`、`KIRIMA_UVM_FIX_EXCLUDE`、`KIRIMA_UVM_FIX_MAP`、`KIRIMA_UVM_FIX_ENDIAN`、`KIRIMA_UVM_FIX_SEQ_API`、`KIRIMA_UVM_FIX_HDL_API`、`KIRIMA_UVM_FIX_ACTIVE_POLICY`、`KIRIMA_UVM_FIX_DECLS`、`KIRIMA_UVM_FIX_ABSTRACT`、`KIRIMA_UVM_FIX_UNPACK_ENUM`、`KIRIMA_UVM_FIX_SQR_IF_DEFAULT`、`KIRIMA_UVM_FIX_TYPE_ID`、`KIRIMA_UVM_FIX_PREDICTOR_NAME`、`KIRIMA_UVM_FIX_ROOT_NAME`、`KIRIMA_UVM_FIX_RADIX_ENABLED`、`KIRIMA_UVM_FIX_COPIER_NAME`、`KIRIMA_UVM_FIX_CB_DELETE`、`KIRIMA_UVM_FIX_SHOW_MAX`、`KIRIMA_UVM_FIX_MAX_DEPTH`、`KIRIMA_UVM_FIX_PACK_PAIR`、`KIRIMA_UVM_FIX_PACK_SIZE`、`KIRIMA_UVM_FIX_RECORD_INT`、`KIRIMA_UVM_FIX_SHALLOW`、`KIRIMA_UVM_FIX_LINK_FREED`、`KIRIMA_UVM_FIX_QUEUE_EMPTY`、`KIRIMA_UVM_FIX_FIELD_OP`、`KIRIMA_UVM_FIX_REPORT_RESET`、`KIRIMA_UVM_FIX_OBJECTORS`、`KIRIMA_UVM_FIX_HEARTBEAT`、`KIRIMA_UVM_FIX_TIME_NAME`、`KIRIMA_UVM_FIX_REPORT_VERBOSITY`、`KIRIMA_UVM_FIX_TR_STATE`、`KIRIMA_UVM_FIX_FACTORY_NAME`、`KIRIMA_UVM_FIX_STREAM_WARN`、`KIRIMA_UVM_FIX_PORT_BASE`、`KIRIMA_UVM_FIX_POOL_LOOKUP`、`KIRIMA_UVM_FIX_FREE_STREAM`、`KIRIMA_UVM_FIX_FIFO_PEEK`、`KIRIMA_UVM_FIX_POOL_PRECEDENCE`、`KIRIMA_UVM_FIX_REAL_RADIX`、`KIRIMA_UVM_FIX_DOMAINS_LIST`、`KIRIMA_UVM_FIX_CB_NEXT`、`KIRIMA_UVM_FIX_ABSTRACT_PARENT`、`KIRIMA_UVM_FIX_PHASE_READY_LIMIT`、`KIRIMA_UVM_FIX_ROOT_GUARD`、`KIRIMA_UVM_FIX_PHASE_FIND`、`KIRIMA_UVM_FIX_PHASE_WAIT`、`KIRIMA_UVM_FIX_OBJECTION_TOTALS`、`KIRIMA_UVM_FIX_TR_BEGIN_RECORD`、`KIRIMA_UVM_FIX_TLM2_PT_BW`、`KIRIMA_UVM_FIX_PHASE_RTE_THREADS`、`KIRIMA_UVM_FIX_START_ITEM_ERROR`、`KIRIMA_UVM_FIX_FINISH_ITEM_CHECK`、`KIRIMA_UVM_FIX_FINISH_ITEM_CALLS`、`KIRIMA_UVM_FIX_KILL_POST_HOOKS`、`KIRIMA_UVM_FIX_RESPONSE_REPORT_DEFAULT`、`KIRIMA_UVM_FIX_RESPONSE_DEPTH_CHECK`、`KIRIMA_UVM_FIX_STOP_SEQ_OBJECTION`、`KIRIMA_UVM_FIX_PUSH_SQR_DONE`、`KIRIMA_UVM_FIX_ARB_USER_ONE`、`KIRIMA_UVM_FIX_SEQ_DEPTH`、`KIRIMA_UVM_FIX_ITEM_REPORT_FILTER`、`KIRIMA_UVM_FIX_TRY_NEXT_RESET`、`KIRIMA_UVM_FIX_MEM_LOCATION_OFFSET`、`KIRIMA_UVM_FIX_REG_FIELD_BY_NAME`、`KIRIMA_UVM_FIX_COVERAGE_PREVIOUS`、`KIRIMA_UVM_FIX_RIGHTS_UNMAPPED`、`KIRIMA_UVM_FIX_MEM_SEQ_NAMES`、`KIRIMA_UVM_FIX_MEM_WALK_EXCLUDE`、`KIRIMA_UVM_FIX_REG_ITEM_INDEX`、`KIRIMA_UVM_FIX_TLM_BUS2REG_BYTES`、`KIRIMA_UVM_FIX_VREG_N_BYTES`、`KIRIMA_UVM_FIX_VREG_REGION`、`KIRIMA_UVM_FIX_BLOCK_MAP_BY_NAME`、`KIRIMA_UVM_FIX_HDL_DEFAULT_INHERIT`、`KIRIMA_UVM_FIX_REG_HOOK_ORDER`、`KIRIMA_UVM_FIX_HOOK_MAP`、`KIRIMA_UVM_FIX_MEM_POST_WRITE_ORDER`、`KIRIMA_UVM_FIX_MEM_SAMPLE_COUNT`、`KIRIMA_UVM_FIX_BACKDOOR_INHERIT`、`KIRIMA_UVM_FIX_BACKDOOR_READ_PREDICT`、`KIRIMA_UVM_FIX_BACKDOOR_CODEC`、`KIRIMA_UVM_FIX_VREG_FIELD_POST_ORDER`、`KIRIMA_UVM_FIX_PREDICTOR_TARGET`、`KIRIMA_UVM_FIX_MEM_BUS_KIND`、`KIRIMA_UVM_FIX_BUS_PARTIAL_BITS`、`KIRIMA_UVM_FIX_PREDICTOR_BYTE_ENABLES`、`KIRIMA_UVM_FIX_MAM_POLICY`、`KIRIMA_UVM_FIX_FIELD_BYTE_LANES`、`KIRIMA_UVM_FIX_EVENT_WAITERS`、`KIRIMA_UVM_FIX_GLOB_PLUS`、`KIRIMA_UVM_FIX_FLUSH_SETTINGS`、`KIRIMA_UVM_FIX_PRINTER_COLUMNS`、`KIRIMA_UVM_FIX_CONFIG_OP`、`KIRIMA_UVM_FIX_COMPONENT_RENAME`、`KIRIMA_UVM_FIX_CORE_SERVICE_BASE`、`KIRIMA_UVM_FIX_RECORD_COUNTS`、`KIRIMA_UVM_FIX_PRINTED_NAMES`、`KIRIMA_UVM_FIX_EVENT_CB_MODE`、`KIRIMA_UVM_FIX_MEM_MAP_ACCESS`、`KIRIMA_UVM_FIX_REGION_END`、`KIRIMA_UVM_FIX_PREDICTOR_STATUS`、`KIRIMA_UVM_FIX_RELEVANT_LIMIT`、`KIRIMA_UVM_FIX_TEST_SEQ_SKIPS`、`KIRIMA_UVM_FIX_HDL_ANCESTORS`、`KIRIMA_UVM_FIX_PAYLOAD_SETTERS`、`KIRIMA_UVM_FIX_NONE_VERBOSITY`、`KIRIMA_UVM_FIX_ROOT_SEQUENCE`、`KIRIMA_UVM_FIX_PACKER_CAPACITY`、`KIRIMA_UVM_FIX_FRONTDOOR_CLEAR`、`KIRIMA_UVM_FIX_PHASE_SCHEDULE_FIND`、`KIRIMA_UVM_FIX_LOCK_ORDER`、`KIRIMA_UVM_FIX_EVENT_POOL_DEFAULTS`、`KIRIMA_UVM_FIX_SEQ_LIB_STATIC`、`KIRIMA_UVM_FIX_SEQ_LIB_INDEX`、`KIRIMA_UVM_FIX_SEQ_LIB_NO_SEQUENCER`、`KIRIMA_UVM_FIX_DEFAULT_SEQ_ERROR`、`KIRIMA_UVM_FIX_HDL_PATHS_WARNING`、`KIRIMA_UVM_FIX_QUIT_COUNT_WARNING`、`KIRIMA_UVM_FIX_GLOB_LITERAL`、`KIRIMA_UVM_FIX_CONFIG_FIELD` のいずれかを定義します。
コマンドラインで `+define+` を渡すか、スイートのランナーで使うときは [`prepare_build.py`](../tools/prepare_build.py) に定義を `src/kirima/mode.svh` へ書き込ませます。

```sh
python3 tools/prepare_build.py "$SUITE" compat patches/0001-field-op-flags.patch patches/0002-field-write-mask.patch
python3 tools/prepare_build.py --mode fix "$SUITE" fix patches/0001-field-op-flags.patch patches/0002-field-write-mask.patch
python3 tools/prepare_build.py --mode fix --fix FLAGS "$SUITE" flags patches/0001-field-op-flags.patch
```

lock にはモードとマクロが記録されます。どのビルドもメッセージの行番号を変えてはならず、
この道具は [`check_lines.py`](../tools/check_lines.py) でそれを確かめます。

## ライセンス

| 対象 | ライセンス |
|---|---|
| 公式版に由来する行（削除行と前後の文脈を含む） | `Apache-2.0`。LLVM 例外は適用しません |
| Kirima UVM が追加した行 | [本プロジェクトのライセンス](../LICENSE)（`Apache-2.0 WITH LLVM-exception`） |

[LICENSE.txt](LICENSE.txt) と [NOTICE.txt](NOTICE.txt) は公式アーカイブから変更せずに収録しています。

## パッチの種類

| 種類 | 動作 | 書き方 | 効くモード |
|---|---|---|---|
| 高速化パッチ | 公式版と同じ。出力、乱数、実行順も変えない | 公式版のコードを置き換える | 互換モードと修正モード |
| 修正パッチ | 規格に合わせて変える | 変更を `` `ifdef KIRIMA_UVM_FIX_<項目> `` で囲み、マクロがなければ公式版のコードを使う | 修正モードのみ |

確認の基準は[開発計画](../docs/development-plan.ja.md#パッチの種類とモードの切り替え)にあります。

### 修正パッチが公式版のコードを残す方法

修正パッチは `src/kirima/fix_<項目>.svh` を追加し、その中の `` `ifdef `` で、修正後のコードのマクロと公式版のコードに展開されるマクロを切り替えます。
`KIRIMA_UVM_FIX_ALL` を定義したときに項目のマクロも定義されるのもこのファイルです。
公式版のファイルは、既存の空行かコメント行でこのファイルを読み込み、元の式や文の代わりにマクロを呼びます。
マクロがなければコンパイルされるのは公式版のコードで、どの行の番号も変わりません。
空行に文を足す方法は [0002](0002-field-write-mask.patch) を見てください。置き換える行にメッセージマクロがあってはなりません。
0001 は、すべての修正ファイルが読み込む `src/kirima/mode.svh` も追加するので、以降の修正パッチは 0001 を前提にします。

## パッチの書き方

- 変更ごとに1ファイルとし、適用順に `0001-<概要>.patch` のように番号を付けます。種類に関係なく一つの番号列にします。動作修正と高速化は同じパッチに混ぜません。
- 差分の前に、種類（`Kind: fix` か `Kind: performance`）、修正パッチではマクロ名（`Macro:`）、条項または高速化の対象、テスト ID、互換性への影響、行番号の保ち方（`Lines:`）、対応する上流の報告、取り外せる条件、上の表のライセンスを書きます。
- 高速化パッチには、公式版と同一であることを確かめた方法（等価性検査、全出力の比較、シードなど）を書きます。
- 変更する公式版のファイルの著作権表示とライセンス表示を残し、その直後にある空行かコメントだけの行を、Kirima UVM が変更したことと年、概要を示すコメントに置き換えます。行を足すと、以降のメッセージの行番号が変わるためです。
