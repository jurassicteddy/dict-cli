#!/usr/bin/env python3
"""Renders docs/media/demo.mp4 and demo.gif from real `jtdict` output.

Needs ffmpeg, Pillow, a release build and the dictionaries shown below.
Definitions are cut to a short excerpt, because their text belongs to the
dictionary publishers.
"""
import subprocess
import sys
import tempfile
import unicodedata
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
DICT = ROOT / ".build/release/jtdict"
OUT = ROOT / "docs/media"

WIDTH, HEIGHT = 960, 600
SIZE, LINE = 18, 27
LEFT, TOP = 28, 58
COLUMNS = 80
ROWS = (HEIGHT - TOP - 12) // LINE
EXCERPT = 52  # display columns of definition text kept per entry

BG, BAR = (24, 26, 33), (40, 43, 54)
TEXT, DIM = (222, 224, 230), (130, 136, 150)
GREEN, CYAN, YELLOW = (126, 211, 133), (110, 196, 232), (232, 200, 110)

MONO = ImageFont.truetype("/System/Library/Fonts/Menlo.ttc", SIZE, index=0)
BOLD = ImageFont.truetype("/System/Library/Fonts/Menlo.ttc", SIZE, index=1)
WIDE = ImageFont.truetype("/System/Library/Fonts/Supplemental/Arial Unicode.ttf", SIZE)
CELL = MONO.getlength("M")


def missing(char):
    """True if the monospace font would draw an empty box."""
    def shape(c):
        mask = MONO.getmask(c)
        return mask.size, bytes(mask)
    return not char.isspace() and shape(char) == shape("\U000F0000")


def cells(char):
    if unicodedata.combining(char):
        return 0
    return 2 if unicodedata.east_asian_width(char) in "WF" else 1


def cut(text, limit):
    used = 0
    for i, char in enumerate(text):
        used += cells(char)
        if used > limit:
            return text[:i].rstrip() + " …"
    return text


def run(*args):
    done = subprocess.run([str(DICT), *args], capture_output=True, text=True)
    return done.stdout, done.stderr


def excerpt(output, keep=None, limit=3):
    """The title and first line of each dictionary entry, shortened."""
    entries = []
    for block in output.strip().split("\n\n"):
        lines = block.split("\n")
        if not lines[0].startswith("== ") or "Apple Translation" in lines[0]:
            continue
        if keep and not any(name in lines[0] for name in keep):
            continue
        body = " ".join(line.strip() for line in lines[1:3])
        entries.append([(lines[0], CYAN), (cut(body, EXCERPT), TEXT)])
    if not entries:
        sys.exit("no dictionary entries in output:\n" + output)
    result = []
    for entry in entries[:limit]:
        result += entry + [("", TEXT)]
    return result[:-1]


class Movie:
    def __init__(self, folder):
        self.folder = Path(folder)
        self.frames = []  # (file, seconds)
        self.lines = []   # each line is a list of (text, color)
        self.caption = ""

    def frame(self, seconds, cursor=True):
        image = Image.new("RGB", (WIDTH, HEIGHT), BG)
        draw = ImageDraw.Draw(image)
        draw.rectangle([0, 0, WIDTH, 40], fill=BAR)
        for i, color in enumerate([(255, 95, 86), (255, 189, 46), (39, 201, 63)]):
            draw.ellipse([18 + i * 22, 14, 30 + i * 22, 26], fill=color)
        title = "jtdict  ·  " + self.caption
        draw.text(((WIDTH - MONO.getlength(title)) / 2, 10), title, font=MONO, fill=DIM)

        visible = self.lines[-ROWS:]
        end = (LEFT, TOP)
        for row, segments in enumerate(visible):
            x, y = LEFT, TOP + row * LINE
            for text, color in segments:
                for char in text:
                    n = cells(char)
                    if n == 2 or ord(char) >= 0x2E80 or missing(char):
                        font = WIDE
                    else:
                        font = BOLD if color == CYAN else MONO
                    draw.text((x, y + SIZE), char, font=font, fill=color, anchor="ls")
                    x += n * CELL
            end = (x, y)
        if cursor:
            draw.rectangle([end[0] + 1, end[1] + 2, end[0] + CELL, end[1] + SIZE + 5], fill=DIM)
        path = self.folder / f"f{len(self.frames):04d}.png"
        image.save(path)
        self.frames.append((path, seconds))

    def clear(self, caption):
        self.lines, self.caption = [], caption

    def type(self, prompt, command):
        self.lines.append([(prompt, GREEN), ("", TEXT)])
        self.frame(0.5)
        for i in range(1, len(command) + 1):
            self.lines[-1] = [(prompt, GREEN), (command[:i], TEXT)]
            self.frame(0.07)
        self.frame(0.5)

    def show(self, output, hold):
        self.lines += [[line] for line in output]
        self.frame(hold, cursor=False)

    def write(self):
        listing = self.folder / "frames.txt"
        text = "".join(f"file '{p}'\nduration {s}\n" for p, s in self.frames)
        listing.write_text(text + f"file '{self.frames[-1][0]}'\n")
        OUT.mkdir(parents=True, exist_ok=True)
        ffmpeg = ["ffmpeg", "-y", "-loglevel", "error", "-f", "concat", "-safe", "0",
                  "-i", str(listing)]
        subprocess.run(ffmpeg + ["-vf", "fps=30,format=yuv420p", "-c:v", "libx264",
                                 "-crf", "22", "-movflags", "+faststart",
                                 str(OUT / "demo.mp4")], check=True)
        subprocess.run(ffmpeg + ["-vf", "fps=12,scale=800:-1:flags=lanczos,split[a][b];"
                                 "[a]palettegen=max_colors=96[p];[b][p]paletteuse=dither=none",
                                 "-loop", "0", str(OUT / "demo.gif")], check=True)


def main():
    with tempfile.TemporaryDirectory() as folder:
        m = Movie(folder)

        m.clear("macOS Dictionary.app in your terminal")
        m.type("$ ", "jtdict serendipity")
        m.show(excerpt(run("serendipity")[0], keep=["譯典通", "New Oxford"]), 3.5)

        m.clear("choose the languages")
        m.type("$ ", "jtdict --from ja --to en 勉強")
        m.show(excerpt(run("--from", "ja", "--to", "en", "勉強")[0]), 3.0)

        m.clear("Traditional Chinese")
        m.type("$ ", "jtdict 電腦")
        m.show(excerpt(run("電腦")[0]), 3.5)

        m.clear("Japanese")
        m.type("$ ", "jtdict 食べる")
        m.show(excerpt(run("食べる")[0]), 3.5)

        m.clear("spelling suggestions")
        m.type("$ ", "jtdict serendipty")
        errors = run("serendipty")[1].strip().split("\n")
        m.show([(line, YELLOW) for line in errors], 3.0)

        m.clear("interactive mode")
        m.type("$ ", "jtdict")
        m.show([("jtdict: type a word, :help for commands, Ctrl-D to quit.", DIM)], 0.8)
        m.type("jtdict> ", ":from en")
        m.show([("Looking up: en->all", DIM)], 0.8)
        m.type("jtdict[en->all]> ", ":to ja")
        m.show([("Looking up: en->ja", DIM)], 0.8)
        m.type("jtdict[en->ja]> ", "happy")
        m.show(excerpt(run("--from", "en", "--to", "ja", "happy")[0], keep=["ウィズダム"]), 3.0)
        m.type("jtdict[en->ja]> ", ":quit")
        m.frame(2.0)

        m.write()
        print(f"{sum(s for _, s in m.frames):.1f} seconds, {len(m.frames)} frames")


main()
