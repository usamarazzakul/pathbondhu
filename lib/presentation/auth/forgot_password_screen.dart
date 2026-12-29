import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/errors/error_mapper.dart';
import '../shared/study_top_bar.dart';
import '../state/app_providers.dart';
import '../state/preferences_notifier.dart';

/// Two-step password reset flow backed by `/auth/forgot-password` and `/auth/reset-password`.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _emailCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  int _step = 0;
  bool _submitting = false;
  bool _obscurePassword = true;
  String? _errorText;
  Map<String, String> _fieldErrors = const <String, String>{};

  @override
  void dispose() {
    _emailCtrl.dispose();
    _codeCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _runPost(
    String path,
    Map<String, dynamic> body,
    void Function(ScaffoldMessengerState messenger) onSuccess,
  ) async {
    FocusScope.of(context).unfocus();
    final messenger = ScaffoldMessenger.of(context);
    fireHaptic(context, ref, (h) => h.commit);
    setState(() {
      _submitting = true;
      _errorText = null;
      _fieldErrors = const <String, String>{};
    });
    try {
      await ref.read(apiDioProvider).post<dynamic>(path, data: body);
      if (!mounted) return;
      onSuccess(messenger);
    } on DioException catch (e) {
      if (!mounted) return;
      final failure = ErrorMapper.fromDio(e);
      fireHaptic(context, ref, (h) => h.reject);
      setState(() {
        _submitting = false;
        _errorText = failure.message;
        _fieldErrors = failure.fieldErrors;
      });
    } on Object catch (e) {
      if (!mounted) return;
      final failure = ErrorMapper.fromException(e);
      fireHaptic(context, ref, (h) => h.reject);
      setState(() {
        _submitting = false;
        _errorText = failure.message;
        _fieldErrors = failure.fieldErrors;
      });
    }
  }

  Future<void> _requestCode({bool isResend = false}) async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      fireHaptic(context, ref, (h) => h.reject);
      setState(() => _fieldErrors = const <String, String>{'email': 'Enter a valid email address.'});
      return;
    }
    await _runPost('/auth/forgot-password', <String, dynamic>{'email': email}, (messenger) {
      setState(() {
        _submitting = false;
        _step = 1;
      });
      if (isResend) {
        messenger.showSnackBar(const SnackBar(content: Text('A new reset code has been requested.')));
      }
    });
  }

  Future<void> _resetPassword() async {
    final code = _codeCtrl.text.trim();
    final newPassword = _passwordCtrl.text;
    final localErrors = <String, String>{
      if (code.length != 6) 'code': 'Enter the 6-digit code.',
      if (newPassword.length < 8) 'newPassword': 'Use at least 8 characters.',
    };
    if (localErrors.isNotEmpty) {
      fireHaptic(context, ref, (h) => h.reject);
      setState(() => _fieldErrors = localErrors);
      return;
    }
    await _runPost(
      '/auth/reset-password',
      <String, dynamic>{'email': _emailCtrl.text.trim(), 'code': code, 'newPassword': newPassword},
      (messenger) {
        messenger.showSnackBar(const SnackBar(content: Text('Password reset. Sign in with your new password.')));
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/login');
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;
    final shownKeys = _step == 0 ? const {'email'} : const {'code', 'newPassword', 'password'};
    final extraDetails = _fieldErrors.entries.where((e) => !shownKeys.contains(e.key)).map((e) => e.value).join('\n');
    final errorBannerText = _errorText == null ? null : (extraDetails.isEmpty ? _errorText! : '$_errorText\n$extraDetails');

    return Scaffold(
      backgroundColor: colors.canvas,
      appBar: StudyTopBar(
        title: 'Reset password',
        subtitle: _step == 0 ? 'Step 1 of 2 · Request code' : 'Step 2 of 2 · Set new password',
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(spacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Container(
                padding: EdgeInsets.all(spacing.xl),
                decoration: ShapeDecoration(color: colors.surface, shape: shapes.cardShape(side: BorderSide(color: colors.border))),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      _step == 0 ? 'We will send a 6-digit code to your account email.' : 'Enter the 6-digit code and choose a new password.',
                      style: textTheme.bodyMedium?.copyWith(color: colors.inkSecondary),
                    ),
                    SizedBox(height: spacing.lg),
                    if (_step == 1) ...<Widget>[
                      _NoticeBanner(icon: Icons.mark_email_read_outlined, background: colors.primarySoft, foreground: colors.primary, text: 'Code requested for ${_emailCtrl.text.trim()}'),
                      SizedBox(height: spacing.md),
                    ],
                    if (errorBannerText != null) ...<Widget>[
                      Semantics(
                        liveRegion: true,
                        child: _NoticeBanner(icon: Icons.error_outline_rounded, background: colors.statusErrorSoft, foreground: colors.statusError, text: errorBannerText),
                      ),
                      SizedBox(height: spacing.md),
                    ],
                    if (_step == 0) ...<Widget>[
                      TextField(
                        controller: _emailCtrl,
                        enabled: !_submitting,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _submitting ? null : _requestCode(),
                        decoration: InputDecoration(labelText: 'Email', prefixIcon: const ExcludeSemantics(child: Icon(Icons.mail_outline_rounded)), errorText: _fieldErrors['email']),
                      ),
                      SizedBox(height: spacing.lg),
                      _SubmitButton(label: 'Send reset code', loading: _submitting, onPressed: _requestCode),
                    ] else ...<Widget>[
                      TextField(
                        controller: _codeCtrl,
                        enabled: !_submitting,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                        decoration: InputDecoration(labelText: '6-digit code', prefixIcon: const ExcludeSemantics(child: Icon(Icons.pin_outlined)), errorText: _fieldErrors['code']),
                      ),
                      SizedBox(height: spacing.md),
                      TextField(
                        controller: _passwordCtrl,
                        enabled: !_submitting,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _submitting ? null : _resetPassword(),
                        decoration: InputDecoration(
                          labelText: 'New password',
                          helperText: 'At least 8 characters',
                          prefixIcon: const ExcludeSemantics(child: Icon(Icons.lock_outline_rounded)),
                          errorText: _fieldErrors['newPassword'] ?? _fieldErrors['password'],
                          suffixIcon: Semantics(
                            button: true,
                            label: _obscurePassword ? 'Show password' : 'Hide password',
                            child: Tooltip(
                              message: _obscurePassword ? 'Show password' : 'Hide password',
                              child: InkWell(
                                onTap: () => setState(() => _obscurePassword = !_obscurePassword),
                                customBorder: shapes.pillShape(),
                                child: SizedBox(
                                  width: spacing.touchTarget,
                                  height: spacing.touchTarget,
                                  child: ExcludeSemantics(child: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined)),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: spacing.lg),
                      _SubmitButton(label: 'Reset password', loading: _submitting, onPressed: _resetPassword),
                      SizedBox(height: spacing.sm),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        children: <Widget>[
                          TextButton(
                            onPressed: _submitting ? null : () => setState(() {
                              _step = 0;
                              _errorText = null;
                              _fieldErrors = const <String, String>{};
                            }),
                            child: const Text('Change email'),
                          ),
                          TextButton(onPressed: _submitting ? null : () => _requestCode(isResend: true), child: const Text('Resend code')),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NoticeBanner extends StatelessWidget {
  const _NoticeBanner({required this.icon, required this.background, required this.foreground, required this.text});
  final IconData icon;
  final Color background, foreground;
  final String text;

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    return Container(
      padding: EdgeInsets.all(spacing.md),
      decoration: ShapeDecoration(color: background, shape: AppShapes.of(context).controlShape(side: BorderSide(color: foreground))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ExcludeSemantics(child: Icon(icon, size: 18, color: foreground)),
          SizedBox(width: spacing.sm),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: foreground))),
        ],
      ),
    );
  }
}

class _SubmitButton extends StatelessWidget {
  const _SubmitButton({required this.label, required this.loading, required this.onPressed});
  final String label;
  final bool loading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return ElevatedButton(
      onPressed: loading ? null : onPressed,
      child: loading
          ? SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: colors.onPrimary, semanticsLabel: label))
          : Text(label),
    );
  }
}
