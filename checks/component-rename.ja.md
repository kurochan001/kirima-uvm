# M3 CORE COMPONENT-RENAME — コンポーネントの改名

[English](component-rename.md) · [パッチ 0099](../patches/0099-component-rename.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 5.3.4.1 によれば、`set_name` はオブジェクトの名前を置き換えます。13.1.3.2 によれば、コンポーネントの完全な名前はその名前から作ります。
13.1 には、コンポーネントについての例外はありません。
UVM 2020.3.2 はエラー `INVSTNM` を出し、名前を変えません（グループ L024）。

修正モードでは、[0099](../patches/0099-component-rename.patch) により、親の中でコンポーネントの名前を変え、そのコンポーネントと配下のすべてについて、完全な名前とレポートハンドラーの名前を更新します。
空の名前と、同じ親のほかの子の名前では、これまでどおり公式版のエラーになります。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月25日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの2件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_COMPONENT_RENAME` を定義すると期待値と一致しました。

[`base_event_controls.sv`](base_event_controls.sv) では、`parent.child.below` の木で `child` の名前を変えます。
公式版と互換モードのビルドは同じ行を出しました。

| 手順 | 公式版 | 修正モード |
|---|---|---|
| 子を `renamed` に改名 | エラー、`parent.child` | `parent.renamed` |
| 下のコンポーネントの完全な名前とレポートハンドラー | `parent.child.below` | `parent.renamed.below` |
| 古い名前と新しい名前での検索 | 見つかる、見つからない | 見つからない、見つかる |
| 兄弟の名前、空の名前に改名 | エラー | エラー |
| 自分と同じ名前に改名 | エラー | エラーなし |
| 親を `moved` に改名 | エラー | `moved.renamed.below` |

互換モードのビルドが、元に戻した変更の役を果たします。
修正の変異は4つとも出力を変え、変わったのは1行から5行ずつでした。
Verilator 5.054 も、修正モードのビルドで kirimasim と同じ48行を出しました。

0001 から 0100 までの全件の結果は [CORE-SERVICE-BASE](core-service-base.ja.md#全件比較) にあります。

## 制限

- 改名の前に適用した設定は残り、その後の検索では新しい名前を使います。古いパスをスコープにしたリソースは一致しなくなります。
- フェーズの走査のように、親の子を順にたどっている間は改名しないでください。

## 再現方法

ビルドは [CORE-SERVICE-BASE](core-service-base.ja.md#再現方法) のとおりに用意します。`base_event_controls.sv` の手順もそこにあります。
