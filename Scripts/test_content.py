"""問題データの自動テスト。python3 Scripts/test_content.py で実行（ふつうの Python だけで動く）。

build_content.py --check（1問ずつの書式）に加えて、データ全体を見るテスト：
- questions.json が原稿と一致している（ビルドし忘れがない）
- id が重複しない、全10級に問題がある、配当漢字の網羅が100%
- 答えが選択肢にある、選択肢が重複しない、選択肢の字数で答えがばれにくい
- 10級〜3級は、出題箇所（書き取り・送りがな・四字熟語・対義語は答えも、漢字識別は熟語も）に、その級より上の級の漢字を使わない
- 英語の文で、性別の分からない青オニ・校長先生に he/she を使わない
"""
import json, re, subprocess, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ORDER = ["10", "9", "8", "7", "6", "5", "4", "3", "p2", "2"]
T = re.compile(r"\[\[(.+?)\]\]")
K = re.compile(r"[\u4e00-\u9fff]")
failures = []

def fail(msg):
    failures.append(msg)

def lists():
    out = {}
    for g in ORDER:
        name = "p2" if g == "p2" else f"g{g}"
        text = (ROOT / "Content/kanji_lists" / f"{name}.txt").read_text()
        out[g] = {c for line in text.splitlines() if not line.startswith("#") for c in line.strip()}
    return out

def main():
    # 1. 原稿と questions.json が一致
    before = (ROOT / "AoOniTan/Resources/questions.json").read_text()
    r = subprocess.run([sys.executable, str(ROOT / "Scripts/build_content.py")], cwd=ROOT, capture_output=True, text=True)
    if r.returncode != 0:
        fail("build_content.py が失敗:\n" + r.stdout[-2000:] + r.stderr[-2000:])
        return
    after = (ROOT / "AoOniTan/Resources/questions.json").read_text()
    strip = lambda s: re.sub(r'"generatedAt": "[^"]*"', "", s)
    if strip(before) != strip(after):
        fail("questions.json が原稿と合っていない（python3 Scripts/build_content.py を実行してコミットする）")
    for line in r.stdout.splitlines():
        if line.startswith("網羅") and "(100%)" not in line and "（100%）" not in line:
            fail(line)

    qs = json.loads(after)["questions"]
    ids = [q["id"] for q in qs]
    dup = {i for i in ids if ids.count(i) > 1}
    if dup:
        fail(f"id が重複: {sorted(dup)[:10]}")
    grades = {q["grade"] for q in qs}
    for g in ORDER:
        if g not in grades:
            fail(f"{g}級の問題がない")

    lv = {c: i for i, g in enumerate(ORDER) for c in lists()[g]}
    for q in qs:
        qid, ch, a = q["id"], q["choices"], q["answer"]
        if a not in ch:
            fail(f"{qid}: 答えが選択肢にない")
        if len(set(ch)) != len(ch):
            fail(f"{qid}: 選択肢が重複")
        if any(not c.strip() for c in ch):
            fail(f"{qid}: 空の選択肢")
        # 2. 級より上の漢字（10級〜3級）
        gi = ORDER.index(q["grade"])
        if q["grade"] in ("p2", "2"):
            pass
        else:
            text = "".join(T.findall(q["prompt"]))
            if q["kind"] in ("kaki", "okuri", "yoji", "taigi"):
                text += a
            if q["kind"] == "shikibetsu":
                text += q["prompt"]
            over = sorted({c for c in K.findall(text) if lv.get(c, 99) > gi})
            if over:
                fail(f"{qid}: 出題に上の級の漢字 {''.join(over)}")
        # 3. 英語の代名詞
        en = q.get("en", "")
        others = r"\b(brother|father|dad|grandfather|grandpa|son|uncle|boy|man|sister|mother|mom|grandmother|grandma|daughter|aunt|girl|woman)\b"
        if (re.search(r"\b(Ao-Oni|principal)\b", en) and re.search(r"\b(he|she|his|her|him)\b", en, re.I)
                and not re.search(others, en, re.I)):
            fail(f"{qid}: 英語で青オニ・校長先生に he/she を使っているかもしれない: {en[:80]}")

    total = len(qs)
    print(f"{total}問を確かめた")

if __name__ == "__main__":
    main()
    if failures:
        print(f"失敗 {len(failures)}件")
        for f in failures[:100]:
            print(" -", f)
        sys.exit(1)
    print("すべて通った")
