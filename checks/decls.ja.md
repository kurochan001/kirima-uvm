# M3 BUILD DECLS — 規格の6つの宣言

[English](decls.md) · [パッチ 0012](../patches/0012-standard-declarations.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

UVM 2020.3.2 は IEEE 1800.2-2020 の6つの項目を欠くか、別の形で宣言しています。そのため、規格どおりに書いたコードはコンパイルできません。

| グループ | 箇条 | 規格 | UVM 2020.3.2 |
|---|---|---|---|
| L087 | 5.6.2.2 | `uvm_time::set_default_time_resolution` | 名前が `set_time_resolution` |
| L068 | 5.6.2.7 | `uvm_time::decr` の `secs` 引数の既定値は、`incr` と同じく `1.0e-9` | 既定値がない |
| L015 | 6.6.3.10 | `uvm_report_catcher::get_report_message` は捕捉中のメッセージを返す | ない |
| L121 | 18.6.7.10 | `uvm_mem::backdoor_read` は public のタスク | protected |
| L146 | B.6.3 | `` `UVM_PACKER_MIN_BITS `` の既定値は 32768 | 定義されていない |
| L022 | C.3.2.3.10 | `uvm_resource_db::get_highest_precedence` | `uvm_resource` にしかない |

修正モードでは、[0012](../patches/0012-standard-declarations.patch) が各項目を規格どおりに宣言します。新しいメソッドは公式版のメソッドを呼び、公式版の名前も残します。
公式版の既定のパッカーはすでに 32768 ビットを保持できるので、加えるのはマクロだけです。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

6つのグループの10件は、公式版と互換モードのビルドではコンパイルできません。`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_DECLS` を定義すると、10件すべてが期待値と一致しました。
スイートのほかのテストには、`backdoor_read` を上書きするものも、新しいメソッドを宣言するものもありません。

[`decls_controls.sv`](decls_controls.sv) は、定義なしでビルドすると規格の宣言を使い、`-DDECLS_OFFICIAL` を付けてビルドすると同じ働きをする公式版の宣言を使います。
定義を付けた公式版と互換モードのビルド、両方の書き方の修正モードのビルドが、同じ行を出しました。

| 手順 | 結果 |
|---|---|
| 既定の分解能を 1 fs にし、5.0004 ns を足して、`secs` を省いて 2 ns を引く | 3.0004 ns |
| 捕捉器の中で `get_report_message` を通してメッセージを変える | 捕捉器自身のアクセサにも変更が見える |
| DPI なしで `backdoor_read` を通してメモリを読む | `UVM_NOT_OK` とエラー2件 |
| `` `UVM_PACKER_MIN_BITS `` と、そのビット数まで詰めたパッカー | 32768。32768 ビットをパック |
| 優先度5と7の2つのリソースのうち最も高いもの | 7のもの |

4種類の変異はどれも出力を変えました。`set_default_time_resolution` が何もしないと時刻は 3.0000 ns、`secs` の既定値を `1.0e-12` にすると 4.9984 ns になりました。`get_report_message` が元の複製を返すと対照は null のハンドルで止まり、`get_highest_precedence` が最初のリソースを返すと優先度5のものが返りました。

Verilator 5.054 でも、定義を付けた公式版と、定義なしの修正モードのビルドで対照をビルドしました。
どちらも kirimasim と同じ行を出しましたが、DPI なしの読み出しのエラーは2件ではなく1件でした。どちらのシミュレータでも、2つのビルドは一致しています。

### 全件比較

4並列、既定シード、`UVM_NO_DPI`、1件あたり900秒で全件を実行しました。0001 から 0012 までの互換モードのビルドは、2,829件すべてで判定と理由が公式版と一致し、出力のある2,517件すべてで出力全体も一致しました。
[SEQ-API](seq-api.ja.md#全件比較) の 0001 から 0010 までの修正モードのビルドと比べると、0001 から 0012 までの修正モードのビルドでは [ACTIVE-POLICY](active-policy.ja.md) と DECLS の BUILD の15件が一致するようになり、ほかは何も変わりませんでした。
一致は2,397件、失敗は284件、未対応は148件でした。

## 限界

- `backdoor_read` を protected で上書きする `uvm_mem` の派生クラスは、シミュレータによっては修正モードでコンパイルできなくなります。スイートにそうするテストはありません。
- 新しいメソッドのどれかを別のシグネチャですでに宣言しているクラスは、修正モードではコンパイルできなくなります。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリ直下から実行します。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "r12$mode" \
    patches/000[1-9]-*.patch patches/001[0-2]-*.patch
done
for run in 2020.3.2:-DDECLS_OFFICIAL 2020.3.2-r12compat:-DDECLS_OFFICIAL \
    2020.3.2-r12fix:-DDECLS_OFFICIAL 2020.3.2-r12fix:-DNONE; do
  src="$SUITE/third_party/uvm/${run%%:*}/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=decls_controls "+incdir+$src" -DUVM_NO_DPI \
    "${run#*:}" "$src/uvm_pkg.sv" checks/decls_controls.sv | grep '^UT:'
done
```

全件比較では、`$SUITE/out/a.json` と `$SUITE/out/cap-a` は[スイートの準備](../docs/failures.ja.md#再現方法)と [C0 の検査](compat.ja.md#再現方法)で作る公式版の実行と出力の記録、`$SUITE/out/p10fix.json` は [SEQ-API](seq-api.ja.md#再現方法) の 0001 から 0010 までの修正モードの実行です。
失敗が残るので、ランナーは1で終わります。比較はどれも0で終わるはずです。

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-r12$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/r12$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-r12compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-r12compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-r12compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/r12compat.json"
expect=()
for id in $(awk -F, '$1 == "BUILD" && $2 ~ /^L(008|015|022|068|087|121|146)$/ {print $3}' docs/failures.csv); do
  expect+=(--expect-fix "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/p10fix.json" "$SUITE/out/r12fix.json"
```
