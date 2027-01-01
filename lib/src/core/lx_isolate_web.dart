// Web fallback for the background executor. The web platform has no
// `dart:isolate`, so work runs inline on the main event loop. The async
// contract of `LxMathAsync` is preserved (a `Future` is still returned) — only
// the off-main-thread offload is unavailable by design.
import 'dart:async';

/// Runs [computation] inline on the calling platform (web).
Future<R> lxRunOnBackground<R>(
  FutureOr<R> Function(Object? message) computation,
  Object? message,
) async => computation(message);
