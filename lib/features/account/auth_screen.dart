import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../core/analytics.dart';
import '../../core/theme/unloud_theme.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/choice_widgets.dart';
import '../../core/ui/screen.dart';
import '../../core/ui/u_icon.dart';
import '../../data/auth_service.dart';
import '../../data/device.dart';

enum _AuthMode { signIn, register }

/// Full account sign-in & registration screen (Email/Password, Google, Apple).
class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key, this.returnTo});

  final String? returnTo;

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  _AuthMode _mode = _AuthMode.signIn;
  bool _obscure = true;
  bool _busy = false;
  String? _error;
  String? _notice;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  void _done() {
    if (!mounted) return;
    final dest = widget.returnTo;
    if (dest != null && dest.isNotEmpty) {
      context.go(dest);
    } else if (context.canPop()) {
      context.pop(true);
    } else {
      context.go(Routes.today);
    }
  }

  Future<void> _run(Future<void> Function() action, String analyticsEvent) async {
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      await action();
      Analytics.log(analyticsEvent);
      _done();
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } on Object catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submitEmail() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final auth = ref.read(authBackendProvider);
    if (_mode == _AuthMode.signIn) {
      await _run(
        () async {
          await auth.signInWithEmail(_emailCtrl.text, _passCtrl.text);
        },
        'auth_signin_email',
      );
    } else {
      await _run(
        () async {
          await auth.registerWithEmail(
            _emailCtrl.text,
            _passCtrl.text,
            displayName: _nameCtrl.text,
          );
        },
        'auth_register_email',
      );
    }
  }

  Future<void> _forgotPassword() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() {
        _error = 'Enter your email address first, then tap Forgot password.';
        _notice = null;
      });
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      await ref.read(authBackendProvider).sendPasswordReset(email);
      Analytics.log('auth_password_reset');
      if (mounted) {
        setState(() => _notice = 'Password reset link sent to $email.');
      }
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } on Object catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isIos = ref.watch(isIosProvider);
    final isRegister = _mode == _AuthMode.register;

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
                  onPressed: () {
                    if (context.canPop()) {
                      context.pop(false);
                    } else {
                      context.go(Routes.today);
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: USpace.lg),
            TitleRow(title: isRegister ? 'Create account' : 'Sign in'),
            const SizedBox(height: USpace.xs),
            Text(
              'Keep your Unloud Pro subscription synced across all your devices. Your app usage data always stays on your phone.',
              style: UText.body.copyWith(color: UColors.muted),
            ),
            const SizedBox(height: USpace.xl),
            ChipGroup(
              children: [
                ChipToggle(
                  label: 'Sign in',
                  selected: !isRegister,
                  onTap: _busy
                      ? null
                      : () => setState(() {
                            _mode = _AuthMode.signIn;
                            _error = null;
                            _notice = null;
                          }),
                ),
                ChipToggle(
                  label: 'Create account',
                  selected: isRegister,
                  onTap: _busy
                      ? null
                      : () => setState(() {
                            _mode = _AuthMode.register;
                            _error = null;
                            _notice = null;
                          }),
                ),
              ],
            ),
            const SizedBox(height: USpace.xl),
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (isRegister) ...[
                    TextFormField(
                      controller: _nameCtrl,
                      enabled: !_busy,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Name (optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: USpace.md),
                  ],
                  TextFormField(
                    controller: _emailCtrl,
                    enabled: !_busy,
                    keyboardType: TextInputType.emailAddress,
                    autocorrect: false,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) {
                      final s = (v ?? '').trim();
                      if (s.isEmpty || !s.contains('@') || !s.contains('.')) {
                        return 'Enter a valid email address.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: USpace.md),
                  TextFormField(
                    controller: _passCtrl,
                    enabled: !_busy,
                    obscureText: _obscure,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submitEmail(),
                    decoration: InputDecoration(
                      labelText: 'Password',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        tooltip: _obscure ? 'Show password' : 'Hide password',
                        onPressed: () => setState(() => _obscure = !_obscure),
                        icon: Icon(
                          _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                          size: 20,
                        ),
                      ),
                    ),
                    validator: (v) {
                      final s = v ?? '';
                      if (s.length < 6) {
                        return 'Use at least 6 characters.';
                      }
                      return null;
                    },
                  ),
                  if (!isRegister)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _busy ? null : _forgotPassword,
                        child: const Text('Forgot password?'),
                      ),
                    ),
                  if (_error != null) ...[
                    const SizedBox(height: USpace.sm),
                    Container(
                      padding: const EdgeInsets.all(USpace.md),
                      decoration: BoxDecoration(
                        color: UColors.loud.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(URadius.card),
                        border: Border.all(
                          color: UColors.loud.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        _error!,
                        style: UText.small.copyWith(color: UColors.loud),
                      ),
                    ),
                  ],
                  if (_notice != null) ...[
                    const SizedBox(height: USpace.sm),
                    Container(
                      padding: const EdgeInsets.all(USpace.md),
                      decoration: BoxDecoration(
                        color: UColors.calm.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(URadius.card),
                        border: Border.all(
                          color: UColors.calm.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        _notice!,
                        style: UText.small.copyWith(color: UColors.calm),
                      ),
                    ),
                  ],
                  const SizedBox(height: USpace.lg),
                  PrimaryButton(
                    label: _busy
                        ? 'Please wait…'
                        : (isRegister ? 'Create account' : 'Sign in'),
                    onPressed: _busy ? () {} : _submitEmail,
                  ),
                ],
              ),
            ),
            const SizedBox(height: USpace.xl),
            Row(
              children: [
                const Expanded(child: Divider()),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: USpace.md),
                  child: Text(
                    'OR',
                    style: UText.mono12Caps.copyWith(color: UColors.muted),
                  ),
                ),
                const Expanded(child: Divider()),
              ],
            ),
            const SizedBox(height: USpace.lg),
            SecondaryButton(
              label: 'Continue with Google',
              onPressed: _busy
                  ? () {}
                  : () => _run(
                        () async {
                          await ref
                              .read(authBackendProvider)
                              .linkOrSignInWithGoogle();
                        },
                        'auth_signin_google',
                      ),
            ),
            if (isIos) ...[
              const SizedBox(height: USpace.sm),
              SecondaryButton(
                label: 'Continue with Apple',
                onPressed: _busy
                    ? () {}
                    : () => _run(
                          () async {
                            await ref
                                .read(authBackendProvider)
                                .linkOrSignInWithApple();
                          },
                          'auth_signin_apple',
                        ),
              ),
            ],
            const SizedBox(height: USpace.lg),
            Center(
              child: TextLink(
                label: 'Continue as guest',
                onPressed: _done,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
