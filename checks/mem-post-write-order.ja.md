# M3 RAL MEM-POST-WRITE-ORDER — コールバックの後に呼ぶメモリーの post_write

[English](mem-post-write-order.md) · [パッチ 0082](../patches/0082-memory-post-write-order.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 18.6.9.2 によれば、登録したコールバックメソッドは、メモリーの `post_write` メソッドより先に呼ばれます。
UVM 2020.3.2 はメソッドを先に呼ぶので、コールバックが設定した状態をメソッドが見ることも変えることもできません（グループ L118）。
`post_read` では、公式版の順序がもともと 18.6.9.4 のとおりです。

修正モードでは、[0082](../patches/0082-memory-post-write-order.patch) により、`uvm_mem` は `post_write` のコールバックを先に、メソッドを後に呼びます。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月25日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの1件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_MEM_POST_WRITE_ORDER` を定義すると期待値と一致しました。

[REG-HOOK-ORDER](reg-hook-order.ja.md) で説明した [`ral_hook_controls.sv`](ral_hook_controls.sv) では、メモリー `mem` の `post_write` メソッド（記録の `m`）が失敗の状態を `UVM_HAS_X` に変え、コールバック（`k`）は `UVM_NOT_OK` を設定できます。
公式版と互換モードのビルドは同じ行を出しました。

| アクセス | 公式版 | 修正モード |
|---|---|---|
| コールバックが失敗にする書き込み | `mk`、`UVM_NOT_OK` | `km`、`UVM_HAS_X` |
| 失敗のない書き込み | `mk`、`UVM_IS_OK` | `km`、`UVM_IS_OK` |
| 読み出し | `km`、`UVM_IS_OK` | 同じ |

互換モードのビルドが、元に戻した変更の役を果たします。
コールバックの前後の両方でメソッドを呼ぶ変異では、3行が変わりました。
Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0088 までの全件の結果は [PREDICTOR-TARGET](predictor-target.ja.md#全件比較) にあります。

## 制限

- 知られている制限はありません。

## 再現方法

ビルドは [PREDICTOR-TARGET](predictor-target.ja.md#再現方法) のとおりに用意します。`ral_hook_controls.sv` の手順もそこにあります。
