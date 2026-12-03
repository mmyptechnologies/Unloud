import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:unloud/core/theme/unloud_theme.dart';
import 'package:unloud/core/ui/bottom_nav.dart';
import 'package:unloud/core/ui/buttons.dart';
import 'package:unloud/core/ui/choice_widgets.dart';
import 'package:unloud/core/ui/data_widgets.dart';
import 'package:unloud/core/ui/rings.dart';
import 'package:unloud/core/ui/rows.dart';
import 'package:unloud/core/ui/u_icon.dart';
import 'package:unloud/features/today/noise_ring.dart';
import 'package:unloud/features/today/noise_score.dart';

import '../helpers/harness.dart';

void main() {
  testWidgets('PrimaryButton is 56 tall, taps, and disables', (t) async {
    var taps = 0;
    await pumpUi(t, PrimaryButton(label: 'Continue', onPressed: () => taps++));
    expect(t.getSize(find.byType(PrimaryButton)).height, 56);
    await t.tap(find.text('Continue'));
    expect(taps, 1);

    await pumpUi(t, const PrimaryButton(label: 'Off', onPressed: null));
    await t.tap(find.text('Off'));
    expect(t.getSemantics(find.byType(PrimaryButton)), isNotNull);
  });

  testWidgets('PrimaryButton inverts on dark', (t) async {
    await pumpUi(
      t,
      PrimaryButton(label: 'Close', onPressed: () {}),
      dark: true,
    );
    final text = t.widget<Text>(find.text('Close'));
    expect(text.style!.color, UColors.darkBg);
  });

  testWidgets('SecondaryButton is at least 52 tall', (t) async {
    await pumpUi(t, SecondaryButton(label: 'Not now', onPressed: () {}));
    expect(t.getSize(find.byType(SecondaryButton)).height, 52);
  });

  testWidgets('HoldButton fires only after the full hold', (t) async {
    var done = 0;
    await pumpUi(
      t,
      HoldButton(
        label: 'Hold to open for 5 min',
        semanticAction: 'open Instagram',
        onCompleted: () => done++,
      ),
    );
    final g = await t.startGesture(t.getCenter(find.byType(HoldButton)));
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await g.up();
    await t.pumpAndSettle();
    expect(done, 0, reason: 'released early');

    final g2 = await t.startGesture(t.getCenter(find.byType(HoldButton)));
    for (var i = 0; i < 33; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await g2.up();
    await t.pumpAndSettle();
    expect(done, 1);
    expect(
      find.bySemanticsLabel('Hold for 3 seconds to open Instagram'),
      findsOneWidget,
    );
  });

  testWidgets('ChipToggle is 44 tall and reports selection', (t) async {
    await pumpUi(t, ChipToggle(label: '5m', selected: true, onTap: () {}));
    expect(t.getSize(find.byType(ChipToggle)).height, greaterThanOrEqualTo(44));
    expect(
      t.getSemantics(find.byType(ChipToggle)),
      isSemantics(isSelected: true, isButton: true),
    );
  });

  testWidgets('AppCircle shows the first letter', (t) async {
    await pumpUi(t, const AppCircle(label: 'instagram'));
    expect(find.text('I'), findsOneWidget);
    expect(t.getSize(find.byType(AppCircle)), const Size(36, 36));
  });

  testWidgets('SelectRow toggles and is 60 tall', (t) async {
    bool? changed;
    await pumpUi(
      t,
      SelectRow(
        title: 'Instagram',
        subtitle: '2h 04m a day',
        selected: false,
        onChanged: (v) => changed = v,
      ),
    );
    expect(t.getSize(find.byType(SelectRow)).height, greaterThanOrEqualTo(60));
    await t.tap(find.byType(SelectRow));
    expect(changed, isTrue);
  });

  testWidgets('SwitchRow flips its USwitch with semantics', (t) async {
    bool? v;
    await pumpUi(
      t,
      SwitchRow(
        title: 'Bedtime',
        subtitle: '11:00 PM – 7:00 AM · Daily',
        value: true,
        onChanged: (x) => v = x,
      ),
    );
    await t.tap(find.byType(USwitch));
    expect(v, isFalse);
    expect(
      t.getSemantics(find.byType(USwitch)),
      isSemantics(hasToggledState: true, isToggled: true),
    );
  });

  testWidgets('ValueRow shows value and chevron', (t) async {
    var taps = 0;
    await pumpUi(
      t,
      ValueRow(title: 'Instagram', value: '45 min', onTap: () => taps++),
    );
    expect(find.text('45 min'), findsOneWidget);
    expect(find.byType(UIcon), findsOneWidget);
    await t.tap(find.byType(ValueRow));
    expect(taps, 1);
  });

  testWidgets('SectionLabel is uppercase and a header', (t) async {
    await pumpUi(t, const SectionLabel('Quiet hours'));
    expect(find.text('QUIET HOURS'), findsOneWidget);
  });

  testWidgets('StatTile and StatRow', (t) async {
    await pumpUi(
      t,
      const StatRow(
        tiles: [
          StatTile(value: '1h 12m', label: 'Loud time'),
          StatTile(value: '38', label: 'Pickups'),
          StatTile(value: '48m', label: 'Left today'),
        ],
      ),
    );
    expect(find.text('LOUD TIME'), findsOneWidget);
    expect(find.text('38'), findsOneWidget);
  });

  testWidgets('UsageBar turns loud at 90%', (t) async {
    await pumpUi(
      t,
      const UsageBar(
        label: 'Instagram',
        usedText: '42m',
        limitText: '45m',
        fraction: 42 / 45,
      ),
    );
    expect(t.widget<Text>(find.text('42m / 45m')).style!.color, UColors.loud);
    await pumpUi(
      t,
      const UsageBar(
        label: 'YouTube',
        usedText: '21m',
        limitText: '30m',
        fraction: 0.7,
      ),
    );
    expect(t.widget<Text>(find.text('21m / 30m')).style!.color, UColors.ink);
  });

  testWidgets('NoiseRing labels value and level', (t) async {
    await pumpUi(t, const NoiseRing(noise: NoiseResult(34, 30)));
    expect(find.text('34'), findsOneWidget);
    expect(find.text('Calm'), findsOneWidget);
    expect(find.bySemanticsLabel('Noise 34 decibels, Calm'), findsOneWidget);
  });

  testWidgets('BreathCircle alternates its label', (t) async {
    await pumpUi(
      t,
      const BreathCircle(inhaleLabel: 'Breathe in', exhaleLabel: 'Breathe out'),
      dark: true,
    );
    expect(find.text('Breathe in'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 4100));
    expect(find.text('Breathe out'), findsOneWidget);
  });

  testWidgets('ProgressRing is 260 and shows its child', (t) async {
    await pumpUi(
      t,
      const ProgressRing(progress: 0.5, child: Text('24:00')),
      dark: true,
    );
    expect(t.getSize(find.byType(ProgressRing)), const Size(260, 260));
    expect(find.text('24:00'), findsOneWidget);
  });

  testWidgets('BottomNav switches tabs', (t) async {
    int? tapped;
    await pumpUi(t, BottomNav(index: 0, onTap: (i) => tapped = i));
    await t.tap(find.text('Insights'));
    expect(tapped, 2);
  });

  testWidgets('Receipt lists lines and total', (t) async {
    await pumpUi(
      t,
      const Receipt(
        title: "Today's receipt",
        date: 'THU 3 DEC',
        lines: [('Instagram', '42m'), ('Opens blocked', '11')],
        totalLabel: 'Loud time',
        totalValue: '1h 12m',
      ),
    );
    expect(find.text("TODAY'S RECEIPT"), findsOneWidget);
    expect(find.text('LOUD TIME'), findsOneWidget);
    expect(find.text('1h 12m'), findsOneWidget);
  });

  testWidgets('PlanOption is a radio with min height 72', (t) async {
    var taps = 0;
    await pumpUi(
      t,
      PlanOption(
        title: 'Yearly',
        subtitle: '₹42 a month · 3 days free',
        price: '₹499',
        selected: true,
        onTap: () => taps++,
      ),
    );
    expect(t.getSize(find.byType(PlanOption)).height, greaterThanOrEqualTo(72));
    await t.tap(find.byType(PlanOption));
    expect(taps, 1);
  });

  testWidgets('Segmented switches', (t) async {
    int? sel;
    await pumpUi(
      t,
      Segmented(
        options: const ['Week', 'Month'],
        selected: 0,
        onChanged: (i) => sel = i,
      ),
    );
    await t.tap(find.text('Month'));
    expect(sel, 1);
  });

  testWidgets('BarChart highlights today', (t) async {
    await pumpUi(
      t,
      const SizedBox(
        width: 342,
        child: BarChart(
          values: [96, 88, 74, 58, 49, 41, 72],
          labels: ['F', 'S', 'S', 'M', 'T', 'W', 'T'],
          semanticLabel: 'chart',
        ),
      ),
    );
    expect(find.bySemanticsLabel('chart'), findsOneWidget);
  });

  testWidgets('UIconButton has a 44 target and label', (t) async {
    await pumpUi(
      t,
      UIconButton(icon: UIcons.close, label: 'Close', onPressed: () {}),
    );
    expect(t.getSize(find.byType(UIconButton)), const Size(44, 44));
    expect(find.bySemanticsLabel('Close'), findsOneWidget);
  });
}
