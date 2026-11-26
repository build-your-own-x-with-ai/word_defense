import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../audio.dart';
import '../game/engine.dart';
import '../game/views.dart';
import '../models.dart';
import '../nav.dart';
import '../progress.dart';
import '../ui.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.edition,
    required this.level,
    required this.singleUnit,
  });

  final Edition edition;
  final Level level;
  final bool singleUnit;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final GameEngine engine;
  late final Ticker _ticker;
  final _fieldKey = GlobalKey();
  final _rootKey = GlobalKey();
  Duration? _last;
  BeltCard? _pick;
  var _dragging = false;
  var _armed = false;
  Offset? _origin;
  Offset? _lastGlobal;
  Offset? _ghostLocal;
  Cell? _hover;
  var _portrait = false;
  var _celebrated = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    engine = GameEngine(
      level: widget.level,
      speedIndex: ProgressStore.instance.speedOf(widget.edition.id),
      onSfx: GameAudio.instance.sfx,
      onWord: GameAudio.instance.sayWord,
      onPhrase: GameAudio.instance.phrase,
    );
    engine.start();
    _ticker = createTicker(_tick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    WidgetsBinding.instance.removeObserver(this);
    unawaited(GameAudio.instance.stopVoice());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) return;
    if (engine.phase == Phase.playing && !engine.paused) {
      _cancelPick();
      setState(() => engine.paused = true);
    }
  }

  void _tick(Duration elapsed) {
    final previous = _last;
    _last = elapsed;
    if (previous == null) return;
    var dt = (elapsed - previous).inMicroseconds / 1e6;
    if (dt < 0) dt = 0;
    if (dt > 0.1) dt = 0.1;
    _syncPortrait();
    engine.heldCard = _pick;
    engine.picking = _pick != null;
    if (!engine.paused && !_portrait) engine.step(dt);
    if (engine.endReady && !_celebrated) {
      _celebrated = true;
      if (engine.phase == Phase.won) {
        GameAudio.instance.sfx('win');
        GameAudio.instance.phrase('win');
        unawaited(
          ProgressStore.instance.setStars(
            widget.edition.id,
            widget.level.book.id,
            widget.level.id,
            engine.stars,
          ),
        );
      } else if (engine.phase == Phase.lost) {
        GameAudio.instance.sfx('lose');
        GameAudio.instance.phrase('lose');
      }
    }
    if (mounted) setState(() {});
  }

  void _syncPortrait() {
    final views = WidgetsBinding.instance.platformDispatcher.views;
    if (views.isEmpty) return;
    final view = views.first;
    final logical = view.physicalSize / view.devicePixelRatio;
    _portrait = logical.height > logical.width && logical.shortestSide < 600;
  }

  void _cancelPick() {
    _pick = null;
    _dragging = false;
    _armed = false;
    _hover = null;
    _origin = null;
    _lastGlobal = null;
    _ghostLocal = null;
  }

  void _togglePause([bool? force]) {
    if (engine.phase != Phase.playing) return;
    final next = force ?? !engine.paused;
    if (next) _cancelPick();
    setState(() => engine.paused = next);
  }

  Cell? _cellFromGlobal(Offset global) {
    final box = _fieldKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return null;
    final local = box.globalToLocal(global);
    return engine.cellAt(local.dx, local.dy);
  }

  void _onCardPanStart(BeltCard card, DragStartDetails details) {
    if (engine.paused || engine.phase != Phase.playing || _portrait) return;
    engine.shovel = false;
    setState(() {
      _pick = card;
      _dragging = false;
      _armed = true;
      _origin = details.globalPosition;
      _lastGlobal = details.globalPosition;
    });
    GameAudio.instance.sayWord(card.word);
    engine.lastSay = engine.t;
    GameAudio.instance.sfx('pick');
  }

  void _onCardPanUpdate(BeltCard card, DragUpdateDetails details) {
    if (_pick != card || _origin == null) return;
    if (!_dragging && (details.globalPosition - _origin!).distance > 10) {
      _dragging = true;
    }
    _lastGlobal = details.globalPosition;
    final root = _rootKey.currentContext?.findRenderObject() as RenderBox?;
    if (root != null) _ghostLocal = root.globalToLocal(details.globalPosition);
    if (_dragging) {
      final cell = _cellFromGlobal(details.globalPosition);
      _hover = cell != null && engine.grid[cell.lane][cell.col] == null
          ? cell
          : null;
    }
    setState(() {});
  }

  void _onCardPanEnd(BeltCard card) {
    if (_pick != card) return;
    var planted = false;
    if (_dragging && _lastGlobal != null) {
      final cell = _cellFromGlobal(_lastGlobal!);
      if (cell != null && engine.grid[cell.lane][cell.col] == null) {
        planted = engine.plantAt(cell.lane, cell.col, card);
      }
    }
    setState(() {
      _dragging = false;
      _hover = null;
      if (planted) {
        _cancelPick();
      } else {
        _armed = true;
      }
    });
  }

  void _onFieldTap(TapDownDetails details) {
    final cell = engine.cellAt(
      details.localPosition.dx,
      details.localPosition.dy,
    );
    if (engine.shovel) {
      if (cell != null) {
        final plant = engine.grid[cell.lane][cell.col];
        if (plant != null) engine.removePlant(plant, byShovel: true);
      }
      setState(() => engine.shovel = false);
      return;
    }
    if (_armed && !_dragging && cell != null && _pick != null) {
      final planted = engine.plantAt(cell.lane, cell.col, _pick!);
      if (planted) _cancelPick();
      setState(() {});
    }
  }

  void _exitToLevel() => Navigator.pop(context);

  void _backToBook() {
    DeskIntent.instance.openBook(widget.edition.id, widget.level.book.id);
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _replay() {
    _cancelPick();
    _celebrated = false;
    engine.start();
    setState(() {});
  }

  void _review() {
    Navigator.pop(context, PlayAction(level: widget.level, learn: true));
  }

  void _next() {
    final next = widget.level.next(singleUnit: widget.singleUnit);
    if (next == null) return;
    Navigator.pop(
      context,
      PlayAction(
        level: next,
        learn: true,
        advancing: true,
        switchToUnit: widget.singleUnit ? next.unitNo : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 600;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.space): () => _togglePause(),
        const SingleActivator(LogicalKeyboardKey.keyP): () => _togglePause(),
        const SingleActivator(LogicalKeyboardKey.escape): () {
          _cancelPick();
          engine.shovel = false;
          setState(() {});
        },
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: const Color(0xFF5A3D22),
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final beltHeight = (constraints.maxHeight * 0.16).clamp(
                  86.0,
                  126.0,
                );
                const barHeight = 50.0;
                final fieldHeight =
                    (constraints.maxHeight - barHeight - beltHeight).clamp(
                      0.0,
                      constraints.maxHeight,
                    );
                engine.beltW = constraints.maxWidth;
                engine.beltH = beltHeight;
                engine.fieldW = constraints.maxWidth;
                engine.fieldH = fieldHeight;
                return Stack(
                  key: _rootKey,
                  children: [
                    Column(
                      children: [
                        _Bar(
                          engine: engine,
                          narrow: narrow,
                          onQuit: () => _togglePause(true),
                          onPause: () => _togglePause(),
                          onShovel: () {
                            setState(() {
                              engine.shovel = !engine.shovel;
                              if (engine.shovel) _cancelPick();
                            });
                          },
                        ),
                        SizedBox(
                          height: beltHeight,
                          width: double.infinity,
                          child: _Belt(state: this, engine: engine),
                        ),
                        SizedBox(
                          height: fieldHeight,
                          width: double.infinity,
                          child: _Field(state: this, engine: engine),
                        ),
                      ],
                    ),
                    if (_dragging && _pick != null && _ghostLocal != null)
                      Positioned(
                        left: _ghostLocal!.dx - engine.shooterEm / 2,
                        top: _ghostLocal!.dy - engine.shooterEm,
                        child: IgnorePointer(
                          child: ShooterView(
                            word: _pick!.word,
                            em: engine.shooterEm,
                            badge: engine.badgeSize,
                            proven: false,
                          ),
                        ),
                      ),
                    if (_portrait)
                      const _Scrim(child: _RotateCard())
                    else if (engine.paused)
                      _Scrim(
                        child: _PauseCard(
                          onResume: () => _togglePause(false),
                          onQuit: _exitToLevel,
                        ),
                      )
                    else if (engine.endReady)
                      _Scrim(
                        child: _EndCard(
                          engine: engine,
                          level: widget.level,
                          singleUnit: widget.singleUnit,
                          onHome: _backToBook,
                          onReplay: _replay,
                          onReview: _review,
                          onNext: _next,
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.engine,
    required this.narrow,
    required this.onQuit,
    required this.onPause,
    required this.onShovel,
  });

  final GameEngine engine;
  final bool narrow;
  final VoidCallback onQuit;
  final VoidCallback onPause;
  final VoidCallback onShovel;

  @override
  Widget build(BuildContext context) {
    final wave = engine.wave.clamp(0, waves.length - 1);
    final last = wave == waves.length - 1;
    final progress = (engine.killed / engine.total).clamp(0.0, 1.0);
    return SizedBox(
      height: 50,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            _RoundButton(onPressed: onQuit, child: const Icon(Icons.close)),
            const SizedBox(width: 6),
            _RoundButton(
              onPressed: onPause,
              child: Icon(engine.paused ? Icons.play_arrow : Icons.pause),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < waves.length; i++)
                    Container(
                      width: 12,
                      height: 12,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color:
                            i < engine.wave ||
                                (i == wave && engine.wave >= waves.length)
                            ? const Color(0xFFFFE14D)
                            : i == wave
                            ? const Color(0xFFFFE14D)
                            : const Color(0x40FFFFFF),
                        border: i == wave && engine.phase == Phase.playing
                            ? Border.all(
                                color: const Color(0x88FFE14D),
                                width: 3,
                              )
                            : null,
                      ),
                    ),
                  if (!narrow) ...[
                    const SizedBox(width: 8),
                    Text(
                      last ? '最后一波' : '第 ${wave + 1} 波',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 180),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 10,
                            backgroundColor: const Color(0x33FFFFFF),
                            color: const Color(0xFFFFE14D),
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(width: 8),
                  Text(
                    '🚗×${engine.cartsLeft}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            _RoundButton(
              highlighted: engine.shovel,
              onPressed: onShovel,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const ShovelIcon(),
                  if (!narrow)
                    const Text(
                      ' 铲除',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.child,
    required this.onPressed,
    this.highlighted = false,
  });

  final Widget child;
  final VoidCallback onPressed;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: highlighted ? const Color(0xFFFFCC80) : Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onPressed,
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: highlighted ? Border.all(color: sun, width: 3) : null,
          ),
          child: child,
        ),
      ),
    );
  }
}

class _Belt extends StatelessWidget {
  const _Belt({required this.state, required this.engine});

  final _GameScreenState state;
  final GameEngine engine;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: CustomPaint(
        painter: BeltPainter(shift: engine.paused ? 0 : engine.t * 48),
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            for (final card in engine.cards)
              Positioned(
                key: ValueKey(card.uid),
                left: card.x,
                top: (engine.beltH - engine.cardSize) / 2,
                child: GestureDetector(
                  onPanStart: (details) => state._onCardPanStart(card, details),
                  onPanUpdate: (details) =>
                      state._onCardPanUpdate(card, details),
                  onPanEnd: (_) => state._onCardPanEnd(card),
                  onPanCancel: () => state._onCardPanEnd(card),
                  child: BeltCardView(
                    card: card,
                    size: engine.cardSize,
                    time: engine.t,
                    selected: state._pick == card && !state._dragging,
                    dragging: state._pick == card && state._dragging,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.state, required this.engine});

  final _GameScreenState state;
  final GameEngine engine;

  @override
  Widget build(BuildContext context) {
    final width = engine.fieldW;
    final laneHeight = engine.lh;
    return ClipRect(
      child: Stack(
        key: state._fieldKey,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: FieldPainter(
                hover: state._hover,
                planting: state._armed || state._dragging,
              ),
            ),
          ),
          for (final cart in engine.carts)
            if (cart.state != 'gone')
              Positioned(
                left: cart.x / 100 * width - engine.cartEm / 2,
                top: (cart.lane + 0.5) * laneHeight - engine.cartEm * 0.4,
                child: CartView(cart: cart, em: engine.cartEm, time: engine.t),
              ),
          for (final plant in [...engine.fading, ...engine.plants])
            Positioned(
              left: plant.x / 100 * width - engine.shooterEm / 2,
              top:
                  (plant.lane + 0.59) * laneHeight -
                  engine.shooterEm * 1.2 * 0.4,
              child: ShooterView(
                word: plant.word,
                em: engine.shooterEm,
                badge: engine.badgeSize,
                proven: plant.proven,
                fire: engine.t < plant.fireUntil,
                chewed: plant.chewed,
                fade: plant.fade,
                fadeAge: plant.fadeStart >= 0 ? engine.t - plant.fadeStart : 0,
              ),
            ),
          for (final pea in engine.peas)
            Positioned(
              left: pea.x / 100 * width - laneHeight * 0.08,
              top: (pea.lane + 0.38) * laneHeight - laneHeight * 0.08,
              child: PeaView(diameter: laneHeight * 0.16),
            ),
          for (final zombie in engine.zombies)
            Positioned(
              left: zombie.x / 100 * width - engine.zombieSize / 2,
              top: (zombie.lane + 0.5) * laneHeight - engine.zombieSize * 0.54,
              child: ZombieView(
                zombie: zombie,
                size: engine.zombieSize,
                laneHeight: laneHeight,
                time: engine.t,
              ),
            ),
          for (final floater in engine.floaters)
            Positioned(
              left: floater.x,
              top: floater.y,
              child: FloaterView(floater: floater, time: engine.t),
            ),
          if (engine.banner.isNotEmpty && engine.t < engine.bannerUntil)
            Positioned.fill(child: GameBanner(text: engine.banner)),
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTapDown: state._onFieldTap,
            ),
          ),
        ],
      ),
    );
  }
}

