import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/routes.dart';
import '../../core/theme/unloud_theme.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/rows.dart';
import '../../core/ui/screen.dart';
import '../../core/ui/u_icon.dart';
import '../../data/auth_service.dart';
import '../../data/billing_service.dart';
import '../../data/device.dart';
import '../../data/entitlement_service.dart';

/// Account profile, security, linked providers, and active Pro membership details.
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  String _formatDate(DateTime d) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authUserProvider).value;
    final ent = ref.watch(entitlementProvider).value;
    final isIos = ref.watch(isIosProvider);
    final auth = ref.read(authBackendProvider);

    void msg(String text) =>
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

    final isGuest = user == null || user.isAnonymous;
    final isPro = ent?.pro ?? false;
    final storeUrl = isIos
        ? 'https://apps.apple.com/account/subscriptions'
        : 'https://play.google.com/store/account/subscriptions';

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
                  label: 'Back',
                  onPressed: () => context.pop(),
                ),
              ),
            ),
            const SizedBox(height: USpace.lg),
            const TitleRow(title: 'Account'),
            const SizedBox(height: USpace.xl),
            SectionLabel('Profile'),
            const SizedBox(height: USpace.sm),
            HairlineList(
              children: [
                if (isGuest)
                  ValueRow(
                    title: 'Guest account',
                    subtitle: 'Sign in to sync your plan on a new phone',
                    onTap: () => context.push(Routes.auth),
                  )
                else ...[
                  ValueRow(
                    title: user.displayName ?? 'Unloud member',
                    subtitle: user.email ?? user.providersSummary,
                    onTap: () {},
                  ),
                  ValueRow(
                    title: 'Sign-in methods',
                    value: user.providersSummary,
                    onTap: () {},
                  ),
                  if (user.hasEmailPassword)
                    ValueRow(
                      title: 'Email verification',
                      value: user.emailVerified ? 'Verified' : 'Unverified',
                      onTap: user.emailVerified
                          ? null
                          : () async {
                              try {
                                await auth.sendEmailVerification();
                                if (context.mounted) {
                                  msg('Verification email sent.');
                                }
                              } on AuthFailure catch (e) {
                                if (context.mounted) msg(e.message);
                              }
                            },
                    ),
                  if (user.hasEmailPassword && user.email != null)
                    ValueRow(
                      title: 'Reset password',
                      onTap: () async {
                        try {
                          await auth.sendPasswordReset(user.email!);
                          if (context.mounted) {
                            msg('Password reset link sent to ${user.email}.');
                          }
                        } on AuthFailure catch (e) {
                          if (context.mounted) msg(e.message);
                        }
                      },
                    ),
                ],
              ],
            ),
            if (isGuest) ...[
              const SizedBox(height: USpace.md),
              PrimaryButton(
                label: 'Sign in or create account',
                onPressed: () => context.push(Routes.auth),
              ),
            ],
            const SizedBox(height: USpace.xxl),
            SectionLabel('Membership'),
            const SizedBox(height: USpace.sm),
            HairlineList(
              children: [
                ValueRow(
                  title: 'Plan',
                  value: isPro
                      ? (ent?.plan == 'monthly'
                          ? 'Pro · Monthly'
                          : 'Pro · Yearly')
                      : 'Free',
                  onTap: () {},
                ),
                if (isPro && ent?.status != null)
                  ValueRow(
                    title: 'Status',
                    value: ent!.statusLabel,
                    onTap: () {},
                  ),
                if (isPro && ent?.expiresAt != null)
                  ValueRow(
                    title: ent!.status == 'trial' ? 'Trial ends' : 'Renews / ends',
                    value: _formatDate(ent.expiresAt!),
                    onTap: () {},
                  ),
                if (isPro && ent?.source != null)
                  ValueRow(
                    title: 'Billed through',
                    value: switch (ent!.source) {
                      'apple' => 'App Store',
                      'play' => 'Google Play',
                      _ => ent.source!,
                    },
                    onTap: () {},
                  ),
                ValueRow(
                  title: 'Restore purchases',
                  onTap: () async {
                    try {
                      await ref.read(billingBackendProvider).restore();
                      if (context.mounted) {
                        msg('Checking store purchases…');
                      }
                    } on Object catch (e) {
                      if (context.mounted) msg('Restore failed: $e');
                    }
                  },
                ),
                if (isPro)
                  ValueRow(
                    title: 'Manage subscription',
                    onTap: () => launchUrl(
                      Uri.parse(storeUrl),
                      mode: LaunchMode.externalApplication,
                    ),
                  )
                else
                  ValueRow(
                    title: 'Upgrade to Unloud Pro',
                    onTap: () => context.push('${Routes.paywall}?source=account'),
                  ),
              ],
            ),
            if (!isGuest) ...[
              const SizedBox(height: USpace.xxl),
              SectionLabel('Security'),
              const SizedBox(height: USpace.sm),
              HairlineList(
                children: [
                  if (!user.hasGoogle)
                    ValueRow(
                      title: 'Link Google account',
                      onTap: () async {
                        try {
                          await auth.linkOrSignInWithGoogle();
                          if (context.mounted) msg('Google account linked.');
                        } on AuthFailure catch (e) {
                          if (context.mounted) msg(e.message);
                        }
                      },
                    ),
                  if (isIos && !user.hasApple)
                    ValueRow(
                      title: 'Link Apple account',
                      onTap: () async {
                        try {
                          await auth.linkOrSignInWithApple();
                          if (context.mounted) msg('Apple account linked.');
                        } on AuthFailure catch (e) {
                          if (context.mounted) msg(e.message);
                        }
                      },
                    ),
                  ValueRow(
                    title: 'Sign out',
                    onTap: () async {
                      await auth.signOut();
                      if (context.mounted) msg('Signed out.');
                    },
                  ),
                  ValueRow(
                    title: 'Delete account',
                    titleColor: UColors.loud,
                    onTap: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Delete account'),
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
                              child: const Text(
                                'Delete account',
                                style: TextStyle(color: UColors.loud),
                              ),
                            ),
                          ],
                        ),
                      );
                      if (ok != true) return;
                      try {
                        await auth.deleteAccount();
                        if (context.mounted) {
                          msg('Account deleted.');
                          if (GoRouter.maybeOf(context)?.canPop() ?? false) {
                            context.pop();
                          }
                        }
                      } on AuthFailure catch (e) {
                        if (context.mounted) msg(e.message);
                      }
                    },
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
