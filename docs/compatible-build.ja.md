# C4 — 互換モードのビルドの評価

[English](compatible-build.md) · [C4 の計画](development-plan.ja.md#互換モードの段階) · [負荷](load.ja.md) · [C0 の検査](../checks/compat.ja.md) · [パッチ](../patches/README.ja.md)

0001 から 0127 のパッチを当てた互換モードのビルドを、2つのシミュレータで Accellera UVM 2020.3.2 と比べました。
**比べた出力はすべて同じでした。多くの設定やオーバーライドを検索する、接続先が多い、データを格納する、といったテストベンチでは速くなり、遅くなった負荷はありません。**
こうした処理が少ないテストベンチでは、測れるほどの短縮はありません。

## ビルドの内容

互換モードのビルドは、UVM 2020.3.2 に 0001 から 0127 のパッチを当てたものです。
117件の修正パッチは、マクロを定義しなければ公式版のコードをそのまま残します。
10件の高速化パッチ（0118 から 0127）は、両モードでコードを置き換えます。
特定のシミュレータ向けのコードはなく、DPI のコードも変えていません。

0128 から 0135 は、後から加えた修正パッチです。
[`compare_source.py`](../tools/compare_source.py) が調べる5通りの DPI の定義のすべてで、互換モードの展開後のソースは字句単位で変わりません。
そのため、このページの結果は 0001 から 0135 の互換モードのビルドにも当てはまります。

## ビルドの再現

```sh
git clone https://github.com/kurochan001/kirima-uvm.git && cd kirima-uvm
SUITE="$PWD/out/kirimasim-uvm-tests"
git clone --no-checkout https://github.com/kurochan001/kirimasim-uvm-tests.git "$SUITE"
git -C "$SUITE" checkout --detach c033dfd97fdb4ce859d51c1c594e62e55d55aff4
(cd "$SUITE" && python3 tools/fetch_uvm.py)
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "p127$mode" patches/00*.patch patches/010*.patch patches/011*.patch patches/012[0-7]*.patch
done
grep '"content_sha256"' "$SUITE"/out/2020.3.2-p127*.lock
```

2026年12月25日に、空のディレクトリでこのコマンドを実行しました。
2つのビルドは、検査に使ったものと全ファイルが同じでした。
各ビルドのロックには、全ファイルから求めたハッシュが入っています。

| モード | `content_sha256` |
|---|---|
| 互換 | `3c5c310cfd419f60b0ef70d2953ce8c53225a943edb0f06c5b65dee707aed630` |
| 修正 | `2147b3936fa1b17521c558693e7feb34c1199ae58e19407d37e430b276f81553` |

## 比べた範囲

どの行も、互換モードのビルドと公式版の比較です。
kirimasim 0.7.0 は[スイートの結果](failures.ja.md)に使っているローカルビルド、0.7.2 は macOS 向けの公開版です。
Verilator は 5.054 です。

| 比較の内容 | シミュレータ | 範囲 | 差 |
|---|---|---|---:|
| [スイート](failures.ja.md#再現方法)の判定と、記録された理由 | kirimasim 0.7.0 | 2,829件（一致2,314件、失敗381件、未対応134件） | 0 |
| スイートの標準出力全体 | kirimasim 0.7.0 | 出力のある2,517件。既定のシードと、シード1、73 | 0 |
| スイートの標準出力全体 | kirimasim 0.7.2 | 出力のある2,519件。既定のシード | 0 |
| 標本の標準出力全体 | Verilator | スイートが Verilator で動かす2,252件から、パスの順に30件ごとに1件選んだ75件。シード1、73 | 0 |
| DPI を使うテストの標準出力全体 | Verilator | コマンドライン20件、HDL 信号へのアクセス38件、正規表現29件。シード1、73。HDL の1件は両方のライブラリで失敗し、シード1だけで動く | 0 |
| 乱数の状態、オブジェクトの数、起きる順序、ユーザーのフックの呼び出しを記録する[プローブ](../checks/compat.ja.md#プローブ) | 3つすべて | 既定のシードと、シード1、73 | 0 |
| ハッシュとパッカーの[形式モデル](../checks/fast-functions.ja.md) | kirimasim-formal | モデルの大きさに収まるすべての入力 | 0 |
| 状態を持つ処理の[乱数による API 呼び出しと対照テスト](../checks/fast-state.ja.md) | kirimasim 0.7.0 と Verilator | API 呼び出しは12シード。うち3シードは Verilator でも実行 | 0 |
| メッセージの行番号 | – | 変更した全ファイル。`prepare_build.py` が検査 | 0 |

## 時間とメモリ

表は、操作1回のプロセッサ時間の中央値（µs）です。
2026年12月25日に macOS arm64 で、ライブラリを交互に入れ替えながら5回（config database の set は7回）測りました。
同じ機械でほかの処理も動いていました。
kirimasim は公開版の 0.7.2 です。0.7.0 のローカルビルドはアサーションを含み、[時間が長くなる](simulator-costs.ja.md)ためです。
**太字**は、時間の範囲が公式版と重ならなかったものです。
[負荷](load.ja.md#操作1回の費用)と、[命令数や時間の範囲](load.ja.md#パッチの結果)は、別のページにあります。
8バイトの格納は、kirimasim では短すぎて測れませんでした。
`<` の付いた時間は、シミュレーションの開始の時間と区別できないほど短い操作の、範囲の上端です。

![kirimasim と Verilator での、公式版に対する時間の比。小さなテストベンチ全体はほぼ同じ。6つの操作は両方のモードで速くなり、アイテム、objection、レジスタはほとんど変わらない。](diagrams/run-time.ja.svg)

図は、主な負荷を公式版と比べたものです。すべての負荷の時間は、次の表にあります。
速くなる理由は、[別のページ](speedups.ja.md)で説明します。

| 負荷 | 件数 | kirimasim：公式版 | 互換 | 修正 | Verilator：公式版 | 互換 | 修正 |
|---|---:|---:|---:|---:|---:|---:|---:|
| 部品を1つ作り、全フェーズを実行 | 10 | 1,695 | **1,441** | **1,444** | 34.7 | 32.9 | 33.3 |
| | 100 | 1,556 | 1,278 | **1,270** | 34.1 | 31.9 | 32.8 |
| ドライバへのアイテム1個の受け渡し | 1 | 219 | 208 | 230 | 5.61 | 5.23 | 5.35 |
| | 16 | 299 | 278 | 309 | 8.91 | **8.75** | 9.04 |
| objection の raise と drop を1回ずつ | 2 | 224 | 206 | 229 | 4.04 | 4.09 | 4.38 |
| | 8 | 613 | 576 | 615 | 11.3 | 11.2 | 12.2 |
| config_db の get | 1 | 44.2 | 38.6 | 41.2 | 1.99 | 1.95 | 1.97 |
| | 64 | 624 | **330** | **330** | 6.11 | **4.79** | **4.93** |
| 同上、設定の末尾が `*` | 1 | 44.5 | 37.6 | 37.6 | 1.91 | 1.92 | 1.98 |
| | 64 | 616 | **352** | **344** | 5.92 | **5.52** | **5.42** |
| 新しいスコープへの config_db の set | 1 | 488 | **< 257** | < 310 | 55.5 | **1.90** | **2.15** |
| | 2,000 | 3,874 | **< 227** | **< 176** | 103 | **1.96** | **2.27** |
| オブジェクトの create | 1 | 29.8 | 30.9 | 31.3 | 1.74 | 1.58 | 1.52 |
| | 64 | 549 | **226** | **221** | 4.30 | **2.92** | **2.76** |
| 抑止されるメッセージ | 1 | 3.30 | 3.43 | 3.32 | 0.018 | 0.017 | 0.017 |
| 出力するメッセージ | 1 | 69.6 | 69.9 | 70.1 | 2.27 | 2.22 | 2.27 |
| analysis ポートの write | 1 | 6.66 | 4.48 | 4.25 | 0.056 | 0.025 | 0.025 |
| | 8 | 47.9 | **33.2** | **32.7** | 0.893 | **0.142** | **0.143** |
| 32ビットの値の格納と復元 | 64 | 184 | **10.8** | **9.61** | 0.040 | 0.016 | 0.016 |
| ビット配列の格納、列のコピー、復元 | 8 | – | – | – | 0.583 | < 1.58 | < 1.85 |
| | 256 | 25,446 | **2,990** | **2,828** | 9.05 | 5.30 | 6.23 |
| 同上、バイト配列 | 8 | – | – | – | 0.304 | < 0.750 | < 0.734 |
| | 256 | 14,738 | **962** | **950** | 6.43 | **1.01** | **0.988** |
| 同上、int の配列 | 8 | – | – | – | 0.344 | < 0.937 | < 0.975 |
| | 256 | 13,533 | **616** | **551** | 4.95 | **< 1.36** | **< 1.39** |
| 同上、幅の広いフィールド | 8 | – | – | – | 0.334 | < 0.607 | < 0.710 |
| | 256 | 12,299 | **496** | **451** | 8.10 | **< 1.07** | **< 1.09** |
| 同上、文字列 | 8 | – | – | – | 0.225 | < 1.14 | < 0.986 |
| | 256 | 4,309 | **1,933** | **1,978** | 13.1 | 12.0 | 11.3 |
| レジスタの書き込みと読み出し | 1 | 1,398 | 1,400 | 1,527 | 31.7 | 31.3 | 32.7 |
| | 64 | 1,459 | 1,499 | 1,596 | 32.1 | 31.2 | 34.1 |
| 乱数アイテム1個の駆動、観測、照合 | 10 | 514 | 522 | 560 | 8.94 | 9.37 | 10.1 |

kirimasim での負荷のメモリは、公式版が 243 MiB、互換モードが 246 MiB、修正モードが 254 MiB でした。
Verilator で最も大きい負荷では、順に 665、665、683 MiB でした。

自作ではない [VeeR EL2 のデータメモリのテストベンチ](load.ja.md#自作ではないテストベンチ)も、公開した版（0001 から 0135）で実行しました。
表は、同じ回の公式版に対する全体の時間の比で、7回の中央値と範囲です。

| シミュレータ | 互換モード | 修正モード |
|---|---:|---:|
| kirimasim 0.7.2 | 0.99（0.94〜1.06） | 1.05（0.96〜1.19） |
| Verilator 5.054 | 1.00（0.93〜1.06） | 1.06（1.02〜1.20） |

互換モードでは差がありませんでした。このテストベンチは、速くなった操作をほとんど使わないためです。
修正モードについては、[修正モードの評価](fix-build.ja.md#時間)で説明します。

## 確認していないこと

- kirimasim 0.7.0、0.7.2 と Verilator 5.054 以外のシミュレータ。
- スイートが Verilator で動かせる、残りの2,177件。
- kirimasim での DPI と、商用シミュレータの HDL アクセス。
- 既定の定義、`UVM_NO_DPI`、[パッカーのページ](../checks/fast-functions.ja.md)に書いた大きさのほかの、ライブラリのマクロ定義。
- 大きなテストベンチ。負荷は1つの操作の繰り返しで、自作ではないテストベンチも小さなものが1つだけです。
- 規格が定めていないライブラリのメンバーに書き込むコード。互換モードでは[保証の対象外](development-plan.ja.md#先に決める方針)です。
- ほかの処理がない機械での時間。

これらのテストで出力が同じでも、すべてのテストベンチが同じ動きをするとは言えません。
[配布物](../release/README.ja.md)の互換モードは、前処理をするとこのビルドと同じコードになります。

## 再現方法

先に[ビルド](#ビルドの再現)のコマンドを実行し、`KIRIMASIM` にシミュレータの絶対パスを設定します。
比較の終了コードは、どれも0になるはずです。

```sh
KIRIMA_UVM="$PWD"; uvm="$SUITE/third_party/uvm"; lock="$SUITE/out/2020.3.2-p127compat.lock"
# 全テストの判定と理由。失敗が残るため、ランナーの終了コードは1です
(cd "$SUITE" && python3 tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 6 --timeout 900 --json out/official.json)
(cd "$SUITE" && python3 tools/run_with_uvm.py --lock "$lock" tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 6 --timeout 900 --json out/p127compat.json)
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/official.json" "$SUITE/out/p127compat.json"
# 出力全体。ほかのシードでは、-- の後に --seed 1 か --seed 73 を加えます
python3 tools/full_output_uvm.py capture "$SUITE" -- --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-official" -j 6
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$lock" -- --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-p127compat" -j 6
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-official" "$SUITE/out/cap-p127compat"
# Verilator での DPI のテストと標本。-O0 で C++ のビルドを短くします
export MAKEFLAGS="OPT_FAST=-O0 OPT_SLOW=-O0 OPT_GLOBAL=-O0"
for tests in runner=cmdline runner=hdl runner=regex every=30; do
  python3 tools/full_output_uvm.py capture-verilator "$SUITE" "--$tests" --seeds 1 73 -j 4 --output "$SUITE/out/vl-official-$tests"
  python3 tools/full_output_uvm.py capture-verilator "$SUITE" --lock "$lock" "--$tests" --seeds 1 73 -j 4 --output "$SUITE/out/vl-p127compat-$tests"
  for seed in 1 73; do
    python3 tools/full_output_uvm.py compare "$SUITE/out/vl-official-$tests/seed-$seed" "$SUITE/out/vl-p127compat-$tests/seed-$seed"
  done
done
unset MAKEFLAGS
# プローブと時間
python3 checks/compat_probe.py "$uvm/2020.3.2" "$uvm/2020.3.2-p127compat" --kirimasim "$KIRIMASIM"
python3 checks/compat_probe.py "$uvm/2020.3.2" "$uvm/2020.3.2-p127compat" --verilator verilator
python3 tools/measure_load.py "$uvm/2020.3.2" "$uvm/2020.3.2-p127compat" "$uvm/2020.3.2-p127fix" --kirimasim "$KIRIMASIM" --clock cpu_seconds
python3 tools/measure_load.py "$uvm/2020.3.2" "$uvm/2020.3.2-p127compat" "$uvm/2020.3.2-p127fix" --verilator verilator --scale 10 --clock cpu_seconds
```
