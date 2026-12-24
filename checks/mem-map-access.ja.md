# M3 READ MEM-MAP-ACCESS — 1つのマップにあるメモリーのアクセス

[English](mem-map-access.md) · [パッチ 0104](../patches/0104-mem-map-access.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 18.6.4.6 によれば、メモリーの `get_access` は、アドレスマップの制限を加味した値を返します。
UVM 2020.3.2 がそうするのは、メモリーが2つ以上のマップにあるときだけです。
読み書きできるメモリーが読み出し専用のマップだけにあると、`"RW"` を返します（グループ I008、I029）。

修正モードでは、[0104](../patches/0104-mem-map-access.patch) により、`add_mem` に渡した権限を常に加味します。
1つのマップにあるメモリーの `get_rights` は、18.6.4.5 のとおり `"RW"` を返すままです。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月25日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの3件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_MEM_MAP_ACCESS` を定義すると期待値と一致しました。

[`read_reg_controls.sv`](read_reg_controls.sv) では、1つのメモリーを3種類の権限で1つのマップに置き、バックドアでアクセスします。
公式版と互換モードのビルドは同じ行を出しました。

| メモリー、マップでの権限 | 公式版：`get_access`、バックドアの `write`、`read` | 修正モード |
|---|---|---|
| RW、RW | RW、`UVM_IS_OK`、`UVM_IS_OK` | 同じ |
| RW、RO | RW、`UVM_IS_OK`、`UVM_IS_OK` | RO、`UVM_NOT_OK`、`UVM_IS_OK` |
| RW、WO | RW、`UVM_IS_OK`、`UVM_IS_OK` | WO、`UVM_IS_OK`、`UVM_NOT_OK` |
| RO、RW か RO | RO、`UVM_NOT_OK`、`UVM_IS_OK` | 同じ |

`poke` と `peek` は、どの場合もどのビルドでも成功しました。
2つのマップにあるメモリーの `get_access` は、どのビルドでも同じ値でした。
互換モードのビルドが、元に戻した変更の役を果たします。
権限を無視する変異では6行が、マップを指定したときだけ加味する変異では3行が変わりました。
Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0110 までの全件の結果は [PAYLOAD-SETTERS](payload-setters.ja.md#全件比較) にあります。

## 制限

- メモリーを読み出し専用のマップに置いてバックドアの `write` で書くモデルでは、`UVM_NOT_OK` になります。`poke` では書けます。
- 読み出し専用のメモリーを書き込み専用のマップに置くと、使えるアクセスがありません。この組み合わせに対する公式版のエラーは、2つのマップにあるメモリーでは以前から出ていましたが、1つのマップでも出るようになります。

## 再現方法

ビルドは [PAYLOAD-SETTERS](payload-setters.ja.md#再現方法) のとおりに用意します。`read_reg_controls.sv` の手順もそこにあります。
