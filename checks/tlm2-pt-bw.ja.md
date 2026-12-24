# M3 CORE TLM2-PT-BW — 入れ子の passthrough initiator ソケットを通る後ろ向きの経路

[English](tlm2-pt-bw.md) · [パッチ 0054](../patches/0054-tlm2-nested-passthrough-backward.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 12.3.5.5 によれば、ノンブロッキングの passthrough initiator ソケットは後ろ向きの export を持ち、12.3.5.5.4 によれば、別の passthrough initiator ソケットに接続できます。
後ろ向きの呼び出しはターゲットから来て、まず外側のソケットに届くので、外側のソケットの export は内側のソケットの export へつながる必要があります。
UVM 2020.3.2 は、内側のソケットを外側のソケットに接続するとき、2つの export を逆向きにつなぎます。
外側のソケットの export はどこにもつながらず、接続の検査がエラーを報告し、後ろ向きの経路は initiator に届きません（グループ L085）。

修正モードでは、[0054](../patches/0054-tlm2-nested-passthrough-backward.patch) により、提供側である外側のソケットの export を、内側のソケットの export につなぎます。
ノンブロッキングの initiator ソケットが後ろ向きの imp で行っているのと同じ向きです。
ほかの接続は変わりません。マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループのテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_TLM2_PT_BW` を定義すると期待値と一致しました。
TLM2 のソケットかペイロードを使うスイートのほかの211件は、0001 から 0054 までのビルドでどちらのモードでも同じ結果でした。

[`tlm2_pt_bw_controls.sv`](tlm2_pt_bw_controls.sv) は、1つの initiator を passthrough のシェル1つを通してターゲットにつなぎ、もう1つを外側のシェルの中の内側のシェルを通してつなぎます。
実行を続けられるよう、レポートキャッチャーが接続のエラーを数えます。
各 initiator は要求を1つ前向きに送り、各ターゲットは、後ろ向きのポートが実装に届いていれば、応答を1つ後ろ向きに返します。
公式版と互換モードのビルドは同じ行を出しました。

| 観察 | 公式版 | 修正モード |
|---|---|---|
| 接続のエラー | 外側のソケットの後ろ向きの export と、2つ目のターゲットの後ろ向きのポート | なし |
| シェル1つ：前向きの呼び出し、後ろ向きのポートが届く実装の数、後ろ向きの呼び出し | 1、1、1 | 同じ |
| 入れ子のシェル：同じ項目 | 1、0、0 | 1、1、1 |

変更は接続1つで、互換モードのビルドは公式版の接続をコンパイルするので、元に戻した変更の役を果たします。
Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0058 までの全件比較の結果は [FINISH-ITEM-CALLS](finish-item-calls.ja.md#全件比較) にあります。

## 制限

- 公式版のつなぎ方を避けるために外側の export を自分でつないでいたコードは、二重につなぐことになります。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "o54$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-9]-*.patch patches/005[0-4]-*.patch
done
for lib in 2020.3.2 2020.3.2-o54compat 2020.3.2-o54fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=tlm2_pt_bw_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/tlm2_pt_bw_controls.sv | grep '^UT:'
done
```

0001 から 0058 までの全件比較の手順は [FINISH-ITEM-CALLS](finish-item-calls.ja.md#再現方法) にあります。
