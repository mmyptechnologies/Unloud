import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme/unloud_theme.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/choice_widgets.dart';
import '../../core/ui/data_widgets.dart';
import '../../core/ui/screen.dart';
import '../../core/ui/u_icon.dart';
import '../../data/providers.dart';
import '../../l10n/app_localizations.dart';
import 'receipt_share.dart';

/// Screen 07: week/month chart, delta, today's receipt.
class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key});

  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  int _range = 0; // 0 week, 1 month
  bool _sharing = false;

  @override
  void initState() {
    super.initState();
    ref.read(historyProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final now = ref.watch(clockProvider)();
    final stats = ref.watch(todayStatsProvider);
    final week = _range == 0;
    final history = ref.watch(historyProvider);
    final values = week ? history.week : history.month;
    final total = values.fold<int>(0, (a, b) => a + b);
    final delta =
        total - (week ? history.previousWeekTotal : history.previousMonthTotal);
    final labels = week
        ? [
            for (var i = 6; i >= 0; i--)
              _weekdayLetter(l10n, now.subtract(Duration(days: i))),
          ]
        : <String>[];
    final top = stats.perApp.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final receipt = Receipt(
      title: l10n.todaysReceipt,
      date: formatReceiptDate(now),
      lines: [
        for (final e in top.take(3))
          (ref.watch(appLabelProvider(e.key)), formatMinutes(e.value)),
        (l10n.opensBlocked, '${stats.blockedOpens}'),
      ],
      totalLabel: l10n.loudTimeTotal,
      totalValue: formatMinutes(stats.loudMinutes),
    );

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          USpace.screenX,
          USpace.screenTop - 24,
          USpace.screenX,
          USpace.xxl,
        ),
        children: [
          TitleRow(
            title: l10n.insightsTitle,
            trailing: Segmented(
              options: [l10n.week, l10n.month],
              selected: _range,
              onChanged: (i) => setState(() => _range = i),
            ),
          ),
          const SizedBox(height: USpace.lg),
          Text(
            formatMinutes(total),
            style: UText.stat.copyWith(color: UColors.ink),
          ),
          const SizedBox(height: USpace.xs),
          Text(
            week ? l10n.loudTimeLast7 : l10n.loudTimeLast30,
            style: UText.caption.copyWith(color: UColors.muted),
          ),
          const SizedBox(height: USpace.xs),
          Text(
            week
                ? l10n.vsWeekBefore(formatMinutesDelta(delta))
                : l10n.vsMonthBefore(formatMinutesDelta(delta)),
            style: UText.mono13.copyWith(
              color: delta <= 0 ? UColors.calm : UColors.loud,
            ),
          ),
          const SizedBox(height: USpace.xl),
          BarChart(
            values: [for (final v in values) v.toDouble()],
            labels: labels,
            gap: week ? 10 : 3,
            semanticLabel: l10n.chartSemantics(
              values.length,
              formatMinutes(values.last),
            ),
          ),
          const SizedBox(height: USpace.xxl),
          receipt,
          const SizedBox(height: USpace.md),
          SecondaryButton(
            label: l10n.shareReceipt,
            icon: UIcons.share,
            height: USize.chip,
            onPressed: _sharing
                ? null
                : () async {
                    final box = context.findRenderObject() as RenderBox?;
                    setState(() => _sharing = true);
                    try {
                      await shareReceipt(
                        context,
                        receipt: receipt,
                        url: l10n.shareUrl,
                        origin: box == null
                            ? null
                            : box.localToGlobal(Offset.zero) & box.size,
                      );
                    } finally {
                      if (mounted) setState(() => _sharing = false);
                    }
                  },
          ),
        ],
      ),
    );
  }

  String _weekdayLetter(AppLocalizations l10n, DateTime d) =>
      l10n.weekdayLetters.split(',')[d.weekday - 1];
}
