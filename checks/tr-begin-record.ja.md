# M3 CORE TR-BEGIN-RECORD — トランザクションの開始時の記録

[English](tr-begin-record.md) · [パッチ 0053](../patches/0053-transaction-begin-record.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 5.4.2.4 によれば、記録が有効なとき、`uvm_transaction::begin_tr` は `uvm_tr_stream::open_recorder` でデータベースの新しいトランザクションを開きます。
続いて `uvm_object` から受け継いだ `record` メソッドを呼んで現在のプロパティの値を記録し、親が指定されていれば、新しいトランザクションを親にリンクします。
UVM 2020.3.2 は recorder を開いてリンクしますが、トランザクションを記録するのは `end_tr` だけです（グループ L031）。

修正モードでは、[0053](../patches/0053-transaction-begin-record.patch) により、`begin_tr` は開いた recorder で、開いた直後、親へのリンクの前に `record` を呼びます。
`end_tr` は今までどおり最後の値を記録します。`uvm_component::begin_tr` はトランザクションの `begin_tr` を呼ぶので、こちらも開始時の値を記録します。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの2件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_TR_BEGIN_RECORD` を定義すると期待値と一致しました。
トランザクションを記録するか、recorder、ストリーム、データベースを使うスイートのほかの919件は、0001 から 0053 までのビルドでどちらのモードでも同じ結果でした。ただし、0048、0049、0051 が変える5件は除きます。

[`tr_begin_record_controls.sv`](tr_begin_record_controls.sv) は、頼まれた処理を記録するデータベース、ストリーム、recorder を使います。
親のトランザクションが値1で始まり、その下で子が値5で始まって6で終わり、親が2で終わります。
公式版と互換モードのビルドは同じ行を出しました。

| 手順 | 公式版 | 修正モード |
|---|---|---|
| 親が始まる | open | open, record 1 |
| 子が始まる | open, link | open, record 5, link |
| 子が終わる | record 6, close | 同じ |
| 親が終わる | record 2, close | 同じ |
| 記録しないトランザクションが始まって終わる | ハンドル0、何もしない | 同じ |

互換モードのビルドが、元に戻した変更の役を果たします。
修正モードの変異を3つ試し、どれも捉えました。親なしで開いた後の記録をなくすと親の開始は open だけになり、親ありで開いた後の記録をなくすと子の開始は open と link だけになり、記録をリンクの後へ移すと子はリンクの後に記録しました。
Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0058 までの全件比較の結果は [FINISH-ITEM-CALLS](finish-item-calls.ja.md#全件比較) にあります。

## 制限

- 記録されるトランザクションは、開始時と終了時の2回記録されるようになります。トランザクションごとに値を1組しか持たないデータベースには、まず開始時の値が、続いて終了時の値が渡ります。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "n53$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-9]-*.patch patches/005[0-3]-*.patch
done
for lib in 2020.3.2 2020.3.2-n53compat 2020.3.2-n53fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=tr_begin_record_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/tr_begin_record_controls.sv | grep '^UT:'
done
```

0001 から 0058 までの全件比較の手順は [FINISH-ITEM-CALLS](finish-item-calls.ja.md#再現方法) にあります。
