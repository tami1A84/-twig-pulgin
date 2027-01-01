# 絵と色のもと

テーマの色、壁紙、アイコン、ワードマーク、電脳ぺんぎんの絵を書き出すプログラムです。使うだけなら要りません。色や絵を直したいときに動かすと、`theme/`、`apps/`、`plugins/` のファイルをその場で書き換えます。

| | 書き出すもの |
|---|---|
| `theme.py` | `theme/twig` と `theme/twig-dark` の色、設定、壁紙（色を変えるのはここ） |
| `icons.py` | `apps/icons` と `plugins/atwig.home/icons` |
| `wordmark.py` | `plugins/atwig.home/mark-light.svg` と `mark-dark.svg` |
| `ghost.py` | `plugins/atwig.ghost/art/penguin.png`（絵の切り分けは `ghost_parts.py`） |

## 用意するもの

- Python 3 と `pillow numpy scipy fonttools`。`ghost.py` には `opencv-python-headless` も
- [tami1A84/-twig](https://github.com/tami1A84/-twig)：粘土のアイコンの元の絵を読みます（`ghost.py` には要りません）
- 書体：M PLUS Rounded 1c ExtraBold と、Noto Sans CJK の可変版（`NotoSansCJK-VF.otf.ttc`）

場所は環境変数で渡します。

```bash
cd ~/twig-omarchy/source
export TWIG_REPO=~/twig
export ROUND_FONT=~/fonts/MPLUSRounded1c-ExtraBold.ttf CJK_FONT=~/fonts/NotoSansCJK-VF.otf.ttc
python3 theme.py
```

`clay/penguin.jpg` が、電脳ぺんぎんの元の絵です。頭、体、羽、足、触角、目、くちばしに切り分け、足をずらし、触角をバネのように曲げてコマにします。

![歩くところ](../docs/ghost-motion.gif)

`docs/ghost-motion.gif` と、3枚の `preview.png` は画面を撮ったり合成したりしたもので、ここからは作れません。
