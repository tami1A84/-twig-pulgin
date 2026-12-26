# ゴースト（Omarchyの隅）

画面の右下で、ダチョウが地面に頭を入れて待ちます。押すと頭を出し、その場で声で話せます。ときどき、自分からもひとこと話します。

![自分からひとこと、押すとその場で聞く、声で返す、送る前の確認（合成した絵）](preview.png)

入れ方、新しくする手順、戻し方は、[リポジトリのREADME](https://github.com/tami1A84/-twig-pulgin#readme) にあります。

## 使い方

| すること | こうする |
|---|---|
| 呼ぶ、終える | ダチョウを左クリック。または `omarchy-shell atwig.ghost open`（Super + Ctrl + G） |
| 今日は静かに | 吹き出しの「しーっ」。または `omarchy-shell atwig.ghost quiet today` |
| ずっと静かに、また話して | 右クリックして選ぶ。または `quiet always`、`quiet off` |
| いつもの大きい画面で開く | 右クリックして選ぶ。または `omarchy-shell atwig.ghost page` |
| いますぐひとこと | `omarchy-shell atwig.ghost mutter` |

- 会話は [ゴースト](https://ghost.atwig.xyz) の小窓（`/corner`）です。どの画面へ移っても付いてきて、呼んでいるあいだは全画面の窓の上にも出ます。
- パソコンを起動して初めて話すときは、パスキーの確認があります。そのあとは小窓を隠しておくので、すぐ話せます。
- 終えると、出ていた確認もやめます。送りません。会話が終わって20秒そのままなら、自分で砂に戻ります。
- 小窓が出ると、文字の入力先は小窓に移ります。ほかの窓を押せば、会話を続けたまま作業に戻れます。

## 自分から話す

- 9時から22時、40分から80分おきに1回。話す文は `Lines.js` にあるものだけで、AIは使いません。
- 話す直前に `quiet.sh` が1回だけ見て、次のどれかなら黙ります：通知を止めている、全画面の窓がある、マイクが使われている、カメラや画面の映像がどこかに渡っている、録画している。3分より長く離席しているとき、ロック中も黙ります。
- 録った声が `~/.local/share/twig-omarchy/ghost-voice/<id>.wav` にあれば鳴らし、なければ文だけを出します。パソコンの読み上げの声は使いません。

## しないこと

- 会話の声、サインイン、鍵、AIのキーには触れません。どれも ghost.atwig.xyz の中にあります。
- 小窓から知るのは、窓の題の1語（待機、聞いています、考えています、話しています、確認、操作）だけです。話の中身は届きません。
- 小窓へ送るのは、呼ぶ合図（Pause）と終える合図（Shift + Pause）だけです。ほかの窓には送りません。
- 自分では通信しません。保存するのは、静かにすると決めた日だけです（`~/.local/state/twig-omarchy/ghost-quiet`）。
- 待っているあいだは描き直しません。動くのは、頭の出し入れと、話しているあいだだけです。
- 自分から話しても、聞き始めません。マイクが開くのは、押したときだけです。

## 中身

- `Service.qml`：ダチョウ、呼ぶ・終える、自分から話す、`omarchy-shell atwig.ghost` の受け口。
- `Corner.js`：小窓を出し入れするために Hyprland へ頼むこと。題のことばは、[ゴースト](https://github.com/tami1A84/ghost) の `src/lib/corner.ts` と同じにする。
- `Bubble.qml`：自分から話すときの吹き出しと、右クリックの選択肢。
- `Lines.js`：話す文と、話す時間。
- `quiet.sh`：いま声を出してよいか。
- `art/ostrich.png`：頭を入れた姿から出した姿まで、11コマを横に並べた絵。書き出すプログラムは、リポジトリの `source/ghost.py`。

## ライセンス

`Service.qml` は [MIT](LICENSE)。隅に置く窓の作りと受け口の形は [omarchy-clippy](https://github.com/jankeesvw/omarchy-clippy)（MIT、© 2026 Jankees van Woezik）を参考にしました。Clippyの絵、動き、ヒントは使っていません。絵は The Unlicense です。
