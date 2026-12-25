#!/usr/bin/env python3
"""AoOniTan の問題原稿（Content/*.txt）を検証して、アプリ用の JSON を作る。

使い方:
  python3 Scripts/build_content.py          # 検証して AoOniTan/Resources/questions.json を書き出す
  python3 Scripts/build_content.py --check  # 検証だけ（書き出さない）

書き出すもの:
  AoOniTan/Resources/questions.json  … アプリが読む問題データ
  docs/KANJI_TO_CHECK.md             … 公的資料と照らし合わせる漢字の一覧
"""
import json
import re
import sys
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CONTENT = ROOT / "Content"
OUT_JSON = ROOT / "AoOniTan" / "Resources" / "questions.json"
OUT_CHECK = ROOT / "docs" / "KANJI_TO_CHECK.md"
VERIFIED = CONTENT / "verified.txt"

# 級ごとの原稿：g3*.txt（3級）、p2*.txt（準2級）、g2*.txt（2級）。複数に分けてよい。
PREFIX = {"g10": "10", "g9": "9", "g8": "8", "g7": "7", "g6": "6", "g5": "5", "g4": "4", "g3": "3", "p2": "p2", "g2": "2"}
LISTS = CONTENT / "kanji_lists"
GRADE_TITLE = {"10": "10級", "9": "9級", "8": "8級", "7": "7級", "6": "6級", "5": "5級", "4": "4級", "3": "3級", "p2": "準2級", "2": "2級"}
KINDS = ["yomi", "kaki", "okuri", "doukun", "jukugo", "yoji", "taigi", "bushu", "goji", "shikibetsu", "onkun", "yojiimi", "bushumei", "onkuntype"]
# 本番の大問に合わせ、級ごとに出す形を決める（2026年度の試験問題例による）
GRADE_KINDS = {
    "10": {"yomi", "kaki"},
    "9": {"yomi", "okuri", "doukun", "kaki"},
    "8": {"yomi", "okuri", "taigi", "doukun", "bushu", "kaki"},
    "7": {"yomi", "okuri", "taigi", "doukun", "shikibetsu", "bushu", "bushumei", "kaki"},
    "6": {"yomi", "okuri", "onkuntype", "taigi", "doukun", "jukugo", "bushu", "kaki"},
    "5": {"yomi", "bushu", "bushumei", "okuri", "onkuntype", "yoji", "taigi", "doukun", "jukugo", "kaki"},
    "4": {"yomi", "doukun", "shikibetsu", "jukugo", "bushu", "taigi", "okuri", "yoji", "goji", "kaki"},
    "3": {"yomi", "doukun", "shikibetsu", "jukugo", "bushu", "taigi", "okuri", "yoji", "goji", "kaki"},
    "p2": {"yomi", "onkun", "yojiimi", "jukugo", "yoji", "taigi", "doukun", "goji", "okuri", "kaki"},
    "2": {"yomi", "onkun", "yojiimi", "jukugo", "yoji", "taigi", "doukun", "goji", "okuri", "kaki"},
}
JUKUGO_CHOICES = ["ア", "イ", "ウ", "エ", "オ"]
KANA = re.compile(r"^[\u3041-\u309F\u30A0-\u30FFー]+$")
HIRA = re.compile(r"^[\u3041-\u309Fー]+$")
KANJI = re.compile(r"[\u4E00-\u9FFF\u3400-\u4DBF々]")
RUBY = re.compile(r"\{([^{}|]+)\|([^{}|]+)\}")
TARGET = re.compile(r"\[\[(.+?)\]\]")
VERSION = 1


