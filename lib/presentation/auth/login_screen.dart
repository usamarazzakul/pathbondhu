import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_motion.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/constants.dart';
import '../shared/brand_mark.dart';
import '../state/auth_notifier.dart';
import '../state/preferences_notifier.dart';

/// Editorial Daylight Study sign-in and account creation screen.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _isRegister = false;
  bool _obscurePassword = true;
  bool _submitting = false;
  String? _errorText;
  Map<String, String> _fieldErrors = const <String, String>{};

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _setMode(bool register) {
    if (_submitting || _isRegister == register) return;
    fireHaptic(context, ref, (h) => h.select);
    setState(() {
      _isRegister = register;
      _errorText = null;
      _fieldErrors = const <String, String>{};
    });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    fireHaptic(context, ref, (h) => h.commit);
    setState(() {
      _submitting = true;
      _errorText = null;
      _fieldErrors = const <String, String>{};
    });
    final notifier = ref.read(authProvider.notifier);
    final failure = _isRegister
        ? await notifier.register(
            name: _nameCtrl.text,
            email: _emailCtrl.text,
            password: _passwordCtrl.text,
          )
        : await notifier.login(email: _emailCtrl.text, password: _passwordCtrl.text);
    if (!mounted) return;
    if (failure != null) fireHaptic(context, ref, (h) => h.reject);
    setState(() {
      _submitting = false;
      _errorText = failure?.message;
      _fieldErrors = failure?.fieldErrors ?? const <String, String>{};
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final motion = AppMotion.of(context);
    final textTheme = Theme.of(context).textTheme;
    final shownKeys = _isRegister ? const {'name', 'email', 'password'} : const {'email', 'password'};
    final extraDetails = _fieldErrors.entries.where((e) => !shownKeys.contains(e.key)).map((e) => e.value).toList();

    return Scaffold(
      backgroundColor: colors.canvas,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(spacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const Center(child: PathBondhuMark(size: 56)),
                  SizedBox(height: spacing.md),
                  Text(AppConstants.appName, style: textTheme.headlineLarge, textAlign: TextAlign.center),
                  SizedBox(height: spacing.xs),
                  Text('Keep learning, even when your connection drops.', style: textTheme.bodyMedium?.copyWith(color: colors.inkSecondary), textAlign: TextAlign.center),
                  SizedBox(height: spacing.xl),
                  _ModeToggle(isRegister: _isRegister, enabled: !_submitting, onSelect: _setMode),
                  SizedBox(height: spacing.lg),
                  Container(
                    padding: EdgeInsets.all(spacing.xl),
                    decoration: ShapeDecoration(color: colors.surface, shape: shapes.cardShape(side: BorderSide(color: colors.border))),
                    child: AutofillGroup(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          if (_errorText != null) ...<Widget>[
                            _ErrorBanner(message: _errorText!, details: extraDetails),
                            SizedBox(height: spacing.md),
                          ],
                          AnimatedSize(
                            duration: AppMotion.resolve(context, motion.normal),
                            curve: motion.enterCurve,
                            alignment: Alignment.topCenter,
                            child: _isRegister
                                ? Padding(
                                    padding: EdgeInsets.only(bottom: spacing.md),
                                    child: TextField(
                                      controller: _nameCtrl,
                                      enabled: !_submitting,
                                      textCapitalization: TextCapitalization.words,
                                      autofillHints: const <String>[AutofillHints.name],
                                      textInputAction: TextInputAction.next,
                                      decoration: InputDecoration(labelText: 'Full name', prefixIcon: const ExcludeSemantics(child: Icon(Icons.person_outline_rounded)), errorText: _fieldErrors['name']),
                                    ),
                                  )
                                : const SizedBox.shrink(),
                          ),
                          TextField(
                            controller: _emailCtrl,
                            enabled: !_submitting,
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const <String>[AutofillHints.email],
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(labelText: 'Email', prefixIcon: const ExcludeSemantics(child: Icon(Icons.mail_outline_rounded)), errorText: _fieldErrors['email']),
                          ),
                          SizedBox(height: spacing.md),
                          TextField(
                            controller: _passwordCtrl,
                            enabled: !_submitting,
                            obscureText: _obscurePassword,
                            autofillHints: <String>[_isRegister ? AutofillHints.newPassword : AutofillHints.password],
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _submitting ? null : _submit(),
                            decoration: InputDecoration(
                              labelText: 'Password',
                              prefixIcon: const ExcludeSemantics(child: Icon(Icons.lock_outline_rounded)),
                              errorText: _fieldErrors['password'],
                              suffixIcon: _PasswordToggle(obscured: _obscurePassword, onTap: () => setState(() => _obscurePassword = !_obscurePassword)),
                            ),
                          ),
                          if (!_isRegister)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(onPressed: _submitting ? null : () => context.push('/forgot-password'), child: const Text('Forgot password?')),
                            )
                          else
                            SizedBox(height: spacing.lg),
                          ElevatedButton(
                            onPressed: _submitting ? null : _submit,
                            child: _submitting
                                ? SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: colors.onPrimary, semanticsLabel: _isRegister ? 'Creating account' : 'Signing in'))
                                : Text(_isRegister ? 'Create account' : 'Sign in'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: spacing.lg),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      ExcludeSemantics(child: Icon(Icons.offline_pin_outlined, size: 16, color: colors.inkSecondary)),
                      SizedBox(width: spacing.xs),
                      Flexible(child: Text('Offline-first study companion · Progress saves locally.', style: textTheme.bodySmall, textAlign: TextAlign.center)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeToggle extends StatelessWidget {
  const _ModeToggle({required this.isRegister, required this.enabled, required this.onSelect});
  final bool isRegister, enabled;
  final ValueChanged<bool> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final motion = AppMotion.of(context);
    final textTheme = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: ShapeDecoration(color: colors.surfaceMuted, shape: shapes.pillShape(side: BorderSide(color: colors.border))),
      child: Padding(
        padding: EdgeInsets.all(spacing.xs),
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: AnimatedAlign(
                duration: AppMotion.resolve(context, motion.normal),
                curve: motion.enterCurve,
                alignment: isRegister ? Alignment.centerRight : Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: 0.5,
                  heightFactor: 1.0,
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: colors.surface,
                      shape: shapes.pillShape(side: BorderSide(color: colors.border)),
                      shadows: <BoxShadow>[BoxShadow(color: colors.shadowTint, blurRadius: 8, offset: const Offset(0, 2))],
                    ),
                  ),
                ),
              ),
            ),
            Row(
              children: <Widget>[
                for (final item in const <(bool, String)>[(false, 'Sign in'), (true, 'Create account')])
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: isRegister == item.$1,
                      child: InkWell(
                        onTap: enabled ? () => onSelect(item.$1) : null,
                        customBorder: shapes.pillShape(),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: spacing.touchTarget),
                          child: Center(
                            child: Text(item.$2, style: textTheme.labelLarge?.copyWith(color: isRegister == item.$1 ? colors.inkPrimary : colors.inkSecondary)),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PasswordToggle extends StatelessWidget {
  const _PasswordToggle({required this.obscured, required this.onTap});
  final bool obscured;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    final label = obscured ? 'Show password' : 'Hide password';
    return Semantics(
      button: true,
      label: label,
      child: Tooltip(
        message: label,
        child: InkWell(
          onTap: onTap,
          customBorder: AppShapes.of(context).pillShape(),
          child: SizedBox(
            width: spacing.touchTarget,
            height: spacing.touchTarget,
            child: ExcludeSemantics(child: Icon(obscured ? Icons.visibility_outlined : Icons.visibility_off_outlined)),
          ),
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.details});
  final String message;
  final List<String> details;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.statusError);
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: EdgeInsets.all(spacing.md),
        decoration: ShapeDecoration(color: colors.statusErrorSoft, shape: AppShapes.of(context).controlShape(side: BorderSide(color: colors.statusError))),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ExcludeSemantics(child: Icon(Icons.error_outline_rounded, size: 18, color: colors.statusError)),
            SizedBox(width: spacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[Text(message, style: style), for (final d in details) Text('• $d', style: style)],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
