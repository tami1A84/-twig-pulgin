#!/usr/bin/env python3
"""時計のカレンダー（promaa.clock）に、Nostrの予定を足す。見るだけで、書き込みはしない。

    python3 calendar.py         カレンダーアプリの .ics のURLを聞いて足す（貼り直しても増えない）
    python3 calendar.py back    これが足した予定の配信を消す

URLには公開鍵（npub）が入るので、このリポジトリには書かず、実行したときに聞く。
"""
import json
import os
import re
import sys
import urllib.request

HOST = "https://calendar.atwig.xyz/ics/"
PATH = os.path.expanduser("~/.config/omarchy/calendars.json")


def load():
    if not os.path.exists(PATH):
        return []
    with open(PATH) as f:
        return json.loads(f.read().strip() or "[]")


def save(calendars):
    os.makedirs(os.path.dirname(PATH), exist_ok=True)
    with open(PATH, "w") as f:
        json.dump(calendars, f, ensure_ascii=False, indent=2)


def back():
    calendars = load()
    kept = [c for c in calendars if not str(c.get("url", "")).startswith(HOST)]
    if len(kept) == len(calendars):
        print("足したものがないので、何もしませんでした")
        return
    save(kept)
    print("時計のカレンダーから、Nostrの予定を消しました")


def add():
    found = re.search(r"npub1[0-9a-z]{58}", input("コピーしたURLを貼ってEnter: "))
    if not found:
        raise SystemExit("npub1 で始まる部分が見つかりません。何も変えていません。")
    url = HOST + found[0] + ".ics"
    calendars = [c for c in load() if c.get("url") != url]
    calendars.append({"name": "Nostr", "url": url, "color": "#f28c28", "enabled": True})
    save(calendars)
    print("時計のカレンダーに足しました。")
    try:
        text = urllib.request.urlopen(url, timeout=30).read().decode()
        print("今ある予定:", text.count("BEGIN:VEVENT"), "件")
    except Exception as e:
        print("予定の件数は確かめられませんでした:", e)


if __name__ == "__main__":
    back() if sys.argv[1:] == ["back"] else add()
