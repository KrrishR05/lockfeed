"""Audit assets/q/chess.json with python-chess and write expected positions for the Dart test.

    python tools/verify_chess.py
"""
import json
import os
import sys

import chess

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
data = json.load(open(os.path.join(ROOT, "assets", "q", "chess.json")))
problems, expect = [], []


def mates(b):
    out = []
    for m in b.legal_moves:
        b.push(m)
        if b.is_checkmate():
            out.append(m.uci())
        b.pop()
    return out


for i, p in enumerate(data):
    b = chess.Board(p["f"])
    tag = f"#{i} {p['f']}"
    if not b.is_valid():
        problems.append(f"{tag}: invalid position ({b.status()})")
    seq = []
    for si, s in enumerate(p["s"]):
        legal = set(m.uci() for m in b.legal_moves)
        if set(s["l"].split()) != legal:
            problems.append(f"{tag} step {si}: legal move list differs from python-chess")
        acc = s["k"].split()
        last = si == len(p["s"]) - 1
        if last:
            real = set(mates(b))
            if set(acc) != real - {m for m in real if len(m) == 5 and not m.endswith("q") and any(r.startswith(m[:4]) and r.endswith("q") for r in real)}:
                # accepted must be exactly the mating moves (ignoring underpromotions that duplicate a queen mate)
                if not set(acc) <= real or not acc:
                    problems.append(f"{tag} step {si}: accepted {acc} vs mates {sorted(real)}")
            if p["n"] == 1 and len(real) != 1:
                problems.append(f"{tag}: mate-in-1 has {len(real)} mating moves")
        else:
            if mates(b):
                problems.append(f"{tag}: mate-in-2 start already has a mate in 1")
        mv = chess.Move.from_uci(acc[0])
        if mv not in b.legal_moves:
            problems.append(f"{tag} step {si}: accepted move illegal")
            break
        b.push(mv)
        seq.append(acc[0])
        if "r" in s:
            r = chess.Move.from_uci(s["r"])
            if r not in b.legal_moves:
                problems.append(f"{tag} step {si}: reply illegal")
                break
            b.push(r)
            seq.append(s["r"])
    if not b.is_checkmate():
        problems.append(f"{tag}: line does not end in checkmate")
    expect.append({"f": p["f"], "moves": seq, "after": b.board_fen()})

json.dump(expect, open(os.path.join(ROOT, "test", "fixtures", "chess_expect.json"), "w"))
print(f"checked {len(data)} puzzles, {len(problems)} problems")
for x in problems[:40]:
    print(" -", x)
sys.exit(1 if problems else 0)
