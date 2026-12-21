import 'package:flutter/foundation.dart';

typedef AppLogSink = void Function(
  String tag,
  String message,
  StackTrace stack,
);

/// Structured application error logger with PII redaction for debug/telemetry.
class AppLogger {
  const AppLogger._();

  static AppLogSink? sink;

  static final RegExp _emailRe = RegExp(
    r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}',
  );
  static final RegExp _phoneRe = RegExp(r'(?:\+63|09)\d{7,10}');
  static final RegExp _jwtRe = RegExp(
    r'eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+',
  );

  static String redactPii(String input) {
    return input
        .replaceAll(_jwtRe, '[REDACTED_JWT]')
        .replaceAll(_emailRe, '[REDACTED_EMAIL]')
        .replaceAll(_phoneRe, '[REDACTED_PHONE]');
  }

  static void capture(
    Object error,
    StackTrace stack, {
    required String tag,
  }) {
    final redacted = redactPii(error.toString());
    sink?.call(tag, redacted, stack);
    if (kDebugMode) {
      debugPrint('[$tag] $redacted');
    }
  }
}
