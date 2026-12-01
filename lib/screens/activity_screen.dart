import 'package:flutter/material.dart';

import '../core/app_router.dart';
import '../core/app_state.dart';
import '../data/mock_data.dart';
import '../models/exercise.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../utils/exercise_meta.dart';
import '../widgets/app_badges.dart';
import '../widgets/section_header.dart';
import '../widgets/surface_card.dart';

/// Tab rapor: konsistensi mingguan, total latihan kumulatif, dan riwayat
/// sesi terbaru. Riwayat bertambah otomatis setelah menyelesaikan workout.
class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  static const List<String> _monthNames = <String>[
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final ActivityStats stats = state.stats;
    final List<WorkoutHistoryItem> history = state.history;
    final DateTime now = DateTime.now();

    return SafeArea(
      bottom: false,
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 16, 0),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'RAPOR & AKTIVITAS',
                        style: AppText.eyebrow.copyWith(
                          color: AppColors.secondary,
                          letterSpacing: 1.1,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Progres Latihanmu',
                        style: AppText.headline.copyWith(
                          color: AppColors.onSurface,
                          fontSize: 21,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                _StreakPill(days: stats.streakDays),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
              children: <Widget>[
                _ConsistencyCard(stats: stats),
                const SizedBox(height: 12),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Expanded(
                        child: _ReportStat(
                          label: 'Total Sesi',
                          value: '${state.totalSessions}',
                          footer: 'Sejak 4 bln lalu',
                          footerColor: AppColors.success,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ReportStat(
                          label: 'Waktu Total',
                          value: state.totalHours.toStringAsFixed(1),
                          unit: 'jam',
                          footer: 'Calisthenics',
                          footerColor: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ReportStat(
                          label: 'Repetisi',
                          value: _thousands(state.totalReps),
                          footer: 'Bodyweight',
                          footerColor: AppColors.secondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                SectionHeader(
                  label: 'Riwayat Latihan Terkini',
                  icon: Icons.history_rounded,
                  iconColor: AppColors.secondary,
                  actionLabel:
                      '${_monthNames[now.month - 1]} ${now.year}',
                ),
                const SizedBox(height: 10),
                if (history.isEmpty)
                  const _EmptyHistory()
                else
                  for (int i = 0; i < history.length; i++)
                    Padding(
                      padding: EdgeInsets.only(
                        bottom: i == history.length - 1 ? 0 : 10,
                      ),
                      child: _HistoryTile(
                        item: history[i],
                        onTap: () => _openDetail(context, state, history[i]),
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openDetail(
    BuildContext context,
    AppState state,
    WorkoutHistoryItem item,
  ) {
    if (state.byCode(item.exerciseCode) == null) return;
    Navigator.of(context).pushNamed(
      AppRoutes.exerciseDetail,
      arguments: item.exerciseCode,
    );
  }
}

class _StreakPill extends StatelessWidget {
  const _StreakPill({required this.days});

  final int days;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(
            Icons.local_fire_department_rounded,
            size: 14,
            color: AppColors.primary,
          ),
          const SizedBox(width: 5),
          Text(
            '$days Hari Streak',
            style: AppText.labelSm.copyWith(
              color: AppColors.primary,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _ConsistencyCard extends StatelessWidget {
  const _ConsistencyCard({required this.stats});

  final ActivityStats stats;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        const Icon(
                          Icons.calendar_month_rounded,
                          size: 15,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'KONSISTENSI LATIHAN MINGGUAN',
                            style: AppText.eyebrow.copyWith(
                              color: AppColors.onSurfaceVariant,
                              fontSize: 9.5,
                              letterSpacing: 0.7,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${stats.achievedDays} dari ${stats.targetDays} hari target '
                      'tercapai (${stats.consistencyPercent}%)',
                      style: AppText.bodySm.copyWith(
                        color: AppColors.onSurface,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const AppBadge(label: 'Disiplin', tone: BadgeTone.success),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              for (int i = 0; i < kMockWeek.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: 5),
                Expanded(child: _DayTile(day: kMockWeek[i])),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _DayTile extends StatelessWidget {
  const _DayTile({required this.day});

  final WeeklyDay day;

  @override
  Widget build(BuildContext context) {
    final bool isToday = day.status == DayStatus.today;
    final bool isRest = day.status == DayStatus.rest;
    final bool isDone = day.status == DayStatus.done || isToday;

    final Color labelColor = isToday
        ? AppColors.primary
        : AppColors.onSurfaceVariant;
    final Color footerColor = isToday
        ? AppColors.primary
        : AppColors.onSurfaceVariant;

    return Opacity(
      opacity: isRest ? 0.6 : 1,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
        decoration: BoxDecoration(
          color: isToday
              ? AppColors.primary.withValues(alpha: 0.13)
              : AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isToday
                ? AppColors.primary.withValues(alpha: 0.38)
                : AppColors.borderSubtle,
          ),
        ),
        child: Column(
          children: <Widget>[
            Text(
              day.label,
              style: AppText.labelSm.copyWith(
                color: labelColor,
                fontSize: 9,
                fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
                letterSpacing: 0.2,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              width: 27,
              height: 27,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isDone
                    ? AppColors.primary
                    : AppColors.surfaceContainerHighest,
                shape: BoxShape.circle,
              ),
              child: isDone
                  ? const Icon(
                      Icons.check_rounded,
                      size: 15,
                      color: AppColors.onPrimary,
                    )
                  : isRest
                      ? const Icon(
                          Icons.hotel_rounded,
                          size: 13,
                          color: AppColors.onSurfaceVariant,
                        )
                      : Text(
                          '–',
                          style: AppText.labelSm.copyWith(
                            color: AppColors.onSurfaceVariant,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
            ),
            const SizedBox(height: 6),
            Text(
              switch (day.status) {
                DayStatus.done || DayStatus.today => '${day.minutes}m',
                DayStatus.planned => 'Plan',
                DayStatus.rest => 'Rest',
              },
              maxLines: 1,
              overflow: TextOverflow.clip,
              style: AppText.labelSm.copyWith(
                color: footerColor,
                fontSize: 8.5,
                fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
                letterSpacing: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportStat extends StatelessWidget {
  const _ReportStat({
    required this.label,
    required this.value,
    required this.footer,
    required this.footerColor,
    this.unit,
  });

  final String label;
  final String value;
  final String? unit;
  final String footer;
  final Color footerColor;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Text(
            label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.labelSm.copyWith(
              color: AppColors.onSurfaceVariant,
              fontSize: 8.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 5),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.numberSm.copyWith(
                    color: AppColors.onSurface,
                    fontSize: 18,
                  ),
                ),
              ),
              if (unit != null) ...<Widget>[
                const SizedBox(width: 3),
                Text(
                  unit!,
                  style: AppText.caption.copyWith(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 9.5,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Text(
            footer,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.labelSm.copyWith(
              color: footerColor,
              fontSize: 8.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.item, required this.onTap});

  final WorkoutHistoryItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final Exercise? exercise = state.byCode(item.exerciseCode);
    final ExerciseMeta? meta =
        exercise == null ? null : ExerciseMeta.forExercise(exercise);
    final bool hold = meta?.isHold ?? false;
    final Color accent = hold ? AppColors.secondary : AppColors.primary;

    final String name = exercise?.name ?? item.exerciseCode;
    final String volume = hold ? '${item.reps} dtk' : '${item.reps} Reps';
    final String metaLine =
        '${item.dateLabel} · ${item.sets} Set · $volume · ${item.minutes}m';

    return SurfaceCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              hold
                  ? Icons.self_improvement_rounded
                  : Icons.fitness_center_rounded,
              size: 20,
              color: accent,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.titleSm.copyWith(
                          color: AppColors.onSurface,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const AppBadge(
                      label: 'Selesai',
                      tone: BadgeTone.success,
                      compact: true,
                      showBorder: false,
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  metaLine,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption.copyWith(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 10.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                '-${item.calories} kkal',
                style: AppText.labelSm.copyWith(
                  color: accent,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${item.formScore}% Form',
                style: AppText.labelSm.copyWith(
                  color: AppColors.onSurfaceVariant,
                  fontSize: 9,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Column(
        children: <Widget>[
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.secondary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.history_toggle_off_rounded,
              size: 25,
              color: AppColors.secondary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Belum ada riwayat latihan',
            style: AppText.titleSm.copyWith(color: AppColors.onSurface),
          ),
          const SizedBox(height: 5),
          Text(
            'Selesaikan sesi pertamamu agar progres dan kalori tercatat di sini.',
            textAlign: TextAlign.center,
            style: AppText.bodySm.copyWith(
              color: AppColors.onSurfaceVariant,
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }
}

String _thousands(int value) {
  final String digits = value.abs().toString();
  final StringBuffer buffer = StringBuffer();
  for (int i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return value < 0 ? '-$buffer' : buffer.toString();
}
