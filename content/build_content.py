#!/usr/bin/env python3
"""Собирает учебный контент приложения из текстовых исходников (content/src) и открытых данных.

Вход:  src/*.txt, словарь Мюллера (Debian-пакет mueller7-dict), WordNet, cmudict, cefrpy, wordfreq
Выход: android/app/src/main/assets/content/*.json и assets/dictionary.db

Запуск: python build_content.py --mueller DIR --wordnet wordnet.zip
"""
import argparse, base64, json, re, sqlite3, sys, zipfile, gzip
from pathlib import Path

HERE = Path(__file__).resolve().parent
SRC = HERE / "src"
LEVELS = ["A0", "A1", "A2", "B1", "B2", "C1", "C2"]
errors = []

def err(msg): errors.append(msg)

# ---------- вопросы ----------
def parse_question(line, qid, where):
    """'? prompt | right | wrong… || explanation'  или  '> prompt | ans1 ; ans2 || explanation'"""
    kind, body = line[0], line[1:].strip()
    if "||" not in body: err(f"{where}: нет пояснения: {line}"); return None
    main, expl = body.rsplit("||", 1)
    parts = [p.strip() for p in main.split(" | ")]
    parts = [p for p in (x.strip().strip("|").strip() for x in parts) if p]
    if len(parts) < 2: err(f"{where}: мало частей: {line}"); return None
    q = {"id": qid, "prompt": parts[0], "explanation": expl.strip()}
    if kind == "?":
        if len(parts) < 4 and not (len(parts) == 4 or len(parts) == 3): err(f"{where}: вариантов < 2: {line}")
        if len(set(parts[1:])) != len(parts[1:]): err(f"{where}: одинаковые варианты: {line}")
        q.update(type="choice", options=parts[1:], answers=[parts[1]])
    else:
        q.update(type="input", options=[], answers=[a.strip() for a in parts[1].split(" ; ")])
    return q

def grammar():
    topics, cur = [], None
    for f in ("grammar_a.txt", "grammar_b.txt"):
        for n, line in enumerate((SRC / f).read_text("utf-8").splitlines(), 1):
            where = f"{f}:{n}"
            if not line.strip(): continue
            if line[0] == "#":
                lv, tid, title, ru = line[1:].split("|")
                assert lv in LEVELS, where
                cur = dict(id=tid, level=lv, title=title, titleRu=ru, explanation=[], rules=[], examples=[], exercises=[], test=[])
                topics.append(cur)
            elif line[0] == "!": cur["explanation"].append(line[1:].strip())
            elif line[0] == "-": cur["rules"].append(line[1:].strip())
            elif line[0] == "=":
                en, ru = line[1:].split(" | "); cur["examples"].append(dict(en=en.strip(), ru=ru.strip()))
            elif line[0] in "?>":
                q = parse_question(line, f"{cur['id']}_e{len(cur['exercises'])}", where)
                if q: cur["exercises"].append(q)
            elif line[0] == "T":
                q = parse_question(line[1:], f"{cur['id']}_t{len(cur['test'])}", where)
                if q: cur["test"].append(q)
            else: err(f"{where}: непонятная строка {line}")
    for t in topics:
        if len(t["exercises"]) < 5 or len(t["test"]) < 4 or len(t["examples"]) < 3: err(f"тема {t['id']}: мало материала")
    return topics

def texts(fname, dialog):
    out, cur = [], None
    for n, line in enumerate((SRC / fname).read_text("utf-8").splitlines(), 1):
        where = f"{fname}:{n}"
        if not line.strip(): continue
        if line[0] == "#":
            lv, tid, kind, title, ru = line[1:].split("|")
            cur = dict(id=tid, level=lv, kind=kind, title=title, titleRu=ru, questions=[])
            cur["lines" if dialog else "paragraphs"] = []
            if not dialog: cur["glossary"] = []
            out.append(cur)
        elif line[0] == "~":
            a, b = line[1:].split(" = "); cur["glossary"].append(dict(en=a.strip(), ru=b.strip()))
        elif line[0] == "?":
            q = parse_question(line, f"{cur['id']}_q{len(cur['questions'])}", where)
            if q: cur["questions"].append(q)
        elif dialog:
            sp, tx = line.split(": ", 1); cur["lines"].append(dict(speaker=sp, text=tx.strip()))
        else: cur["paragraphs"].append(line.strip())
    for t in out:
        if len(t["questions"]) < 3: err(f"{t['id']}: мало вопросов")
    return out

