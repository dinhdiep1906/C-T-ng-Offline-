import 'dart:math';

enum PieceSide { red, black }

enum PieceType { general, advisor, elephant, horse, chariot, cannon, soldier }

class Piece {
  final PieceSide side;
  final PieceType type;
  const Piece(this.side, this.type);

  String get label {
    if (side == PieceSide.red) {
      switch (type) {
        case PieceType.general:
          return '帥';
        case PieceType.advisor:
          return '仕';
        case PieceType.elephant:
          return '相';
        case PieceType.horse:
          return '傌';
        case PieceType.chariot:
          return '俥';
        case PieceType.cannon:
          return '炮';
        case PieceType.soldier:
          return '兵';
      }
    } else {
      switch (type) {
        case PieceType.general:
          return '將';
        case PieceType.advisor:
          return '士';
        case PieceType.elephant:
          return '象';
        case PieceType.horse:
          return '馬';
        case PieceType.chariot:
          return '車';
        case PieceType.cannon:
          return '砲';
        case PieceType.soldier:
          return '卒';
      }
    }
  }
}

class Move {
  final int fromR, fromC, toR, toC;
  final Piece? captured;
  const Move(this.fromR, this.fromC, this.toR, this.toC, [this.captured]);
}

enum Difficulty { normal, hard, veryHard }

class XiangqiGame {
  // Bàn cờ 10 hàng (0..9), 9 cột (0..8). Hàng 0..4 là Đen (Máy), 5..9 là Đỏ (Người)
  late List<List<Piece?>> board;
  PieceSide turn = PieceSide.red;
  final List<Move> history = [];

  XiangqiGame() {
    reset();
  }

  void reset() {
    turn = PieceSide.red;
    history.clear();
    board = List.generate(10, (_) => List.filled(9, null));

    const backRow = [
      PieceType.chariot,
      PieceType.horse,
      PieceType.elephant,
      PieceType.advisor,
      PieceType.general,
      PieceType.advisor,
      PieceType.elephant,
      PieceType.horse,
      PieceType.chariot,
    ];
    for (int c = 0; c < 9; c++) {
      board[0][c] = Piece(PieceSide.black, backRow[c]);
      board[9][c] = Piece(PieceSide.red, backRow[c]);
    }
    board[2][1] = const Piece(PieceSide.black, PieceType.cannon);
    board[2][7] = const Piece(PieceSide.black, PieceType.cannon);
    board[7][1] = const Piece(PieceSide.red, PieceType.cannon);
    board[7][7] = const Piece(PieceSide.red, PieceType.cannon);

    for (int c = 0; c < 9; c += 2) {
      board[3][c] = const Piece(PieceSide.black, PieceType.soldier);
      board[6][c] = const Piece(PieceSide.red, PieceType.soldier);
    }
  }

  static List<List<Piece?>> cloneBoard(List<List<Piece?>> src) {
    return List.generate(10, (r) => List<Piece?>.from(src[r]));
  }

  bool makeMove(Move m) {
    final p = board[m.fromR][m.fromC];
    if (p == null) return false;
    final captured = board[m.toR][m.toC];
    board[m.toR][m.toC] = p;
    board[m.fromR][m.fromC] = null;
    history.add(Move(m.fromR, m.fromC, m.toR, m.toC, captured));
    turn = (turn == PieceSide.red) ? PieceSide.black : PieceSide.red;
    return true;
  }

  void undoMove() {
    if (history.isEmpty) return;
    final last = history.removeLast();
    board[last.fromR][last.fromC] = board[last.toR][last.toC];
    board[last.toR][last.toC] = last.captured;
    turn = (turn == PieceSide.red) ? PieceSide.black : PieceSide.red;
  }

  static bool _inBounds(int r, int c) => r >= 0 && r < 10 && c >= 0 && c < 9;

  static bool _inPalace(int r, int c, PieceSide side) {
    if (c < 3 || c > 5) return false;
    return side == PieceSide.black ? (r >= 0 && r <= 2) : (r >= 7 && r <= 9);
  }

  static List<Move> generatePseudoMoves(List<List<Piece?>> b, PieceSide side) {
    final moves = <Move>[];
    for (int r = 0; r < 10; r++) {
      for (int c = 0; c < 9; c++) {
        final p = b[r][c];
        if (p == null || p.side != side) continue;
        _addPieceMoves(b, r, c, p, moves);
      }
    }
    return moves;
  }

