"""Builds lib/bible_data/amharic_1962.json from WordProject's Amharic Bible.

Source: https://www.wordproject.org/bibles/am/ (1962 Amharic Bible text).
WordProject's copyright page: "It is NOT necessary to ask permission from us,
if you need to link to our pages or use any part of the Bible texts found in
our web site." Pages are cached so re-runs do not hit their server again.

Run from the project root:  python tool/fetch_amharic_1962.py <cache_dir>
Output format matches kjv.json, plus 'name' (Amharic book name).
"""
import html
import json
import os
import re
import sys
import time
import urllib.request

BASE = "https://www.wordproject.org/bibles/am/{book:02d}/{chapter}.htm"
UA = "Mozilla/5.0 (By Faith App Bible builder)"


def fetch(url, cache_path):
    if os.path.exists(cache_path):
        with open(cache_path, encoding="utf-8") as f:
            return f.read()
    for attempt in range(4):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": UA})
            with urllib.request.urlopen(req, timeout=30) as r:
                text = r.read().decode("utf-8")
            with open(cache_path, "w", encoding="utf-8") as f:
                f.write(text)
            time.sleep(0.35)  # be gentle with their server
            return text
        except Exception as e:  # noqa: BLE001
            print("retry", url, e, flush=True)
            time.sleep(2 + attempt * 3)
    raise RuntimeError("failed: " + url)


VERSE = re.compile(
    r'<!--\s*span class="verse" id="(\d+)">\s*\d+\s*</span\s*-->|<span class="verse" id="(\d+)">\s*\d+\s*</span>'
)


def parse(page):
    body = page[page.index('id="textBody"'):]
    body = body[: body.index("<!-- /textBody -->")] if "<!-- /textBody -->" in body else body
    title = re.search(r"<h3>(.*?)</h3>", body)
    marks = list(VERSE.finditer(body))
    verses = []
    for i, m in enumerate(marks):
        num = int(m.group(1) or m.group(2))
        end = marks[i + 1].start() if i + 1 < len(marks) else len(body)
        raw = body[m.end():end]
        raw = re.sub(r"<!--.*?-->", "", raw, flags=re.S)
        raw = re.sub(r"<[^>]+>", " ", raw)
        text = re.sub(r"\s+", " ", html.unescape(raw)).strip()
        if text in ("", "-", "–", "—"):
            text = "—"  # verse merged into the next one in this edition
        verses.append({"verse": str(num), "text": text})
    return (title.group(1).strip() if title else ""), verses


def book_name(page):
    m = re.search(r"<title>\s*(.*?)\s+\d+\s*-", page)
    if not m:
        return ""
    # Titles look like "ኦሪት ዘፍጥረት" or "መጽሐፍ ቅዱስ - አዲስ ኪዳን / የዮሐንስ ወንጌል - John".
    name = html.unescape(m.group(1)).split("/")[-1].split(" - ")[0]
    return re.sub(r"\s+", " ", name).strip().rstrip("።").strip()


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    cache = sys.argv[1]
    os.makedirs(cache, exist_ok=True)
    with open("lib/bible_data/book.chapters.json", encoding="utf-8") as f:
        books = json.load(f)
    out = []
    for bi, b in enumerate(books, start=1):
        chapters = []
        name = ""
        for c in range(1, b["chapters"] + 1):
            page = fetch(BASE.format(book=bi, chapter=c), os.path.join(cache, f"{bi:02d}_{c:03d}.htm"))
            if not name:
                name = book_name(page)
            _, verses = parse(page)
            if not verses:
                print("WARNING no verses", b["book"], c, flush=True)
            chapters.append({"chapter": str(c), "verses": verses})
        out.append({"book": b["book"], "name": name, "chapters": chapters})
        print(f"{bi:02d} {b['book']} ({name}) {len(chapters)} ch", flush=True)
    meta = {
        "id": "amharic_1962",
        "title": "መጽሐፍ ቅዱስ (1954 ዓ.ም. / 1962)",
        "source": "https://www.wordproject.org/bibles/am/",
    }
    with open("lib/bible_data/amharic_1962.json", "w", encoding="utf-8") as f:
        json.dump(out, f, ensure_ascii=False, separators=(",", ":"))
    with open("lib/bible_data/amharic_1962.meta.json", "w", encoding="utf-8") as f:
        json.dump(meta, f, ensure_ascii=False, indent=2)
    print("done", flush=True)


if __name__ == "__main__":
    main()
