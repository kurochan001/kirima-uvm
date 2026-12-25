# 配布物の作り方

[English](BUILD.md) · [配布物に入る説明](README.ja.md) · [パッチ](../patches/README.ja.md)

[互換モードのビルド](../docs/compatible-build.ja.md#ビルドの再現)の手順で、テストスイートと公式版の UVM を用意します。
次に、マクロを定義せずにすべてのパッチを適用し、結果をまとめます。

```sh
python3 tools/prepare_build.py "$SUITE" release patches/0*.patch
python3 tools/make_release.py "$SUITE" "$SUITE/out/2020.3.2-release.lock" 2020.3.2-1 --output out/dist
```

[`make_release.py`](../tools/make_release.py) は、次の場合に止まります。

- ビルドが修正モードであるか、`prepare_build.py` のあとで変更されている。
- 適用したパッチが、このリポジトリのパッチとちょうど一致しない。
- 変更した公式版のファイルに注記がないか、新しいファイルにライセンスの表示がない。

配布物には、作ったマシンの時刻や利用者の名前は入りません。
同じ Python なら、同じバイト列になります。別の版では圧縮の結果が変わることがあるので、展開したファイルを比べてください。

## 版の公開

1. [README.md](README.md) と [README.ja.md](README.ja.md) の版、数字、リンクを更新します。ハイフンの後の番号は、同じ公式版に対する何番目の版かを示します。
2. 配布物を作って展開し、両方のモードでテストベンチを実行します。
3. コミットしてプッシュし、検査の成功を待ちます。そのコミットに `v2020.3.2-1` のタグを付けます。
4. そのタグから、配布物と `.sha256` ファイルを付けて GitHub のリリースを作ります。