  static void _addPieceMoves(
      List<List<Piece?>> b, int r, int c, Piece p, List<Move> moves) {
    void tryAdd(int tr, int tc) {
      if (!_inBounds(tr, tc)) return;
      final target = b[tr][tc];
      if (target == null || target.side != p.side) {
        moves.add(Move(r, c, tr, tc, target));
      }
    }

    switch (p.type) {
      case PieceType.general:
        const dirs = [
          [-1, 0],
          [1, 0],
          [0, -1],
          [0, 1]
        ];
        for (final d in dirs) {
          final tr = r + d[0], tc = c + d[1];
          if (_inPalace(tr, tc, p.side)) tryAdd(tr, tc);
        }
        break;

      case PieceType.advisor:
        const dirs = [
          [-1, -1],
          [-1, 1],
          [1, -1],
          [1, 1]
        ];
        for (final d in dirs) {
          final tr = r + d[0], tc = c + d[1];
          if (_inPalace(tr, tc, p.side)) tryAdd(tr, tc);
        }
        break;

      case PieceType.elephant:
        const dirs = [
          [-2, -2, -1, -1],
          [-2, 2, -1, 1],
          [2, -2, 1, -1],
          [2, 2, 1, 1]
        ];
        for (final d in dirs) {
          final tr = r + d[0], tc = c + d[1];
          final er = r + d[2], ec = c + d[3];
          if (!_inBounds(tr, tc)) continue;
          if (p.side == PieceSide.black && tr > 4) continue;
          if (p.side == PieceSide.red && tr < 5) continue;
          if (b[er][ec] == null) tryAdd(tr, tc);
        }
        break;

      case PieceType.horse:
        const jumps = [
          [-2, -1, -1, 0],
          [-2, 1, -1, 0],
          [2, -1, 1, 0],
          [2, 1, 1, 0],
          [-1, -2, 0, -1],
          [1, -2, 0, -1],
          [-1, 2, 0, 1],
          [1, 2, 0, 1]
        ];
        for (final j in jumps) {
          final tr = r + j[0], tc = c + j[1];
          final lr = r + j[2], lc = c + j[3];
          if (_inBounds(tr, tc) && b[lr][lc] == null) tryAdd(tr, tc);
        }
        break;

      case PieceType.chariot:
        const dirs = [
          [-1, 0],
          [1, 0],
          [0, -1],
          [0, 1]
        ];
        for (final d in dirs) {
          int tr = r + d[0], tc = c + d[1];
          while (_inBounds(tr, tc)) {
            final target = b[tr][tc];
            if (target == null) {
              moves.add(Move(r, c, tr, tc));
            } else {
              if (target.side != p.side) moves.add(Move(r, c, tr, tc, target));
              break;
            }
            tr += d[0];
            tc += d[1];
          }
        }
        break;

      case PieceType.cannon:
        const dirs = [
          [-1, 0],
          [1, 0],
          [0, -1],
          [0, 1]
        ];
        for (final d in dirs) {
          int tr = r + d[0], tc = c + d[1];
          bool jumped = false;
          while (_inBounds(tr, tc)) {
            final target = b[tr][tc];
            if (!jumped) {
              if (target == null) {
                moves.add(Move(r, c, tr, tc));
              } else {
                jumped = true;
              }
            } else {
              if (target != null) {
                if (target.side != p.side) {
                  moves.add(Move(r, c, tr, tc, target));
                }
                break;
              }
            }
            tr += d[0];
            tc += d[1];
          }
        }
        break;

      case PieceType.soldier:
        final forward = (p.side == PieceSide.red) ? -1 : 1;
        tryAdd(r + forward, c);
        final crossedRiver =
            (p.side == PieceSide.red) ? (r <= 4) : (r >= 5);
        if (crossedRiver) {
          tryAdd(r, c - 1);
          tryAdd(r, c + 1);
        }
        break;
    }
  }

  static bool isInCheck(List<List<Piece?>> b, PieceSide side) {
    int gr = -1, gc = -1;
    int oppGr = -1, oppGc = -1;
    for (int r = 0; r < 10; r++) {
      for (int c = 3; c <= 5; c++) {
        final p = b[r][c];
        if (p != null && p.type == PieceType.general) {
          if (p.side == side) {
            gr = r;
            gc = c;
          } else {
            oppGr = r;
            oppGc = c;
          }
        }
      }
    }
    if (gr == -1) return true;

    if (gc == oppGc && oppGr != -1) {
      bool blocked = false;
      for (int r = min(gr, oppGr) + 1; r < max(gr, oppGr); r++) {
        if (b[r][gc] != null) {
          blocked = true;
          break;
        }
      }
      if (!blocked) return true;
    }

    final oppSide =
        (side == PieceSide.red) ? PieceSide.black : PieceSide.red;
    final oppMoves = generatePseudoMoves(b, oppSide);
    for (final m in oppMoves) {
      if (m.toR == gr && m.toC == gc) return true;
    }
    return false;
  }

  static List<Move> generateLegalMoves(List<List<Piece?>> b, PieceSide side) {
    final pseudo = generatePseudoMoves(b, side);
    final legal = <Move>[];
    for (final m in pseudo) {
      final saved = b[m.toR][m.toC];
      b[m.toR][m.toC] = b[m.fromR][m.fromC];
      b[m.fromR][m.fromC] = null;
      if (!isInCheck(b, side)) {
        legal.add(m);
      }
      b[m.fromR][m.fromC] = b[m.toR][m.toC];
      b[m.toR][m.toC] = saved;
    }
    return legal;
  }

