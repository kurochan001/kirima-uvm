# M2 MASK — フィールドの個別書き込み

[English](mask.md) · [パッチ 0002](../patches/0002-field-write-mask.patch) · [M1](README.ja.md) · [図で読む検証結果](../docs/verification-guide.ja.md)

## 修正内容

[対象テスト](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests/u18/test_rtl_field_frontdoor_write_preserves_unmodeled_byte.sv)では、
リトルエンディアンの16ビットレジスタのうち、上位8ビットだけをモデル化します。
バイトイネーブルに対応したアダプタを介して、このフィールドに `0x43` を書き込みます。
RTL の初期値は `0xAB5D` です。下位バイトが破壊されてもミラーは正しく `0x43` を示すため、
バス上の書き込みマスクとレジスタ全体の読み戻しも個別に確認します（IEEE 1800.2-2020 18.5.5.9、18.5.5.16）。

修正前の `uvm_reg_map::do_bus_access` は、位置合わせ用の空きバイトも書き込み対象に含めていました。
0002 ではフィールド書き込み時に先頭の `byte_offset + floor(bit_shift / 8)` バイトを飛ばし、
続く `ceil(((bit_shift % 8) + n_bits) / 8)` バイトを有効にします。
マスクだけを変えた段階では、kirimasim で [11:4] に `0x43` を書くと `0x4030` が返りました。
ビット列の末尾をバイト境界までゼロで埋めてからバイト順を反転することで、`0x0430` が返るようになりました。

保護の単位はバイトです。有効なバイト内のフィールド外のビットは変わることがあります。
アドレス生成、転送の分割、エンディアン、読み出し、レジスタ全体やメモリへの書き込みは変更していません。
0002 を逆適用すると全ファイルが M1 と一致しました。

## 実UVMでの確認（2026年12月21日）

kirimasim 0.7.0 と Verilator 5.054 で Accellera UVM 2020.3.2 に下表のパッチを適用し、
既定シード、`UVM_NO_DPI` で対象テストを実行しました。両シミュレータとも書き込みと読み出しは各1回で、
ステータスはどちらも成功でした。フィールドのミラーは初期値 `0xC7` から書き込み後に `0x43` になり、読み出し後も同じでした。

| パッチ | バスのバイトイネーブル | 上位の書き込みデータ | 全体の読み戻し |
|---|---|---|---|
| 0001 | 11 | 43 | 4300 |
| 0001 + 0002 | 10 | 43 | 435D |

[追加の7条件](field_write_controls.py)では対象テストを一時コピーし、フィールドのリセット値をゼロにして幅、位置、書き込み値を変えました。
DUT の初期値は AB5D のままです。マスクは2進数、データは16進数で示します。
個別アクセス可否、上位の書き込みデータ、転送回数、ステータス、書き込み後と読み出し後のミラーも検査しました。
kirimasim で修正前は2件、修正後は7件すべてが合格しました。全件比較の2,829件には含めていません。

| フィールド | 書き込み値 | M1 のマスク / 読み戻し | 0002 追加後 |
|---|---|---|---|
| [7:0] | 43 | 01 / AB43 | 01 / AB43 |
| [15:8] | 43 | 11 / 4300 | 10 / 435D |
| [15:0] | 43 | 11 / 0043 | 11 / 0043 |
| [7:4] | 03 | 11 / 0030 | 01 / AB30 |
| [15:12] | 03 | 11 / 3000 | 10 / 305D |
| [11:4] | 43 | 01 / AB30 | 11 / 0430 |
| [8:7] | 03 | 11 / 0280 | 11 / 0180 |

## フォーマル検証

[モデル](field_write_mask.sv)では、任意の1バイトについてイネーブルの計算結果と、ビット区間が重なるかを独立に求めた結果を照合します。
マスクが正確か、対象外のバイトが保存されるか、対象バイトで入力値が選ばれるかを検査します。
入力データは位置合わせ済みとして扱います。UVM クラスの実行、データの並べ替え、アドレス変換、アダプタの動作、X/Z の扱いは証明の範囲外です。

