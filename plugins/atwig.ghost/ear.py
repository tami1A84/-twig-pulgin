#!/usr/bin/env python3
"""「ねえねえ」と呼ばれたら知らせる耳。Service.qml が動かす。

マイクの音を、このパソコンの中だけで聞く。音も、聞き取った文字も、保存せず、どこにも送らない（通信するところがない）。
ふだんは音の大きさだけを見ていて、声がしたときだけ、その始めの1秒半ほどを文字にして「ねえねえ」で始まるか調べる。

標準出力に1行ずつ：
  ready  聞く用意ができた
  heard  「ねえねえ」が聞こえた（電脳ぺんぎんが目を覚ます）
  call   言い終わった（会話を始める）
`--show` を付けると、聞き取った文字も画面に出す（調子を見るとき用）。`--check` は、動くかだけを確かめて終わる。
"""

import array
import json
import math
import os
import re
import selectors
import signal
import subprocess
import sys
import time
from collections import deque

NAME = "atwig-ghost-ear"
RATE = 16000
STEP = RATE // 10  # 0.1秒ずつ見る

BEFORE = 4  # 声の前に付ける長さ（0.1秒単位。下も同じ）
SHORT = 3  # これより短い音は、物音とみなして調べない
PAUSE = 4  # 言い終わったとみなす静けさ
LOOK = 15  # 長くても、声の始めのこの長さだけで決める
LONGEST = 50  # 「ねえねえ」のあとが続いても、ここで始める


def plain(text):
    """空白、句読点、伸ばす音、小さい字の違いをなくす。"""
    text = re.sub(r"[\s、。，．,.!！?？…・「」ー〜~]", "", text)
    return text.translate(str.maketrans("ぇェエネ", "えええね"))


def called(text):
    """「ねえねえ」で始まるか。雑音を聞き違えて同じ音がずっと続くときは、数えない。"""
    text = plain(text)
    # 「ねえ、ねむい」は「ねえねえむい」と聞こえやすい
    return bool(re.match(r"(ねえねえ|ねねえ)(?!む)|ねえね$", text)) and not re.match(r"(ねえ?){4}", text)


def loudness(chunk):
    some = chunk[::2]
    return math.sqrt(sum(v * v for v in some) / max(1, len(some))) / 32768


class Ear:
    """0.1秒ずつ渡すと、呼ばれたときに 'heard'、言い終わったら 'call' を返す。"""

    def __init__(self, read, allowed=lambda: True, show=None):
        self.read = read  # 音（array）を文字にする
        self.allowed = allowed  # 呼ばれたことにしてよいか（スピーカーの声や、通話中でないか）
        self.show = show
        self.floor = 0.004
        self.before = deque(maxlen=BEFORE)
        self.state = "rest"
        self.clear()

    def clear(self):
        self.sound, self.steps, self.voiced, self.still = array.array("h"), 0, 0, 0

    def feed(self, chunk):
        level = loudness(chunk)
        loud = level > max(0.003, self.floor * 2.2)
        # まわりの音の大きさ。静かになればすぐ、うるさくなるときはゆっくり合わせる
        self.floor += (level - self.floor) * (0.3 if level < self.floor else 0.02)

        if self.state == "rest":
            if not loud:
                self.before.append(chunk)
                return None
            self.clear()
            for past in self.before:
                self.sound.extend(past)
            self.before.clear()
            self.state = "voice"
        self.steps += 1
        self.voiced += loud
        self.still = 0 if loud else self.still + 1

        if self.state == "voice":
            self.sound.extend(chunk)
            ended = self.still >= PAUSE
            if not ended and self.steps < LOOK:
                return None
            if self.voiced < SHORT:
                return self.rest() if ended else None
            text = self.read(self.sound)
            if self.show:
                self.show(text, level, self.floor)
            if called(text) and self.allowed():
                self.state = "called"
                return "heard"
            # 「ねえ」だけで切れたら、次の「ねえ」を少し待つ
            if ended and self.steps < LOOK and plain(text) in ("ね", "ねえ"):
                self.still = 0
                return None
            self.state = "talk"
        # 呼ばれたあとは言い終わるまで、ほかの話なら切れ目まで待つ
        if self.state == "called" and (self.still >= PAUSE or self.steps >= LONGEST):
            self.rest()
            return "call"
        if self.state == "talk" and self.still >= PAUSE + 1:
            self.rest()
        return None

    def rest(self):
        self.state = "rest"
        self.clear()


def pactl(kind):
    try:
        out = subprocess.run(["pactl", "-f", "json", "list", kind], capture_output=True, timeout=3, env={**os.environ, "LC_ALL": "C.UTF-8"}).stdout
        return json.loads(out or b"[]")
    except (OSError, ValueError, subprocess.TimeoutExpired):
        return []


