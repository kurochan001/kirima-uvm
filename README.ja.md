# Kirima UVM

[English](README.md)

Kirima UVM は、複数のシミュレータで使える UVM（Universal Verification Methodology）
ライブラリを SystemVerilog で開発するプロジェクトです。まず IEEE 1800.2-2020 への準拠を目指します。

## 開発状況

現在は計画段階です。ライブラリはまだリリースしていません。

## 検証方針

独立したテストスイート [kirimasim-uvm-tests](https://github.com/kurochan001/kirimasim-uvm-tests)
を使い、規格から導いた期待値と実際の動作を照合する予定です。
差が見つかった場合は、該当する条項とテストケース、再現に必要なライブラリとシミュレータの版を記録します。
