import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/constants.dart';
import '../state/auth_notifier.dart';

/// Clean sign-in / create-account screen with inline typed failure messages.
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

  Future<void> _submit() async {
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
        : await notifier.login(
            email: _emailCtrl.text,
            password: _passwordCtrl.text,
          );

    if (!mounted) return;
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
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(spacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  ExcludeSemantics(
                    child: Icon(
                      Icons.menu_book_rounded,
                      size: 44,
                      color: colors.primary,
                    ),
                  ),
                  SizedBox(height: spacing.md),
                  Text(
                    AppConstants.appName,
                    style: textTheme.headlineLarge,
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: spacing.xs),
                  Text(
                    'Keep learning, even when your connection drops.',
                    style: textTheme.bodyMedium?.copyWith(color: colors.inkSecondary),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: spacing.xl),
                  if (_errorText != null) ...<Widget>[
                    Semantics(
                      liveRegion: true,
                      child: Container(
                        padding: EdgeInsets.all(spacing.md),
                        decoration: ShapeDecoration(
                          color: colors.statusErrorSoft,
                          shape: shapes.controlShape(
                            side: BorderSide(color: colors.statusError),
                          ),
                        ),
                        child: Text(
                          _errorText!,
                          style: textTheme.bodySmall?.copyWith(color: colors.statusError),
                        ),
                      ),
                    ),
                    SizedBox(height: spacing.md),
                  ],
                  if (_isRegister) ...<Widget>[
                    TextField(
                      controller: _nameCtrl,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: 'Full name',
                        errorText: _fieldErrors['name'],
                      ),
                    ),
                    SizedBox(height: spacing.md),
                  ],
                  TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: 'Email',
                      errorText: _fieldErrors['email'],
                    ),
                  ),
                  SizedBox(height: spacing.md),
                  TextField(
                    controller: _passwordCtrl,
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submitting ? null : _submit(),
                    decoration: InputDecoration(
                      labelText: 'Password',
                      errorText: _fieldErrors['password'],
                    ),
                  ),
                  SizedBox(height: spacing.lg),
                  ElevatedButton(
                    onPressed: _submitting ? null : _submit,
                    child: _submitting
                        ? SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: colors.onPrimary,
                            ),
                          )
                        : Text(_isRegister ? 'Create account' : 'Sign in'),
                  ),
                  SizedBox(height: spacing.md),
                  TextButton(
                    onPressed: _submitting
                        ? null
                        : () => setState(() {
                            _isRegister = !_isRegister;
                            _errorText = null;
                          }),
                    child: Text(
                      _isRegister
                          ? 'Already have an account? Sign in'
                          : 'New here? Create a student account',
                    ),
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
