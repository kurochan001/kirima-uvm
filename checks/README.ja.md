# M1 操作フラグの検査

[English](README.md) · [M1 の計画](../docs/development-plan.ja.md#m1-で何を確かめるか) · [全件比較](../docs/failures.ja.md#変更版との比較) · [図で読む検証結果](../docs/verification-guide.ja.md)

同じ変更を二つの方法で調べます。フォーマル検証ではエラーを出す条件を調べます。
シミュレーションでは実際にライブラリを呼び、エラー数の変化と `flush()` 後の再利用を確認します。
どちらも既存の2,829件とは別の検査です。

## 期待する差

5.7.2.2 の検査では COPY、COMPARE、PRINT、RECORD、PACK、UNPACK、SET の7操作を組み合わせます。
変更案 B は、2操作以上を選択するとエラーを報告する想定です。
[公式版 A の判定式](../docs/development-plan.ja.md#m1-で何を確かめるか)には、さらに COPY を含むという条件があります。
次の表は判定式から求めた予測です。

| 選択した操作 | 組み合わせ数 | A のエラー | B のエラー |
|---|---:|---|---|
| 0個または1個 | 8 | なし | なし |
| 複数で COPY を含む | 63 | あり | あり |
| 複数で COPY を含まない | 57 | なし | あり |

## 実行結果（2026年12月21日）

Linux x86-64、`UVM_NO_DPI`、既定シードで、公式版 A と [0001](../patches/0001-field-op-flags.patch) 適用後の B を調べました。
各組を単独と `UVM_CHECK_FIELDS` 併用で試すため、見逃し57通りは114回に相当します。

| 検査 | A | B |
|---|---|---|
| kirimasim 0.7.0 の256回の操作指定 | エラー126回、見逃し114回 | エラー240回、見逃し0回 |
| Verilator 5.054 の256回の操作指定 | エラー126回、見逃し114回 | エラー240回、見逃し0回 |
| `flush()` 後の RECORD 再利用 | 256回成功 | 256回成功 |
| kirimasim の既存48件 | 一致32件、差16件 | 一致33件、差15件 |

エラーの ID は全て `UVM/FIELD_OP/SET_BAD_OP_TYPE` でした。報告された操作の組も A は63通り、B は120通りで、各2回でした。
kirimasim で A と B の予測を入れ替えた場合は、どちらも114回の不一致でテストが失敗しました。

[固定スイート](../docs/failures.ja.md#再現方法)の `tests/` で `uvm_field_op` を含む .sv ファイル42件と代表8件の和集合を実行しました。
制限時間は各900秒です。`PACK + UNPACK` だけが一致に変わり、他47件の判定と記録された理由は同じでした。
パッチなしのコピーでは48件全てが A と一致しました。逆適用でも公式版のファイルを復元できました。
別途実行した2,829件の結果は[全件比較](#全件比較)にまとめました。

同じモデルを深さ2、仮定なしで検査しました。下記の固定版で、フォーク版は CaDiCaL 3.0.1、
native 版は slang 12.2.0 と Z3 5.3.3 を使いました。両方で `ap_rule` と `ap_delta` は
`BOUNDED_SAFE`、4件の cover は全てサンプル0で `COVERED` でした。
VCD と JSON で確認した入力は順に `0x500`、`0x005`、`0x80002`、`0x800` です。

検出能力を確かめるため、一時コピーの B の式を `assign error_b = selected[0] && !single_op;`
に戻すと、両方で2件とも `FAILED` になりました。例えば `ap_rule` の反例はフォーク版で
`0xc00`、native 版で `0x854` でした。どちらも COPY を含まない複数指定です。

| SHA-256 | 値 |
|---|---|
| kirimasim 0.7.0 Linux x86-64 | `c20cbe610f47766eed6e649af08620c7546619a7f4b1af62853283411baa0cb3` |
| B `content_sha256` | `4ac259d956578900cce788342997f967072dd90d0fa00900702cb1dc45192678` |

この結果は、1行足して常に有効だった[以前の 0001](https://github.com/kurochan001/kirima-uvm/blob/c30fd19/patches/0001-field-op-flags.patch)によるものです。
C0 で 0001 は行番号を変えない修正モードのパッチになりました。B は下のように `--mode fix --fix FLAGS` で作ります。
現在の内容の SHA-256 は `c7c246a4eb2ddfd3106a8514e667ecd5ca3ac91c23ae13f96ca4729efe165ff8` です。
判定と理由が変わらないことは [C0 の比較](compat.ja.md)で確かめています。

## 全件比較

2026年12月21日、同じ Linux x86-64 環境で両版に2,829件ずつ実行しました。
[固定スイート](../docs/failures.ja.md#再現方法)と上表の kirimasim 0.7.0 配布版を使用し、
両版とも4並列、既定シード、`UVM_NO_DPI`、各900秒にそろえました。
全 ID と入力ハッシュをスイートと照合し、ランナー、実行ファイル、判定設定の一致も確認しました。

| 版 | 一致 | 不一致 | 未対応 | 計 |
|---|---:|---:|---:|---:|
| A 公式版 2020.3.2 | 2,279 | 380 | 170 | 2,829 |
| B パッチ 0001 適用 | 2,280 | 379 | 170 | 2,829 |

変化は `u05/test_field_op_rejects_combined_pack_unpack_flags` の不一致から一致への1件だけでした。
残り2,828件は記録された理由まで一致し、新たな失敗や未対応への後退はありません。
未対応170件のうち61件は DPI が必要なため実行を省略し、109件はシミュレータの未対応機能です。
未対応は一致数に含めていません。

### 過去の基準値との差

[過去の公式版の記録](../docs/failures.ja.md)は macOS arm64 で一致2,314件、不一致381件、未対応134件でした。
今回の Linux 配布版は同じ 0.7.0 でも[過去の測定ビルドより123コミット前](https://github.com/kurochan001/kirimasim/compare/2171f3d256e4...1e4bf8f73a0c08eca301e146588d5ddc4b082501)です。
未対応が36件多く、配列やコンテナの比較・代入などが含まれます。環境も異なるため原因は切り分けていません。
今回の A の不一致380件は全て元の CSV と ID・入力ハッシュ・症状が一致しました。
残る `uE/test_combined_access_wrapper_honors_block_exclusion_with_direct_controls`（EXCLUDE）は
両版でアンパック配列の代入が未対応です。改善には数えず M2 の調査に残します。

### 再現方法

[準備手順](../docs/failures.ja.md#再現方法)で `KIRIMA_UVM` と `SUITE` を設定し、`KIRIMASIM` には
[Linux x86-64 配布版](https://github.com/kurochan001/kirimasim/releases/tag/v0.7.0)の実行ファイルを指定します。
リポジトリ直下から実行し、同じパッチの `flags` 版が既にある場合は作成を省きます。
各ランナーの終了値は1、比較の終了値は0でした。再実行時は新規の出力先を使います。

```sh
python3 tools/prepare_build.py --mode fix --fix FLAGS "$SUITE" flags patches/0001-field-op-flags.patch
cd "$SUITE"
python3 tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json out/a-full.json
python3 tools/run_with_uvm.py --lock out/2020.3.2-flags.lock \
  tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json out/flags-full.json
cd "$KIRIMA_UVM"
python3 tools/compare_runs.py --expect-count 2829 \
  --expect-fix u05/test_field_op_rejects_combined_pack_unpack_flags \
  "$SUITE/out/a-full.json" "$SUITE/out/flags-full.json"
```

## 判定式を調べる

[`field_op_flags.sv`](field_op_flags.sv) は7操作と `UVM_CHECK_FIELDS` を含む下位20ビットをモデル化します。
上位ビットと X/Z は対象外です。最下位の立ったビットを一つ消す演算で、システム関数を使わずに
1ビットだけが立っているか調べます。比較用の期待値は、入力の該当7ビットを直接足して独立に求めます。

実行ファイルに PATH を通し、リポジトリ直下で対応するコマンドを実行します。出力先は毎回新しいディレクトリを指定します。
対象は [kirimasim-formal-native](https://github.com/kurochan001/kirimasim-formal-native/tree/1cecfc1441c5ddbf17314d57e6d51d0dad388bf1)
と [kirimasim-formal](https://github.com/kurochan001/kirimasim-formal/tree/5cca4536bf33f9ae9902353e4c453a467b581f0f) です。

```sh
mkdir -p out
kirimasim-formal-native field_op_flags 2 checks/field_op_flags.sv out/flags-native
kirimasim-formal field_op_flags 2 checks/field_op_flags.sv out/flags-fork
```

各 `report.json` の期待値は、`ap_rule` と `ap_delta` が `BOUNDED_SAFE`、4件の cover が全て `COVERED` です。
`ap_rule` は B と操作数から求めた期待値の一致、`ap_delta` は A と B の差が生じる入力の範囲を調べます。
cover は PACK と UNPACK、COPY と COMPARE、操作なし、SET 単独の4条件です。
未対応や判定保留の場合は未確認として扱います。2サンプルで検査するのは状態を持たない式です。
UVM クラスの実行結果は次の手順で確認します。

## 実ライブラリを調べる

[再現手順](../docs/failures.ja.md#再現方法)で準備したスイートと、同じ `SUITE`、`KIRIMASIM` のパスを使います。
Kirima UVM のリポジトリ直下で、まず公式版 A に対して[全組み合わせのテスト](field_op_sweep.sv)を実行します。
次の例では [0001](../patches/0001-field-op-flags.patch) を適用した別のコピー B を作ります。既に作成済みなら準備コマンドは省きます。

```sh
run_field_op_sweep() {
  src="$SUITE/third_party/uvm/$1/src"
  shift
  "$KIRIMASIM" --timescale=1ns/1ps --top=field_op_sweep "+incdir+$src" \
    -DUVM_NO_DPI "$src/uvm_pkg.sv" checks/field_op_sweep.sv "$@"
}
run_field_op_sweep 2020.3.2 +EXPECT_OFFICIAL
python3 tools/prepare_build.py --mode fix --fix FLAGS "$SUITE" b1 patches/0001-field-op-flags.patch
python3 "$SUITE/tools/fetch_uvm.py" --lock "$SUITE/out/2020.3.2-b1.lock" --check
run_field_op_sweep 2020.3.2-b1
```

`+EXPECT_OFFICIAL` はテスト側の予測を切り替えます。ライブラリの動作には影響しません。
パッチなしの B にもこの引数を付けます。128通りを単独と `UVM_CHECK_FIELDS` 併用で実行し、
毎回エラー数が増えたかを調べた後、同じオブジェクトを RECORD で再利用します。
想定内の UVM エラーも表示されます。終了コード0に加え、最後の `UT:` 行で `calls=256`、
`model_mismatches=0`、`rule_differences` が A では114、修正後の B では0になることを確認します。
`errors` は操作指定時に増えたエラーの総数です。1回の呼び出しで複数の報告があれば個別に表示します。
個別の再利用と診断を確認する既存の2テストも残します。

高速化では、新旧の演算結果が一致し、パック対象の周囲のビットも保存されるかを調べます。
処理時間や診断順序、副作用はシミュレーションで確認します。動作修正では、上の例のように意図した差を明示します。

Verilator 5.054 でも同じ2版を確認するには、上の準備後に次を実行します。

```sh
mkdir -p out
for version in 2020.3.2 2020.3.2-b1; do
  src="$SUITE/third_party/uvm/$version/src"
  verilator --binary -j 2 --output-groups 16 -CFLAGS -std=c++20 \
    --timescale 1ns/1ps --top-module field_op_sweep "+incdir+$src" \
    -DUVM_NO_DPI "$src/uvm_pkg.sv" checks/field_op_sweep.sv \
    --Mdir "out/obj-$version" -MAKEFLAGS 'OPT_FAST=-O0 OPT_SLOW=-O0' || exit 1
done
out/obj-2020.3.2/Vfield_op_sweep +EXPECT_OFFICIAL
out/obj-2020.3.2-b1/Vfield_op_sweep
```