def parse_file(path: Path, grade: str):
    blocks, cur = [], {}
    for lineno, raw in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        line = raw.rstrip()
        if line.startswith("#"):
            continue
        if not line.strip():
            if cur:
                blocks.append(cur)
                cur = {}
            continue
        if ":" not in line:
            raise SystemExit(f"{path.name}:{lineno}: 「キー: 値」の形になっていない: {line}")
        key, value = line.split(":", 1)
        key = key.strip()
        if key in cur:
            raise SystemExit(f"{path.name}:{lineno}: キー {key} が重複")
        cur[key] = value.strip()
        cur.setdefault("_line", lineno)
    if cur:
        blocks.append(cur)
    for b in blocks:
        b["grade"] = grade
        b["_file"] = path.name
    return blocks


def plain(text: str) -> str:
    text = RUBY.sub(lambda m: m.group(1), text)
    return TARGET.sub(lambda m: m.group(1), text)


def validate(b, errors):
    where = f"{b['_file']}:{b['_line']} ({b.get('id', '?')})"

    def err(msg):
        errors.append(f"{where}: {msg}")

    for key in ["id", "kind", "kanji", "q", "a", "c", "en", "note"]:
        if not b.get(key):
            err(f"{key} がない")
    if errors and errors[-1].startswith(where):
        return
    kind = b["kind"]
    if kind not in KINDS:
        err(f"kind が不正: {kind}")
        return
    q, a = b["q"], b["a"]
    g = b["grade"]
    if kind not in GRADE_KINDS[g]:
        err(f"{kind} はこの級の本番に出ない形")
    choices = [c.strip() for c in b["c"].split("/")]
    b["choices"] = choices

    # ルビ記法
    stripped = RUBY.sub("", q)
    stripped = TARGET.sub("", stripped)
    if any(ch in stripped for ch in "{}|"):
        err("ルビ記法 {漢字|かな} の形がくずれている")
    for base, reading in RUBY.findall(q):
        if not KANJI.search(base):
            err(f"ルビの土台に漢字がない: {base}")
        if not KANA.match(reading):
            err(f"ルビがかなでない: {base}|{reading}")
    # フリガナの振り忘れ（出題箇所・ルビ以外に漢字が残っていないか）。漢字識別は本番どおりフリガナなし。
    leftover = KANJI.findall(TARGET.sub("", RUBY.sub("", q)))
    if leftover and kind != "shikibetsu":
        err(f"フリガナがない漢字: {''.join(leftover)}")

    targets = TARGET.findall(q)
    if kind in ("bushu", "bushumei"):
        # 部首は、漢字を文の外に大きく出す。文の中では実在する言葉の一部として使う。
        if targets:
            err("部首の問題に [[ ]] は使わない（漢字は kanji: に書き、アプリが文と分けて出す）")
        k = b["kanji"]
        if not any(k in base for base, _ in RUBY.findall(q)):
            err(f"部首の問題は、文の中で「{k}」を実在する言葉の中で使う（例：{{韓国|かんこく}}）")
        if b.get("wrong"):
            err("wrong は誤字訂正だけ")
    elif kind == "shikibetsu":
        # 漢字識別：□をふくむ熟語3つ（例：警□・□楼・晩□）。3つに共通して入る1字を選ぶ。
        if targets:
            err("漢字識別に [[ ]] は使わない")
        if q.count("□") != 3 or q.count("・") != 2:
            err("漢字識別は「□をふくむ熟語3つ」を「・」で区切って書く（□はちょうど3つ）")
        if b.get("wrong"):
            err("wrong は誤字訂正だけ")
    elif kind == "onkun":
        # 音読みと訓読み：〇の漢字を使った音読みの熟語と訓読みの語。2つの読みを「・」でつないで答える。
        if len(targets) != 2:
            err("音読みと訓読みは [[ ]] がちょうど2つ（音読みの熟語、訓読みの語の順）")
        elif not all(b["kanji"] in t for t in targets):
            err("[[ ]] の2つとも、中心の漢字をふくむ")
        for c in choices:
            parts = c.split("・")
            if len(parts) != 2 or not all(HIRA.match(x) for x in parts):
                err(f"選択肢は「おんよみ・くんよみ」の形のひらがな: {c}")
        if b.get("wrong"):
            err("wrong は誤字訂正だけ")
    elif kind == "yojiimi":
        # 四字熟語の意味（準2級・2級の問2）：意味の文を読んで、あてはまる四字熟語を選ぶ
        if targets:
            err("四字熟語の意味に [[ ]] は使わない（q: は意味の文）")
        if len(a) != 4 or not all(len(c) == 4 for c in choices):
            err("四字熟語の意味は、答えも選択肢も四字熟語")
        if b["kanji"] not in a:
            err("kanji: の字が答えの四字熟語に入っていない")
        if b.get("wrong"):
            err("wrong は誤字訂正だけ")
    elif kind == "goji":
        if targets:
            err("誤字訂正に [[ ]] は使わない")
        wrong = b.get("wrong", "")
        if len(wrong) != 1:
            err("wrong（まちがった字）を1字で書く")
        elif plain(q).count(wrong) != 1:
            err(f"まちがった字「{wrong}」が文中にちょうど1回ない")
        if wrong == a:
            err("wrong と答えが同じ")
        if wrong in choices:
            err("選択肢にまちがった字が入っている")
    else:
        if len(targets) != 1:
            err(f"出題箇所 [[ ]] がちょうど1つでない（{len(targets)}）")
        if b.get("wrong"):
            err("wrong は誤字訂正だけ")

    if kind == "onkuntype":
        # 音と訓：熟語の読みが、ア 音と音・イ 音と訓・ウ 訓と訓・エ 訓と音 のどれか
        if choices != ["ア", "イ", "ウ", "エ"]:
            err("音と訓の選択肢は「ア / イ / ウ / エ」")
        if targets and len(targets[0]) != 2:
            err("音と訓の出題箇所は2字の熟語")
    elif kind == "jukugo":
        if choices != JUKUGO_CHOICES:
            err("熟語の構成の選択肢は「ア / イ / ウ / エ / オ」")
    else:
        need = 5 if kind == "shikibetsu" or (kind == "doukun" and g in ("3", "4")) else 4
        if len(choices) != need:
            err(f"選択肢は{need}つ（今は{len(choices)}）")
    if a not in choices:
        err(f"答え「{a}」が選択肢にない")
    if len(set(choices)) != len(choices):
        err("選択肢が重複")
    if kind == "bushumei":
        # 部首と部首名：kanji: の字の部首の名前をひらがなで（例：さんずい）
        if targets:
            err("部首名の問題に [[ ]] は使わない")
        k = b["kanji"]
        if not any(k in base for base, _ in RUBY.findall(q)):
            err(f"部首名の問題は、文の中で「{k}」を実在する言葉の中で使う")
        for c in choices:
            if not HIRA.match(c):
                err(f"部首名の選択肢はひらがな: {c}")
    if kind == "yomi":
        for c in choices:
            if not HIRA.match(c):
                err(f"読みの選択肢がひらがなでない: {c}")
    if kind in ("kaki", "okuri", "doukun", "yoji", "taigi") and targets:
        t = targets[0]
        if kind in ("kaki", "okuri", "doukun") and not KANA.match(t):
            err(f"出題箇所はカタカナで: {t}")
        if kind == "yoji":
            if len(t) < 4:
                err(f"四字熟語の出題箇所が短い: {t}")
            if g in ("3", "4"):
                # 3級・4級：カタカナの2字を漢字に（例：[[センキャク万来]]、答え 千客）
                kana = "".join(ch for ch in t if KANA.match(ch))
                if not kana or "□" in t or len(a) != 2:
                    err("3級の四字熟語は、カタカナ部分を漢字2字にする形（答えは2字）")
            elif g in ("p2", "5"):
                if t.count("□") != 1 or len(t) != 4 or len(a) != 1:
                    err("準2級の四字熟語は、□1つに漢字1字（答えは1字）")
            else:
                if t.count("□") != 2 or len(t) != 4 or len(a) != 2:
                    err("2級の四字熟語は、□□に漢字2字（答えは2字）")
            for c in choices:
                if len(c) != len(a):
                    err(f"四字熟語の選択肢は答えと同じ字数: {c}")
    if kind == "shikibetsu":
        for c in choices:
            if len(c) != 1:
                err(f"選択肢は1字: {c}")
    if kind in ("kaki", "doukun", "yoji", "bushu", "goji") and kind != "okuri":
        for c in choices:
            if kind in ("doukun", "goji", "bushu") and len(c) != 1:
                err(f"選択肢は1字: {c}")
    if kind == "taigi":
        if b.get("relation") not in ("反対", "同じ"):
            err("対義語・類義語は relation に「反対」か「同じ」を書く")
        given = b.get("given", "")
        if not given:
            err("対義語・類義語は given（もとの熟語）を書く")
        elif given not in plain(q):
            err(f"もとの熟語「{given}」が文に入っていない")
        if targets and g not in ("p2", "2"):
            # 3級以下：1字だけ□（例：非難 ― [[賞□]]、答え 賛）
            t = targets[0]
            if t.count("□") != 1 or len(a) != 1 or len(t) < 2:
                err("3級の対義語・類義語は、熟語の1字だけを□にして答えは1字（例：[[賞□]]）")
            for c in choices:
                if len(c) != 1:
                    err(f"選択肢は1字: {c}")
        elif targets and (set(targets[0]) != {"□"} or len(targets[0]) != len(a)):
            err("対義語・類義語の出題箇所は、答えの字数ぶんの □（例：[[□□]]）")
    elif b.get("given") or b.get("relation"):
        err("given・relation は対義語・類義語だけ")

    # 問題文に指示文が混ざっていないか
    if re.search(r"[（(][^）)]*[？?][）)]", plain(q)):
        err("問題文に指示文（…は？）が混ざっている。指示はアプリ側で出す")
    # 答えが問題文の中に先に出ていないか
    outside = plain(TARGET.sub("", q))
    if kind == "bushu" and a == b["kanji"]:
        outside = outside.replace(a, "")
    if kind in ("kaki", "okuri", "doukun", "yoji", "taigi", "bushu", "goji", "shikibetsu", "yojiimi") and a in outside:
        err(f"答え「{a}」が問題文の中に出ている")

    if b["kanji"] and len(b["kanji"]) != 1:
        err("kanji は出題の中心になる1字")
    if not re.search(r"[A-Za-z]", b["en"]):
        err("英語の例文がない")


