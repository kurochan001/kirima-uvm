# Kirima UVM の作業一覧

[English](TODO.md) · [開発計画](docs/development-plan.ja.md) · [Fail 分析](docs/failures.ja.md) · [テスト別 CSV](docs/failures.csv)

**[互換モードと修正モードの2本立て](docs/development-plan.ja.md#目標と二つのモード)で進めます。両モードの前提となる [C0](checks/compat.ja.md) を終えました。互換モードのビルドは、判定、理由、全出力のすべてで公式版と一致しました。** C1 では[方針](docs/development-plan.ja.md#先に決める方針)を決め、[負荷の測定から高速化の対象を選びました](docs/load.ja.md)。C2 では、[最初の3つの高速化パッチ](checks/fast-functions.ja.md)でハッシュ、照合、パッカーを速くしました。C3 では、[さらに6つ](checks/fast-state.ja.md)でポート、シーケンサ、コールバック、フェーズ、config_db の set、ファクトリのオーバーライドを速くし、もう1つでパッカーの高速化を配列に広げました。[2つ目のシミュレータと、自作ではないテストベンチ](docs/load.ja.md#パッチの結果)でも測りました。次は、シミュレータとの協調が必要な費用です。
修正モードでは [M1 が完了し](checks/README.ja.md#全件比較)、M2 の [`MASK`](checks/mask.ja.md)、[`ABORT`](checks/abort.ja.md)、[`FIFO`](checks/fifo.ja.md)、[`MAP`](checks/map.ja.md)、[`ENDIAN`](checks/endian.ja.md)、[`EXCLUDE`](checks/exclude.ja.md)、[`VIRTUAL`](checks/virtual.ja.md) を修正しました。これで M2 は完了です。7課題のすべてのテストに結果があり、FIFO の1件は理由を付けて保留しました。M3 は [SEQ-API](checks/seq-api.ja.md)、[HDL-API](checks/hdl-api.ja.md)、[ACTIVE-POLICY](checks/active-policy.ja.md)、[DECLS](checks/decls.ja.md) から始め、[ABSTRACT](checks/abstract.ja.md) から [PREDICTOR-NAME](checks/predictor-name.ja.md) までの5つの BUILD の修正、[ROOT-NAME](checks/root-name.ja.md) から [LINK-FREED](checks/link-freed.ja.md) までの11の RECORD の修正、[QUEUE-EMPTY](checks/queue-empty.ja.md) から [PHASE-RTE-THREADS](checks/phase-rte-threads.ja.md) までの27の CORE の修正、[START-ITEM-ERROR](checks/start-item-error.ja.md) から [TRY-NEXT-RESET](checks/try-next-reset.ja.md) までの12の SEQ の修正、[MEM-LOCATION-OFFSET](checks/mem-location-offset.ja.md) から [FIELD-BYTE-LANES](checks/field-byte-lanes.ja.md) までの26の RAL の修正、[EVENT-WAITERS](checks/event-waiters.ja.md) から [CORE-SERVICE-BASE](checks/core-service-base.ja.md) までの CORE、RECORD、DPI、BUILD の7つの修正、[RECORD-COUNTS](checks/record-counts.ja.md) から [PAYLOAD-SETTERS](checks/payload-setters.ja.md) までの READ と TEXT の10の修正、[NONE-VERBOSITY](checks/none-verbosity.ja.md) から [PHASE-SCHEDULE-FIND](checks/phase-schedule-find.ja.md) までの READ と PACK の5つの修正、SEQ の [LOCK-ORDER](checks/lock-order.ja.md)、CORE の [EVENT-POOL-DEFAULTS](checks/event-pool-defaults.ja.md) を続けました。M0 では、公式版とその未変更のコピーで2,829件すべての結果が一致しました。
各段階の完了条件は[開発計画](docs/development-plan.ja.md#開発の順序)にあります。下の図は修正モードの段階です。

![M0 で入力を照合し、M1 から M3 で順に1件、45件、262件を調査。並行調査の73件を含めて M4 で全件を再測定する。](docs/diagrams/roadmap.ja.svg)

## 互換モードの作業

公式版と同一であることの確認方法は[開発計画](docs/development-plan.ja.md#互換モードの進め方)にあります。
高速化の比較は[測定計画](docs/performance.ja.md#測定計画)に沿って行い、テスト別一覧の381件とは別に進捗を管理します。

### C0 モードの切り替え

- [x] 0001 と 0002 を `` `ifdef KIRIMA_UVM_FIX_<項目> `` で囲む形に書き直し、パッチのヘッダに種類とマクロ名を加える。マクロ名を確定する。変更表示のコメントも、行を足さずに既存の空行かコメント行と置き換える。[修正パッチが公式版のコードを残す方法](patches/README.ja.md#修正パッチが公式版のコードを残す方法)
- [x] `prepare_build.py` にモード指定を加え、lock にモードと有効にしたマクロを記録する。
- [x] 別のライブラリで標準出力の全体を取り、ライブラリのディレクトリ名と一時パスだけを正規化して比べる道具を用意する。スイートは変更しない。[`full_output_uvm.py`](tools/full_output_uvm.py)
- [x] `src/` のすべての `new`、`fork`、乱数呼び出しを、囲む関数、乱数状態を戻す区間の内か外か、クラスとともに台帳にする。2020.3.2 のソースから作った[台帳](docs/compat-ledger.csv)です。高速化の調査報告が挙げたファイルは C1 で確認し直します。
- [x] 乱数状態、インスタンス数、起床順を定点で記録するプローブと、仮想メソッドの呼び出しを記録する派生クラスを用意する。[プローブ](checks/compat_probe.sv)
- [x] パッチ後の各ファイルで、メッセージマクロの行番号が公式版と同じことを自動で確かめる。`prepare_build.py` が [`check_lines.py`](tools/check_lines.py) を実行します。
- [x] わざと互換を壊した3つの版（一時オブジェクトを1つ消す、`#0` を1つ落とす、乱数状態を戻す区間の外で `new` を1つ足す）を、全出力の比較かプローブで検出できることを確かめる。3つのシードで[プローブが3つとも検出しました](checks/compat.ja.md#わざと互換性を壊したビルド)。
- [x] マクロなしのビルドが公式版と2,829件の判定、理由、全出力で同一であること、修正モードのビルドが現在の 0001 + 0002 と同じ判定・理由になることを確かめる。[どちらも一致しました](checks/compat.ja.md#全件)。全出力は、出力のある2,517件すべてで一致しました。

### C1〜C3 高速化

- [x] 一時コピーで32ビットの格納・復元を試し、[予備実験の結果](docs/performance.ja.md)を記録する。全32通りの開始位置で格納データを照合する。
- [x] [先に決める方針](docs/development-plan.ja.md#先に決める方針)の8項目を決める。
- [x] 件数を変えられる小さな負荷と測定ツールを用意し、関数ごとの内訳から対象を選んで、関数と状態を持つ処理に分ける。2020.3.1 での[結果と8つの対象](docs/load.ja.md)です。
- [ ] 2020.3.2 で[負荷](docs/load.ja.md)を測り直し、対象と順番を確定する。ぶれの小さいホストで時間も記録する。命令数と関数ごとの内訳は測り終え、対象は変わらなかった。ぶれの小さいホストでの時間が残る。
- [x] 実際のテストベンチを1つ以上選び、コンパイル、シミュレーション、合計の時間と最大常駐メモリを測る。[VeeR EL2 のデータメモリのテストベンチ](docs/load.ja.md#自作ではないテストベンチ)で測りました。
- [x] `uvm_oneway_hash` の表引き化を最初の高速化パッチにする。公式版と高速版の関数本体を機械的に切り出し、等価性検査と全出力の比較で確かめる。[0118](checks/fast-functions.ja.md) です。
- [x] パッカーの負荷、パッチ、コマンド、出力の検査方法を版管理して実験を再現できるようにする。幅の混在と容量の境界を試す。[0120](checks/fast-functions.ja.md) です。
- [x] パッカーの関数本体を公式版と高速版からそれぞれ機械的に切り出し、すべての入力で出力が同じであることをフォーマル検証で示す。切り出した関数とライブラリ内の本物をシミュレーションで照合する。[モデル](checks/fast-functions.ja.md)は、136ビットの列で大きさ0から64までを調べます。それ以外は、今も公式版のループが処理します。
- [x] 乱数の安定性の対照例を用意する。ライブラリ内でオブジェクトを1つ余分に生成した試作版で、差を検出できることを確かめる。[プローブと乱数による呼び出し](checks/fast-state.ja.md)が、それぞれ1つずつ検出しました。
- [x] config_db とファクトリの API 呼び出し列を乱数で作り、両版の戻り値と出力を比べる差分テストを用意する。アクセス記録とトレース出力の対照例も加える。[`api_sequences.sv`](checks/fast-state.ja.md) です。
- [x] 移植可能な変更を kirimasim と別のシミュレータで比較する。高速化パッチの前後で、両モードの全件検証を行う。[Verilator](docs/load.ja.md#パッチの結果) ですべての負荷を測り、全件検証は 0120、0125、0127 までのビルドで行いました。
- [x] 残るシミュレータ側の処理時間を kirimasim と連携して調べる。ライブラリだけ、シミュレータだけ、両方を変更した場合を同じ基準と比べる。[2つの公開版と2つのライブラリ](docs/simulator-costs.ja.md)を比べました。kirimasim には変更を加えていません。
- [x] 0001 から 0127 の互換モードのビルドを両方のシミュレータで評価し、再現の方法、比べた範囲、確認していないことを書く（C4）。[評価のページ](docs/compatible-build.ja.md)です。

## 修正モードの作業

### M0〜M1 で行ったこと

- [x] 公式版での既存の測定結果と原因台帳を照合し、Fail 381件を振り分ける。
- [x] 公式版で `FLAGS` の[不一致例 PACK + UNPACK](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests/u05/test_field_op_rejects_combined_pack_unpack_flags.sv)と[対照例 COPY + COMPARE](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests/u05/test_field_op_rejects_combined_copy_compare_flags.sv)を既定シード・1・73で再現する。
- [x] M0 で公式版の再実行手順を確かめ、変更を加えていない比較用ビルドで結果が一件ずつ一致することを[確認する](docs/failures.ja.md#変更版との比較)。
- [x] 5.7.2.2 とテストの期待値を照合し、追加の対照例を決める。操作ビットを含まない `UVM_CHECK_FIELDS` でエラー数が増えないことを必ず含める。
- [x] 公式版の行を含む[パッチの置き場所とライセンスの表示](patches/README.ja.md)を決める。
- [x] 最初のパッチを push する前に、公式版の `LICENSE.txt` と `NOTICE.txt` を `patches/` に加え、パッチの記載項目と変更したファイルの表示を確認する。
- [x] `uvm_field_op::set` の判定だけを変え、両方の組み合わせでエラー数が増えることを確認する。`flush()` 後に各テストで `UVM_RECORD` と `UVM_SET` をそれぞれ使えることも確かめる。
- [x] 全件の前後比較と第2シミュレータの対照結果を残す。M1 の完了条件を満たしてから `MASK` に進む。

### 優先順位と調査内容

調査の単位は3種類あります。CSV の1行がテスト1件、同じ分類と説明を持つテストが1組、
まとめて調査する対象が1項目（`task`）です。たとえば `FIFO` は12件が同じ説明を共有する1項目です。

| 段階 | 優先 | 項目数 | 件数 | 説明の組数 | 先に確認すること |
|---|---|---:|---:|---:|---|
| M1 | P0 | 1 | 1 | 1 | [複合フラグの判定](docs/development-plan.ja.md#m1-で何を確かめるか)と対照例 |
| M2 | P1 | 7 | 45 | 10 | 意図しない書き込みや処理順序の違い |
| M3 | P2 | 7 | 262 | 146 | API の違いと、ビルド後に表れる動作差 |
| M0 から並行 | R | 5 | 73 | 50 | 規格の解釈67件、DPI の条件3件、公式版の公表差異3件 |
| 合計 | | 20 | 381 | 207 | 修正済みの FLAGS を含む当初の件数 |

### 項目別の確認内容

| 優先 | CSV の task | 件数 | 説明の組数 | 調べること・完了時に示すこと |
|---|---|---:|---:|---|
| P0 | `FLAGS` | 1 | 1 | 5.7.2.2 の複合フラグ判定を最小の変更で検証する。エラー件数と再利用を確認する。 |
| P1 | `MASK` | 1 | 1 | [修正済み](checks/mask.ja.md)。マスク、DUT の値、ミラーを別々に確認。 |
| P1 | `ABORT` | 1 | 1 | [修正済み](checks/abort.ja.md)。F.7.3.2 の終了処理で、子、親、コールバック、終了状態の順序と要約の回数を記録。 |
| P1 | `FIFO` | 12 | 1 | 11件を[修正済み](checks/fifo.ja.md)。生成、`build()`、書き込み、更新、ミラーを DUT のキューと照合。残る1件は run フェーズでコンポーネントを生成して `ILLCRT` で止まるため、テストの見直しに回す。 |
| P1 | `MAP` | 17 | 2 | [修正済み](checks/map.ja.md)。ルートより狭い子マップと広い子マップで、実効幅、変換、バス操作を確認。 |
| P1 | `ENDIAN` | 12 | 3 | [修正済み](checks/endian.ja.md)。分割、全幅、フィールドのアクセスで、データ、アドレス、読み出しの順序を両方のバイト順で確認。 |
| P1 | `EXCLUDE` | 1 | 1 | [修正済み](checks/exclude.ja.md)。除外の種類ごとに、レジスタとメモリへのアクセスと `reset_blk` の呼び出しを数えた。 |
| P1 | `VIRTUAL` | 1 | 1 | [修正済み](checks/virtual.ja.md)。修正モードでは直接生成がコンパイルエラーになり、派生クラスとファクトリの上書きは使えることを確認。 |
| P2 | `SEQ-API` | 14 | 1 | [修正済み](checks/seq-api.ja.md)。Verilator で確認。kirimasim はこのクラスの2つの構文に対応していない。 |
| P2 | `HDL-API` | 13 | 1 | 12件を[修正済み](checks/hdl-api.ja.md)。13件目は [HDL-ANCESTORS](checks/hdl-ancestors.ja.md) で修正した。 |
| P2 | `BUILD` | 38 | 17 | 28件を修正済み。[L008](checks/active-policy.ja.md)、[宣言の6グループ](checks/decls.ja.md)、[2つの抽象クラス](checks/abstract.ja.md)（L131、L148）、[`uvm_unpack_enum`](checks/unpack-enum.ja.md)（L147）、[`uvm_sqr_if_base` の既定値](checks/sqr-if-default.ja.md)（L093）、[4つの `type_id`](checks/type-id.ja.md)（L011）、[登録のないバス型の予測器](checks/predictor-name.ja.md)（L014）、[規格のメソッドだけのコアサービス](checks/core-service-base.ja.md)（L156）。判断待ちは、4つ目の引数の対照6件が頼る `` `uvm_record_attribute `` の4つ目の引数（L007、6件）と、テストがスレーブの基底クラスも要約から読む双方向ポートの既定値（L088）。保留は、列挙型の配列のフィールドマクロ（L021、3件）。規格は `T` に配列の型を渡すが、マクロには要素の型が必要で、kirimasim はクラスのプロパティーについて `type(ARG[0])` を受け付けない。 |
| P2 | `RAL` | 73 | 49 | 70件を修正した。M2 の修正で6件が一致した。[0004](checks/fifo.ja.md)（L055、L056）、[0007](checks/map.ja.md)（L125、L128）、[0008](checks/endian.ja.md)（L127）。続いて [メモリーの位置のオフセット](checks/mem-location-offset.ja.md)（L010）、[フィールドの名前での検索](checks/reg-field-by-name.ja.md)（L023、L057）、[`set_coverage` が返す値](checks/coverage-previous.ja.md)（L110、L112、L122、L124）、[メモリーのないマップでのアクセス権](checks/rights-unmapped.ja.md)（L123、L135）、[1つのメモリーのシーケンスの名前](checks/mem-seq-names.ja.md)（L152、L153）、[ブロックのウォークの除外](checks/mem-walk-exclude.ja.md)（L155）、[レジスターの item の値の添字](checks/reg-item-index.ja.md)（L136）、[`bus2reg` のバイト](checks/tlm-bus2reg-bytes.ja.md)（L139、L140、L141）、[仮想レジスターの幅](checks/vreg-n-bytes.ja.md)（L060）、[仮想レジスターの領域](checks/vreg-region.ja.md)（L114、L132、L134）、[サブブロックのマップの名前での検索](checks/block-map-by-name.ja.md)（L109）、[受け継ぐ HDL の既定値](checks/hdl-default-inherit.ja.md)（L046、L051）、[レジスターとフィールドのフックの順](checks/reg-hook-order.ja.md)（L049、L050）、[フックが変えるアドレスマップ](checks/hook-map.ja.md)（L048、L119）、[メモリーの `post_write`](checks/mem-post-write-order.ja.md)（L118）、[メモリーのカバレッジの標本化](checks/mem-sample-count.ja.md)（L111）、[継承したバックドア](checks/backdoor-inherit.ja.md)（L120）、[バックドアの読み出しの後のミラー](checks/backdoor-read-predict.ja.md)（L142）、[ユーザーバックドアの符号化](checks/backdoor-codec.ja.md)（L058、L059）、[仮想フィールドの post のメソッド](checks/vreg-field-post-order.ja.md)（L133）、[`pre_predict` が選ぶレジスター](checks/predictor-target.ja.md)（L137）、[バーストの操作の種類](checks/mem-bus-kind.ja.md)（L053）、[バス操作のビット数](checks/bus-partial-bits.ja.md)（L054）、[予測器での幅の広いレジスターのバイトイネーブル](checks/predictor-byte-enables.ja.md)（L138）、[メモリーマネージャーの割り当てのポリシー](checks/mam-policy.ja.md)（L009、L115、L116、L117）、[自分のバイトを持つフィールド](checks/field-byte-lanes.ja.md)（L047）を修正した。残る3件は保留する。2件はワードアドレスのマップのアドレス単位を調べる（L052）。18.2.4.6 はこれを `get_n_bytes` とし、その既定はルートまでの最も狭いバスの幅だが、ライブラリーはマップ自身の幅でオフセットを数えるので、変えると既存のマップのレジスターの位置が動く。1件（L055）は、テストが run フェーズで予測器を作り、`uvm_component` のコンストラクターが[止める](checks/fifo.ja.md)。 |
| P2 | `SEQ` | 28 | 13 | 26件を修正した。[`start_item` の引数の検査の重大度](checks/start-item-error.ja.md)（L018）、[`finish_item` の引数の検査](checks/finish-item-check.ja.md)（L016）、[`finish_item` が呼ぶシーケンスのメソッド](checks/finish-item-calls.ja.md)（L012）、[kill したシーケンスの post フック](checks/kill-post-hooks.ja.md)（L017）、[応答キューのエラー報告の既定値](checks/response-report-default.ja.md)（L040）、[止めたシーケンスの自動の異議](checks/stop-seq-objection.ja.md)（L043）、[push sequencer の要求の FIFO](checks/push-sqr-done.ja.md)（L019）、[候補が1つのユーザー調停](checks/arb-user-one.ja.md)（L095）、[計算した深さ](checks/seq-depth.ja.md)（L092）、[有効でない item の報告](checks/item-report-filter.ja.md)（L091）、[選んだシーケンスが終わった後の `try_next_item`](checks/try-next-reset.ja.md)（L094）。L041 の2件は[深さの検査](checks/response-depth-check.ja.md)で期待どおりの行を出すが、期待するエラーをスイートが宣言していない。最後の修正で、[ロックを要求の順に](checks/lock-order.ja.md)、先に許可したアイテムが完了してから許可する（L042）。 |
| P2 | `RECORD` | 32 | 21 | 31件を修正した。[プリンターの最上位の名前](checks/root-name.ja.md)（L106）、[基数の設定](checks/radix-enabled.ja.md)（L104）、[`uvm_copier` の既定の名前](checks/copier-name.ja.md)（L102）、[コールバックの削除](checks/cb-delete.ja.md)（L143）、[メッセージの上限0](checks/show-max.ja.md)（L098）、[最大を超えた深さ](checks/max-depth.ja.md)（L103）、[`UVM_PACK` とアンパック](checks/pack-pair.ja.md)（L144）、[パッカーの大きさの上限](checks/pack-size.ja.md)（L044、L101）、[`` `uvm_record_int `` のレコーダーのメソッド](checks/record-int.ja.md)（L061）、[浅い再帰の方針](checks/shallow.ja.md)（L096、L099、L105）、[解放後のリンク](checks/link-freed.ja.md)（L006）、[`flush` が戻す設定](checks/flush-settings.ja.md)（L045、L097、L100、L107、L108）、[ツリー形式と行形式のプリンターの型と大きさ](checks/printer-columns.ja.md)（L013）。`sprint` と `compare` は最上位の処理のたびに `flush` を呼ぶので、設定を戻すのは利用者が呼んだときだけにした。L145 は、BUILD のグループ L007 も必要とする B.2.3.1 の `` `uvm_record_attribute `` の読み方を待っている。|
| P2 | `CORE` | 64 | 44 | 59件を修正した。[空のキューからの取り出し](checks/queue-empty.ja.md)（L036、L083）、[フィールド操作の状態の検査](checks/field-op.ja.md)（L025、L026）、[レポートハンドラーの組のリセット](checks/report-reset.ja.md)（L032、L072）、[異議を出しているオブジェクトの一覧](checks/objectors.ja.md)（L081）、[ハートビート](checks/heartbeat.ja.md)（L064、L080）、[`uvm_time` の既定の名前](checks/time-name.ja.md)（L069、L086）、[パッケージのレポート関数の既定の冗長度](checks/report-verbosity.ja.md)（L159）、[トランザクションのアクティブ状態](checks/tr-state.ja.md)（L028、L029、L030）、[ファクトリーの名前での検索](checks/factory-name.ja.md)（L033、L034）、[初期化されていないストリームの警告](checks/stream-warn.ja.md)（L074）、[ポートの型の名前、接続の検査、既定の番号](checks/port-base.ja.md)（L027、L071、L084）、[リソースプールの検索](checks/pool-lookup.ja.md)（L149、L150）、[コンポーネントのストリームの解放](checks/free-stream.ja.md)（L089）、[FIFO の peek の `get_ap` への出力](checks/fifo-peek.ja.md)（L037）、[`get_by_name` の優先度](checks/pool-precedence.ja.md)（L062）、[実数フィールドの基数](checks/real-radix.ja.md)（L065）、[ドメインの一覧](checks/domains-list.ja.md)（L076）、[最後の callback の後のイテレーター](checks/cb-next.ja.md)（L035）、[親のない抽象コンポーネント](checks/abstract-parent.ja.md)（L075）、[`ready_to_end` の繰り返しの既定の上限](checks/phase-ready-limit.ja.md)（L063）、[探すフェーズのノードでの `find`](checks/phase-find.ja.md)（L077）、[`UVM_PHASE_UNINITIALIZED` との `UVM_EQ` と `UVM_NE`](checks/phase-wait.ja.md)（L160）、[伝播モード0での中間のオブジェクトの合計](checks/objection-totals.ja.md)（L082）、[トランザクションの開始時の記録](checks/tr-begin-record.ja.md)（L031）、[入れ子の passthrough initiator ソケットを通る後ろ向きの経路](checks/tlm2-pt-bw.ja.md)（L085）、[`phase_ready_to_end` で作ったスレッド](checks/phase-rte-threads.ja.md)（L090）、[リセットしたイベントを待つプロセス](checks/event-waiters.ja.md)（L078）、[自動設定の操作](checks/config-op.ja.md)（L039）、[コンポーネントの改名](checks/component-rename.ja.md)（L024）。L032 のもう1件と、[ルートのエラー検査](checks/root-guard.ja.md)を当てた L066 の2件は期待どおりの行を出すが、期待するエラーをスイートが宣言していないので失敗する。L158 のテストは 0035 で Verilator では一致するが、kirimasim では一致しない。kirimasim は static な関数の前の引数に依存する既定の引数を、前の呼び出しの値で評価する。[イベントプールの既定のイベント](checks/event-pool-defaults.ja.md)（L079）は、プールの中身を調べたときにだけ加えるので、既存のテストの乱数は変わらない。テストの見直し待ち：閉じたデータベースのストリーム（L073）。IEEE 1800.2-2020 7.1.4.1 では null を返すが、`test_policy_plugins_alternate_copy_and_record_without_redefining_the_object` は `open_db` を呼ばずにストリームを開き、公式版がデータベースを自分で開くために通っている。このテストに `open_db` の呼び出しを1つ足せば、修正の有無にかかわらず一致する。残りの基底クラス、報告、TLM、リソース等を条項ごとに分ける。 |
| R | `PACK` | 3 | 3 | [修正済み](checks/packer-capacity.ja.md)。パッカーは2つの位置の分として64ビット多く持つ。直接の復元と、バイト配列、int 配列を通した復元を確かめた。 |
| R | `DPI` | 3 | 2 | 1件を修正した。[簡易パターンの `+`](checks/glob-plus.ja.md)（L157）。残る2件（L067）はコマンドラインを読む。DPI がないとライブラリーからは読めない。 |
| R | `DEVIATION` | 3 | 2 | 保留する。2件（L038）は、フィールドマクロのないコンポーネントにもリソースが届くことを求める。ライブラリーは既定では登録した名前だけを探し、これは文書に書かれた違い。[ライブラリーの strict モードにすると](checks/config-op.ja.md#制限)2件とも一致する。1件（L129）は、レジスターが別のマップだけにあっても、`get_local_map(null)` がブロックの既定のマップを返すことを求める。ライブラリーはその別のマップを返し、マップを指定しない読み書きがこれに頼っている。 |
| R | `READ` | 53 | 34 | 21件を修正した。[無効にしたイベントのコールバック](checks/event-cb-mode.ja.md)（I020）、[1つのマップにあるメモリーのアクセス](checks/mem-map-access.ja.md)（I008、I029）、[メモリー領域の直後のオフセット](checks/region-end.ja.md)（I030）、[幅の広いレジスターで失敗したワード](checks/predictor-status.ja.md)（I035）、[`wait_for_relevant` の回数の上限](checks/relevant-limit.ja.md)（I025）、[レジスターのシーケンスが飛ばすもの](checks/test-seq-skips.ja.md)（I043、I044）、[上位ブロックの既定の設計抽象](checks/hdl-ancestors.ja.md)（I032）、[アンパックしたペイロードのセッター](checks/payload-setters.ja.md)（I006）、[止められないレポート](checks/none-verbosity.ja.md)（I046）、[親のないシーケンスのルート](checks/root-sequence.ja.md)（I004）、[レジスターのフロントドアの解除](checks/frontdoor-clear.ja.md)（I002）、[`find` が探すスケジュール](checks/phase-schedule-find.ja.md)（I014）。テストの見直しを待つものは、ブロッキングのソケットにノンブロッキングのソケットを挙げた規格の一覧（I007）、説明と食い違う期待値（I012）、違反を知らせるエラーまで禁じるソケットの検査（I021）、引用符のない文字列も求めるレコーダーの検査（I037）。残りは公式版の読み方のままにする。SystemVerilog は `output` 引数を必ず書き戻す（I001）。仮想フィールドのコールバックの条項が互いに矛盾する（I009）。概要の文が、クラスの宣言（I010、I033、I034）やメソッドの説明（I018）と合わない。設定と同じ冗長度を「より低い」に含めるか（I011）。省略と明示の `UVM_NO_HB_MODE` は区別できない（I013）。ストリームがないときの既定の記録（I016）。`try_next_item` がいまの待ち方に頼っている（I024）。深さの上限は [MAX-DEPTH](checks/max-depth.ja.md) に従う（I026）。読み出し専用フィールドへのバックドアの書き込み（I027）。優先度が等しいときの順序は、適用される設定も左右する（I041）。正規表現の選択（I040）には DPI が必要。 |
| R | `TEXT` | 11 | 9 | 4件を修正した。[ストリームとレコーダーの数](checks/record-counts.ja.md)（I017）、[規格に印刷された2つの名前](checks/printed-names.ja.md)（I023、I042）、[共有メモリーを外すリソース](checks/test-seq-skips.ja.md)（I045）。残りは、宣言がそれ自身の説明と合わず、印刷どおりにすると既存のコードが壊れるので、そのままにする。プールを返す `get_global`（I005）、`string` を返す `get_schedule`（I019）、関数の `all_dropped`（I022）、戻り値の型がない複製のメソッド（I028）、符号なし10進の基数の `%u`（I015、SystemVerilog では書式なしデータの指定）。 |
| | 合計 | 381 | 207 | 各テストの担当は1つ |

### 索引にない発見

- [x] 1バイトより広いバスを持つバイトアドレスのマップで、フィールド単位のアクセスは、飛ばすバス語の数をそのままアドレス単位でレジスタのアドレスに足します。4バイトのバス上の64ビットのレジスタで2番目の語にあるフィールドは、`'h24` ではなく `'h21` に行きます。[ENDIAN の対照](checks/endian.ja.md#限界)で見つけたもので、スイートにはこれを確かめるテストがありません。[FIELD-BYTE-LANES](checks/field-byte-lanes.ja.md) で修正しました。
- [x] 索引は、kirimasim で失敗したテストの一覧です。スイートは、このほかに16件についてもライブラリに原因があると記録しています。kirimasim では動かないか、1件だけは一致するテストです。Verilator で確かめながら15件を修正しました。[シーケンスライブラリ](checks/seq-lib.ja.md)（9件）、[既定のシーケンスと終了回数](checks/setting-reports.ja.md)（3件）、[HDL のパス](checks/hdl-paths.ja.md)（1件）、[簡易記法](checks/glob-literal.ja.md)（1件）、[フィールド名の式](checks/config-field.ja.md)（1件）です。残る1件はリソースの変更を待つプロセスのテストで、公式版でも両方のシミュレータで一致するため、修正を確かめる手段がありません。既定のシーケンスの2件は期待する行を出しますが、新しいエラーを宣言していないので、今も失敗と数えられます。
- [x] すべての修正を有効にして全件を再測定し、章ごとの結果、残る失敗、限界をまとめます（M4）。[修正モードのビルドの評価](docs/fix-build.ja.md)を見てください。
- [ ] 公開するかどうかを、モードごとに決めます。

### 1件ずつ進める手順

C0 の後に作る修正パッチは、最初から `` `ifdef `` で囲み、互換モードのビルドが公式版と同一のままであることも確かめます。

1. CSV を `task`、次に `group` で絞り、代表テストと正常な対照例を選ぶ。同じ説明でも異なる原因があれば作業を分ける。
2. 条項、期待値の根拠、公式版の観測値、別の説明を棄却できる条件を記録する。人の確認が必要なら判断を保留する。
3. 変更ごとに担当者、対象 ID、前後の結果、互換性への影響、残る差と判断を記録する。複数のテストを直したときも、各 ID の結果を残す。
4. 公式版の初期 CSV は保持し、進捗は別の比較結果で追う。調査後の行き先はライブラリ修正、規格確認、テスト再検討、シミュレータの再現例、環境条件の明記から選ぶ。
