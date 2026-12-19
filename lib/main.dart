import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'xiangqi_engine.dart';

void main() {
  runApp(const XiangqiApp());
}

class XiangqiApp extends StatelessWidget {
  const XiangqiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cờ Tướng Offline',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.brown,
        useMaterial3: true,
      ),
      home: const BoardScreen(),
    );
  }
}

class BoardScreen extends StatefulWidget {
  const BoardScreen({super.key});

  @override
  State<BoardScreen> createState() => _BoardScreenState();
}

class _BoardScreenState extends State<BoardScreen> {
  final XiangqiGame _game = XiangqiGame();
  Difficulty _difficulty = Difficulty.normal;

  int? _selectedR;
  int? _selectedC;
  List<Move> _validTargets = [];
  bool _aiThinking = false;
  String _statusText = 'Lượt của bạn (Quân Đỏ)';

  String get _difficultyName {
    switch (_difficulty) {
      case Difficulty.normal:
        return 'Bình thường';
      case Difficulty.hard:
        return 'Khó';
      case Difficulty.veryHard:
        return 'Rất khó';
    }
  }

  void _onTapCell(int r, int c) {
    if (_aiThinking || _game.turn != PieceSide.red) return;

    final chosenMove = _validTargets.where((m) => m.toR == r && m.toC == c).firstOrNull;
    if (chosenMove != null) {
      setState(() {
        _game.makeMove(chosenMove);
        _selectedR = null;
        _selectedC = null;
        _validTargets = [];
      });
      _checkGameStateAndTriggerAi();
      return;
    }

    final tappedPiece = _game.board[r][c];
    if (tappedPiece != null && tappedPiece.side == PieceSide.red) {
      final allRedMoves = XiangqiGame.generateLegalMoves(_game.board, PieceSide.red);
      setState(() {
        _selectedR = r;
        _selectedC = c;
        _validTargets = allRedMoves.where((m) => m.fromR == r && m.fromC == c).toList();
      });
    } else {
      setState(() {
        _selectedR = null;
        _selectedC = null;
        _validTargets = [];
      });
    }
  }

  Future<void> _checkGameStateAndTriggerAi() async {
    final blackMoves = XiangqiGame.generateLegalMoves(_game.board, PieceSide.black);
    if (blackMoves.isEmpty) {
      setState(() => _statusText = 'Chiếu bí! Bạn đã thắng máy ($_difficultyName)!');
      _showEndDialog('Chúc mừng!', 'Bạn đã đánh bại máy ở cấp độ $_difficultyName!');
      return;
    }

    final blackInCheck = XiangqiGame.isInCheck(_game.board, PieceSide.black);
    setState(() {
      _aiThinking = true;
      _statusText = blackInCheck ? 'Chiếu tướng! Máy đang đỡ...' : 'Máy ($_difficultyName) đang suy nghĩ...';
    });

    final boardCopy = XiangqiGame.cloneBoard(_game.board);
    final aiMove = await compute(XiangqiGame.findBestMove, {
      'board': boardCopy,
      'difficulty': _difficulty,
    });

    if (!mounted) return;
    if (aiMove != null) {
      _game.makeMove(aiMove);
    }

    final redMoves = XiangqiGame.generateLegalMoves(_game.board, PieceSide.red);
    final redInCheck = XiangqiGame.isInCheck(_game.board, PieceSide.red);

    setState(() {
      _aiThinking = false;
      if (redMoves.isEmpty) {
        _statusText = 'Bạn đã bị chiếu bí!';
        _showEndDialog('Thua cuộc', 'Máy ($_difficultyName) đã chiếu bí bạn. Thử lại nhé!');
      } else if (redInCheck) {
        _statusText = 'Cảnh báo: Tướng của bạn đang bị chiếu!';
      } else {
        _statusText = 'Lượt của bạn (Quân Đỏ)';
      }
    });
  }

  void _undo() {
    if (_aiThinking || _game.history.length < 2) return;
    setState(() {
      _game.undoMove();
      _game.undoMove();
      _selectedR = null;
      _selectedC = null;
      _validTargets = [];
      _statusText = 'Đã đi lại. Lượt của bạn (Quân Đỏ)';
    });
  }

  void _newGame([Difficulty? newDiff]) {
    if (_aiThinking) return;
    setState(() {
      if (newDiff != null) _difficulty = newDiff;
      _game.reset();
      _selectedR = null;
      _selectedC = null;
      _validTargets = [];
      _statusText = 'Ván mới ($_difficultyName) - Lượt của bạn';
    });
  }