def main():
    check_only = "--check" in sys.argv
    verified = set()
    if VERIFIED.exists():
        verified = {l.strip() for l in VERIFIED.read_text(encoding="utf-8").splitlines()
                    if l.strip() and not l.startswith("#")}

    blocks = []
    for prefix, grade in PREFIX.items():
        for path in sorted(CONTENT.glob(prefix + "*.txt")):
            blocks += parse_file(path, grade)

    errors, ids = [], set()
    for b in blocks:
        validate(b, errors)
        if b.get("id") in ids:
            errors.append(f"{b['_file']}: id が重複: {b['id']}")
        ids.add(b.get("id"))
    if errors:
        print("エラー:")
        for e in errors:
            print("  " + e)
        sys.exit(1)

    questions = [{
        "id": b["id"], "grade": b["grade"], "kind": b["kind"], "prompt": b["q"],
        "answer": b["a"], "choices": b["choices"], "en": b["en"], "note": b["note"],
        "wrong": b.get("wrong") or None, "verified": b["id"] in verified,
        "given": b.get("given") or None, "relation": b.get("relation") or None,
        "kanji": b.get("kanji") or None,
    } for b in blocks]

    counts = {}
    for b in blocks:
        counts.setdefault(b["grade"], {}).setdefault(b["kind"], 0)
        counts[b["grade"]][b["kind"]] += 1
    for g, per in counts.items():
        total = sum(per.values())
        detail = "、".join(f"{k} {v}" for k, v in per.items())
        print(f"{GRADE_TITLE[g]}: {total}問（{detail}）")
    print(f"合計 {len(questions)}問、照合済み {sum(q['verified'] for q in questions)}問")

    # 級ごとの漢字の網羅率（Content/kanji_lists/*.txt にある字のうち、問題の中心 kanji になっている字の割合）
    coverage = {}
    for prefix, grade in PREFIX.items():
        lp = LISTS / f"{prefix}.txt"
        if not lp.exists():
            continue
        listed = [l.strip() for l in lp.read_text(encoding="utf-8").splitlines() if l.strip() and not l.startswith("#")]
        used = {b["kanji"] for b in blocks if b["grade"] == grade}
        hit = [k for k in listed if k in used]
        missing = [k for k in listed if k not in used]
        coverage[grade] = (len(hit), len(listed), missing)
        print(f"網羅 {GRADE_TITLE[grade]}: {len(hit)}/{len(listed)}字（{len(hit) * 100 // max(len(listed), 1)}%）")

    if check_only:
        return

    OUT_JSON.parent.mkdir(parents=True, exist_ok=True)
    data = {"version": VERSION,
            "generatedAt": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
            "questions": questions}
    OUT_JSON.write_text(json.dumps(data, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")

    lines = ["# 公的資料と照らし合わせる漢字の一覧", "",
             "`Scripts/build_content.py` が自動で作る一覧です。手で直さないでください。", "",
             "問題の中心になる漢字（kanji）が、その級の配当漢字か、読み・送りがな・部首が",
             "常用漢字表と合っているかを確かめます。確かめた問題の id を `Content/verified.txt` に1行ずつ書くと、",
             "ここから消えます。", ""]
    lines.append("## 網羅率")
    lines.append("")
    lines.append("`Content/kanji_lists/` の一覧（公式の級別漢字表と2つの一覧サイトで照合済み、2026-12-25）に対して、問題の中心になっている字の割合。")
    lines.append("")
    for g in ["3", "p2", "2"]:
        if g in coverage:
            hit, total, missing = coverage[g]
            lines.append(f"- {GRADE_TITLE[g]}：{hit}/{total}字（{hit * 100 // max(total, 1)}%）。まだ出ていない字：{''.join(missing) or 'なし'}")
    lines.append("")
    for g in ["3", "p2", "2"]:
        todo = [b for b in blocks if b["grade"] == g and b["id"] not in verified]
        lines.append(f"## {GRADE_TITLE[g]}（未照合 {len(todo)}問）")
        lines.append("")
        lines.append("| id | 漢字 | 形 | 答え | 確かめること |")
        lines.append("| --- | --- | --- | --- | --- |")
        for b in todo:
            what = {"yomi": "級・読み", "kaki": "級・表記", "okuri": "級・送りがな", "doukun": "級・使い分け",
                    "jukugo": "級・構成の型", "yoji": "級・四字熟語の表記", "taigi": "級・対義/類義の組",
                    "bushu": "級・部首", "goji": "級・誤字と正字",
                    "shikibetsu": "級・3つの熟語がすべて実在するか", "onkun": "級・音読みと訓読み", "yojiimi": "級・四字熟語の意味", "bushumei": "級・部首名", "onkuntype": "級・音と訓の組み合わせ"}[b["kind"]]
            lines.append(f"| {b['id']} | {b['kanji']} | {b['kind']} | {b['a']} | {what} |")
        lines.append("")
    OUT_CHECK.parent.mkdir(parents=True, exist_ok=True)
    OUT_CHECK.write_text("\n".join(lines), encoding="utf-8")
    print(f"書き出し: {OUT_JSON.relative_to(ROOT)}、{OUT_CHECK.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
