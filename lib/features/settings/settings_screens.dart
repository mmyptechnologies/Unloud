import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/routes.dart';
import '../../core/theme/unloud_theme.dart';
import '../../core/ui/rows.dart';
import '../../core/ui/screen.dart';
import '../../core/ui/u_icon.dart';
import '../../data/auth_service.dart';
import '../../data/billing_service.dart';
import '../../data/device.dart';
import '../../l10n/app_localizations.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(authUserProvider).value;
    final isIos = ref.watch(isIosProvider);
    void showMsg(String msg) =>
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    void later() => showMsg(l10n.comingLater);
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
                if (user == null || user.isAnonymous) ...[
                  ValueRow(
                    title: l10n.accountGuest,
                    subtitle: l10n.accountGuestSub,
                    onTap: () async {
                      try {
                        await ref
                            .read(authBackendProvider)
                            .linkOrSignInWithGoogle();
                      } on Object catch (e) {
                        if (context.mounted) showMsg('Sign-in failed: $e');
                      }
                    },
                  ),
                  if (isIos)
                    ValueRow(
                      title: 'Sign in with Apple',
                      onTap: () async {
                        try {
                          await ref
                              .read(authBackendProvider)
                              .linkOrSignInWithApple();
                        } on Object catch (e) {
                          if (context.mounted) showMsg('Sign-in failed: $e');
                        }
                      },
                    ),
                ] else
                  ValueRow(
                    title: user.label,
                    subtitle: 'Sign out',
                    onTap: () => ref.read(authBackendProvider).signOut(),
                  ),
              ],
            ),
            const SizedBox(height: USpace.xxl),
            SectionLabel(l10n.sectionSubscription),
            const SizedBox(height: USpace.sm),
            HairlineList(
              children: [
                ValueRow(
                  title: l10n.restorePurchases,
                  onTap: () async {
                    try {
                      await ref.read(billingBackendProvider).restore();
                      if (context.mounted) {
                        showMsg('Checking store purchases…');
                      }
                    } on Object catch (e) {
                      if (context.mounted) showMsg('Restore failed: $e');
                    }
                  },
                ),
                ValueRow(
                  title: l10n.manageSubscription,
                  onTap: () => launchUrl(
                    Uri.parse(
                      isIos
                          ? 'https://apps.apple.com/account/subscriptions'
                          : 'https://play.google.com/store/account/subscriptions',
                    ),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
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
                ValueRow(
                  title: l10n.privacyPolicy,
                  onTap: () => launchUrl(
                    Uri.parse(
                      'https://mmyptechnologies.github.io/Unloud/privacy.html',
                    ),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
                ValueRow(
                  title: l10n.termsOfService,
                  onTap: () => launchUrl(
                    Uri.parse(
                      'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/',
                    ),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
                ValueRow(title: l10n.contactSupport, onTap: later),
                ValueRow(
                  title: l10n.deleteAccount,
                  titleColor: UColors.loud,
                  onTap: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text(l10n.deleteAccount),
                        content: const Text(
                          'This permanently deletes your Unloud account and entitlement record. Store subscriptions must be cancelled in Google Play or App Store.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: Text(
                              l10n.deleteAccount,
                              style: const TextStyle(color: UColors.loud),
                            ),
                          ),
                        ],
                      ),
                    );
                    if (confirm != true) return;
                    try {
                      await ref.read(authBackendProvider).deleteAccount();
                      if (context.mounted) {
                        showMsg('Account deleted.');
                      }
                    } on Object catch (e) {
                      if (context.mounted) showMsg('Delete failed: $e');
                    }
                  },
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
              '${l10n.version} 0.2.0',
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
            defaultTargetPlatform == TargetPlatform.iOS
                ? 'Subscriptions are billed and managed through your Apple ID in App Store account settings.'
                : l10n.billingInfoBody,
            style: UText.body.copyWith(color: UColors.muted),
          ),
        ],
      ),
    );
  }
}