  void _showEndDialog(String title, String msg) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(msg),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _newGame();
            },
            child: const Text('Chơi ván mới'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lastMove = _game.history.isNotEmpty ? _game.history.last : null;

    return Scaffold(
      backgroundColor: const Color(0xFFF3E5AB),
      appBar: AppBar(
        backgroundColor: Colors.brown.shade800,
        foregroundColor: Colors.white,
        title: const Text('Cờ Tướng Offline'),
        actions: [
          PopupMenuButton<Difficulty>(
            initialValue: _difficulty,
            onSelected: (d) => _newGame(d),
            itemBuilder: (ctx) => const [
              PopupMenuItem(value: Difficulty.normal, child: Text('Cấp độ: Bình thường')),
              PopupMenuItem(value: Difficulty.hard, child: Text('Cấp độ: Khó')),
              PopupMenuItem(value: Difficulty.veryHard, child: Text('Cấp độ: Rất khó')),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  const Icon(Icons.tune, size: 20),
                  const SizedBox(width: 4),
                  Text(_difficultyName, style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          )
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
              color: Colors.brown.shade100,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_aiThinking) ...[
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Flexible(
                    child: Text(
                      _statusText,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _statusText.contains('chiếu') ? Colors.red.shade800 : Colors.brown.shade900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: AspectRatio(
                    aspectRatio: 9 / 10,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final cellW = constraints.maxWidth / 9;
                        final cellH = constraints.maxHeight / 10;

                        return GestureDetector(
                          onTapUp: (details) {
                            final c = (details.localPosition.dx / cellW).floor().clamp(0, 8);
                            final r = (details.localPosition.dy / cellH).floor().clamp(0, 9);
                            _onTapCell(r, c);
                          },
                          child: Stack(
                            children: [
                              CustomPaint(
                                size: Size(constraints.maxWidth, constraints.maxHeight),
                                painter: _BoardGridPainter(),
                              ),
                              if (lastMove != null) ...[
                                _buildHighlightBox(lastMove.fromR, lastMove.fromC, cellW, cellH, Colors.blue.withOpacity(0.25)),
                                _buildHighlightBox(lastMove.toR, lastMove.toC, cellW, cellH, Colors.blue.withOpacity(0.35)),
                              ],
                              for (int r = 0; r < 10; r++)
                                for (int c = 0; c < 9; c++)
                                  if (_game.board[r][c] != null)
                                    Positioned(
                                      left: c * cellW,
                                      top: r * cellH,
                                      width: cellW,
                                      height: cellH,
                                      child: _buildPieceWidget(
                                        _game.board[r][c]!,
                                        isSelected: _selectedR == r && _selectedC == c,
                                      ),
                                    ),
                              for (final m in _validTargets)
                                Positioned(
                                  left: m.toC * cellW,
                                  top: m.toR * cellH,
                                  width: cellW,
                                  height: cellH,
                                  child: Center(
                                    child: Container(
                                      width: m.captured != null ? cellW * 0.85 : cellW * 0.32,
                                      height: m.captured != null ? cellH * 0.85 : cellH * 0.32,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: m.captured != null
                                            ? Colors.red.withOpacity(0.35)
                                            : Colors.green.shade700.withOpacity(0.75),
                                        border: m.captured != null
                                            ? Border.all(color: Colors.red, width: 2.5)
                                            : null,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.brown.shade700,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => _newGame(),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Ván mới'),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange.shade800,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: (!_aiThinking && _game.history.length >= 2) ? _undo : null,
                    icon: const Icon(Icons.undo),
                    label: const Text('Đi lại'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHighlightBox(int r, int c, double w, double h, Color color) {
    return Positioned(
      left: c * w + 2,
      top: r * h + 2,
      width: w - 4,
      height: h - 4,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: color, width: 2.5),
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  Widget _buildPieceWidget(Piece p, {required bool isSelected}) {
    final isRed = p.side == PieceSide.red;
    return Center(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        width: isSelected ? 40 : 36,
        height: isSelected ? 40 : 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFFFFF8DC),
          border: Border.all(
            color: isSelected ? Colors.blue.shade700 : (isRed ? Colors.red.shade800 : Colors.black87),
            width: isSelected ? 3 : 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.35),
              blurRadius: 3,
              offset: const Offset(1, 2),
            ),
          ],
        ),
        child: Center(
          child: Text(
            p.label,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: isRed ? Colors.red.shade800 : Colors.black87,
              height: 1.1,
            ),
          ),
        ),
      ),
    );
  }
}

class _BoardGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cellW = size.width / 9;
    final cellH = size.height / 10;

    final bgPaint = Paint()..color = const Color(0xFFE6C280);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(8)),
      bgPaint,
    );

    final linePaint = Paint()
      ..color = Colors.brown.shade900
      ..strokeWidth = 1.4;

    double x(int c) => (c + 0.5) * cellW;
    double y(int r) => (r + 0.5) * cellH;

    for (int r = 0; r < 10; r++) {
      canvas.drawLine(Offset(x(0), y(r)), Offset(x(8), y(r)), linePaint);
    }

    canvas.drawLine(Offset(x(0), y(0)), Offset(x(0), y(9)), linePaint);
    canvas.drawLine(Offset(x(8), y(0)), Offset(x(8), y(9)), linePaint);
    for (int c = 1; c < 8; c++) {
      canvas.drawLine(Offset(x(c), y(0)), Offset(x(c), y(4)), linePaint);
      canvas.drawLine(Offset(x(c), y(5)), Offset(x(c), y(9)), linePaint);
    }

    canvas.drawLine(Offset(x(3), y(0)), Offset(x(5), y(2)), linePaint);
    canvas.drawLine(Offset(x(5), y(0)), Offset(x(3), y(2)), linePaint);
    canvas.drawLine(Offset(x(3), y(7)), Offset(x(5), y(9)), linePaint);
    canvas.drawLine(Offset(x(5), y(7)), Offset(x(3), y(9)), linePaint);

    final borderPaint = Paint()
      ..color = Colors.brown.shade900
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke;
    canvas.drawRect(
      Rect.fromLTRB(x(0) - 4, y(0) - 4, x(8) + 4, y(9) + 4),
      borderPaint,
    );

    final textStyle = TextStyle(
      color: Colors.brown.shade900,
      fontSize: cellH * 0.45,
      fontWeight: FontWeight.bold,
    );
    _drawText(canvas, '楚 河', Offset(x(2), (y(4) + y(5)) / 2), textStyle);
    _drawText(canvas, '漢 界', Offset(x(6), (y(4) + y(5)) / 2), textStyle);
  }

  void _drawText(Canvas canvas, String text, Offset center, TextStyle style) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
