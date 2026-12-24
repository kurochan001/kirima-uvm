# M3 CORE FACTORY-NAME — 名前による型の作成と検索

[English](factory-name.md) · [パッチ 0037](../patches/0037-factory-name-lookup.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 8.3.1.5 によれば、`create_object_by_name` と `create_component_by_name` は、要求した名前をファクトリーが認識しないとき、エラーを出して null を返します。
UVM 2020.3.2 は `BDTYP` を警告として出します（グループ L034）。

8.3.1.7.1 によれば、`find_override_by_type` と `find_override_by_name` は、作られるオブジェクトのプロキシを返します。
オーバーライドがないとき、UVM 2020.3.2 の `find_override_by_type` は要求した型を返しますが、`find_override_by_name` は null を返します（グループ L033）。

修正モードでは、[0037](../patches/0037-factory-name-lookup.patch) により、2つの作成メソッドの `BDTYP` をエラーにします。戻り値は引き続き null です。
`find_override_by_name` は、オーバーライドがなければ要求した名前で登録された型を返し、登録がなければ null を返します。
作成メソッドはもともとその型に戻って作るので、作るオブジェクトは同じです。型の別名の `BDTYP` は警告のままです。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの4件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_FACTORY_NAME` を定義すると期待値と一致しました。
ファクトリーや名前による検索に触れるスイートのほかの198件は、0001 から 0037 までのビルドでどちらのモードでも同じ結果でした。

[`factory_name_controls.sv`](factory_name_controls.sv) は、登録のない名前でオブジェクトとコンポーネントを作り、型のオーバーライドの前後で登録のある名前とない名前を検索し、登録のある名前で作ります。
公式版と互換モードのビルドは同じ行を出しました。

| 手順 | 公式版 | 修正モード |
|---|---|---|
| 登録のない名前でオブジェクトを作る | null、`BDTYP` の警告 | null、`BDTYP` のエラー |
| 登録のない名前でコンポーネントを作る | null、`BDTYP` の警告 | null、`BDTYP` のエラー |
| オーバーライドなしの `find_override_by_name` | null | `plain_item` |
| オーバーライドなしの `find_override_by_type` | `plain_item` | `plain_item` |
| 登録のない名前の `find_override_by_name` | null | null |
| 登録のある名前で作る | `plain_item` | `plain_item` |
| `other_item` へのオーバーライドがあるときの両方の検索 | `other_item` | `other_item` |
| オーバーライド先の型の `find_override_by_name` | null | `other_item` |
| オーバーライドがあるときに作る | `other_item` | `other_item` |

警告のままにする変異では作成の2行だけが変わり、null のままにする変異ではオーバーライドなしの2つの検索だけが変わりました。

Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0038 までの全件比較の結果は [STREAM-WARN](stream-warn.ja.md#全件比較) にあります。

## 制限

- 不明な名前で作るテストは `UVM_ERROR` を受け取り、そのエラーを期待していなければ失敗します。
- オーバーライドがないとき、`debug_create_by_name` は名前が解決した型を表示します。`plain_item` の別名では `plain_item` を表示するようになり、公式版は別名を表示していました。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "v37$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-7]-*.patch
done
for lib in 2020.3.2 2020.3.2-v37compat 2020.3.2-v37fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=factory_name_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/factory_name_controls.sv | grep '^UT:'
done
```

0001 から 0038 までの全件比較の手順は [STREAM-WARN](stream-warn.ja.md#再現方法) にあります。
