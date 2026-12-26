"""絵と色のもとの置き場所。違う場所にあるときは、環境変数で渡す。"""
import importlib.util
import os
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CLAY = Path(__file__).resolve().parent / 'clay'


def need(name, default, what):
    path = Path(os.environ.get(name, default)).expanduser()
    if not path.exists():
        raise SystemExit(f'{what} が {path} にありません。場所を {name} で渡してください（source/README.md）')
    return path


def twig_icons():
    """tami1A84/-twig の scripts/build-icons.py を読み込む（粘土のアイコンの切り抜き）。"""
    repo = need('TWIG_REPO', ROOT.parent / 'twig', 'tami1A84/-twig')
    spec = importlib.util.spec_from_file_location('build_icons', repo / 'scripts' / 'build-icons.py')
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def ghost_icon():
    """tami1A84/ghost の、ゴーストのアイコンの元の絵。"""
    repo = need('GHOST_REPO', ROOT.parent / 'ghost', 'tami1A84/ghost')
    return repo / '.ghost' / 'materials' / 'app-icon-source.jpg'


def round_font():
    return str(need('ROUND_FONT', '~/.local/share/fonts/MPLUSRounded1c-ExtraBold.ttf', 'M PLUS Rounded 1c ExtraBold'))


def cjk_font():
    return str(need('CJK_FONT', '/usr/share/fonts/noto-cjk/NotoSansCJK-VF.otf.ttc', 'Noto Sans CJK（可変）'))