class _Scrim extends StatelessWidget {
  const _Scrim({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: ColoredBox(color: const Color(0x80202814), child: child),
    );
  }
}

class _PauseCard extends StatelessWidget {
  const _PauseCard({required this.onResume, required this.onQuit});

  final VoidCallback onResume;
  final VoidCallback onQuit;

  @override
  Widget build(BuildContext context) {
    return ModalCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            '暂停中',
            style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          const Text(
            '休息一下',
            style: TextStyle(color: muted, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              PillButton(label: '退出', onPressed: onQuit),
              const SizedBox(width: 10),
              PillButton(label: '继续', primary: true, onPressed: onResume),
            ],
          ),
        ],
      ),
    );
  }
}

class _RotateCard extends StatelessWidget {
  const _RotateCard();

  @override
  Widget build(BuildContext context) {
    return const ModalCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '请把屏幕横过来',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
          ),
          SizedBox(height: 8),
          Text(
            '单词保卫战要横着玩',
            style: TextStyle(color: muted, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _EndCard extends StatelessWidget {
  const _EndCard({
    required this.engine,
    required this.level,
    required this.singleUnit,
    required this.onHome,
    required this.onReplay,
    required this.onReview,
    required this.onNext,
  });

  final GameEngine engine;
  final Level level;
  final bool singleUnit;
  final VoidCallback onHome;
  final VoidCallback onReplay;
  final VoidCallback onReview;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final won = engine.phase == Phase.won;
    final next = won ? level.next(singleUnit: singleUnit) : null;
    return ModalCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (won)
            StarRow(value: engine.stars, size: 42)
          else
            const Text('🧟', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 8),
          Text(
            won ? '守住啦！' : '脑子被吃掉了！',
            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          Text(
            won
                ? '打败了 ${engine.total} 只僵尸 · 还剩 ${engine.cartsLeft} 辆小车'
                : '4 辆小车都用完了。先认一认单词，再来一次！',
            textAlign: TextAlign.center,
            style: const TextStyle(color: muted, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              PillButton(
                label: '选关',
                primary: won && next == null,
                onPressed: onHome,
              ),
              if (won)
                PillButton(label: '重玩', onPressed: onReplay)
              else
                PillButton(label: '👂 先认一认', onPressed: onReview),
              if (won && next != null)
                PillButton(label: '下一关 ▶', primary: true, onPressed: onNext),
              if (!won)
                PillButton(label: '再玩一次', primary: true, onPressed: onReplay),
            ],
          ),
        ],
      ),
    );
  }
}
