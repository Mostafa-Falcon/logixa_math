// Native isolates for `dart:io` and Flutter (Android, iOS, macOS, Windows,
// Linux). Kept in a separate library so `math_async.dart` can conditionally
// import it: the web build never reaches `dart:isolate`.
import 'dart:async';
import 'dart:isolate';

/// Runs [computation] on a background isolate (native platforms).
///
/// [computation] must be a top-level or static function and [message] must be
/// sendable across isolates (primitives, lists, maps, typed data, records).
Future<R> lxRunOnBackground<R>(
  FutureOr<R> Function(Object? message) computation,
  Object? message,
) => Isolate.run(() => computation(message));