def speaking():
    sc, cur = [], None
    for line in (SRC / "speaking.txt").read_text("utf-8").splitlines():
        if not line.strip(): continue
        if line[0] == "#":
            lv, sid, ru, en, icon, role = line[1:].split("|")
            cur = dict(id=sid, level=lv, titleRu=ru, title=en, icon=icon, role=role, turns=[]); sc.append(cur)
        else:
            ai, task, samples, keys = [x.strip() for x in line.split(" | ")]
            cur["turns"].append(dict(ai=ai, task=task, samples=[s.strip() for s in samples.split(" ; ")], keywords=[k.strip() for k in keys.split(",")]))
    drills = [dict(zip(("level", "en", "ru"), l.split("|"))) for l in (SRC / "speech_drills.txt").read_text("utf-8").splitlines() if l]
    qs = []
    for l in (SRC / "open_questions.txt").read_text("utf-8").splitlines():
        if l:
            lv, en, ru, mw = l.split("|"); qs.append(dict(level=lv, en=en, ru=ru, minWords=int(mw)))
    return dict(scenarios=sc, drills=drills, questions=qs)

def writing():
    out = []
    for i, l in enumerate((SRC / "writing.txt").read_text("utf-8").splitlines()):
        lv, kind, ru, task, mw, focus, useful, model = l.split("|")
        # для A0 полезные выражения стоят двумя полями
        out.append(dict(id=f"w_{lv.lower()}_{i}", level=lv, kind=kind, titleRu=ru, task=task, minWords=int(mw), focus=focus, useful=useful.split(";"), model=model))
    return out

# ---------- транскрипция ----------
ARPA = {"AA":"ɑː","AE":"æ","AH":"ʌ","AO":"ɔː","AW":"aʊ","AY":"aɪ","B":"b","CH":"tʃ","D":"d","DH":"ð","EH":"e","ER":"ɜːr","EY":"eɪ","F":"f","G":"ɡ","HH":"h","IH":"ɪ","IY":"iː","JH":"dʒ","K":"k","L":"l","M":"m","N":"n","NG":"ŋ","OW":"oʊ","OY":"ɔɪ","P":"p","R":"r","S":"s","SH":"ʃ","T":"t","TH":"θ","UH":"ʊ","UW":"uː","V":"v","W":"w","Y":"j","Z":"z","ZH":"ʒ"}
ONSETS = {"p l","p r","b l","b r","t r","t w","d r","k l","k r","k w","ɡ l","ɡ r","f l","f r","θ r","ʃ r","s p","s t","s k","s m","s n","s l","s w","p j","b j","k j","f j","v j","m j","h j","s p r","s t r","s k r","s p l","s k w"}
def arpa_to_ipa(ph):
    toks = []
    for p in ph:
        st = p[-1] if p[-1].isdigit() else None
        base = p[:-1] if st else p
        s = ARPA[base]
        if base == "AH" and st == "0": s = "ə"
        if base == "ER" and st == "0": s = "ər"
        if base == "IY" and st == "0": s = "i"
        toks.append((s, st))
    nv = sum(1 for _, s in toks if s is not None)
    out = [t[0] for t in toks]
    if nv > 1:
        for i, (s, st) in reversed(list(enumerate(toks))):
            if st in ("1", "2"):
                j = i
                cons = []
                while j > 0 and toks[j-1][1] is None: j -= 1; cons.insert(0, toks[j][0])
                if j > 0:  # не начало слова: максимальный допустимый приступ
                    k = len(cons)
                    for a in range(len(cons)):
                        if len(cons) - a == 1 or " ".join(cons[a:]) in ONSETS: k = a; break
                    if k < len(cons) and cons[k] == "ŋ": k += 1
                    j = j + k
                out.insert(j, "ˈ" if st == "1" else "ˌ")
    return "".join(out)

import cmudict as _cmu
CMU = _cmu.dict()
WEAK = {"a": "ə", "the": "ðə", "of": "əv", "to": "tə", "for": "fər", "in": "ɪn", "on": "ɒn", "with": "wɪð"}
def ipa(text):
    ws = re.findall(r"[a-z']+", text.lower()); r = []
    for w in ws:
        if len(ws) > 1 and w in WEAK: r.append(WEAK[w]); continue
        p = CMU.get(w) or CMU.get(w.replace("ise", "ize")) or CMU.get(w.replace("our", "or"))
        if not p: return ""
        r.append(arpa_to_ipa(p[0]))
    return " ".join(r)

