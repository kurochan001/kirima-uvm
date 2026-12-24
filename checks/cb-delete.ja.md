# M3 RECORD CB-DELETE — コールバックのないオブジェクトからの削除

[English](cb-delete.md) · [パッチ 0021](../patches/0021-callback-delete-null-queue.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 10.7.2.3.3 によれば、`uvm_callbacks::delete` は、コールバックがオブジェクトのキューにないとき警告を出します。B.4.1 によれば、オブジェクトの型に登録されていないコールバックの型を使うと警告が出ます。
UVM 2020.3.2 はオブジェクトをプールで引き、得たキューを探します。オブジェクトに一度もコールバックを加えていないとそのキューは null で、探す処理が null ハンドルへのアクセスでシミュレーションを止めます（グループ L143）。

修正モードでは、[0021](../patches/0021-callback-delete-null-queue.patch) が null のキューをコールバックのないキューとして扱います。このためメソッドは、コールバックがオブジェクトに登録されていないという `CBUNREG` の警告を出します。ほかの呼び出しは変わりません。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループのテストは、公式版と互換モードのビルドでは null ハンドルへのアクセスで止まります。`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_CB_DELETE` を定義すると、期待値と一致しました。
コールバックを使うスイートのほかの69件は、0001 から 0021 までのビルドでどちらのモードでも同じ結果でした。

[`cb_delete_controls.sv`](cb_delete_controls.sv) は、コールバックを持ったことのないオブジェクトからコールバックを削除します。次に別のオブジェクトにコールバックを加え、削除し、もう一度削除して、コールバックの数と警告を表示します。
`-DCB_DELETE_OFFICIAL` を付けてビルドすると、最初のオブジェクトがキューを持つように、先に別のコールバックを加えます。
定義を付けた公式版と互換モードのビルド、両方の書き方の修正モードのビルドが、同じ行を出しました。

| 手順 | 結果 |
|---|---|
| コールバックのないオブジェクトから削除 | 警告 `CBUNREG`：`Callback a cannot be removed from object fresh because it is not currently registered to that object.` |
| 別のオブジェクトに加える | コールバック1個 |
| それを削除 | コールバック0個 |
| もう一度削除 | オブジェクト `used` についての同じ警告 |

定義なしの公式版は、最初の手順で null ハンドルへのアクセスで止まります。修正モードで公式版の探し方を残す変異も、同じように止まりました。

Verilator 5.054 も、定義を付けた公式版と定義なしの修正モードのビルドで kirimasim と同じ行を出し、定義なしの公式版は null ポインターのエラーで止まりました。

0001 から 0025 までの全件比較の結果は [PACK-SIZE](pack-size.ja.md#全件比較) にあります。

## 限界

- `delete` は今も、`add` のようにはコールバックの型がオブジェクトの型に登録されているかを確かめません。登録されていない組が警告を受けるのは、コールバックがキューにないときだけです。`add` が拒んだ組はこれに当たります。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリ直下から実行します。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "d21$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[01]-*.patch
done
for run in 2020.3.2:-DCB_DELETE_OFFICIAL 2020.3.2-d21compat:-DCB_DELETE_OFFICIAL \
    2020.3.2-d21fix:-DCB_DELETE_OFFICIAL 2020.3.2-d21fix:-DNONE; do
  src="$SUITE/third_party/uvm/${run%%:*}/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=cb_delete_controls "+incdir+$src" -DUVM_NO_DPI \
    "${run#*:}" "$src/uvm_pkg.sv" checks/cb_delete_controls.sv | grep '^UT:'
done
```

0001 から 0025 までの全件比較の手順は [PACK-SIZE](pack-size.ja.md#再現方法) にあります。