def in_use():
    """ほかのアプリがマイクを使っているか（通話、録音、音声入力）。"""
    monitors = {s.get("index") for s in pactl("sources") if str(s.get("name", "")).endswith(".monitor")}
    return any(
        o.get("properties", {}).get("application.name") != NAME and not o.get("corked") and o.get("source") not in monitors
        for o in pactl("source-outputs")
    )


def record(*more):
    return subprocess.Popen(
        ["parec", "--raw", "--format=s16le", f"--rate={RATE}", "--channels=1", f"--client-name={NAME}", f"--stream-name={NAME}", *more],
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
    )


class Speaker:
    """スピーカーから出ている音。鳴っているあいだだけ、いちばん新しい数秒を覚える。動画や自分の声の「ねえねえ」と聞き分けるため。"""

    def __init__(self, selector):
        self.selector = selector
        self.tape = None
        self.sound = bytearray()
        self.news = subprocess.Popen(["pactl", "subscribe"], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, env={**os.environ, "LC_ALL": "C"})
        selector.register(self.news.stdout, selectors.EVENT_READ, self.changed)
        self.look()

    def changed(self):
        data = os.read(self.news.stdout.fileno(), 65536)
        if not data:
            self.selector.unregister(self.news.stdout)
        elif b" on server" in data:
            self.stop()
            self.look()
        elif b"sink-input" in data:
            self.look()

    def look(self):
        playing = any(not i.get("corked") for i in pactl("sink-inputs"))
        if playing and not self.tape:
            self.tape = record("--device=@DEFAULT_MONITOR@", "--latency-msec=250")
            self.selector.register(self.tape.stdout, selectors.EVENT_READ, self.hear)
        elif not playing:
            self.stop()

    def hear(self):
        data = os.read(self.tape.stdout.fileno(), 65536)
        if not data:
            return self.stop()
        self.sound += data
        del self.sound[: -RATE * 2 * 7 // 2]

    def stop(self):
        if self.tape:
            self.selector.unregister(self.tape.stdout)
            self.tape.kill()
            self.tape.wait()
        self.tape = None
        self.sound.clear()

    def says(self, read):
        """いまスピーカーから「ねえねえ」が出ていたか。"""
        sound = array.array("h")
        sound.frombytes(bytes(self.sound[: len(self.sound) // 2 * 2]))
        if len(sound) < RATE // 2 or loudness(sound) < 0.001:
            return False
        return bool(re.search(r"ねえね|ねね", plain(read(sound))))


def reader(folder):
    import sherpa_onnx

    model = sherpa_onnx.OfflineRecognizer.from_moonshine_v2(
        encoder=f"{folder}/encoder_model.ort", decoder=f"{folder}/decoder_model_merged.ort", tokens=f"{folder}/tokens.txt", num_threads=1
    )

    def read(sound):
        began = time.monotonic()
        stream = model.create_stream()
        stream.accept_waveform(RATE, [v / 32768 for v in sound])
        model.decode_stream(stream)
        read.took = time.monotonic() - began
        return stream.result.text

    read.took = 0
    return read


def main():
    # 休むときは、マイクを放してから終わる
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))
    folder, show = sys.argv[1], "--show" in sys.argv[2:]
    say = lambda word: print(word, flush=True)
    read = reader(folder)
    if "--check" in sys.argv[2:]:
        read(array.array("h", bytes(RATE * 3)))
        say("聞き取りの部品が動きました")
        return 0
    selector = selectors.DefaultSelector()
    speaker = Speaker(selector)
    ear = Ear(
        read,
        allowed=lambda: not in_use() and not speaker.says(read),
        show=(lambda text, level, floor: say(f"{'◯' if called(text) else '　'} {text}　（{read.took:.1f}秒で文字に、まわりの音 {floor:.4f}）")) if show else None,
    )
    mic = record("--latency-msec=100")
    left = bytearray()
    ended = False

    def hear():
        nonlocal ended
        data = os.read(mic.stdout.fileno(), 65536)
        if not data:
            ended = True
            return
        left.extend(data)
        while len(left) >= STEP * 2:
            chunk = array.array("h")
            chunk.frombytes(bytes(left[: STEP * 2]))
            del left[: STEP * 2]
            word = ear.feed(chunk)
            if word:
                say(word)

    selector.register(mic.stdout, selectors.EVENT_READ, hear)
    say("ready")
    # 親（omarchy-shell）がいなくなったら、耳も終わる
    parent = os.getppid()
    try:
        while not ended and os.getppid() == parent:
            for key, _ in selector.select(timeout=5):
                key.data()
    finally:
        for child in (mic, speaker.tape, speaker.news):
            if child:
                child.kill()
    return 1


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (KeyboardInterrupt, BrokenPipeError):
        pass
