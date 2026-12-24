# M3 RECORD LINK-FREED — 解放後のリンク

[English](link-freed.md) · [パッチ 0028](../patches/0028-tr-database-link-after-free.patch) · [C0 の検査](compat.ja.md) · [計画](../docs/development-plan.ja.md#修正モードの段階)

## 変更内容

IEEE 1800.2-2020 16.4.4 によれば、リンクはレコーダーを開いてから解放するまでの間に張ることができ、レコーダーを解放した後にリンクを張るのはエラーです。7.2.4 はストリームについて同じことを述べ、7.2.4.2 はストリームを解放するとそのレコーダーも解放されるとしています。
UVM 2020.3.2 の `uvm_tr_database::establish_link` は、両側の型とデータベースを確かめますが、解放済みかどうかは確かめません。解放したレコーダーへのリンクは、エラーなしで `do_establish_link` に渡されます（グループ L006、6件）。
解放したストリームへのリンクでは、データベースが違うと報告するときにストリームのデータベースがもう設定されていないので、null アクセスで止まります。

修正モードでは、[0028](../patches/0028-tr-database-link-after-free.patch) が、どちらかの側が開いても閉じてもいないレコーダーかストリーム、つまりライブラリが解放済みとして扱うものであるとき、`UVM/TR_DB/BAD_LINK` をエラーとして出し、`do_establish_link` を呼ばずに戻ります。
この確認はデータベースの確認より前に行います。
マクロがなければ公式版のコードがコンパイルされ、どの行も行番号が変わりません。

## 2026年12月24日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 は `fccb8b97` で始まる）、既定シード、`UVM_NO_DPI` を使いました。

グループの6件のテストは、公式版と互換モードのビルドではエラーが出ないので失敗します。`KIRIMA_UVM_FIX_ALL` か `KIRIMA_UVM_FIX_LINK_FREED` を定義すると、期待値と一致しました。
リンクを張るスイートのほかの66件は、0001 から 0028 までのビルドでどちらのモードでも同じ結果でした。

[`link_freed_controls.sv`](link_freed_controls.sv) は、`do_establish_link` の呼び出しを数えるデータベースで、レコーダーとストリームをリンクします。
公式版では修正を再現できないので、対照に定義はありません。公式版と互換モードのビルドは同じ行を出し、どちらも最後のリンクで null アクセスにより止まりました。修正モードのビルドは次の点で異なりました。エラーはそれぞれ1行になり、リンクと解放済みの側を示しました。

| リンク | 公式版 | 修正モード |
|---|---|---|
| 開いている2つのレコーダー | 呼び出し | 呼び出し |
| 開いている2つのストリーム | 呼び出し | 呼び出し |
| 閉じたレコーダー | 呼び出し | 呼び出し |
| どちらかの側の解放したレコーダー | 呼び出し | エラー |
| 解放したストリームのレコーダー | 呼び出し | エラー |
| フラッシュしたレコーダー | 呼び出し | エラー |
| 開いているレコーダーとそのストリーム | 呼び出し | 呼び出し |
| 解放したストリーム | null アクセス | エラー |

修正モードのビルドは `NO_CFG` の警告を出しませんでした。公式版は、解放したレコーダーとストリームにストリームとデータベースを問い合わせるので、4件出しました。
2種類の変異はどちらも出力を変えました。右側だけを確かめると解放した左側を見逃し、レコーダーが開いているかだけを確かめると閉じたレコーダーを解放済みとして報告しました。

Verilator 5.054 も、公式版と修正モードのビルドで kirimasim と同じ行を出し、公式版は同じリンクで null ポインタ参照により止まりました。

### 全件比較

4並列、既定シード、`UVM_NO_DPI`、1件あたり900秒で全件を実行しました。0001 から 0028 までの互換モードのビルドは、2,829件すべてで判定と理由が公式版と一致し、出力のある2,517件すべてで出力全体も一致しました。
[PACK-SIZE](pack-size.ja.md#全件比較) の 0001 から 0025 までの修正モードのビルドと比べると、0001 から 0028 までの修正モードのビルドで変わったのは11件だけでした。[RECORD-INT](record-int.ja.md) の2件、[SHALLOW](shallow.ja.md) の3件、LINK-FREED の6件が一致するようになりました。
一致は2,430件、失敗は251件、未対応は148件でした。

## 制限

- 一度も開いていないレコーダーやストリームも、開いても閉じてもいないので、修正モードではそれへのリンクもエラーになります。ライブラリがレコーダーとストリームを渡すのは、それらを開く `open_recorder` と `open_stream` だけです。

## 再現方法

[スイートの準備](../docs/failures.ja.md#再現方法)を済ませ、`KIRIMASIM` に絶対パスを設定します。リポジトリのルートで始めます。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "m28$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-8]-*.patch
done
for lib in 2020.3.2 2020.3.2-m28compat 2020.3.2-m28fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=link_freed_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/link_freed_controls.sv | grep '^UT:'
done
```

全件比較では、`$SUITE/out/a.json` と `$SUITE/out/cap-a` は[スイートの準備](../docs/failures.ja.md#再現方法)と [C0 の検査](compat.ja.md#再現方法)で作る公式版の実行と出力の記録、`$SUITE/out/f25fix.json` は [PACK-SIZE](pack-size.ja.md#再現方法) の 0001 から 0025 までの修正モードの実行です。
失敗が残るので、ランナーは1で終わります。比較はどれも0で終わるはずです。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "m28$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-8]-*.patch
done
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-m28$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/m28$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-m28compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-m28compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-m28compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/m28compat.json"
expect=()
for id in $(awk -F, '$1 == "RECORD" && $2 ~ /^L(061|096|099|105|006)$/ {print $3}' docs/failures.csv); do
  expect+=(--expect-fix "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/f25fix.json" "$SUITE/out/m28fix.json"
```
