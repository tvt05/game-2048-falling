import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../game/game_constants.dart';
import '../game/game_engine.dart';
import '../game/game_models.dart';
import 'board_painter.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  static const _bestScoreKey = 'falling_2048_best_score';

  late final GameEngine _engine;
  late final AnimationController _popController;
  final FocusNode _focusNode = FocusNode();

  Timer? _gravityTimer;
  Timer? _bannerTimer;
  String? _milestoneBanner;
  double _dragAccumX = 0.0;
  double _dragAccumY = 0.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _engine = GameEngine();
    _popController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    )..addListener(() {
        if (mounted) setState(() {});
      });

    _loadBestScore();
    _restartGravityTimer();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _gravityTimer?.cancel();
    _bannerTimer?.cancel();
    _popController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      if (_engine.phase == GamePhase.falling) {
        setState(() => _engine.togglePause());
      }
    }
  }

  Future<void> _loadBestScore() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getInt(_bestScoreKey) ?? 0;
    if (mounted && saved > _engine.bestScore) {
      setState(() => _engine.bestScore = saved);
    }
  }

  Future<void> _saveBestScore() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_bestScoreKey, _engine.bestScore);
  }

  void _restartGravityTimer() {
    _gravityTimer?.cancel();
    final intervalMs = gravityIntervalMsForLevel(_engine.level);
    _gravityTimer = Timer.periodic(
      Duration(milliseconds: intervalMs),
      (_) => _onGravityTick(),
    );
  }

  void _onGravityTick() {
    if (_engine.phase != GamePhase.falling ||
        _engine.powerUpMode != PowerUpMode.none) {
      return;
    }
    final prevLevel = _engine.level;
    final landed = _engine.tickGravity();
    if (landed) {
      _afterResolution(prevLevel);
    } else {
      setState(() {});
    }
  }

  void _afterResolution(int prevLevel) {
    _saveBestScore();
    if (_engine.lastMergedCells.isNotEmpty || _engine.lastPopups.isNotEmpty) {
      _popController.forward(from: 0.0);
    }
    if (_engine.lastEliminatedValue != null) {
      _showMilestoneBanner(
        'Đạt mốc mới! Đã xóa toàn bộ khối ${_engine.lastEliminatedValue}',
      );
    }
    if (_engine.level != prevLevel) {
      _restartGravityTimer();
    }
    setState(() {});
  }

  void _showMilestoneBanner(String message) {
    _bannerTimer?.cancel();
    setState(() => _milestoneBanner = message);
    _bannerTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _milestoneBanner = null);
    });
  }

  void _handleHardDrop() {
    final prevLevel = _engine.level;
    _engine.hardDrop();
    _afterResolution(prevLevel);
  }

  void _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent) return;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowLeft || key == LogicalKeyboardKey.keyA) {
      setState(() => _engine.moveHorizontal(-1));
    } else if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.keyD) {
      setState(() => _engine.moveHorizontal(1));
    } else if (key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.keyS) {
      _onGravityTick();
    } else if (key == LogicalKeyboardKey.space) {
      _handleHardDrop();
    } else if (key == LogicalKeyboardKey.keyP) {
      setState(() => _engine.togglePause());
    }
  }

  void _handleBoardTap(TapUpDetails details, BoxConstraints constraints) {
    final boardW = constraints.maxWidth;
    final boardH = constraints.maxHeight;
    const padding = 10.0;
    const gap = 8.0;
    final cellW = (boardW - padding * 2 - gap * (kGridCols - 1)) / kGridCols;
    final cellH = (boardH - padding * 2 - gap * (kGridRows - 1)) / kGridRows;
    final cellSize = min(cellW, cellH);
    final totalW = cellSize * kGridCols + gap * (kGridCols - 1);
    final totalH = cellSize * kGridRows + gap * (kGridRows - 1);
    final originX = (boardW - totalW) / 2;
    final originY = (boardH - totalH) / 2;

    final dx = details.localPosition.dx - originX;
    final dy = details.localPosition.dy - originY;
    final col = (dx / (cellSize + gap)).floor().clamp(0, kGridCols - 1);
    final row = (dy / (cellSize + gap)).floor().clamp(0, kGridRows - 1);

    if (_engine.powerUpMode != PowerUpMode.none) {
      final prevLevel = _engine.level;
      if (_engine.handleCellTap(row, col)) {
        _afterResolution(prevLevel);
      } else {
        setState(() {});
      }
      return;
    }

    if (_engine.phase == GamePhase.falling) {
      _engine.moveToColumn(col);
      _handleHardDrop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final shakeOffset = (_engine.lastMaxCombo >= 3 ||
            (_engine.lastEliminatedValue != null)) &&
        _popController.isAnimating
        ? sin(_popController.value * pi * 6) * 3.5 * (1 - _popController.value)
        : 0.0;

    return KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Scaffold(
        backgroundColor: kPageBackground,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Column(
              children: [
                _buildHeader(),
                const SizedBox(height: 8),
                if (_milestoneBanner != null)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDC22E),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _milestoneBanner!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: kLightTextColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                else if (_engine.powerUpMode != PowerUpMode.none)
                  _buildPowerUpHintBanner(),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return Stack(
                        children: [
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTapUp: (d) => _handleBoardTap(d, constraints),
                            onPanStart: (_) {
                              _dragAccumX = 0;
                              _dragAccumY = 0;
                            },
                            onPanUpdate: (details) {
                              if (_engine.powerUpMode != PowerUpMode.none) {
                                return;
                              }
                              _dragAccumX += details.delta.dx;
                              _dragAccumY += details.delta.dy;

                              const stepThreshold = 28.0;
                              if (_dragAccumX.abs() >= stepThreshold) {
                                final dir = _dragAccumX > 0 ? 1 : -1;
                                _dragAccumX = 0;
                                setState(() => _engine.moveHorizontal(dir));
                              }
                              if (_dragAccumY >= stepThreshold) {
                                _dragAccumY = 0;
                                _onGravityTick();
                              }
                            },
                            onVerticalDragEnd: (details) {
                              if (_engine.powerUpMode != PowerUpMode.none) {
                                return;
                              }
                              if ((details.primaryVelocity ?? 0) > 650) {
                                _handleHardDrop();
                              }
                            },
                            child: CustomPaint(
                              size: Size(
                                constraints.maxWidth,
                                constraints.maxHeight,
                              ),
                              painter: BoardPainter(
                                engine: _engine,
                                popProgress: _popController.isAnimating
                                    ? _popController.value
                                    : 1.0,
                                shakeOffset: shakeOffset,
                              ),
                            ),
                          ),
                          if (_engine.phase == GamePhase.paused ||
                              _engine.phase == GamePhase.won ||
                              _engine.phase == GamePhase.gameOver)
                            _buildStatusOverlay(),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
                _buildPowerUpBar(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final nextStyle = tileStyleForValue(_engine.nextValue);
    return Row(
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '2048 DROP',
              style: TextStyle(
                color: kDarkTextColor,
                fontSize: 24,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
              ),
            ),
            Text(
              'Xếp hình & Gộp số',
              style: TextStyle(
                color: Color(0xFF8F7A66),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const Spacer(),
        _statBox('SCORE', '${_engine.score}'),
        const SizedBox(width: 6),
        _statBox('BEST', '${_engine.bestScore}'),
        const SizedBox(width: 6),
        _statBox('LV', '${_engine.level}'),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: () => setState(() => _engine.holdOrSwapNext()),
          child: Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: kBoardBackground,
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.all(4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'NEXT',
                  style: TextStyle(
                    color: Color(0xFFEEE4DA),
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: nextStyle.background,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${_engine.nextValue}',
                      style: TextStyle(
                        color: nextStyle.text,
                        fontSize: 15 * nextStyle.fontScale,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _statBox(String label, String value) {
    return Container(
      constraints: const BoxConstraints(minWidth: 56),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: kBoardBackground,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFFEEE4DA),
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPowerUpHintBanner() {
    final text = _engine.powerUpMode == PowerUpMode.hammer
        ? 'Chế độ BÚA: Chạm vào 1 khối trên bàn cờ để xóa'
        : _engine.powerUpMode == PowerUpMode.swapFirst
            ? 'Chế độ ĐỔI CHỖ: Chọn khối thứ 1'
            : 'Chế độ ĐỔI CHỖ: Chọn khối thứ 2';
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF8F7A66),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          TextButton(
            onPressed: () => setState(() => _engine.cancelPowerUp()),
            child: const Text(
              'Hủy',
              style: TextStyle(color: Color(0xFFEDC22E)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPowerUpBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _actionButton(
          icon: Icons.undo_rounded,
          label: 'Undo',
          badge: '${_engine.undoCount}',
          enabled: _engine.canUndo,
          onTap: () => setState(() => _engine.undo()),
        ),
        _actionButton(
          icon: Icons.swap_horiz_rounded,
          label: 'Swap',
          badge: '${_engine.swapCount}',
          active: _engine.powerUpMode == PowerUpMode.swapFirst ||
              _engine.powerUpMode == PowerUpMode.swapSecond,
          enabled: _engine.swapCount > 0,
          onTap: () => setState(() => _engine.activateSwapMode()),
        ),
        _actionButton(
          icon: Icons.gavel_rounded,
          label: 'Hammer',
          badge: '${_engine.hammerCount}',
          active: _engine.powerUpMode == PowerUpMode.hammer,
          enabled: _engine.hammerCount > 0,
          onTap: () => setState(() => _engine.activateHammerMode()),
        ),
        _actionButton(
          icon: Icons.vertical_align_bottom_rounded,
          label: 'Drop',
          onTap: _handleHardDrop,
        ),
        _actionButton(
          icon: _engine.phase == GamePhase.paused
              ? Icons.play_arrow_rounded
              : Icons.pause_rounded,
          label: _engine.phase == GamePhase.paused ? 'Play' : 'Pause',
          onTap: () => setState(() => _engine.togglePause()),
        ),
      ],
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    String? badge,
    bool active = false,
    bool enabled = true,
    required VoidCallback onTap,
  }) {
    final bg = active
        ? const Color(0xFFF65E3B)
        : (enabled ? const Color(0xFF8F7A66) : const Color(0xFFCDC1B4));
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        constraints: const BoxConstraints(minWidth: 58, minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: Colors.white, size: 18),
                if (badge != null) ...[
                  const SizedBox(width: 3),
                  Text(
                    badge,
                    style: const TextStyle(
                      color: Color(0xFFEEE4DA),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusOverlay() {
    final isWon = _engine.phase == GamePhase.won;
    final isPaused = _engine.phase == GamePhase.paused;
    final title = isWon
        ? 'CHÚC MỪNG 2048!'
        : (isPaused ? 'TẠM DỪNG' : 'GAME OVER');

    return Container(
      decoration: BoxDecoration(
        color: kPageBackground.withValues(alpha: 0.84),
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: kDarkTextColor,
              fontSize: 28,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            children: [
              if (isPaused)
                ElevatedButton(
                  onPressed: () => setState(() => _engine.togglePause()),
                  child: const Text('Tiếp tục'),
                ),
              if (isWon)
                ElevatedButton(
                  onPressed: () => setState(() => _engine.continueAfterWin()),
                  child: const Text('Chơi tiếp'),
                ),
              if (_engine.phase == GamePhase.gameOver && _engine.canUndo)
                ElevatedButton(
                  onPressed: () => setState(() => _engine.undo()),
                  child: const Text('Undo'),
                ),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _engine.newGame();
                    _restartGravityTimer();
                  });
                },
                child: const Text('Ván mới'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
