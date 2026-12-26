# ゴースト（Omarchyの隅）

画面の右下で、ダチョウが地面に頭を入れて待ちます。カーソルを重ねると頭を出し、押すと [ゴースト](https://ghost.atwig.xyz) が開きます。

![待っているとき、ポインタを重ねたとき、押したとき（合成した絵）](preview.png)

入れ方、新しくする手順、戻し方は、[リポジトリのREADME](https://github.com/tami1A84/-twig-pulgin#readme) にあります。

## しないこと

- 声、サインイン、鍵、AIのキーには触れません。どれも ghost.atwig.xyz の中にあります。
- ファイルを読まず、何も保存せず、自分では通信しません。
- 待っているあいだも、頭を出したままのあいだも描き直しません。動くのは出し入れの約0.5秒だけです。
- 勝手に話しかけません。

## 中身

- `Service.qml`：全部。待つ場所、頭の出し入れ、開き方、`omarchy-shell atwig.ghost open` の受け口。
- `art/ostrich.png`：頭を入れた姿から出した姿まで、11コマを横に並べた絵。書き出すプログラムは、リポジトリの `source/ghost.py`。

次の版で知らせを足すときは、`Service.qml` の `IpcHandler` に受け口を1つ足し、吹き出しは別のファイルの別の `PanelWindow` にする。待っているときの軽さを変えないため。

## ライセンス

`Service.qml` は [MIT](LICENSE)。隅に置く窓の作りと受け口の形は [omarchy-clippy](https://github.com/jankeesvw/omarchy-clippy)（MIT、© 2026 Jankees van Woezik）を参考にしました。Clippyの絵、動き、ヒントは使っていません。絵は The Unlicense です。
