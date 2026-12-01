import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../data/mock_data.dart';
import '../models/exercise.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../utils/exercise_meta.dart';
import '../widgets/app_buttons.dart';
import '../widgets/app_progress_bar.dart';
import '../widgets/glow_backdrop.dart';
import '../widgets/screen_top_bar.dart';
import '../widgets/surface_card.dart';

enum _WorkoutPhase { active, rest }

/// Sesi latihan interaktif: timer set/istirahat, penghitung repetisi,
/// progres set, dan ringkasan yang disimpan ke riwayat lokal.
class WorkoutSessionScreen extends StatefulWidget {
  const WorkoutSessionScreen({super.key, required this.exerciseCode});

  final String exerciseCode;

  @override
  State<WorkoutSessionScreen> createState() => _WorkoutSessionScreenState();
}

class _WorkoutSessionScreenState extends State<WorkoutSessionScreen> {
  Timer? _timer;
  Exercise? _exercise;
  ExerciseMeta? _meta;
  bool _initialized = false;

  _WorkoutPhase _phase = _WorkoutPhase.active;
  bool _paused = false;
  bool _finished = false;

  int _setIndex = 1;
  int _completedSets = 0;
  int _sessionSeconds = 0;
  int _setSeconds = 0;
  int _restRemaining = 0;
  int _reps = 0;
  int _totalReps = 0;
  int _pauseCount = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final Exercise? exercise = AppScope.of(context).byCode(widget.exerciseCode);
    if (exercise == null) return;

    _exercise = exercise;
    _meta = ExerciseMeta.forExercise(exercise);
    _reps = _meta!.reps;
    _timer = Timer.periodic(const Duration(seconds: 1), _onTick);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _onTick(Timer timer) {
    if (_paused || _finished) return;

    if (_phase == _WorkoutPhase.active) {
      setState(() {
        _sessionSeconds++;
        _setSeconds++;
      });
      final ExerciseMeta? meta = _meta;
      if (meta != null &&
          meta.isHold &&
          _setSeconds >= meta.holdSeconds &&
          !_finished) {
        _completeSet();
      }
      return;
    }

    setState(() {
      _sessionSeconds++;
      _restRemaining--;
    });
    if (_restRemaining <= 0) _beginNextSet();
  }

  void _completeSet() {
    final ExerciseMeta? meta = _meta;
    if (meta == null || _finished) return;

    final int completed = _completedSets + 1;
    final bool isLast = completed >= meta.sets;

    setState(() {
      _completedSets = completed;
      if (!meta.isHold) _totalReps += _reps;

      if (isLast) {
        _finished = true;
      } else {
        _setIndex = completed + 1;
        _phase = _WorkoutPhase.rest;
        _restRemaining = meta.restSeconds;
        _setSeconds = 0;
        _reps = meta.reps;
      }
    });

    if (isLast) {
      _timer?.cancel();
      _recordAndShowSummary(meta, completed);
    }
  }

  void _beginNextSet() {
    final ExerciseMeta? meta = _meta;
    if (meta == null || _finished) return;
    setState(() {
      _phase = _WorkoutPhase.active;
      _restRemaining = 0;
      _setSeconds = 0;
      _reps = meta.reps;
    });
  }

  void _togglePause() {
    if (_finished) return;
    setState(() {
      _paused = !_paused;
      if (_paused) _pauseCount++;
    });
  }

  void _adjustReps(int delta) {
    setState(() {
      _reps = (_reps + delta).clamp(0, 999);
    });
  }