[M1 と同じ両ツール](README.ja.md#判定式を調べる)を深さ2、assume なしで実行しました。
アサーションの対象は幅1〜64ビットです。別途、バイトオフセット0〜7、シフト量0〜63、幅1〜64、バイト番号0〜31の
1,048,576通りを列挙し、ビットマスクをシフトして求めた結果とすべて一致しました。

| ツール | アサーション | カバー（サンプル0） | 旧式のアサーション |
|---|---|---|---|
| kirimasim-formal（CaDiCaL 3.0.1） | 3件 BOUNDED_SAFE | 4件 COVERED | 3件 FAILED |
| kirimasim-formal-native（slang 12.2.0、Z3 5.3.3） | 3件 BOUNDED_SAFE | 4件 COVERED | 3件 FAILED |

両ツールで下位バイト保存、上位バイト書き込み、境界で終わる場合、境界をまたぐ場合の到達例を確認しました。
対照実験では `first_byte = offset` に戻し、長さは `ceil(width / 8)` に
`floor((bit_shift + width) / 8) != floor(width / 8)` のときだけ1を加えました。
反例から、余分なバイトが有効になる場合と必要なバイトが無効になる場合の両方を確認しました。

## 全件比較

[M1 と同じ Linux x86-64 環境](README.ja.md#全件比較)で kirimasim 0.7.0、既定シード、DPI なし、1件900秒を上限に、
M1 と 0002 追加後を再実行しました。テスト ID、入力ハッシュ、ランナー、実行ファイル、判定条件を照合しました。
公式版の行には同日の M1 検証で取得した結果を使いました。
M1 の再実行は前回の2,829件とすべて一致し、公式版から改善したのは FLAGS と MASK の2件だけでした。

| パッチ | 一致 | 不一致 | 未対応 | 合計 |
|---|---:|---:|---:|---:|
| 公式版 2020.3.2 | 2,279 | 380 | 170 | 2,829 |
| 0001 | 2,280 | 379 | 170 | 2,829 |
| 0001 + 0002 | 2,281 | 378 | 170 | 2,829 |

M1 から不一致が解消したのは `u18/test_rtl_field_frontdoor_write_preserves_unmodeled_byte` の1件です。
MAP 17件と ENDIAN 12件の不一致を含む他の2,828件は、判定と記録された理由が変わりませんでした。
未対応170件には DPI によるスキップ61件を含みます。[当初の台帳](../docs/failures.ja.md)は測定時のまま残しています。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)と [Linux 版の設定](README.ja.md#全件比較)を済ませ、
絶対パスを指定してリポジトリ直下から実行します。同じビルドがあれば作成を省き、出力先は毎回新しくします。
全件実行は両方とも不一致が残るため終了コード1です。続く比較は0、追加7条件は flags で1、aligned で0が期待値です。
aligned の UVM 内容の SHA-256 は、行を足していた[以前のパッチ](https://github.com/kurochan001/kirima-uvm/tree/c30fd19/patches)では `3c238226d8e28cbf1aac2e29ac70ad7125d5ed73dd3b62de38542d563e65c6ce` でした。
現在の修正モードのパッチでは `e48ad21d60669e2b528cbadacddd23bb59a745dfbc57d532bbd66317583a85d0` です。[C0 の比較](compat.ja.md)を見てください。

```sh
mkdir -p out
kirimasim-formal field_write_mask 2 checks/field_write_mask.sv out/mask-fork
kirimasim-formal-native field_write_mask 2 checks/field_write_mask.sv out/mask-native
python3 tools/prepare_build.py --mode fix --fix FLAGS "$SUITE" flags patches/0001-field-op-flags.patch
python3 tools/prepare_build.py --mode fix "$SUITE" aligned patches/0001-field-op-flags.patch patches/0002-field-write-mask.patch

top=test_rtl_field_frontdoor_write_preserves_unmodeled_byte
for tag in flags aligned; do
  src="$SUITE/third_party/uvm/2020.3.2-$tag/src"
  python3 checks/field_write_controls.py "$SUITE" "$src" --kirimasim "$KIRIMASIM"
  verilator --binary -j 2 --output-groups 16 -CFLAGS -std=c++20 --timescale 1ns/1ps \
    --top-module "$top" "+incdir+$src" -DUVM_NO_DPI "$src/uvm_pkg.sv" \
    "$SUITE/tests/u18/$top.sv" --Mdir "out/obj-$tag" -MAKEFLAGS 'OPT_FAST=-O0 OPT_SLOW=-O0'
  "out/obj-$tag/V$top"
done

cd "$SUITE"
python3 tools/run_with_uvm.py --lock out/2020.3.2-flags.lock \
  tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json out/flags-m2.json
python3 tools/run_with_uvm.py --lock out/2020.3.2-aligned.lock \
  tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 5 --timeout 900 --json out/aligned-m2.json
cd "$KIRIMA_UVM"
python3 tools/compare_runs.py --expect-count 2829 \
  --expect-fix u18/test_rtl_field_frontdoor_write_preserves_unmodeled_byte \
  "$SUITE/out/flags-m2.json" "$SUITE/out/aligned-m2.json"
```
