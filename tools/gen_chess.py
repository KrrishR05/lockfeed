"""Generate verified mate-in-1 and mate-in-2 puzzles for LockFeed.

Positions come from biased random self-play; every puzzle is checked exhaustively
with python-chess, so each has exactly one winning first move.

    python tools/gen_chess.py 260 90 > assets/q/chess.json
"""
import json
import random
import sys

import chess

VAL = {chess.PAWN: 1, chess.KNIGHT: 3, chess.BISHOP: 3, chess.ROOK: 5, chess.QUEEN: 9, chess.KING: 0}


def material(board, color):
    return sum(VAL[p.piece_type] for p in board.piece_map().values() if p.color == color)


def pick_move(board, rng):
    moves = list(board.legal_moves)
    weights = []
    for m in moves:
        w = 1.0
        if board.is_capture(m):
            victim = board.piece_at(m.to_square)
            attacker = board.piece_at(m.from_square)
            gain = VAL[victim.piece_type] if victim else 1
            w += 3 + 2 * gain - 0.5 * VAL[attacker.piece_type]
            if board.is_attacked_by(not board.turn, m.to_square):
                w *= 0.5
        elif board.is_attacked_by(not board.turn, m.to_square) and board.piece_at(m.from_square).piece_type != chess.PAWN:
            w *= 0.15  # don't hang pieces too often
        if board.gives_check(m):
            w += 1.5
        if m.promotion:
            w += 6 if m.promotion == chess.QUEEN else -0.9
        weights.append(max(w, 0.05))
    return rng.choices(moves, weights)[0]


def mates_in_one(board):
    out = []
    for m in board.legal_moves:
        board.push(m)
        if board.is_checkmate():
            out.append(m)
        board.pop()
    return out


def forced_mate_in_two_keys(board, limit=2):
    keys = []
    for m in list(board.legal_moves):
        board.push(m)
        if board.is_checkmate() or board.is_stalemate():
            board.pop()
            continue
        ok = True
        for r in list(board.legal_moves):
            board.push(r)
            if not mates_in_one(board):
                ok = False
            board.pop()
            if not ok:
                break
        board.pop()
        if ok:
            keys.append(m)
            if len(keys) >= limit:
                break
    return keys


def sane(board):
    """Reject silly positions: lopsided material or nearly empty boards."""
    pieces = len(board.piece_map())
    if pieces < 9:
        return False
    w, b = material(board, chess.WHITE), material(board, chess.BLACK)
    side, other = (w, b) if board.turn == chess.WHITE else (b, w)
    # The winning side shouldn't be miles ahead; that makes puzzles feel random.
    return side - other <= 6 and max(w, b) >= 8


def legal_uci(board):
    return " ".join(m.uci() for m in board.legal_moves)


def main():
    want1 = int(sys.argv[1]) if len(sys.argv) > 1 else 250
    want2 = int(sys.argv[2]) if len(sys.argv) > 2 else 80
    # Seeded on purpose: the same puzzles every run. Not used for anything secret.
    rng = random.Random(20261013)  # nosec B311
    seen = set()
    m1, m2 = [], []
    games = 0
    while len(m1) < want1 or len(m2) < want2:
        games += 1
        board = chess.Board()
        for ply in range(110):
            if board.is_game_over():
                break
            if ply >= 14 and sane(board) and board.board_fen() not in seen and not board.is_check():
                mates = mates_in_one(board)
                if len(mates) == 1 and len(m1) < want1 and board.legal_moves.count() > 6:
                    mv = mates[0]
                    seen.add(board.board_fen())
                    checks = sum(1 for m in board.legal_moves if board.gives_check(m))
                    d = 1 if checks <= 2 else 2
                    if mv.promotion and mv.promotion != chess.QUEEN:
                        pass
                    else:
                        m1.append({
                            "f": board.fen(), "n": 1, "d": d,
                            "x": board.san(mv),
                            "s": [{"l": legal_uci(board), "k": mv.uci()}],
                        })
                elif not mates and len(m2) < want2:
                    keys = forced_mate_in_two_keys(board)
                    if len(keys) == 1:
                        key = keys[0]
                        if not (key.promotion and key.promotion != chess.QUEEN):
                            seen.add(board.board_fen())
                            san1 = board.san(key)
                            b1 = board.copy()
                            b1.push(key)
                            # Choose the toughest defence: fewest mating replies.
                            best = None
                            for r in b1.legal_moves:
                                b1.push(r)
                                mm = mates_in_one(b1)
                                b1.pop()
                                score = (len(mm), rng.random())
                                if best is None or score < best[0]:
                                    best = (score, r)
                            reply = best[1]
                            san2 = b1.san(reply)
                            b1.push(reply)
                            finals = [m for m in mates_in_one(b1) if not (m.promotion and m.promotion != chess.QUEEN)]
                            if finals:
                                san3 = b1.san(finals[0])
                                m2.append({
                                    "f": board.fen(), "n": 2, "d": 3,
                                    "x": f"1. {san1} {san2}  2. {san3}",
                                    "s": [
                                        {"l": legal_uci(board), "k": key.uci(), "r": reply.uci()},
                                        {"l": legal_uci(b1), "k": " ".join(m.uci() for m in finals)},
                                    ],
                                })
            board.push(pick_move(board, rng))
        if games % 200 == 0:
            print(f"games={games} m1={len(m1)} m2={len(m2)}", file=sys.stderr)
    out = m1 + m2
    json.dump(out, sys.stdout, separators=(",", ":"))
    print(f"done: {len(m1)} mate-in-1, {len(m2)} mate-in-2 from {games} games", file=sys.stderr)


if __name__ == "__main__":
    main()