  Future<void> _requestExit() async {
    if (_finished) {
      Navigator.of(context).maybePop();
      return;
    }

    final bool? exit = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Akhiri sesi latihan?'),
          content: const Text(
            'Progres set yang belum selesai tidak akan disimpan ke riwayat.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Lanjutkan Latihan'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: TextButton.styleFrom(foregroundColor: AppColors.primary),
              child: const Text('Akhiri Sesi'),
            ),
          ],
        );
      },
    );

    if (exit == true && mounted) {
      _timer?.cancel();
      Navigator.of(context).maybePop();
    }
  }

  void _recordAndShowSummary(ExerciseMeta meta, int completedSets) {
    final Exercise? exercise = _exercise;
    if (exercise == null) return;

    final int minutes = math.max(1, (_sessionSeconds / 60).round());
    final int calories = math.max(
      1,
      (meta.calories * completedSets / meta.sets).round(),
    );
    final int volume = meta.isHold
        ? meta.holdSeconds * completedSets
        : _totalReps;
    final int formScore = (100 - (_pauseCount * 2)).clamp(90, 100);

    final AppState state = AppScope.of(context);
    state.addHistory(
      WorkoutHistoryItem(
        exerciseCode: exercise.code,
        dateLabel: _todayLabel(),
        sets: completedSets,
        reps: volume,
        minutes: minutes,
        calories: calories,
        formScore: formScore,
      ),
    );

    if (!mounted) return;
    showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) {
        return _WorkoutSummarySheet(
          exercise: exercise,
          meta: meta,
          sets: completedSets,
          minutes: minutes,
          calories: calories,
          volume: volume,
          sessionSeconds: _sessionSeconds,
          onClose: () {
            Navigator.of(sheetContext).pop();
            Navigator.of(context).pop();
          },
        );
      },
    );
  }

  String _todayLabel() {
    final DateTime now = DateTime.now();
    final String hour = now.hour.toString().padLeft(2, '0');
    final String minute = now.minute.toString().padLeft(2, '0');
    return 'Hari ini, $hour.$minute';
  }

  @override
  Widget build(BuildContext context) {
    final Exercise? exercise = _exercise;
    final ExerciseMeta? meta = _meta;

    if (exercise == null || meta == null) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: <Widget>[
              ScreenTopBar(
                titleText: 'Sesi Latihan',
                centerTitle: true,
                leading: CircleIconButton(
                  icon: Icons.close_rounded,
                  onPressed: () => Navigator.of(context).maybePop(),
                  tooltip: 'Tutup',
                ),
              ),
              const Expanded(
                child: Center(
                  child: Text('Latihan tidak ditemukan.'),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return PopScope(
      canPop: _finished,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) _requestExit();
      },
      child: Scaffold(
        body: AppBackdrop(
          glows: const <GlowSpec>[
            GlowSpec(
              color: AppColors.primary,
              alignment: Alignment.bottomRight,
              size: 320,
              opacity: 0.11,
            ),
          ],
          child: SafeArea(
            bottom: false,
            child: Column(
              children: <Widget>[
                _WorkoutTopBar(
                  exercise: exercise,
                  paused: _paused,
                  onClose: _requestExit,
                  onTogglePause: _togglePause,
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    children: <Widget>[
                      _WorkoutHero(
                        exercise: exercise,
                        meta: meta,
                        setIndex: _setIndex,
                        rest: _phase == _WorkoutPhase.rest,
                        paused: _paused,
                      ),
                      const SizedBox(height: 16),
                      _TimerRing(
                        meta: meta,
                        phase: _phase,
                        paused: _paused,
                        setIndex: _setIndex,
                        setSeconds: _setSeconds,
                        restRemaining: _restRemaining,
                      ),
                      const SizedBox(height: 12),
                      _SetChips(
                        sets: meta.sets,
                        completedSets: _completedSets,
                        setIndex: _setIndex,
                        resting: _phase == _WorkoutPhase.rest,
                      ),
                      const SizedBox(height: 16),
                      if (_phase == _WorkoutPhase.rest)
                        _RestCard(
                          restRemaining: _restRemaining,
                          restSeconds: meta.restSeconds,
                          onSkip: _beginNextSet,
                        )
                      else if (meta.isHold)
                        _HoldCard(holdSeconds: meta.holdSeconds)
                      else
                        _RepsCard(
                          reps: _reps,
                          target: meta.reps,
                          onRemove: () => _adjustReps(-1),
                          onAdd: () => _adjustReps(1),
                        ),
                      const SizedBox(height: 10),
                      _WorkoutMetaRow(meta: meta),
                    ],
                  ),
                ),
                _WorkoutCta(
                  label: _paused
                      ? 'Lanjutkan Sesi'
                      : (_phase == _WorkoutPhase.rest
                          ? 'Lewati Istirahat'
                          : 'Selesai Set'),
                  icon: _paused
                      ? Icons.play_arrow_rounded
                      : (_phase == _WorkoutPhase.rest
                          ? Icons.skip_next_rounded
                          : Icons.check_circle_outline_rounded),
                  onPressed: _paused
                      ? _togglePause
                      : (_phase == _WorkoutPhase.rest
                          ? _beginNextSet
                          : _completeSet),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WorkoutTopBar extends StatelessWidget {
  const _WorkoutTopBar({
    required this.exercise,
    required this.paused,
    required this.onClose,
    required this.onTogglePause,
  });

  final Exercise exercise;
  final bool paused;
  final VoidCallback onClose;
  final VoidCallback onTogglePause;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: Row(
        children: <Widget>[
          CircleIconButton(
            icon: Icons.close_rounded,
            onPressed: onClose,
            tooltip: 'Akhiri sesi',
          ),
          Expanded(
            child: Column(
              children: <Widget>[
                Text(
                  'SESI LATIHAN',
                  style: AppText.eyebrow.copyWith(
                    color: AppColors.primary,
                    fontSize: 9,
                    letterSpacing: 1.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  exercise.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.title.copyWith(
                    color: AppColors.onSurface,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          CircleIconButton(
            icon: paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
            onPressed: onTogglePause,
            tooltip: paused ? 'Lanjutkan sesi' : 'Jeda sesi',
          ),
        ],
      ),
    );
  }
}

class _WorkoutHero extends StatelessWidget {
  const _WorkoutHero({
    required this.exercise,
    required this.meta,
    required this.setIndex,
    required this.rest,
    required this.paused,
  });

  final Exercise exercise;
  final ExerciseMeta meta;
  final int setIndex;
  final bool rest;
  final bool paused;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 168,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomLeft,
                  end: Alignment.topRight,
                  colors: <Color>[
                    Color(0x1AFF5D68),
                    Colors.transparent,
                    Color(0x10155DFC),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Image.asset(
                exercise.cardImage,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.medium,
                errorBuilder: (context, error, stackTrace) => const Center(
                  child: Icon(
                    Icons.sports_gymnastics_rounded,
                    size: 56,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: rest
                      ? AppColors.secondary.withValues(alpha: 0.18)
                      : AppColors.primary.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: rest
                        ? AppColors.secondary.withValues(alpha: 0.35)
                        : AppColors.primary.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  rest ? 'ISTIRAHAT' : 'SET $setIndex / ${meta.sets}',
                  style: AppText.labelSm.copyWith(
                    color: rest ? AppColors.secondary : AppColors.primary,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 10,
              bottom: 10,
              right: 10,
              child: Row(
                children: <Widget>[
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: paused
                          ? AppColors.warning
                          : (rest ? AppColors.secondary : AppColors.success),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      paused
                          ? 'Sesi dijeda'
                          : (rest
                              ? 'Istirahat antar set'
                              : (meta.isHold
                                  ? 'Tahan ${meta.holdSeconds} detik'
                                  : 'Tempo 2s turun · 1s tekan')),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.labelSm.copyWith(
                        color: AppColors.onSurface,
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0,
                      ),
                    ),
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

class _TimerRing extends StatelessWidget {
  const _TimerRing({
    required this.meta,
    required this.phase,
    required this.paused,
    required this.setIndex,
    required this.setSeconds,
    required this.restRemaining,
  });

  final ExerciseMeta meta;
  final _WorkoutPhase phase;
  final bool paused;
  final int setIndex;
  final int setSeconds;
  final int restRemaining;

  @override
  Widget build(BuildContext context) {
    final bool rest = phase == _WorkoutPhase.rest;
    final int remainingHold = math.max(0, meta.holdSeconds - setSeconds);

    final double progress;
    final String label;
    final String value;
    final String helper;

    if (rest) {
      progress = meta.restSeconds == 0
          ? 0
          : (restRemaining / meta.restSeconds).clamp(0.0, 1.0);
      label = 'Istirahat';
      value = _formatClock(math.max(0, restRemaining));
      helper = 'Set $setIndex / ${meta.sets}';
    } else if (meta.isHold) {
      progress = meta.holdSeconds == 0
          ? 0
          : (remainingHold / meta.holdSeconds).clamp(0.0, 1.0);
      label = 'Tahan Isometrik';
      value = _formatClock(remainingHold);
      helper = paused ? 'Sesi dijeda' : 'Set $setIndex / ${meta.sets}';
    } else {
      progress = (setSeconds / 60).clamp(0.0, 1.0);
      label = 'Durasi Set';
      value = _formatClock(setSeconds);
      helper = paused ? 'Sesi dijeda' : 'Target ${meta.reps} reps';
    }

    final Color accent = rest ? AppColors.secondary : AppColors.primary;

    return Center(
      child: SizedBox(
        width: 204,
        height: 204,
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            SizedBox.expand(
              child: CircularProgressIndicator(
                value: progress,
                strokeWidth: 8,
                strokeCap: StrokeCap.round,
                backgroundColor: AppColors.surfaceContainerHighest,
                color: accent,
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  label.toUpperCase(),
                  style: AppText.eyebrow.copyWith(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 9,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: AppText.display.copyWith(
                    color: AppColors.onSurface,
                    fontSize: 40,
                    letterSpacing: -1.2,
                    height: 1.05,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      paused ? Icons.pause_circle_outline_rounded : Icons.timer_outlined,
                      size: 12,
                      color: accent,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        helper,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.labelSm.copyWith(
                          color: accent,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SetChips extends StatelessWidget {
  const _SetChips({
    required this.sets,
    required this.completedSets,
    required this.setIndex,
    required this.resting,
  });

  final int sets;
  final int completedSets;
  final int setIndex;
  final bool resting;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 6,
      runSpacing: 6,
      children: <Widget>[
        for (int i = 1; i <= sets; i++)
          _SetChip(
            index: i,
            completed: i <= completedSets,
            current: i == setIndex && !resting && i > completedSets,
            resting: resting && i == setIndex,
          ),
      ],
    );
  }
}

class _SetChip extends StatelessWidget {
  const _SetChip({
    required this.index,
    required this.completed,
    required this.current,
    required this.resting,
  });

  final int index;
  final bool completed;
  final bool current;
  final bool resting;

  @override
  Widget build(BuildContext context) {
    final Color foreground = current
        ? AppColors.onPrimary
        : (resting
            ? AppColors.secondary
            : (completed ? AppColors.success : AppColors.onSurfaceVariant));
    final Color background = current
        ? AppColors.primary
        : (resting
            ? AppColors.secondary.withValues(alpha: 0.16)
            : AppColors.surfaceContainer);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: current
              ? AppColors.primary
              : (resting
                  ? AppColors.secondary.withValues(alpha: 0.35)
                  : AppColors.border),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            completed
                ? Icons.check_circle_rounded
                : (resting ? Icons.hourglass_empty_rounded : Icons.circle_outlined),
            size: 11,
            color: foreground,
          ),
          const SizedBox(width: 4),
          Text(
            'Set $index',
            style: AppText.labelSm.copyWith(
              color: foreground,
              fontSize: 9.5,
              fontWeight: current ? FontWeight.w800 : FontWeight.w600,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _RepsCard extends StatelessWidget {
  const _RepsCard({
    required this.reps,
    required this.target,
    required this.onRemove,
    required this.onAdd,
  });

  final int reps;
  final int target;
  final VoidCallback onRemove;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Repetisi Tercatat',
                  style: AppText.bodySm.copyWith(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: <Widget>[
                    Text(
                      '$reps',
                      style: AppText.number.copyWith(
                        color: AppColors.onSurface,
                        fontSize: 28,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '/ $target Reps Target',
                      style: AppText.labelSm.copyWith(
                        color: AppColors.onSurfaceVariant,
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          _CounterButton(
            icon: Icons.remove_rounded,
            tooltip: 'Kurangi repetisi',
            onPressed: reps > 0 ? onRemove : null,
          ),
          const SizedBox(width: 8),
          _CounterButton(
            icon: Icons.add_rounded,
            tooltip: 'Tambah repetisi',
            onPressed: onAdd,
            highlighted: true,
          ),
        ],
      ),
    );
  }
}

class _CounterButton extends StatelessWidget {
  const _CounterButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.highlighted = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null;
    final Color foreground = highlighted
        ? AppColors.primary
        : (enabled ? AppColors.onSurface : AppColors.onSurfaceVariant);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: highlighted
            ? AppColors.primary.withValues(alpha: 0.14)
            : AppColors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: highlighted
                    ? AppColors.primary.withValues(alpha: 0.3)
                    : AppColors.border,
              ),
            ),
            child: Opacity(
              opacity: enabled ? 1 : 0.4,
              child: Icon(icon, size: 20, color: foreground),
            ),
          ),
        ),
      ),
    );
  }
}

class _HoldCard extends StatelessWidget {
  const _HoldCard({required this.holdSeconds});

  final int holdSeconds;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: <Widget>[
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.secondary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.self_improvement_rounded,
              size: 20,
              color: AppColors.secondary,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Tahan $holdSeconds detik',
                  style: AppText.titleSm.copyWith(
                    color: AppColors.onSurface,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Jaga garis tubuh lurus, napas teratur, dan otot inti tetap aktif.',
                  style: AppText.bodySm.copyWith(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 11,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RestCard extends StatelessWidget {
  const _RestCard({
    required this.restRemaining,
    required this.restSeconds,
    required this.onSkip,
  });

  final int restRemaining;
  final int restSeconds;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final double progress = restSeconds == 0
        ? 0
        : (restRemaining / restSeconds).clamp(0.0, 1.0);

    return SurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Pulihkan napas, set berikutnya segera dimulai.',
                  style: AppText.bodySm.copyWith(
                    color: AppColors.onSurface,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Text(
                '${math.max(0, restRemaining)} dtk',
                style: AppText.labelSm.copyWith(
                  color: AppColors.secondary,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          AppProgressBar(value: progress, color: AppColors.secondary, height: 5),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: onSkip,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.secondary,
                minimumSize: const Size(0, 32),
                padding: const EdgeInsets.symmetric(horizontal: 4),
              ),
              child: const Text('Lewati istirahat'),
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkoutMetaRow extends StatelessWidget {
  const _WorkoutMetaRow({required this.meta});

  final ExerciseMeta meta;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: _MetaPill(
            icon: Icons.hourglass_empty_rounded,
            label: 'Istirahat',
            value: '${meta.restSeconds} dtk',
            accent: AppColors.secondary,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MetaPill(
            icon: Icons.local_fire_department_rounded,
            label: 'Kalori sesi',
            value: '~${meta.calories} kkal',
            accent: AppColors.accentOrange,
          ),
        ),
      ],
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 15, color: accent),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label,
                  style: AppText.labelSm.copyWith(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 9,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0,
                  ),
                ),
                Text(
                  value,
                  style: AppText.labelSm.copyWith(
                    color: AppColors.onSurface,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkoutCta extends StatelessWidget {
  const _WorkoutCta({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.borderSubtle)),
      ),
      child: SafeArea(
        top: false,
        child: PrimaryButton(
          label: label,
          icon: icon,
          onPressed: onPressed,
        ),
      ),
    );
  }
}

class _WorkoutSummarySheet extends StatelessWidget {
  const _WorkoutSummarySheet({
    required this.exercise,
    required this.meta,
    required this.sets,
    required this.minutes,
    required this.calories,
    required this.volume,
    required this.sessionSeconds,
    required this.onClose,
  });

  final Exercise exercise;
  final ExerciseMeta meta;
  final int sets;
  final int minutes;
  final int calories;
  final int volume;
  final int sessionSeconds;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.outlineVariant,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(height: 18),
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.14),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.success.withValues(alpha: 0.35),
                ),
              ),
              child: const Icon(
                Icons.check_rounded,
                size: 30,
                color: AppColors.success,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Sesi Selesai!',
              style: AppText.headline.copyWith(color: AppColors.onSurface),
            ),
            const SizedBox(height: 3),
            Text(
              exercise.name,
              textAlign: TextAlign.center,
              style: AppText.bodySm.copyWith(
                color: AppColors.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                Expanded(
                  child: _SummaryStat(
                    label: 'Durasi',
                    value: _formatClock(sessionSeconds),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SummaryStat(
                    label: 'Set',
                    value: '$sets / ${meta.sets}',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Expanded(
                  child: _SummaryStat(
                    label: meta.isHold ? 'Total Tahan' : 'Total Reps',
                    value: meta.isHold ? '$volume dtk' : '$volume reps',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SummaryStat(
                    label: 'Kalori',
                    value: '~$calories kkal',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              label: 'Selesai & Tutup',
              icon: Icons.check_circle_rounded,
              onPressed: onClose,
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label.toUpperCase(),
            style: AppText.eyebrow.copyWith(
              color: AppColors.onSurfaceVariant,
              fontSize: 8.5,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: AppText.numberSm.copyWith(
              color: AppColors.onSurface,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }
}

String _formatClock(int seconds) {
  final int safe = math.max(0, seconds);
  final String minutesPart = (safe ~/ 60).toString().padLeft(2, '0');
  final String secondsPart = (safe % 60).toString().padLeft(2, '0');
  return '$minutesPart:$secondsPart';
}
