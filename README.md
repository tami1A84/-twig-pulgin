# @twig for Omarchy

[Omarchy](https://omarchy.org) 4 を [@twig](https://github.com/tami1A84/-twig) の見た目にして、8つのアプリとゴーストをすぐ開けるようにするひとそろいです。地は白か黒だけで、色を持つのは粘土のアイコンとワードマークです。

![左が明るい版、右が暗い版](theme/preview.png)

| | 何か | 場所 |
|---|---|---|
| **テーマ** | 明るい `twig` と暗い `twig-dark`。バー、メニュー、通知、ロック画面、ターミナルまで | `theme/` |
| **アプリ** | 8つのアプリとゴーストを、ランチャー、ドック、キーから開く | `apps/` |
| **バーの左端** | @twigのワードマーク。押すと8つのアプリとゴーストが並ぶプラグイン（`atwig.home`） | `plugins/` |
| **隅のゴースト** | 右下で電脳ぺんぎんが眠って待ち、押すとその場で声で話せるプラグイン（`atwig.ghost`）。ときどき起きて、デスクトップを歩き回る | `plugins/` |
| **カレンダー** | 時計のカレンダーに、Nostrの予定を出す | `calendar/` |
| **絵のもと** | 色、壁紙、アイコン、電脳ぺんぎんの絵を書き出すプログラム | `source/` |

## 入れる

ターミナルに丸ごと貼ります。テーマ、ランチャーのアプリ、バーの左端、隅のゴーストが入ります。

```bash
git clone https://github.com/tami1A84/-twig-pulgin ~/twig-omarchy
bash ~/twig-omarchy/install.sh
```

**初めてのとき**は、続けて見た目を切り替えます。

```bash
omarchy theme set twig-dark
```

明るい版は `omarchy theme set twig` です。

**もう `twig` か `twig-dark` を使っているとき**（zipで入れた、入れ直した）は、代わりにこちらです。壁紙はそのまま残ります。

```bash
omarchy theme refresh
omarchy restart shell
```

使っているテーマにもう一度 `omarchy theme set` をすると、Omarchyが壁紙を次の1枚に替えます。壁紙を替えたいときは `omarchy theme bg next` です。ワードマーク、8つのアイコン、無地の順に替わります。

前にzipで入れたものがあっても、同じ場所に上書きするので、二重にはなりません。

> [!NOTE]
> リポジトリの名前が `-` で始まるので、`git clone` には必ず行き先（`~/twig-omarchy`）を付けてください。
> プラグインが2つ入っているため、`omarchy plugin add` では入りません。

### 好みで足す

どれも、したいときだけ。もう一度実行しても増えません。

**ドックに、8つのアプリとゴーストを並べる**

```bash
bash ~/twig-omarchy/apps/dock.sh
```

**ゴーストを Super + Ctrl + G で呼ぶ**

```bash
bash ~/twig-omarchy/plugins/ghost.sh window
```

**9つのアプリをキーで開く**

```bash
bash ~/twig-omarchy/apps/keys.sh
```

| キー | アプリ | 覚え方 |
|---|---|---|
| Super + Alt + C | 連絡先 | Contact |
| Super + Alt + M | メッセージ | Message |
| Super + Alt + P | ポスト | Post |
| Super + Alt + R | リレー | Relay |
| Super + Alt + D | カレンダー | Date |
| Super + Alt + A | 写真 | Album |
| Super + Alt + I | 招待状 | Invitation |
| Super + Alt + E | 絵文字 | Emoji |
| Super + Ctrl + G | ゴースト | Ghost |

もう開いているアプリは、2つ目を開かずにその窓へ移ります。ゴーストは電脳ぺんぎんを呼び、もう一度押すと会話を終えます。使われているキーが1つでもあれば、何も変えずに知らせて止まります。ゴーストだけ Super + Ctrl なのは、Super + Alt + G をOmarchyが使っているからです。

**時計のカレンダーに、Nostrの予定を出す**

時計のプラグイン `promaa.clock` を使っているときのものです。先に [calendar.atwig.xyz](https://calendar.atwig.xyz) を開き、下の中央に並ぶアイコンの左端を押して、`.ics` で終わるURLをコピーします。

```bash
python3 ~/twig-omarchy/calendar/calendar.py
```

「コピーしたURLを貼ってEnter」と出たら貼ります。予定が出なければ、カレンダーの「TODAY」の右にある丸い矢印を押してください。見るだけで、Omarchyから予定は書き込めません。URLには公開鍵（npub）が入るので、このリポジトリには書いていません。

## 新しくする

```bash
git -C ~/twig-omarchy pull
bash ~/twig-omarchy/install.sh
omarchy theme refresh
omarchy restart shell
```

最後の行は、バーと隅の絵を新しいものに切り替えるためです。

## 隅のゴースト

![眠って、起きて、歩いて、ひとこと話して、隅へ帰る](docs/ghost-motion.gif)

- **呼ぶ：** 電脳ぺんぎんを左クリックするか、Super + Ctrl + G。すぐそばに小さな窓が出て、そのまま声で話せます。別のワークスペースに移っても付いてきます。もう一度で終わります。
- **声で呼ぶ：** 「ねえねえ」と声をかけても呼べます。使うには、下の1行で足します。
- **歩き回る：** 3分から6分おきに起きて、デスクトップを20秒ほど散歩します。窓を開いているときは、歩いたあと隅へ帰って眠ります。電池で動いているときと、下の、自分から話さないときは歩きません。
- **自分から話す：** 9時から22時のあいだに、40分から80分おきに1回。通知を止めているとき、全画面のとき、マイクや画面の共有を使っているとき、離席しているときは黙っています。
- **静かにする：** 吹き出しの「しーっ」で、今日は黙ります。右クリックすると、「ずっと静かに」と「大きい画面で開く」も選べます。
- **歩かせない：** 右クリックして「隅にいて」。隅へ帰り、「歩いていいよ」と言うまで動きません。

「ねえねえ」で呼べるようにするには（約65MBを取りに行きます。`sudo` は使いません）：

```bash
bash ~/twig-omarchy/plugins/ghost.sh ear && omarchy restart shell
```

聞き取るのはこのパソコンの中だけで、呼ばれるまで音はどこにも送りません。右クリックの「呼びかけを切る」で、いつでも止められます。

くわしくは [plugins/atwig.ghost](plugins/atwig.ghost/README.md) にあります。

## 戻す

全部外して、入れる前のテーマ、バー、ドック、キーに戻します。

```bash
bash ~/twig-omarchy/uninstall.sh
```

1つだけ外すこともできます。

| 外すもの | コマンド |
|---|---|
| テーマ | `bash ~/twig-omarchy/theme/theme.sh back` |
| ランチャーのアプリ | `bash ~/twig-omarchy/apps/apps.sh remove` |
| ドックの並び | `bash ~/twig-omarchy/apps/dock.sh back` |
| キー | `bash ~/twig-omarchy/apps/keys.sh back` |
| バーの左端 | `bash ~/twig-omarchy/plugins/home.sh back` |
| 隅のゴースト（キーと小さい窓も） | `bash ~/twig-omarchy/plugins/ghost.sh back` |
| 「ねえねえ」の耳だけ | `bash ~/twig-omarchy/plugins/ghost.sh ear back` |
| Nostrの予定 | `python3 ~/twig-omarchy/calendar/calendar.py back` |

日本語のClippy（`n.clippy-ja`）が動いていれば、同じ隅なので `ghost.sh` が休ませ、`back` で起こします。前から止めてあったときは、止まったままです。起こすには `omarchy plugin enable n.clippy-ja` を使います。

## 1つずつ入れる

`install.sh` は、次の4つを順に動かすだけです。

```bash
bash ~/twig-omarchy/theme/theme.sh
bash ~/twig-omarchy/apps/apps.sh
bash ~/twig-omarchy/plugins/home.sh
bash ~/twig-omarchy/plugins/ghost.sh
```

## 変えるところ、変えないところ

- テーマの窓は、1ピクセルの細い縁と12ピクセルの角丸です。影、ぼかし、動く壁紙は使いません。縁や角丸を自分で決めたいときは、`~/.config/hypr/looknfeel.lua` に書いたほうが勝ちます。
- 自分の設定ファイルのうち、書き換えるのは次のところだけです。
  - `~/.config/omarchy/shell.json`：バーの左端（`home.sh`）、ドックの並び（`dock.sh`）
  - `~/.config/hypr/bindings.lua`：最後に足す、印で囲んだひとまとまり（`keys.sh`）
  - `~/.config/hypr/hyprland.lua`：最後に足す4行（`ghost.sh window`）
  - `~/.config/omarchy/calendars.json`：予定の配信を1つ（`calendar.py`）
- `bindings.lua` と `hyprland.lua` は、最初に足す前の控えを、同じ場所に `.before-twig` の名前で残します。
- 同じ名前のアプリやテーマが先にあれば、上書きしません。
- 戻すための控えは `~/.local/state/twig-omarchy` にあります。

## 確かめたこと

入れる、入れ直す、zipの版の上から入れる、全部戻すまでを、Omarchy 4.6.3のコマンドと、画面の代わりをするプログラムで通しました。実機でも、このリポジトリから入ることを確かめています。

## ライセンス

[The Unlicense](LICENSE)（パブリックドメイン）。アイコン、絵、壁紙も同じです。

例外は `plugins/atwig.ghost/Service.qml` で、[MIT](plugins/atwig.ghost/LICENSE) です。隅に置く窓の作りと受け口の形は [omarchy-clippy](https://github.com/jankeesvw/omarchy-clippy)（MIT、© 2026 Jankees van Woezik）を参考にしました。使うときや配るときは、このライセンスの文も一緒に残してください。

「ねえねえ」の聞き取りに使うものは、このリポジトリには入れていません。`ghost.sh ear` が、配っているところから取りに行きます。[sherpa-onnx](https://github.com/k2-fsa/sherpa-onnx) は Apache-2.0、日本語のモデルは [Moonshine AI Community License](https://www.moonshine.ai/license) です。Powered by Moonshine AI。

ワードマークの書体は [M PLUS Rounded 1c](https://fonts.google.com/specimen/M+PLUS+Rounded+1c)、壁紙の言葉は [Noto Sans CJK JP](https://github.com/notofonts/noto-cjk) です。どちらもSIL Open Font Licenseで、書体のファイルは入れていません。見本の画像に写っている画面は、[Omarchy](https://github.com/basecamp/omarchy)（MIT）のものです。