# ---------- словарь Мюллера ----------
B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
def b64n(s):
    v = 0
    for c in s: v = v * 64 + B64.index(c)
    return v
CYR = re.compile(r"[а-яё]", re.I)
def mueller(d):
    d = Path(d); idx = next(d.rglob("mueller7.index")); dz = [p for p in d.rglob("mueller7.dict.dz") if p.is_file()][0]
    data = gzip.open(dz).read(); entries = {}
    for line in idx.read_text("utf-8").splitlines():
        w, o, l = line.split("\t")[:3]
        if w.startswith("00-") or not re.fullmatch(r"[A-Za-z][A-Za-z' \-]*", w): continue
        entries.setdefault(w, data[b64n(o):b64n(o)+b64n(l)].decode("utf-8", "replace"))
    return entries

def fix_ipa(s):
    return s.replace("ɜ:", "\0").replace("ɜ", "ə").replace("\0", "ɜː").replace("↗", "ˈ").replace("↘", "ˌ").replace(":", "ː").strip()

LABEL_BAD = re.compile(r"_(уст|жарг|диал|мор|воен|бот|зоол|тех|хим|мин|полигр|юр|шотл|ист|горн|поэт|карт|груб|презр|церк|геральд|астр|геол|ж-д|ав|эл|радио|стр|мед|физ|мат|анат|кул|спорт|театр|муз|амер|ам|разг|шутл|ирон|книжн|архит|метео|фото|кино|текст|лог|грам|лингв|фон|иск|библ|миф)\.")
def senses(body):
    """Короткие русские значения из статьи; специальные/устаревшие пометы — в конец."""
    b = re.sub(r"^.*?\n", "", body, count=1); b = " ".join(b.split())
    m = re.search(r"\[([^\]]+)\]", b); tr = fix_ipa(m.group(1)) if m else ""
    b = re.sub(r"\[[^\]]*\]", " ", b)
    chunks = re.split(r"(?:^|\s)(?:\d+[.)>]|[а-е]\))\s", b)
    good, spec = [], []
    for c in chunks:
        special = bool(LABEL_BAD.search(c[:40]))
        c = re.sub(r"_[^\s.]+\.?", " ", c)
        c = re.sub(r"\([^)]*\)", " ", c)
        c = re.split(r"[A-Za-z~]", c, maxsplit=1)[0] if CYR.search(re.split(r"[A-Za-z~]", c, maxsplit=1)[0] or "") else c
        parts = []
        for p in re.split(r"[;]", c):
            p = " ".join(p.split()).strip(" ,.:-—|")
            p = p.replace(" ,", ",")
            if p in ("от", "и от", "мн. от", "пр", "см") or p.startswith("от ") and len(p) < 6: continue
            if not p or not CYR.search(p) or re.search(r"[A-Za-z]", p) or len(p) > 45: continue
            parts.append(p)
        if parts: (spec if special else good).append(", ".join(parts[:2]))
    res = []
    for s in good + spec:
        if s not in res: res.append(s)
    pos = re.search(r"_(n|v|a|adv|prep|cj|pron|num|int)\.", b)
    return tr, res, pos.group(1) if pos else ""

