# M3 RECORD MAX-DEPTH — 最大の深さを超えた位置での印刷

[English](max-depth.md) · [パッチ 0023](../patches/0023-printer-depth-above-maximum.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 16.2.5.10 によれば、プリンターはスコープの深さが最大の深さを超えるオブジェクトを、再帰の方針が `UVM_REFERENCE` であるかのように印刷します。16.1.3.4 は、その深さを有効なオブジェクトのスタックの深さと定めています。
UVM 2020.3.2 がオブジェクトを参照として印刷するのは、深さが最大と等しいときだけです。呼び出し側が有効なオブジェクトを積んだ後など、深さがすでに最大を超えているときに印刷したオブジェクトは、全体が印刷されます（グループ L103）。

修正モードでは、[0023](../patches/0023-printer-depth-above-maximum.patch) が、最大が負でなく深さが最大以上のとき、オブジェクトを参照として印刷します。
深さが1ずつ増える入れ子の印刷では、深さは最大と等しくなった時点で最大に達するので、変わりません。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。
同じファイルを変える [0018](root-name.ja.md) と [0019](radix-enabled.ja.md) の後に適用します。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループのテストは、公式版と互換モードのビルドでは深さ2で最大0と1のときにオブジェクトが全体まで印刷されるので失敗します。`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_MAX_DEPTH` を定義すると、期待値と一致しました。
[ACTIVE-POLICY](active-policy.ja.md) と [ROOT-NAME](root-name.ja.md) のテストを除き、オブジェクトを印刷するか有効なオブジェクトを積むスイートのほかの40件は、0001 から 0023 までのビルドでどちらのモードでも同じ結果でした。

[`max_depth_controls.sv`](max_depth_controls.sv) は、3つのオブジェクトの連なりを行形式のプリンターで、最大の深さ -1、0、1、2、3 で印刷します。
次に有効なオブジェクトを2つ積み、深さより小さい最大1と、最大3で連なりを印刷します。
`-DMAX_DEPTH_OFFICIAL` を付けてビルドすると、最大1の印刷では代わりに再帰の方針を `UVM_REFERENCE` にします。
定義を付けた公式版と互換モードのビルド、両方の書き方の修正モードのビルドが、同じ行を出しました。

| 印刷 | 出力 |
|---|---|
| 最大 -1 または 3 | `o: { v: 'd1  m: { v: 'd2  l: { v: 'd3  } } }` |
| 最大 0 | `o: -` |
| 最大 1 | `o: { v: 'd1  m: -  }` |
| 最大 2 | `o: { v: 'd1  m: { v: 'd2  l: -  } }` |
| 深さ2、最大1 | `o: -` |
| 深さ2、最大3 | `o: { v: 'd1  m: -  }` |

最後の2回の印刷の後も深さは2のままでした。定義なしの公式版は、深さ2で最大1のときに連なり全体を印刷します。
2種類の変異はどちらも出力を変えました。修正モードで公式版の判定を残すとそこで連なり全体が印刷され、深さが最大より大きいときだけ参照にする判定では、最大0から2と、深さ2で最大3のときに1段多く印刷されました。

Verilator 5.054 も、定義を付けた公式版、定義なしの修正モードのビルド、定義なしの公式版で kirimasim と同じ行を出しました。

0001 から 0025 までの全件比較の結果は [PACK-SIZE](pack-size.ja.md#全件比較) にあります。

## 限界

- 印刷の前に有効なオブジェクトを積み、全体の出力を前提にしていたコードは、修正モードでは深さが最大以上のとき参照を受け取ります。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリ直下から実行します。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "g23$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-3]-*.patch
done
for run in 2020.3.2:-DMAX_DEPTH_OFFICIAL 2020.3.2-g23compat:-DMAX_DEPTH_OFFICIAL \
    2020.3.2-g23fix:-DMAX_DEPTH_OFFICIAL 2020.3.2-g23fix:-DNONE; do
  src="$SUITE/third_party/uvm/${run%%:*}/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=max_depth_controls "+incdir+$src" -DUVM_NO_DPI \
    "${run#*:}" "$src/uvm_pkg.sv" checks/max_depth_controls.sv | grep '^UT:'
done
```

0001 から 0025 までの全件比較の手順は [PACK-SIZE](pack-size.ja.md#再現方法) にあります。
