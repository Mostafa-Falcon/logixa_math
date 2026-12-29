import 'dart:developer' as developer;

/// Compile-time switch that enables Dart DevTools timeline tracepoints.
///
/// Timeline events are recorded only when a profiler is attached. Keeping the
/// calls behind this flag means production builds pay nothing when the flag
/// is `false` (the default).
///
/// Pass `--dart-define=LX_TIMELINE=true` to record tracepoints for matrix
/// algebra, FFT and numerical solvers.
const bool kLxTimelineEnabled = bool.fromEnvironment('LX_TIMELINE');

/// Runs [body] inside a named Dart DevTools timeline span when
/// [kLxTimelineEnabled] is `true`.
T lxTrace<T>(String name, T Function() body, {Map<String, Object?>? args}) {
  if (!kLxTimelineEnabled) {
    return body();
  }
  developer.Timeline.startSync(name, arguments: args);
  try {
    return body();
  } finally {
    developer.Timeline.finishSync();
  }
}