# ---------- WordNet ----------
def wordnet(path):
    z = zipfile.ZipFile(path); syn = {}; idx = {}
    for pos in ("noun", "verb", "adj", "adv"):
        for line in z.read(f"wordnet/data.{pos}").decode().splitlines():
            if line.startswith("  "): continue
            head, gloss = line.split(" | ", 1); f = head.split()
            n = int(f[3], 16); ws = [re.sub(r"\(.*\)", "", f[4+2*i]).replace("_", " ") for i in range(n)]
            p = 4 + 2*n; pc = int(f[p]); ptr = [f[p+1+4*i:p+5+4*i] for i in range(pc)]
            syn[(pos, f[0])] = (ws, re.findall(r'"([^"]+)"', gloss), [x for x in ptr if x[0] == "!"])
        for line in z.read(f"wordnet/index.{pos}").decode().splitlines():
            if line.startswith("  "): continue
            f = line.split(); pc = int(f[3]); idx.setdefault(f[0].replace("_", " "), []).append((pos, f[6+pc:]))
    PM = {"n": "noun", "v": "verb", "a": "adj", "s": "adj", "r": "adv"}
    def look(w, want=None):
        ex, sy, an = "", [], []
        for pos, offs in idx.get(w, []):
            if want and (pos != want or len(offs) > 4): continue  # только слова с немногими значениями
            for o in offs[:3]:
                ws, exs, ptr = syn[(pos, o)]
                for e in exs:
                    if not ex and re.search(rf"\b{re.escape(w)}(s|es|d|ed|ing)?\b", e, re.I) and 3 <= len(e.split()) <= 14: ex = e
            ws, _, ptr = syn[(pos, offs[0])]
            sy += [x for x in ws if x.lower() != w and x not in sy]
            for x in ptr:
                if x[3][:2] != "00" and ws[int(x[3][:2], 16)-1].lower() == w:
                    an.append(syn[(PM[x[2]], x[1])][0][int(x[3][2:], 16)-1])
            if sy or an: break
        return ex, sy[:3], an[:2]
    return look

EN_IRR = {"went": "go", "gone": "go", "was": "be", "were": "be", "been": "be", "is": "be", "are": "be", "am": "be", "has": "have", "had": "have", "did": "do", "done": "do", "does": "do"}
STOP = set("a an the of to in on at by for with from and or but if as than that this these those i you he she it we they me him her us them my your his its our their be is are am was were been do does did have has had not no yes so mr mrs ms dr etc ok oh ah eh hm st nd rd th vs re ve ll sex sexy sexual rape nazi porn penis vagina bitch fuck shit damn ass bastard whore slut negro".split())

PROPER = set("czech english french german russian spanish italian chinese japanese greek turkish polish dutch irish welsh scotch swiss jew jewish arab christian catholic negro moslem bible".split())
def vocab(m, look, zipf, cefr):
    out, seen = [], set()
    for f in ("vocab_1.txt", "vocab_2.txt"):
        lv = th = None
        for n, line in enumerate((SRC / f).read_text("utf-8").splitlines(), 1):
            if not line: continue
            if line[0] == "@": lv, th = line[1:].split("|"); continue
            p = line.split("|")
            if len(p) != 7: err(f"{f}:{n}: полей {len(p)}"); continue
            w, pos, ru, ex, exru, sy, an = p
            if w in seen: err(f"дубль слова {w}")
            seen.add(w); tr = ipa(w)
            if not tr: err(f"нет транскрипции: {w}")
            stem = w.split()[0][:3].lower()
            if stem not in ex.lower() and w not in ("get on with", "find out", "come up with", "leave no stone unturned"): err(f"{w}: нет в примере")
            out.append(dict(id=w, level=lv, theme=th, pos=pos, ru=ru, ipa=tr, example=ex, exampleRu=exru, synonyms=[x for x in sy.split(",") if x], antonyms=[x for x in an.split(",") if x], source="course"))
    POS = {"n": "n", "v": "v", "a": "adj", "adv": "adv", "prep": "prep", "cj": "conj"}
    ext = {l: [] for l in LEVELS}
    for w, body in m.items():
        if w in seen or w in STOP or not re.fullmatch(r"[a-z]{3,}", w): continue
        z = zipf(w, "en")
        if z < 3.35: continue
        lv = cefr.get_average_word_level_CEFR(w)
        if lv is None: continue
        tr, ss, pos = senses(body); t = ipa(w)
        if not ss or not t or pos not in POS: continue
        if re.search(r"_p(-p|res-p)?\.", body[:90]) or re.search(r"\bот [a-z]", body[:90]) or w in PROPER: continue
        ex, sy, an = look(w, {"n": "noun", "v": "verb", "a": "adj", "adv": "adv"}.get(pos, "-"))
        if not ex: continue
        ex = ex[0].upper() + ex[1:] + ("" if ex[-1] in ".!?" else ".")
        ext[str(lv)].append((z, dict(id=w, level=str(lv), theme="Частотные слова", pos=POS[pos], ru="; ".join(ss[:2]), ipa=t, example=ex, exampleRu="", synonyms=sy, antonyms=an, source="mueller")))
    for l, cap in dict(A1=200, A2=400, B1=600, B2=600, C1=400, C2=250).items():
        out += [x[1] for x in sorted(ext[l], key=lambda x: -x[0])[:cap]]
    return out

