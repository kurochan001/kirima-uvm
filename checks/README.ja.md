# M1 操作フラグの検査

[English](README.md) · [M1 の計画](../docs/development-plan.ja.md#m1-で何を確かめるか) · [全件比較](../docs/failures.ja.md#変更版との比較)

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

## 判定式を調べる

[`field_op_flags.sv`](field_op_flags.sv) は7操作と `UVM_CHECK_FIELDS` を含む下位20ビットをモデル化します。
上位ビットと X/Z は対象外です。最下位の立ったビットを一つ消す演算で、システム関数を使わずに
1ビットだけが立っているか調べます。比較用の期待値は、入力の該当7ビットを直接足して独立に求めます。

実行ファイルに PATH を通し、リポジトリ直下で対応するコマンドを実行します。出力先は毎回新しいディレクトリを指定します。
対象は [kirimasim-formal-native](https://github.com/kurochan001/kirimasim-formal-native/tree/1cecfc1441c5ddbf17314d57e6d51d0dad388bf1)
と [kirimasim-formal](https://github.com/kurochan001/kirimasim-formal/tree/5cca4536bf33f9ae9902353e4c453a467b581f0f) です。
フォーク版では多ビット対応が P2 の目標なので、まず native 版で試します。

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
2回目の呼び出しは、変更案を適用した B を `2020.3.2-b1` という別の版名で準備してから実行します。

```sh
run_field_op_sweep() {
  src="$SUITE/third_party/uvm/$1/src"
  shift
  "$KIRIMASIM" --timescale=1ns/1ps --top=field_op_sweep "+incdir+$src" \
    -DUVM_NO_DPI "$src/uvm_pkg.sv" checks/field_op_sweep.sv "$@"
}
run_field_op_sweep 2020.3.2 +EXPECT_OFFICIAL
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
