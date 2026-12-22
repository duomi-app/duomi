"""Convertit les documents de contenu (exportés en Markdown) en fichiers JSON pour l'appli.

Usage : python3 tool/build_content.py <dossier contenant elan.md, entretien.md, questionnaire.md>
Les fichiers JSON sont écrits dans assets/content/.
"""
import json
import re


def nbsp(o):
    """Espaces insécables avant ? ! : ; » (typographie française)."""
    if isinstance(o, str):
        o = re.sub(r" ([?!:;»])(?=['\"\s»)]|$)", "\u00a0\\1", o)
        return o.replace("« ", "«\u00a0")
    if isinstance(o, list):
        return [nbsp(x) for x in o]
    if isinstance(o, dict):
        return {k: nbsp(v) for k, v in o.items()}
    return o

import sys
from pathlib import Path

SRC = Path(sys.argv[1])
OUT = Path(__file__).resolve().parent.parent / "assets" / "content"
OUT.mkdir(parents=True, exist_ok=True)


def clean(s: str) -> str:
    s = s.replace("\u2019", "'").replace("\\*", "*")
    s = re.sub(r"\*\*(.+?)\*\*", r"\1", s)
    s = re.sub(r"(?<!\w)\*(.+?)\*(?!\w)", r"\1", s)
    return re.sub(r"\s+", " ", s).strip()


def numbered(lines):
    return [clean(re.sub(r"^\d+\.\s+", "", l)) for l in lines if re.match(r"^\d+\.\s+", l)]


def table_rows(lines):
    rows = []
    for l in lines:
        if l.startswith("|") and not re.match(r"^\|[-\s|]+\|$", l):
            rows.append([clean(c) for c in l.strip().strip("|").split("|")])
    return rows[1:]  # sans l'en-tête


def after_label(lines, emoji):
    for l in lines:
        if l.startswith(emoji):
            m = re.match(r"^.+?\*\*(.+?)\*\*\s*:?\s*(.*)$", l)
            if m:
                return clean(m.group(1)), clean(m.group(2))
    return None, None


# ---------- Programme « Retrouver l'élan » ----------
def build_elan():
    text = (SRC / "elan.md").read_text()
    lines = text.splitlines()
    months = []
    current_month = None
    weeks = []
    i = 0
    heads = [(n, l) for n, l in enumerate(lines) if re.match(r"^#{2,4} ", l)]
    for idx, (n, l) in enumerate(heads):
        end = heads[idx + 1][0] if idx + 1 < len(heads) else len(lines)
        body = lines[n + 1:end]
        mm = re.match(r"^## (\S+) Mois (\d) – (.+?)( \(|$)", l)
        if mm:
            obj = next((clean(b.split(":", 1)[1]) for b in body if b.startswith("**Objectif")), "")
            current_month = {"number": int(mm.group(2)), "emoji": mm.group(1), "title": clean(mm.group(3)), "objective": obj}
            months.append(current_month)
            continue
        mw = re.match(r"^#{3,4} Semaine (\d+) · (\S+) (.+)$", l)
        if not mw:
            continue
        num = int(mw.group(1))
        week = {
            "number": num,
            "month": current_month["number"],
            "emoji": mw.group(2),
            "title": clean(mw.group(3)),
        }
        obj = next((clean(b.split(":", 1)[1]) for b in body if b.startswith("**Objectif")), None)
        if obj:
            week["objective"] = obj
        intro = [clean(b) for b in body if b and not b.startswith(("|", "**", "💬", "➕", "🎯", "☕", "💡", "🔒", "🎉", "🌡")) and not re.match(r"^\d+\.", b)]
        if intro:
            week["intro"] = " ".join(intro)
        rows = table_rows(body)
        if rows:
            week["days"] = [{"day": int(r[0]), "question": r[1], "bonus": r[2], "smallChallenge": r[3]} for r in rows]
        else:
            # questions numérotées avant la question bonus
            qs, seen_q = [], False
            for b in body:
                if b.startswith("💬"):
                    seen_q = True
                elif b.startswith("➕"):
                    break
                elif seen_q and re.match(r"^\d+\.\s", b):
                    qs.append(clean(re.sub(r"^\d+\.\s+", "", b)))
            week["questions"] = qs
            _, bonus = after_label(body, "➕")
            week["bonus"] = bonus
        _, grand = after_label(body, "🎯")
        week["bigChallenge"] = grand
        # tête-à-tête : soit une ligne, soit un titre + liste
        tat_title, tat_text = after_label(body, "☕")
        steps = []
        seen = False
        for b in body:
            if b.startswith("☕"):
                seen = True
            elif seen and re.match(r"^\d+\.\s", b):
                steps.append(clean(re.sub(r"^\d+\.\s+", "", b)))
        tat = {}
        m = re.match(r"Tête-à-tête(?: \((\d+) minutes\))?(?: : (.+))?", tat_title or "")
        if m and m.group(2):
            tat["title"] = m.group(2)
        if tat_text:
            tat["text"] = tat_text
        if steps:
            tat["steps"] = steps
        week["meeting"] = tat
        notes = [clean(b) for b in body if b.startswith(("💡", "🔒", "🎉"))]
        if notes:
            week["notes"] = notes
        weeks.append(week)
    data = {
        "id": "elan",
        "title": "Retrouver l'élan",
        "emoji": "🔥",
        "durationWeeks": len(weeks),
        "months": months,
        "weeks": weeks,
    }
    assert len(weeks) == 16, len(weeks)
    assert all(len(w.get("days", [])) == 7 for w in weeks[:4])
    (OUT / "program_elan.json").write_text(json.dumps(nbsp(data), ensure_ascii=False, indent=1))
    return data


