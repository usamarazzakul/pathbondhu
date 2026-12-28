import 'failure.dart';

/// Maps LMS API string error codes and HTTP statuses to [FailureAction].
abstract final class ErrorCodes {
  static FailureAction actionFor(String code, int? statusCode) {
    switch (code) {
      case 'INVALID_CURSOR':
        return FailureAction.resetCursorAndSync;
      case 'TOKEN_EXPIRED':
        return FailureAction.refreshToken;
      case 'TOKEN_MISSING':
      case 'TOKEN_INVALID':
      case 'SESSION_REVOKED':
      case 'REFRESH_TOKEN_INVALID':
      case 'REFRESH_TOKEN_REUSED':
        return FailureAction.relogin;
      case 'INVALID_CREDENTIALS':
        return FailureAction.showInline;
      case 'MEDIA_URL_EXPIRED':
        return FailureAction.refreshPlayback;
      case 'GOOGLE_TOKEN_INVALID':
        return FailureAction.restartGoogleAuth;
      case 'PAYMENT_REQUIRED':
        return FailureAction.startCheckout;
      case 'FORBIDDEN':
      case 'NOT_ENROLLED':
      case 'ACCOUNT_DISABLED':
        return FailureAction.hideOrEnroll;
      case 'NOT_FOUND':
        return FailureAction.removeLocal;
      case 'REVISION_CONFLICT':
      case 'EMAIL_TAKEN':
      case 'ID_TAKEN':
      case 'INVALID_STATE_TRANSITION':
      case 'COURSE_HAS_STUDENTS':
      case 'MEDIA_IN_USE':
      case 'NO_ATTEMPTS_LEFT':
      case 'ATTEMPT_CLOSED':
      case 'ALREADY_GRADED':
      case 'ALREADY_ENROLLED':
      case 'COURSE_IS_FREE':
      case 'COURSE_NOT_COMPLETED':
        return FailureAction.reload;
      case 'FILE_TOO_LARGE':
      case 'PAYLOAD_TOO_LARGE':
      case 'UNSUPPORTED_MEDIA':
        return FailureAction.pickAnotherFile;
      case 'VALIDATION_ERROR':
      case 'COURSE_EMPTY':
      case 'INVALID_MEDIA':
      case 'INVALID_ORDER':
      case 'CODE_INVALID':
        return FailureAction.showFieldErrors;
      case 'RATE_LIMITED':
        return FailureAction.waitRetryAfter;
      case 'FEATURE_NOT_CONFIGURED':
        return FailureAction.hideFeature;
      case 'INTERNAL_ERROR':
      case 'PAYMENT_GATEWAY_ERROR':
        return FailureAction.retry;
    }
    return switch (statusCode) {
      401 => FailureAction.relogin,
      402 => FailureAction.startCheckout,
      403 => FailureAction.hideOrEnroll,
      404 => FailureAction.removeLocal,
      409 => FailureAction.reload,
      413 || 415 => FailureAction.pickAnotherFile,
      422 => FailureAction.showFieldErrors,
      429 => FailureAction.waitRetryAfter,
      503 => FailureAction.hideFeature,
      _ => FailureAction.retry,
    };
  }

  static String fallbackMessage(FailureAction action) => switch (action) {
    FailureAction.resetCursorAndSync =>
      'Refreshing your offline copy from the start.',
    FailureAction.refreshToken => 'Refreshing your session…',
    FailureAction.relogin =>
      'Your session expired. Sign in again to keep syncing.',
    FailureAction.showInline => 'Email or password did not match.',
    FailureAction.refreshPlayback => 'Reloading video link…',
    FailureAction.restartGoogleAuth => 'Please try Google sign-in again.',
    FailureAction.startCheckout => 'Enrollment is required for this course.',
    FailureAction.hideOrEnroll => 'You do not have access to this item yet.',
    FailureAction.removeLocal => 'This item is no longer available.',
    FailureAction.reload => 'This changed on the server. Please refresh.',
    FailureAction.pickAnotherFile => 'Please choose a smaller or supported file.',
    FailureAction.showFieldErrors => 'Please check the highlighted fields.',
    FailureAction.waitRetryAfter =>
      'Too many requests right now. Please wait a moment and retry.',
    FailureAction.hideFeature => 'This feature is currently unavailable.',
    FailureAction.retry =>
      'Something went wrong. Your saved progress is safe — please retry.',
  };
}