OVERRIDE = dict(l.split("|") for l in (SRC / "dictionary_overrides.txt").read_text("utf-8").splitlines() if l)
def main():
    a = argparse.ArgumentParser(); a.add_argument("--mueller", required=True); a.add_argument("--wordnet", required=True)
    a.add_argument("--out", default=str(HERE.parent / "android/app/src/main/assets")); a = a.parse_args()
    from wordfreq import zipf_frequency; from cefrpy import CEFRAnalyzer
    cefr = CEFRAnalyzer(); m = mueller(a.mueller); look = wordnet(a.wordnet)
    out = Path(a.out); (out / "content").mkdir(parents=True, exist_ok=True)
    data = dict(grammar=grammar(), words=vocab(m, look, zipf_frequency, cefr), reading=texts("reading.txt", False), listening=texts("listening.txt", True), speaking=speaking(), writing=writing())
    if errors: print("\n".join(errors)); sys.exit(1)
    for k, v in data.items(): (out / "content" / f"{k}.json").write_text(json.dumps(v, ensure_ascii=False, separators=(",", ":")), "utf-8")
    db = out / "dictionary.db"; db.unlink(missing_ok=True); c = sqlite3.connect(db)
    c.execute("PRAGMA page_size=4096"); c.execute("CREATE TABLE entry(word TEXT PRIMARY KEY COLLATE NOCASE, ipa TEXT NOT NULL, ru TEXT NOT NULL, level INTEGER NOT NULL) WITHOUT ROWID")
    course = {w["id"]: w for w in data["words"] if w["source"] == "course"}; n = 0
    for w, body in m.items():
        tr, ss, _ = senses(body); base = re.search(r"\bот\s+([a-z]+)", body[:120])
        if not ss and base: ss = [f"форма слова «{base.group(1)}»"]
        if w in OVERRIDE: ss = OVERRIDE[w].split("; ") + [x for x in ss if x not in OVERRIDE[w]]
        if w in course: ss = [course[w]["ru"]] + ss
        if not ss: continue
        lv = cefr.get_average_word_level_CEFR(w.lower()) if " " not in w else None
        n += c.execute("INSERT OR IGNORE INTO entry VALUES(?,?,?,?)", (w, tr, "\n".join(ss[:6]), LEVELS.index(str(lv)) if lv else -1)).rowcount
    for w, ru in OVERRIDE.items(): c.execute("INSERT OR IGNORE INTO entry VALUES(?,?,?,?)", (w, ipa(w), ru.replace("; ", "\n"), 0))
    for w, x in course.items(): c.execute("INSERT OR IGNORE INTO entry VALUES(?,?,?,?)", (w, x["ipa"], x["ru"], LEVELS.index(x["level"])))
    c.commit(); c.execute("VACUUM"); c.close()
    # слова для проверки орфографии: уровень CEFR по индексу, -1 — не определён
    from wordfreq import top_n_list
    sp = {}
    for w in top_n_list("en", 60000):
        if re.fullmatch(r"[a-z]+", w) and (w in CMU or w in m) and (len(w) > 2 or w in STOP): 
            lv = cefr.get_average_word_level_CEFR(w); sp[w] = LEVELS.index(str(lv)) if lv else -1
    for w in list(m) + [x for i in data["words"] for x in re.findall(r"[a-z]+", i["id"].lower())]:
        if re.fullmatch(r"[a-z]{3,}", w): sp.setdefault(w, -1)
    # слова из текстов курса проверка орфографии обязана знать
    for t in [p for x in data["reading"] for p in x["paragraphs"]] + [l["text"] for x in data["listening"] for l in x["lines"]]:
        for w in re.findall(r"(?<![\w'’])[a-z]{3,}(?![\w'’])", t): sp.setdefault(w, -1)
    (out / "content/wordlist.txt").write_text("\n".join(f"{w} {'x' if l < 0 else l} {round(zipf_frequency(w,'en')*10)}" for w, l in sorted(sp.items())), "utf-8")
    from collections import Counter
    print("темы", len(data["grammar"]), "вопросов", sum(len(t["exercises"])+len(t["test"]) for t in data["grammar"]), "| слова", dict(Counter((w["level"]) for w in data["words"])), len(data["words"]), "| словарь", n, "| орфография", len(sp))
if __name__ == "__main__": main()
