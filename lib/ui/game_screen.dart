import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/game_constants.dart';
import '../game/game_engine.dart';
import '../game/game_models.dart';
import '../services/audio_service.dart';
import '../services/high_score_service.dart';
import '../services/settings_service.dart';
import 'board_painter.dart';
import 'high_score_dialog.dart';
import 'power_up_icons.dart';
import 'settings_dialog.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  final HighScoreService _highScoreService = HighScoreService();
  final SettingsService _settingsService = SettingsService();
  final AudioService _audioService = AudioService();

  late final GameEngine _engine;
  late final AnimationController _popController;
  late final AnimationController _moveController;
  final FocusNode _focusNode = FocusNode();

  Timer? _gravityTimer;
  Timer? _bannerTimer;
  String? _milestoneBanner;
  bool _bannerIsEncouragement = false;
  bool _encouragedThisDanger = false;
  bool _isDropping = false;
  double _dragAccumX = 0.0;
  double _dragAccumY = 0.0;
  int _activeGravityMs = kBaseGravityIntervalMs;

  double _startRow = 0.0;
  double _startCol = (kGridCols ~/ 2).toDouble();
  double _targetRow = 0.0;
  double _targetCol = (kGridCols ~/ 2).toDouble();
  double _visualRow = 0.0;
  double _visualCol = (kGridCols ~/ 2).toDouble();

  static const List<String> _encouragementMessages = <String>[
    'Chỉ còn 1 ô trống! Cố lên, bạn sắp làm được rồi!',
    'Đừng bỏ cuộc! Chỉ 1 nước đi nữa thôi!',
    'Cố lên nào! Cơ hội lật kèo ngay đây!',
  ];

  GameSettings _settings = const GameSettings();
  List<HighScoreEntry> _highScores = const <HighScoreEntry>[];
  int _bestTile = 2;
  int _initialBestBeforeRun = 0;
  bool _isNewBestThisRun = false;
  late String _currentRunId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _engine = GameEngine();
    _currentRunId = DateTime.now().millisecondsSinceEpoch.toString();
    _popController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 960),
    )..addListener(() {
        if (mounted) setState(() {});
      });
    _moveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )..addListener(() {
        final curve = _isDropping ? Curves.easeInQuad : Curves.easeOutCubic;
        final t = curve.transform(_moveController.value);
        _visualRow = _startRow + (_targetRow - _startRow) * t;
        _visualCol = _startCol + (_targetCol - _startCol) * t;
        if (mounted) setState(() {});
      });
    _syncVisualToActiveTile();

    _loadPersistedState();
    _restartGravityTimer();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _gravityTimer?.cancel();
    _bannerTimer?.cancel();
    _popController.dispose();
    _moveController.dispose();
    _focusNode.dispose();
    _audioService.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _audioService.pauseBgm();
      if (_engine.phase == GamePhase.falling) {
        setState(() => _engine.togglePause());
      }
    } else if (state == AppLifecycleState.resumed) {
      _audioService.resumeBgm();
    }
  }

  Future<void> _loadPersistedState() async {
    final bestScore = await _highScoreService.loadBestScore();
    final bestTile = await _highScoreService.loadBestTile();
    final highScores = await _highScoreService.loadHighScores();
    final settings = await _settingsService.load();

    if (!mounted) return;
    setState(() {
      if (bestScore > _engine.bestScore) {
        _engine.bestScore = bestScore;
      }
      _initialBestBeforeRun = _engine.bestScore;
      _bestTile = bestTile;
      _highScores = highScores;
      _settings = settings;
    });

    _audioService.updateSettings(
      bgmEnabled: settings.bgmEnabled,
      sfxEnabled: settings.sfxEnabled,
    );
    if (settings.bgmEnabled) {
      _audioService.startBgm();
    }
    if (_desiredGravityIntervalMs != _activeGravityMs) {
      _restartGravityTimer();
    }
  }

  Future<void> _recordCurrentRun() async {
    if (_engine.score <= 0) return;
    final updated = await _highScoreService.recordScore(
      runId: _currentRunId,
      score: _engine.score,
      highestTile: _engine.highestTile,
      level: _engine.level,
    );
    final bestTile = await _highScoreService.loadBestTile();
    if (!mounted) return;
    setState(() {
      _highScores = updated;
      _bestTile = bestTile;
    });
  }

  int get _desiredGravityIntervalMs {
    if (_settings.hardModeEnabled) {
      return _engine.gravityIntervalMs(hardMode: true);
    }
    return _settings.speedScalingEnabled
        ? _engine.currentGravityIntervalMs
        : kBaseGravityIntervalMs;
  }

  void _syncVisualToActiveTile() {
    final active = _engine.activeTile;
    if (active == null) return;
    _startRow = active.row.toDouble();
    _startCol = active.col.toDouble();
    _targetRow = _startRow;
    _targetCol = _startCol;
    _visualRow = _startRow;
    _visualCol = _startCol;
    _moveController.value = 1.0;
  }

  void _animateToActiveTile({
    Duration duration = const Duration(milliseconds: 220),
  }) {
    final active = _engine.activeTile;
    if (active == null) return;
    _startRow = _visualRow;
    _startCol = _visualCol;
    _targetRow = active.row.toDouble();
    _targetCol = active.col.toDouble();
    _moveController.duration = duration;
    _moveController.forward(from: 0.0);
  }

  void _restartGravityTimer() {
    _gravityTimer?.cancel();
    _activeGravityMs = _desiredGravityIntervalMs;
    _gravityTimer = Timer.periodic(
      Duration(milliseconds: _activeGravityMs),
      (_) => _onGravityTick(),
    );
  }

  void _onGravityTick() {
    if (_isDropping ||
        _engine.phase != GamePhase.falling ||
        _engine.powerUpMode != PowerUpMode.none) {
      return;
    }
    final landed = _engine.tickGravity();
    if (landed) {
      _afterResolution();
      _syncVisualToActiveTile();
    } else {
      _animateToActiveTile(duration: const Duration(milliseconds: 250));
    }
  }

  bool get _hasBigMergeEffect {
    final hasBigTile = _engine.lastMergeBursts.any((b) => b.toValue >= 128);
    return _engine.lastMaxCombo >= 2 ||
        _engine.lastEliminatedValue != null ||
        hasBigTile;
  }

  void _afterResolution({bool fromPowerUp = false}) {
    if (_engine.score > _initialBestBeforeRun && _engine.score > 0) {
      _isNewBestThisRun = true;
    }
    _highScoreService.saveBestScore(_engine.bestScore);

    final isBigMerge = _hasBigMergeEffect;
    if (_engine.phase == GamePhase.gameOver) {
      _audioService.playGameOver();
    } else if (isBigMerge) {
      _audioService.playBigMerge();
    } else if (_engine.lastMergedCells.isNotEmpty) {
      _audioService.playMerge();
    } else if (!fromPowerUp) {
      _audioService.playDrop();
    }

    if (_settings.vibrationEnabled && isBigMerge) {
      HapticFeedback.heavyImpact();
      if (_engine.lastEliminatedValue != null ||
          _engine.lastMergeBursts.any((b) => b.toValue >= 512)) {
        HapticFeedback.vibrate();
      }
    }

    if (_engine.lastMergedCells.isNotEmpty ||
        _engine.lastPopups.isNotEmpty ||
        _engine.lastEliminatedCells.isNotEmpty) {
      _popController.forward(from: 0.0);
    }
    if (_engine.lastEliminatedValue != null) {
      final milestone = _engine.lastEliminatedMilestone;
      final removed = _engine.lastEliminatedValue;
      _showBanner(
        milestone != null
            ? 'Đạt mốc $milestone! Đã xóa toàn bộ khối $removed (giá trị thấp nhất)'
            : 'Đã xóa toàn bộ khối $removed (giá trị thấp nhất)',
      );
    } else {
      final emptyCount = _engine.emptyCellCount;
      if (emptyCount == 1 && _engine.phase == GamePhase.falling) {
        if (!_encouragedThisDanger) {
          _encouragedThisDanger = true;
          final msg = _encouragementMessages[
              Random().nextInt(_encouragementMessages.length)];
          _showBanner(msg, isEncouragement: true);
        }
      } else if (emptyCount > 1) {
        _encouragedThisDanger = false;
      }
    }
    if (_desiredGravityIntervalMs != _activeGravityMs) {
      _restartGravityTimer();
    }
    if (_engine.phase == GamePhase.gameOver || _engine.phase == GamePhase.won) {
      _recordCurrentRun();
    }
    setState(() {});
  }

  void _showBanner(String message, {bool isEncouragement = false}) {
    _bannerTimer?.cancel();
    setState(() {
      _milestoneBanner = message;
      _bannerIsEncouragement = isEncouragement;
    });
    _bannerTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _milestoneBanner = null);
    });
  }

  Future<void> _handleHardDrop() async {
    if (_isDropping ||
        _engine.phase != GamePhase.falling ||
        _engine.powerUpMode != PowerUpMode.none ||
        _engine.activeTile == null) {
      return;
    }
    final gRow = _engine.ghostRow().toDouble();
    final active = _engine.activeTile!;
    if (gRow > _visualRow) {
      _isDropping = true;
      _startRow = _visualRow;
      _startCol = _visualCol;
      _targetRow = gRow;
      _targetCol = active.col.toDouble();
      _moveController.duration = const Duration(milliseconds: 210);
      await _moveController.forward(from: 0.0);
      if (!mounted) return;
      _isDropping = false;
    }
    _engine.hardDrop();
    _afterResolution();
    _syncVisualToActiveTile();
  }

  Future<void> _startNewGame() async {
    if (_engine.score > 0) {
      await _recordCurrentRun();
    }
    if (!mounted) return;
    setState(() {
      _currentRunId = DateTime.now().millisecondsSinceEpoch.toString();
      _initialBestBeforeRun = _engine.bestScore;
      _isNewBestThisRun = false;
      _encouragedThisDanger = false;
      _milestoneBanner = null;
      _isDropping = false;
      _engine.newGame();
      _syncVisualToActiveTile();
      _restartGravityTimer();
    });
  }

  Future<void> _openHighScoresDialog() async {
    final wasFalling = _engine.phase == GamePhase.falling;
    if (wasFalling) {
      setState(() => _engine.togglePause());
    }
    if (_engine.score > 0) {
      await _recordCurrentRun();
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => HighScoreDialog(
        bestScore: _engine.bestScore,
        bestTile: _bestTile,
        entries: _highScores,
        onClear: () async {
          await _highScoreService.clearHighScores();
          if (!mounted) return;
          setState(() {
            _highScores = const <HighScoreEntry>[];
            _engine.bestScore = 0;
            _initialBestBeforeRun = 0;
            _bestTile = 2;
            _isNewBestThisRun = false;
          });
        },
      ),
    );
    if (wasFalling && mounted && _engine.phase == GamePhase.paused) {
      setState(() => _engine.togglePause());
    }
  }

  Future<void> _openSettingsDialog() async {
    final wasFalling = _engine.phase == GamePhase.falling;
    if (wasFalling) {
      setState(() => _engine.togglePause());
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => SettingsDialog(
        initialSettings: _settings,
        onSettingsChanged: (next) {
          setState(() => _settings = next);
          _settingsService.save(next);
          _audioService.updateSettings(
            bgmEnabled: next.bgmEnabled,
            sfxEnabled: next.sfxEnabled,
          );
          if (_desiredGravityIntervalMs != _activeGravityMs) {
            _restartGravityTimer();
          }
        },
        onNewGame: _startNewGame,
      ),
    );
    if (wasFalling && mounted && _engine.phase == GamePhase.paused) {
      setState(() => _engine.togglePause());
    }
  }

  void _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent || _isDropping) return;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowLeft || key == LogicalKeyboardKey.keyA) {
      if (_engine.moveHorizontal(-1)) {
        _animateToActiveTile(duration: const Duration(milliseconds: 140));
      }
    } else if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.keyD) {
      if (_engine.moveHorizontal(1)) {
        _animateToActiveTile(duration: const Duration(milliseconds: 140));
      }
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
    if (_isDropping) return;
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
      if (_engine.handleCellTap(row, col)) {
        _audioService.playPowerUp();
        _afterResolution(fromPowerUp: true);
      } else {
        setState(() {});
      }
      return;
    }

    if (_engine.phase == GamePhase.falling) {
      _engine.moveToColumn(col);
      _visualCol = _engine.activeTile?.col.toDouble() ?? _visualCol;
      _handleHardDrop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final shakeOffset =
        _settings.vibrationEnabled && _hasBigMergeEffect && _popController.isAnimating
            ? sin(_popController.value * pi * 6) *
                3.5 *
                (1 - _popController.value)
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
                if (_engine.powerUpMode != PowerUpMode.none)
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
                              if (_isDropping ||
                                  _engine.powerUpMode != PowerUpMode.none) {
                                return;
                              }
                              _dragAccumX += details.delta.dx;
                              _dragAccumY += details.delta.dy;

                              const stepThreshold = 28.0;
                              if (_dragAccumX.abs() >= stepThreshold) {
                                final dir = _dragAccumX > 0 ? 1 : -1;
                                _dragAccumX = 0;
                                if (_engine.moveHorizontal(dir)) {
                                  _animateToActiveTile(
                                    duration: const Duration(milliseconds: 140),
                                  );
                                }
                              }
                              if (_dragAccumY >= stepThreshold) {
                                _dragAccumY = 0;
                                _onGravityTick();
                              }
                            },
                            onVerticalDragEnd: (details) {
                              if (_isDropping ||
                                  _engine.powerUpMode != PowerUpMode.none) {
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
                                activeDisplayRow: _visualRow,
                                activeDisplayCol: _visualCol,
                              ),
                            ),
                          ),
                          if (_milestoneBanner != null)
                            Positioned(
                              top: 10,
                              left: 12,
                              right: 12,
                              child: IgnorePointer(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _bannerIsEncouragement
                                        ? const Color(0xFF00A896)
                                        : const Color(0xFFFFD54F),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: _bannerIsEncouragement
                                          ? const Color(0xFF028090)
                                          : const Color(0xFF8F7A66),
                                      width: 2,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x44000000),
                                        blurRadius: 10,
                                        offset: Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        _bannerIsEncouragement
                                            ? Icons.local_fire_department_rounded
                                            : Icons.auto_awesome_rounded,
                                        color: _bannerIsEncouragement
                                            ? Colors.white
                                            : const Color(0xFF5D4037),
                                        size: 20,
                                      ),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: Text(
                                          _milestoneBanner!,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: _bannerIsEncouragement
                                                ? Colors.white
                                                : const Color(0xFF3C3A32),
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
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
    return Column(
      children: [
        Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      '2048 DROP',
                      style: TextStyle(
                        color: kDarkTextColor,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                    ),
                    if (_settings.hardModeEnabled) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE63946),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'HARD',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const Text(
                  'Xếp hình & Gộp số',
                  style: TextStyle(
                    color: Color(0xFF8F7A66),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const Spacer(),
            _headerIconButton(
              icon: Icons.emoji_events_rounded,
              color: const Color(0xFFEDC22E),
              tooltip: 'Bảng xếp hạng',
              onTap: _openHighScoresDialog,
            ),
            const SizedBox(width: 8),
            _headerIconButton(
              icon: Icons.settings_rounded,
              color: const Color(0xFF8F7A66),
              tooltip: 'Cài đặt',
              onTap: _openSettingsDialog,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: _statBox('SCORE', '${_engine.score}')),
            const SizedBox(width: 6),
            Expanded(
              child: GestureDetector(
                onTap: _openHighScoresDialog,
                child: _statBox(
                  'BEST',
                  '${_engine.bestScore}',
                  highlight: _isNewBestThisRun,
                ),
              ),
            ),
            const SizedBox(width: 6),
            _statBox('LV', '${_engine.level}', minWidth: 50),
            const SizedBox(width: 6),
            GestureDetector(
              onTap: () {
                if (_engine.holdOrSwapNext()) {
                  _audioService.playPowerUp();
                  setState(() {});
                }
              },
              child: Container(
                width: 58,
                height: 48,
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
                          formatTileValue(_engine.nextValue),
                          style: TextStyle(
                            color: nextStyle.text,
                            fontSize: 14 * nextStyle.fontScale,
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
        ),
      ],
    );
  }

  Widget _headerIconButton({
    required IconData icon,
    required Color color,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(10),
        elevation: 1,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(icon, color: Colors.white, size: 21),
          ),
        ),
      ),
    );
  }

  Widget _statBox(
    String label,
    String value, {
    double minWidth = 64,
    bool highlight = false,
  }) {
    return Container(
      constraints: BoxConstraints(minWidth: minWidth),
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: highlight ? const Color(0xFFD9A726) : kBoardBackground,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFFEEE4DA),
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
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
      children: [
        Expanded(
          child: _actionButton(
            iconType: PowerUpIconType.undo,
            label: 'Undo',
            badge: '${_engine.undoCount}',
            baseColor: const Color(0xFF8F7A66),
            accentColor: const Color(0xFFEDC22E),
            enabled: _engine.canUndo,
            onTap: () {
              if (_engine.undo()) {
                _audioService.playPowerUp();
                _syncVisualToActiveTile();
                setState(() {});
              }
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _actionButton(
            iconType: PowerUpIconType.swap,
            label: 'Swap',
            badge: '${_engine.swapCount}',
            baseColor: const Color(0xFF5C9EAD),
            accentColor: const Color(0xFFFFE082),
            active: _engine.powerUpMode == PowerUpMode.swapFirst ||
                _engine.powerUpMode == PowerUpMode.swapSecond,
            enabled: _engine.swapCount > 0,
            onTap: () {
              _audioService.playPowerUp();
              setState(() => _engine.activateSwapMode());
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _actionButton(
            iconType: PowerUpIconType.hammer,
            label: 'Hammer',
            badge: '${_engine.hammerCount}',
            baseColor: const Color(0xFFE07A5F),
            accentColor: const Color(0xFFFFE082),
            active: _engine.powerUpMode == PowerUpMode.hammer,
            enabled: _engine.hammerCount > 0,
            onTap: () {
              _audioService.playPowerUp();
              setState(() => _engine.activateHammerMode());
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _actionButton(
            iconType: PowerUpIconType.drop,
            label: 'Drop',
            baseColor: const Color(0xFF776E65),
            accentColor: const Color(0xFFEDC22E),
            onTap: _handleHardDrop,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _actionButton(
            iconType: _engine.phase == GamePhase.paused
                ? PowerUpIconType.play
                : PowerUpIconType.pause,
            label: _engine.phase == GamePhase.paused ? 'Play' : 'Pause',
            baseColor: const Color(0xFF8F7A66),
            accentColor: const Color(0xFFEDC22E),
            onTap: () => setState(() => _engine.togglePause()),
          ),
        ),
      ],
    );
  }

  Widget _actionButton({
    required PowerUpIconType iconType,
    required String label,
    required Color baseColor,
    required Color accentColor,
    String? badge,
    bool active = false,
    bool enabled = true,
    required VoidCallback onTap,
  }) {
    final bg = active
        ? const Color(0xFFF65E3B)
        : (enabled ? baseColor : const Color(0xFFCDC1B4));
    final shadowColor = active
        ? const Color(0xFFB73B1F)
        : (enabled
            ? Color.lerp(baseColor, Colors.black, 0.28)!
            : const Color(0xFFB5A99C));

    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            height: 56,
            width: double.infinity,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(13),
              border: active
                  ? Border.all(color: const Color(0xFFFFE082), width: 2)
                  : null,
              boxShadow: [
                BoxShadow(
                  color: shadowColor,
                  offset: const Offset(0, 3.5),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                PowerUpIcon(
                  type: iconType,
                  size: 24,
                  color: enabled
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.65),
                  accentColor: enabled
                      ? accentColor
                      : Colors.white.withValues(alpha: 0.5),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: enabled
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.7),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ),
          if (badge != null)
            Positioned(
              top: -5,
              right: -3,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: enabled
                      ? const Color(0xFF3C3A32)
                      : const Color(0xFF9E9489),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: kPageBackground, width: 1.5),
                ),
                child: Text(
                  badge,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
        ],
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
        color: kPageBackground.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(20),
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
          if (!isPaused) ...[
            const SizedBox(height: 8),
            Text(
              'Điểm: ${_engine.score}  •  Kỷ lục: ${_engine.bestScore}',
              style: const TextStyle(
                color: Color(0xFF8F7A66),
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (_isNewBestThisRun) ...[
              const SizedBox(height: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDC22E),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'KỶ LỤC MỚI!',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ],
          const SizedBox(height: 18),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.center,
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
                  onPressed: () {
                    setState(() {
                      _engine.undo();
                      _syncVisualToActiveTile();
                    });
                  },
                  child: const Text('Undo'),
                ),
              if (isPaused)
                OutlinedButton(
                  onPressed: _openSettingsDialog,
                  child: const Text('Cài đặt'),
                ),
              ElevatedButton(
                onPressed: _startNewGame,
                child: const Text('Ván mới'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
