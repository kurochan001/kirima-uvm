# C2 — 結果を変えないハッシュ、照合、格納の高速化

[English](fast-functions.md) · [C0 の検査](compat.ja.md) · [負荷](../docs/load.ja.md) · [計画](../docs/development-plan.ja.md#互換モードの段階)

パッチ 0118 から 0120 は、最初の高速化パッチです。
両モードで公式版のコードを置き換えますが、テストベンチから観測できることは何も変わりません。
3件とも、結果が引数と格納済みのビットだけで決まる関数を速くします。

| パッチ | 関数 | 変更後の処理 |
|---|---|---|
| [0118](../patches/0118-oneway-hash.patch) | 部品やシーケンスの乱数シードを作る `uvm_oneway_hash` | ビットごとのループの代わりに、256項目の表で1バイトずつ計算する |
| [0119](../patches/0119-glob-match.patch) | config_db のスコープ、名前、インスタンスのパスを照合する、DPI なしの `uvm_re_match` | 最初の `*` か `?` より前の文字をまとめて比べ、残りは公式版のループに任せる |
| [0120](../patches/0120-packer-words.patch) | `uvm_packer` の `pack_field_int` と `unpack_field_int` | 1ビットずつではなく、64ビットまでを一度に写す |

0119 は、準備済みの式を4,096個まで保存します。
修正モードでは、[GLOB-PLUS](glob-plus.ja.md) の `+` の置き換えを呼び出しのたびに行わずに済みます。

## 2026年12月25日の結果

macOS arm64 の kirimasim 0.7.0 基準ビルド（SHA-256 の先頭 `fccb8b97`）、既定シード、`UVM_NO_DPI` を使いました。
[負荷](../docs/load.ja.md)ごとの、操作1回あたりの kirimasim VM の命令数です。

| 負荷 | 件数 | 公式版 | 互換モード | 修正モード（適用前） | 修正モード（適用後） |
|---|---:|---:|---:|---:|---:|
| 部品を1つ作り、全フェーズを実行 | 100 | 39,384 | 23,663 | 39,452 | 23,731 |
| config_db の get | 1 | 1,271 | 662 | 1,710 | 669 |
| | 64 | 41,637 | 7,403 | 70,642 | 7,410 |
| config_db の get、設定の末尾が `*` | 64 | 41,653 | 8,355 | 72,258 | 8,362 |
| 32ビットの値の格納と復元 | 64 | 1,493 | 159 | 1,497 | 163 |

[C1 の表](../docs/load.ja.md#操作1回の費用)にあるほかの負荷では、2つを除いて命令数は変わりませんでした。
config_db の set は0.4%減りました。
オーバーライドが64件のファクトリの create は、互換モードで10,340から10,592に増えました。
この負荷は、オーバーライドの照合で、変更した関数を呼びません。`uvm_re_match` の呼び出しを数えると0回でした。
静的な表を持つ小さな補助関数を1つ足しただけのライブラリでも同じだけ増えたので、kirimasim が生成するコードの違いによるものです。
5回の実行の時間の中央値は、前が930µs、後が925µsでした。
修正モードでは、適用前から10,592でした。
どちらのモードでも、すべての負荷の出力はパッチの前後で同じでした。

操作1回のプロセッサ時間も、`--clock cpu_seconds` で、ライブラリを交互に入れ替えながら5回測りました。
同じマシンでほかのプログラムも動いていたため、小さな差は見えません。
括弧内は、測定値から考えられる最も広い範囲です。

| 負荷 | 件数 | 公式版（µs） | 互換モード（µs） |
|---|---:|---:|---:|
| 部品を1つ作り、全フェーズを実行 | 100 | 2,545（2,439〜2,587） | 2,414（2,282〜2,498） |
| config_db の get | 1 | 70（58〜85） | 72（47〜95） |
| | 64 | 878（854〜892） | 517（499〜564） |
| config_db の get、設定の末尾が `*` | 64 | 888（863〜903） | 571（565〜584） |
| 32ビットの値の格納と復元 | 64 | 304（300〜308） | 20（17〜27） |

設定が1件だけの get では、測れるほどの短縮はありません。部品の生成では、範囲が重なっています。
そこで、ハッシュ関数だけの時間も測りました。46文字の文字列で20,000回呼び、交互に7回実行しました。
1回の呼び出しは、0118 の前が98.5µs（96.4〜101.2）、後が13.5µs（10.6〜17.0）でした。
部品1つにつき2回呼ぶので、2,545µs のうち約170µs を減らせる計算です。

### 全件比較

ビルドごとに6並列、既定シード、`UVM_NO_DPI`、1件あたり900秒で全件を実行しました。
0001 から 0120 までの互換モードのビルドは、2,829件すべてで判定と理由が公式版と一致し、出力のある2,517件すべてで出力全体も一致しました。
0001 から 0120 までの修正モードのビルドは、2,829件すべてで判定と理由が 0001 から 0117 までの修正モードのビルドと一致し、出力のある2,562件すべてで出力全体も一致しました。
一致2,620件、失敗61件、未対応148件も変わりません。

## 結果が同じだと言える根拠

**ハッシュ。** [`oneway_hash.py`](oneway_hash.py) は、両方のライブラリの関数から、CRC の初期値、1バイト分の処理、結果の計算の3つを切り出します。
その周りの、文字列を読む部分とシードを扱う部分は同じでなければならず、違えばスクリプトが止まります。
表は、CRC のビットを逆順にして持ちます。
モデルは、この順序の違いを除いて3つの部分が一致することを、すべての CRC、バイト、シードについて表します。
バイト数についての帰納法により、どの長さの文字列でも関数は一致するので、長さの制限は要りません。
3つのアサーションは、kirimasim-formal と kirimasim-formal-native の両方で成り立ちました。
表の256項目それぞれの1ビットを反転した版と、コードを変えた8つの版は、どちらのツールでもすべて検出されました。
切り出した部分を組み直した関数は、kirimasim と Verilator 5.054 で、3,255個の文字列についてライブラリの関数と同じ値を返しました。

**照合。** 文字列は、フォーマル検証ツールの対象外です。
[`glob_match.py`](glob_match.py) は、両方のライブラリから `uvm_re_match` を切り出し、次の組み合わせで結果を比べます。

- `a`、`b`、`*`、`?`、`^`、`+`、`/` からなる5文字までのすべての式と、`a`、`b`、`*`、`^` からなる5文字までのすべての文字列。26,764,920組です。
- 60個までの部品をつないだ乱数の式による8,000,000組。

GLOB-PLUS の修正の有無によらず、違いはありませんでした。
これより長い入力についての説明は簡単です。最初の `*` か `?` より前では、公式版のループは等しい文字しか受け入れず、その後のコードは変えていません。
コードを変えた11の版のうち、9つで結果が変わりました。
残りの2つでは結果は変わりえません。1つは2つの表の片方を空にしなくなるだけで、もう1つは `substr` の動作により不要になる長さの確認を省くだけです。

**パッカー。** [`packer_words.py`](packer_words.py) は、両方のライブラリから2つの関数を切り出し、0から64までの大きさごとにモデルを1つ作ります。
136ビットの列の73通りの位置すべてで、どの列とどの値についても、両方の版は同じ列と位置を残し、同じ値を返します。
もう1つのモデルは、大きさが0から64で、その位置から64ビットが存在するときだけ、まとめて写すことを示します。
それ以外では公式版のループが動き、そのループの文が同じことをスクリプトが確かめます。
66個のモデルはどちらのツールでも成り立ち、コードを変えた10の版はすべて検出されました。
[`packer_words_controls.sv`](packer_words_controls.sv) は、ライブラリの実際のパッカーを比べます。値に X と Z を含む場合、負の大きさ、列の末尾の位置も試します。
kirimasim は、どちらのモードでも、パッチの前後で同じ行を出力しました。Verilator でも、公式版と互換モードの出力は同じでした。

**ライブラリ全体。** [互換性のプローブ](compat.ja.md)は、乱数の状態、オブジェクトの数、プロセスが起きる順序を記録します。
既定シード、1、73 のすべてで、両モードともパッチの前後の出力は同じでした。

## 限界

- 効果は負荷によって変わります。部品が少なく、設定の検索も格納もほとんどないテストベンチは速くなりません。
- DPI を使う場合、`uvm_re_match` は C の正規表現を呼びます。そのコードは変えていません。
- `pack_field`、`unpack_field`、配列の格納は、今も1ビットずつ写します。
- パッカーのモデルの列は136ビットです。実際の幅は対照例で確かめています。
- 命令数は kirimasim の VM だけの指標です。別のシミュレータでの効果は測っていません。
- 時間は、ほかの処理も動いているマシンで測りました。

## 再現方法

[準備手順](../docs/failures.ja.md#再現方法)に従って `KIRIMA_UVM`、`SUITE`、`KIRIMASIM` を設定し、リポジトリのルートから始めます。
2つのフォーマル検証ツールを PATH に置き、繰り返すときは新しい出力先を使います。
全数の比較には、速い Verilator を使います。
パッカーの66個のモデルでは、kirimasim-formal の出力が約5 GB になります。

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "n117$mode" patches/00*.patch patches/010*.patch patches/011[0-7]*.patch
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "p120$mode" patches/00*.patch patches/010*.patch patches/011*.patch patches/0120*.patch
done
uvm="$SUITE/third_party/uvm"
old="$uvm/2020.3.2/src"
new="$uvm/2020.3.2-p120compat/src"

python3 checks/oneway_hash.py "$old" "$new" out/hash
kirimasim-formal oneway_hash_formal 2 out/hash/oneway_hash_formal.sv out/hash/fork
kirimasim-formal-native oneway_hash_formal 2 out/hash/oneway_hash_formal.sv out/hash/native

python3 checks/packer_words.py "$old" "$new" out/words
for model in condition $(seq -f 'size_%g' 0 64); do
  kirimasim-formal packer_words 2 "out/words/$model.sv" "out/words/fork-$model"
  kirimasim-formal-native packer_words 2 "out/words/$model.sv" "out/words/native-$model"
done

python3 checks/glob_match.py "$old" "$new" out/match_compat.sv
python3 checks/glob_match.py "$uvm/2020.3.2-n117fix/src" "$uvm/2020.3.2-p120fix/src" out/match_fix.sv
verilator --binary -O3 -Wno-fatal -Wno-lint --timescale 1ns/1ps --top-module glob_match \
  "+incdir+$new" out/match_compat.sv --Mdir out/match_compat
verilator --binary -O3 -Wno-fatal -Wno-lint --timescale 1ns/1ps --top-module glob_match \
  -DKIRIMA_UVM_FIX_GLOB_PLUS "+incdir+$new" out/match_fix.sv --Mdir out/match_fix
for mode in compat fix; do
  "out/match_$mode/Vglob_match" +EXPR=5 +TEXT=5 +RANDOM=4000000
done

for lib in 2020.3.2 2020.3.2-p120compat 2020.3.2-n117fix 2020.3.2-p120fix; do
  "$KIRIMASIM" --timescale=1ns/1ps --top=packer_words_controls "+incdir+$uvm/$lib/src" \
    -DUVM_NO_DPI "$uvm/$lib/src/uvm_pkg.sv" checks/packer_words_controls.sv
  "$KIRIMASIM" --timescale=1ns/1ps --top=oneway_hash_sim "+incdir+$uvm/$lib/src" \
    -DUVM_NO_DPI "$uvm/$lib/src/uvm_pkg.sv" out/hash/oneway_hash_sim.sv
done
python3 checks/compat_probe.py "$uvm/2020.3.2" "$uvm/2020.3.2-p120compat" --kirimasim "$KIRIMASIM"
python3 checks/compat_probe.py "$uvm/2020.3.2-n117fix" "$uvm/2020.3.2-p120fix" --kirimasim "$KIRIMASIM"
python3 tools/measure_load.py "$uvm/2020.3.2" "$uvm/2020.3.2-p120compat" --kirimasim "$KIRIMASIM"
```

フォーマルのモデルはすべて `BOUNDED_SAFE` を、比較は `differences 0` を報告する必要があります。
対照例の出力は、最初の2つのライブラリどうし、最後の2つのライブラリどうしで同じになります。
