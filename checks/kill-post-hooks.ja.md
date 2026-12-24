# M3 SEQ KILL-POST-HOOKS — kill したシーケンスの post フック

[English](kill-post-hooks.md) · [パッチ 0059](../patches/0059-sequence-kill-post-hooks.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 14.2.5.11 によれば、`kill` はシーケンスの状態を `UVM_STOPPED` に変え、`post_body` と `post_start` を実行します。
14.2.3.8 は、`post_body` を `start` の引数 `call_pre_post` に従わせます。
UVM 2020.3.2 はシーケンスを止めますが、どちらのフックも呼びません（グループ L017）。

修正モードでは、[0059](../patches/0059-sequence-kill-post-hooks.patch) により、kill したシーケンスはまだ始めていないフックを呼びます。
`post_body` は、`start` を `call_pre_post` 1 で呼んでいて、シーケンスが `UVM_POST_BODY` に達していなかったときに、`post_start` は `UVM_POST_START` に達していなかったときに呼びます。
`kill` は関数なので、2つのタスクを呼べません。
ほかのプロセスがシーケンスを kill したときは、`kill` が戻った後、その kill したプロセスの新しいプロセスでフックが走ります。
シーケンスが自分を kill したときは、そのプロセスがすぐ終わるので、`start` が戻る前にフックを呼びます。
フックが走る間も状態は `UVM_STOPPED` のままです。
`stop_sequences`、親の kill、親のプロセスのガードによる kill も同じ経路を通ります。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの3件のテストは、公式版と互換モードのビルドでは失敗し、`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_KILL_POST_HOOKS` を定義すると期待値と一致しました。

[`kill_post_hooks_controls.sv`](kill_post_hooks_controls.sv) では、場面ごとに本体が21 ns 待つシーケンスを始め、違うやり方で kill し、`post_body` と `post_start` が走った回数、各フックが見た状態、`start` が戻ったかを出します。
公式版と互換モードのビルドは同じ行を出しました。

| 場面 | 公式版 | 修正モード |
|---|---|---|
| 本体の途中でほかのプロセスが kill、シーケンサーあり | フックなし | `post_body`、`post_start` の順。どちらも `UVM_STOPPED` |
| 同じ、シーケンサーなし | フックなし | 同じ |
| 同じ、`start` を `call_pre_post` 0 で呼んだとき | フックなし | `post_start` だけ |
| `post_body` が5 ns 待つ間に kill | `post_body` 1回 | `post_body` 1回、その後 `post_start` |
| 本体が自分のシーケンスの `kill` を呼ぶ | フックなし | `post_body`、`post_start` の順 |
| シーケンサーの `stop_sequences` | フックなし | `post_body`、`post_start` の順 |
| 子が本体にいる間に親を kill | どちらもフックなし | どちらもフックを呼ぶ |
| 同じ親が自分のシーケンスの `kill` を呼ぶ | どちらもフックなし | 親はフックを呼ぶが、子は呼ばない |

どの場面でも、終わった後の状態は `UVM_STOPPED` でした。`start` は戻りました。ただし子の `start` は kill した親の本体で呼んだので戻りません。
互換モードのビルドが、元に戻した変更の役を果たします。
修正モードの変異を4つ試し、どれも捉えました。`m_kill` の新しいプロセスをなくすと、ほかのプロセスが kill した場面すべてでフックが消え、`start` での呼び出しをなくすと自分を kill したシーケンスのフックが消えました。`post_body` の状態の検査をなくすと `post_body` の途中で kill したシーケンスが `post_body` を2回走らせ、`call_pre_post` の検査をなくすと `call_pre_post` 0 でも `post_body` が走りました。
Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出しました。

0001 から 0067 までの全件比較の結果は [TRY-NEXT-RESET](try-next-reset.ja.md#全件比較) にあります。

## 制限

- `kill` は今までどおり自動のフェーズの異議を下ろすので、フックが走る前に下ろされます。待つフックはフェーズより長く続くことがあります。
- ほかのプロセスが kill したときは、フックが終わる前に `start` が戻ることがあり、待つフックは新しいプロセスで走り続けます。
- 自分を kill する親は子も kill します。子のフックはその親のプロセスの中で始まり、そのプロセスがすぐ終わるので走りません。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "r59$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-9]-*.patch patches/005[0-9]-*.patch
done
for lib in 2020.3.2 2020.3.2-r59compat 2020.3.2-r59fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=kill_post_hooks_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/kill_post_hooks_controls.sv | grep '^UT:'
done
```

0001 から 0067 までの全件比較の手順は [TRY-NEXT-RESET](try-next-reset.ja.md#再現方法) にあります。
