/// Action the UI or sync engine should take for a typed [Failure].
enum FailureAction {
  retry,
  resetCursorAndSync,
  refreshToken,
  relogin,
  showInline,
  refreshPlayback,
  restartGoogleAuth,
  startCheckout,
  hideOrEnroll,
  removeLocal,
  reload,
  pickAnotherFile,
  showFieldErrors,
  waitRetryAfter,
  hideFeature,
}

/// Typed, user-safe error value produced by `ErrorMapper`.
/// Never exposes raw stack traces or `e.toString()` to students.
final class Failure {
  const Failure({
    required this.code,
    required this.message,
    required this.action,
    this.statusCode,
    this.requestId,
    this.retryAfterSeconds,
    this.fieldErrors = const <String, String>{},
  });

  final String code;
  final String message;
  final FailureAction action;
  final int? statusCode;
  final String? requestId;
  final int? retryAfterSeconds;
  final Map<String, String> fieldErrors;

  bool get isRetryable =>
      action == FailureAction.retry || action == FailureAction.waitRetryAfter;

  bool get requiresLogin => action == FailureAction.relogin;

  @override
  String toString() => 'Failure(code: $code, status: $statusCode, action: $action)';
}
