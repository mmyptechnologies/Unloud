import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../core/theme/unloud_theme.dart';
import '../../core/ui/rows.dart';
import '../../core/ui/screen.dart';
import '../../core/ui/u_icon.dart';
import '../../l10n/app_localizations.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void later() =>
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.comingLater)));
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
                  onPressed: () => context.pop(),
                ),
              ),
            ),
            const SizedBox(height: USpace.lg),
            TitleRow(title: l10n.settingsTitle),
            const SizedBox(height: USpace.xl),
            SectionLabel(l10n.sectionAccount),
            const SizedBox(height: USpace.sm),
            HairlineList(
              children: [
                ValueRow(
                  title: l10n.accountGuest,
                  subtitle: l10n.accountGuestSub,
                  onTap: later,
                ),
              ],
            ),
            const SizedBox(height: USpace.xxl),
            SectionLabel(l10n.sectionSubscription),
            const SizedBox(height: USpace.sm),
            HairlineList(
              children: [
                ValueRow(title: l10n.restorePurchases, onTap: later),
                ValueRow(title: l10n.manageSubscription, onTap: later),
                ValueRow(
                  title: l10n.billingInfo,
                  onTap: () => context.push(Routes.billingInfo),
                ),
              ],
            ),
            const SizedBox(height: USpace.xxl),
            SectionLabel(l10n.sectionHelp),
            const SizedBox(height: USpace.sm),
            HairlineList(
              children: [
                ValueRow(
                  title: l10n.keepRunningRow,
                  onTap: () => context.push(Routes.keepRunningHelp),
                ),
                ValueRow(
                  title: l10n.blockingCheck,
                  onTap: () => context.push(Routes.blockingCheck),
                ),
                ValueRow(title: l10n.privacyPolicy, onTap: later),
                ValueRow(title: l10n.termsOfService, onTap: later),
                ValueRow(title: l10n.contactSupport, onTap: later),
                ValueRow(
                  title: l10n.deleteAccount,
                  titleColor: UColors.loud,
                  onTap: later,
                ),
                if (kDebugMode)
                  ValueRow(
                    title: l10n.designGallery,
                    onTap: () => context.push(Routes.gallery),
                  ),
                if (kDebugMode)
                  ValueRow(
                    title: 'Blocker test bench',
                    onTap: () => context.push(Routes.blockerDebug),
                  ),
              ],
            ),
            const SizedBox(height: USpace.xxl),
            Text(
              '${l10n.version} 0.1.0',
              textAlign: TextAlign.center,
              style: UText.mono12.copyWith(color: UColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class BillingInfoScreen extends StatelessWidget {
  const BillingInfoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: UScreen(
        top: [
          Align(
            alignment: Alignment.centerLeft,
            child: Transform.translate(
              offset: const Offset(-10, 0),
              child: UIconButton(
                icon: UIcons.back,
                label: l10n.backLabel,
                onPressed: () => context.pop(),
              ),
            ),
          ),
          const SizedBox(height: USpace.lg),
          TitleRow(title: l10n.billingInfoTitle),
          const SizedBox(height: USpace.md),
          Text(
            l10n.billingInfoBody,
            style: UText.body.copyWith(color: UColors.muted),
          ),
        ],
      ),
    );
  }
}
