# 絵と色のもと

テーマの色、壁紙、アイコン、ワードマーク、ダチョウの絵を書き出すプログラムです。使うだけなら要りません。色や絵を直したいときに動かすと、`theme/`、`apps/`、`plugins/` のファイルをその場で書き換えます。

| | 書き出すもの |
|---|---|
| `theme.py` | `theme/twig` と `theme/twig-dark` の色、設定、壁紙（色を変えるのはここ） |
| `icons.py` | `apps/icons` と `plugins/atwig.home/icons` |
| `wordmark.py` | `plugins/atwig.home/mark-light.svg` と `mark-dark.svg` |
| `ghost.py` | `plugins/atwig.ghost/art/ostrich.png` と `docs/ghost-motion.gif` |

## 用意するもの

- Python 3 と `pillow numpy scipy fonttools`
- [tami1A84/-twig](https://github.com/tami1A84/-twig) と [tami1A84/ghost](https://github.com/tami1A84/ghost)：粘土の元の絵を読みます
- 書体：M PLUS Rounded 1c ExtraBold と、Noto Sans CJK の可変版（`NotoSansCJK-VF.otf.ttc`）

場所は環境変数で渡します。

```bash
cd ~/twig-omarchy/source
export TWIG_REPO=~/twig GHOST_REPO=~/ghost
export ROUND_FONT=~/fonts/MPLUSRounded1c-ExtraBold.ttf CJK_FONT=~/fonts/NotoSansCJK-VF.otf.ttc
python3 theme.py
```

`clay/` は、砂、粒、首の3つの絵です。「ダチョウのリレー」の試作の部品から切り出しました。

![頭の出し入れ](../docs/ghost-motion.gif)

`preview.png` の3枚は画面を撮ったり合成したりしたもので、ここからは作れません。
