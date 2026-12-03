import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/onboarding_state.dart';
import '../../app/routes.dart';
import '../../core/theme/unloud_theme.dart';
import '../../core/ui/rows.dart';
import '../../core/ui/screen.dart';
import '../../core/ui/u_icon.dart';
import '../../data/providers.dart';
import '../../l10n/app_localizations.dart';

/// Debug-only list of every screen, for side-by-side design checks.
class GalleryScreen extends ConsumerWidget {
  const GalleryScreen({super.key});

  static const entries = <(String, String)>[
    ('00 Welcome', Routes.welcome),
    ('Usage access explainer', Routes.onboardingUsage),
    ('01 Pick loud apps', Routes.onboardingApps),
    ('Display over apps explainer', Routes.onboardingOverlay),
    ('Notifications explainer', Routes.onboardingNotifications),
    ('Keep Unloud running', Routes.onboardingKeepRunning),
    ('02 Paywall', Routes.paywall),
    ('03 Today', Routes.today),
    ('04 Pause: daily limit', '/debug/pause/limit'),
    ('04 Pause: quiet hours (strict)', '/debug/pause/quietHours'),
    ('04 Pause: going quiet (no unlocks)', '/debug/pause/focus'),
    ('Go quiet setup', Routes.focusSetup),
    ('05 Go quiet running', Routes.focusRunning),
    ('06 Quiet rules', Routes.rules),
    ('Edit quiet hours', '/rules/quiet/bed'),
    ('New quiet hours', '/rules/quiet/new'),
    ('Edit daily limit', '/rules/limit/com.instagram.android'),
    ('07 Insights', Routes.insights),
    ('Settings', Routes.settings),
    ('Billing info', Routes.billingInfo),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            USpace.screenX,
            USpace.lg,
            USpace.screenX,
            USpace.section,
          ),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Transform.translate(
                offset: const Offset(-10, 0),
                child: UIconButton(
                  icon: UIcons.back,
                  label: l10n.backLabel,
                  onPressed: () => context.canPop()
                      ? context.pop()
                      : context.go(Routes.welcome),
                ),
              ),
            ),
            const SizedBox(height: USpace.lg),
            TitleRow(title: l10n.galleryTitle),
            const SizedBox(height: USpace.sm),
            Text(
              l10n.galleryBody,
              style: UText.body.copyWith(color: UColors.muted),
            ),
            const SizedBox(height: USpace.xl),
            HairlineList(
              children: [
                for (final (name, route) in entries)
                  ValueRow(
                    title: name,
                    onTap: () {
                      // Screens past onboarding need the gate open.
                      ref.read(onboardingDoneProvider.notifier).complete();
                      if (route == Routes.focusRunning &&
                          ref.read(focusProvider) == null) {
                        // Matches the design: 24:00 left of 50:00, strict.
                        ref
                            .read(focusProvider.notifier)
                            .start(
                              label: l10n.focusDefaultLabel,
                              minutes: 50,
                              strict: true,
                              startedAt: ref
                                  .read(clockProvider)()
                                  .subtract(const Duration(minutes: 26)),
                            );
                      }
                      context.push(route);
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