  static int _pieceValue(PieceType t) {
    switch (t) {
      case PieceType.general:
        return 100000;
      case PieceType.chariot:
        return 900;
      case PieceType.cannon:
        return 450;
      case PieceType.horse:
        return 400;
      case PieceType.elephant:
        return 200;
      case PieceType.advisor:
        return 200;
      case PieceType.soldier:
        return 100;
    }
  }

  static int _positionBonus(Piece p, int r, int c) {
    final row = (p.side == PieceSide.black) ? r : (9 - r);
    int bonus = 0;

    if (p.type == PieceType.soldier && row >= 5) {
      bonus += 80 + (4 - (c - 4).abs()) * 10;
    } else if (p.type == PieceType.horse) {
      bonus += (4 - (c - 4).abs()) * 8 + row * 4;
    } else if (p.type == PieceType.chariot) {
      bonus += (4 - (c - 4).abs()) * 6 + row * 5;
    } else if (p.type == PieceType.cannon && c == 4) {
      bonus += 35;
    }
    return bonus;
  }

  static int _evaluate(List<List<Piece?>> b, bool usePosition) {
    int score = 0;
    for (int r = 0; r < 10; r++) {
      for (int c = 0; c < 9; c++) {
        final p = b[r][c];
        if (p == null) continue;
        int val = _pieceValue(p.type);
        if (usePosition) val += _positionBonus(p, r, c);
        score += (p.side == PieceSide.black) ? val : -val;
      }
    }
    return score;
  }

  static Move? findBestMove(Map<String, dynamic> params) {
    final List<List<Piece?>> b = params['board'];
    final Difficulty diff = params['difficulty'];

    int depth;
    bool usePosition;
    switch (diff) {
      case Difficulty.normal:
        depth = 2;
        usePosition = false;
        break;
      case Difficulty.hard:
        depth = 3;
        usePosition = true;
        break;
      case Difficulty.veryHard:
        depth = 4;
        usePosition = true;
        break;
    }

    final moves = generateLegalMoves(b, PieceSide.black);
    if (moves.isEmpty) return null;

    moves.sort((a, bMove) =>
        (bMove.captured != null ? _pieceValue(bMove.captured!.type) : 0)
            .compareTo(a.captured != null ? _pieceValue(a.captured!.type) : 0));

    Move? bestMove;
    int bestScore = -9999999;
    int alpha = -9999999;
    const int beta = 9999999;
    final rng = Random();

    for (final m in moves) {
      final saved = b[m.toR][m.toC];
      b[m.toR][m.toC] = b[m.fromR][m.fromC];
      b[m.fromR][m.fromC] = null;

      int score = _minimax(b, depth - 1, alpha, beta, false, usePosition);
      if (diff == Difficulty.normal) {
        score += rng.nextInt(35) - 17;
      }

      b[m.fromR][m.fromC] = b[m.toR][m.toC];
      b[m.toR][m.toC] = saved;

      if (score > bestScore) {
        bestScore = score;
        bestMove = m;
      }
      alpha = max(alpha, bestScore);
    }
    return bestMove;
  }

  static int _minimax(List<List<Piece?>> b, int depth, int alpha, int beta,
      bool maximizingBlack, bool usePosition) {
    if (depth == 0) return _evaluate(b, usePosition);

    final side = maximizingBlack ? PieceSide.black : PieceSide.red;
    final moves = generateLegalMoves(b, side);
    if (moves.isEmpty) {
      return maximizingBlack ? (-90000 - depth * 100) : (90000 + depth * 100);
    }

    moves.sort((a, bMove) =>
        (bMove.captured != null ? 1 : 0).compareTo(a.captured != null ? 1 : 0));

    if (maximizingBlack) {
      int maxEval = -9999999;
      for (final m in moves) {
        final saved = b[m.toR][m.toC];
        b[m.toR][m.toC] = b[m.fromR][m.fromC];
        b[m.fromR][m.fromC] = null;

        final ev = _minimax(b, depth - 1, alpha, beta, false, usePosition);

        b[m.fromR][m.fromC] = b[m.toR][m.toC];
        b[m.toR][m.toC] = saved;

        maxEval = max(maxEval, ev);
        alpha = max(alpha, ev);
        if (beta <= alpha) break;
      }
      return maxEval;
    } else {
      int minEval = 9999999;
      for (final m in moves) {
        final saved = b[m.toR][m.toC];
        b[m.toR][m.toC] = b[m.fromR][m.fromC];
        b[m.fromR][m.fromC] = null;

        final ev = _minimax(b, depth - 1, alpha, beta, true, usePosition);

        b[m.fromR][m.fromC] = b[m.toR][m.toC];
        b[m.toR][m.toC] = saved;

        minEval = min(minEval, ev);
        beta = min(beta, ev);
        if (beta <= alpha) break;
      }
      return minEval;
    }
  }
}
