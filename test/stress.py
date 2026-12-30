#!/usr/bin/env python3
"""Makes random positions like stress.txt. Usage: stress.py <count> <seed> > stress.txt   (needs: pip install chess)
Six in ten have a pawn that just moved two squares, with a king and other pieces close to it. Two in ten have
castling rights. The rest are sparse boards. Positions that cannot be set up legally are thrown away."""
import random, sys
import chess
from chess import Board, Piece, square

def position():
    b = Board(None); kind = random.random(); side = random.random() < .5; ep = None
    if kind < .6:
        file, rank, up = random.randrange(8), 4 if side else 3, 1 if side else -1
        passed = square(file, rank + up)
        used = {square(file, rank), passed, square(file, rank + 2 * up)}
        b.set_piece_at(square(file, rank), Piece(chess.PAWN, not side)); ep = passed
        near = [s for s in chess.SQUARES if chess.square_distance(s, passed) < 3 and s not in used]
        random.shuffle(near); king = near.pop(); used.add(king); b.set_piece_at(king, Piece(chess.KING, side))
        for s in near[:random.randrange(2, 9)]:
            kind_of = random.choice([1, 1, 1, 1, 2, 3, 4, 5])
            if kind_of > 1 or chess.square_rank(s) not in (0, 7):
                b.set_piece_at(s, Piece(kind_of, random.random() < .5)); used.add(s)
        far = [s for s in chess.SQUARES if s not in used and chess.square_distance(s, king) > 1]
        b.set_piece_at(random.choice(far), Piece(chess.KING, not side))
    else:
        castling = kind < .8
        kings = [chess.E1, chess.E8] if castling else random.sample(chess.SQUARES, 2)
        if chess.square_distance(*kings) < 2: return None
        b.set_piece_at(kings[0], Piece(chess.KING, True)); b.set_piece_at(kings[1], Piece(chess.KING, False))
        free = [s for s in chess.SQUARES if s not in kings]; random.shuffle(free)
        if castling:
            for s in (chess.A1, chess.H1, chess.A8, chess.H8):
                if random.random() < .8:
                    b.set_piece_at(s, Piece(chess.ROOK, s < 8)); free.remove(s)
                    if random.random() < .85: b.castling_rights |= 1 << s
        for s in free[:random.randrange(1, 14)]:
            kind_of = random.choice([1, 1, 1, 2, 3, 4, 5])
            if kind_of > 1 or chess.square_rank(s) not in (0, 7):
                b.set_piece_at(s, Piece(kind_of, random.random() < .5))
    b.turn = side; b.ep_square = ep
    bad = chess.STATUS_OPPOSITE_CHECK | chess.STATUS_INVALID_EP_SQUARE | chess.STATUS_INVALID_CASTLING_RIGHTS
    return None if b.status() & bad else ' '.join(b.fen(en_passant='fen').split()[:4])

random.seed(int(sys.argv[2])); seen = set()
while len(seen) < int(sys.argv[1]):
    p = position()
    if p and p not in seen: seen.add(p); print(p)