# ---------- Mode Entretien ----------
DAY_KEYS = {"Lundi": 1, "Mardi": 2, "Mercredi": 3, "Jeudi": 4, "Vendredi": 5, "Samedi": 6, "Dimanche": 7}


def build_entretien():
    lines = (SRC / "entretien.md").read_text().splitlines()
    heads = [(n, l) for n, l in enumerate(lines) if l.startswith("### ")]
    themes, challenges, meetings = [], [], []
    section = None
    for n, l in enumerate(lines):
        if l.startswith("## "):
            section = l
    for idx, (n, l) in enumerate(heads):
        end = heads[idx + 1][0] if idx + 1 < len(heads) else len(lines)
        body = lines[n + 1:end]
        # trouver la section parente
        parent = next(pl for pn, pl in reversed(list(enumerate(lines[:n]))) if pl.startswith("## "))
        m = re.match(r"^### (\S+) (\S+) – (.+)$", l)
        if "banque de questions" in parent and m:
            qs = []
            for q in numbered(body):
                locked = q.startswith("🔒")
                qs.append({"text": q.replace("🔒", "").strip(), "locked": locked})
            themes.append({"weekday": DAY_KEYS[m.group(2)], "emoji": m.group(1), "title": clean(m.group(3)), "questions": qs})
        elif "défis" in parent:
            fam = re.match(r"^### (\S+) (.+)$", l)
            for c in numbered(body):
                challenges.append({"family": clean(fam.group(2)), "emoji": fam.group(1), "text": c})
        elif "tête-à-tête" in parent:
            fam = re.match(r"^### (\S+) (.+)$", l)
            for c in numbered(body):
                mm = re.match(r"^(.+?) : (.+)$", c)
                meetings.append({"family": clean(fam.group(2)), "emoji": fam.group(1), "title": mm.group(1) if mm else c, "text": mm.group(2) if mm else ""})
    assert len(themes) == 7 and all(len(t["questions"]) == 15 for t in themes), [len(t["questions"]) for t in themes]
    assert len(challenges) == 52, len(challenges)
    data = {"themes": themes, "challenges": challenges, "meetings": meetings}
    (OUT / "entretien.json").write_text(json.dumps(nbsp(data), ensure_ascii=False, indent=1))
    return data


# ---------- Questionnaire de départ ----------
def build_questionnaire():
    lines = (SRC / "questionnaire.md").read_text().splitlines()
    domains = []
    current = None
    safety = []
    for l in lines:
        m = re.match(r"^### (\S+) ([A-H]) – (.+)$", l)
        if m:
            current = {"id": m.group(2), "emoji": m.group(1), "title": clean(m.group(3)), "items": []}
            domains.append(current)
            continue
        r = re.match(r"^\|\s*([A-H]\d)\s*\|(.+?)\|\s*(\S+)\s*\|$", l)
        if r and current:
            current["items"].append({"id": r.group(1), "text": clean(r.group(2)), "reversed": "⚠" in r.group(3)})
        s = re.match(r"^\|\s*(S\d)\s*\|(.+?)\|(.+?)\|$", l)
        if s:
            text = clean(s.group(2))
            cond = None
            if text.startswith("(Si bébé"):
                cond = "babyUnder1"
                text = clean(text.split(")", 1)[1])
            level = "red" if "🔴" in s.group(3) else "orange"
            safety.append({"id": s.group(1), "text": text, "level": level, "kind": clean(s.group(3)[2:]), "condition": cond})
    assert len(domains) == 8 and all(len(d["items"]) == 4 for d in domains)
    assert len(safety) == 6
    data = {"domains": domains, "safety": safety}
    (OUT / "questionnaire.json").write_text(json.dumps(nbsp(data), ensure_ascii=False, indent=1))
    return data


if __name__ == "__main__":
    e = build_elan()
    t = build_entretien()
    q = build_questionnaire()
    print("élan :", len(e["weeks"]), "semaines ;", "entretien :", sum(len(x["questions"]) for x in t["themes"]), "questions,", len(t["challenges"]), "défis,", len(t["meetings"]), "tête-à-tête ;", "questionnaire :", sum(len(d["items"]) for d in q["domains"]), "affirmations")
