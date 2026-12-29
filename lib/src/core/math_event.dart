import 'package:meta/meta.dart';

/// Kind of heavy computation reported by [LxMathEvent].
enum LxMathOperation {
  /// Dense matrix multiplication (`Matrix.operator *`).
  matrixMultiply,

  /// Dense linear system solve (`Matrix.solve`).
  matrixSolve,

  /// Fast Fourier transform (`Numeric.fft`).
  fft,

  /// Any other numeric helper (sorting, sieving, statistics, ...).
  other,
}

/// Immutable telemetry event emitted by `logixa_math`.
///
/// The event is a plain value object with no dependency on any logging
/// package: hosts forward it to `logixa_logger`, analytics, or a DevTools
/// overlay through [LxMathTelemetry.onEvent]. A callback that throws is
/// isolated and never breaks the calculation that produced the event.
@immutable
class LxMathEvent {
  /// Creates a math telemetry event.
  const LxMathEvent({
    required this.operation,
    required this.name,
    required this.timestamp,
    this.elapsedUs,
    this.error,
    this.context = const <String, Object?>{},
  });

  /// Logical operation category.
  final LxMathOperation operation;

  /// Stable operation name (for example `LxMath.matrixMultiply`).
  final String name;

  /// UTC time at which the event was created.
  final DateTime timestamp;

  /// Wall-clock duration of the operation, when measured.
  final int? elapsedUs;

  /// Error thrown by the operation, when the event reports a failure.
  final Object? error;

  /// Structured metadata such as matrix dimensions or FFT length.
  final Map<String, Object?> context;

  /// Converts this event into a structured map suitable for
  /// `logixa_logger` context payloads.
  Map<String, Object?> toStructuredMap() => <String, Object?>{
    'eventType': name,
    'operation': operation.name,
    'timestamp': timestamp.toUtc().toIso8601String(),
    if (elapsedUs != null) 'elapsedUs': elapsedUs,
    if (error != null) 'error': error.toString(),
    ...context,
  };

  @override
  String toString() =>
      'LxMathEvent(operation: ${operation.name}, name: $name, '
      'elapsedUs: $elapsedUs${error != null ? ', error: $error' : ''})';
}

/// Callback signature used by [LxMathTelemetry.onEvent].
typedef LxMathEventSink = void Function(LxMathEvent event);

/// Global, opt-in telemetry hook for `logixa_math`.
///
/// Off by default: when [onEvent] is `null` the library does not allocate
/// events or timers on any hot path.
abstract final class LxMathTelemetry {
  /// Optional sink receiving every emitted [LxMathEvent].
  ///
  /// A sink that throws is isolated so a broken telemetry adapter can never
  /// turn a valid calculation into an application error.
  static LxMathEventSink? onEvent;

  /// Emits [event] to the active sink, swallowing adapter failures.
  static void emit(LxMathEvent event) {
    final sink = onEvent;
    if (sink == null) return;
    try {
      sink(event);
    } on Object {
      // Telemetry must never break the calculation that produced it.
    }
  }
}

/// Runs [body], measures its duration and reports an [LxMathEvent] to
/// [LxMathTelemetry.onEvent] when a sink is installed.
///
/// The timer is only created while a sink is attached, so the default
/// configuration stays allocation-free on every hot path.
T lxMeasureMath<T>(
  LxMathOperation operation,
  String name,
  T Function() body, {
  Map<String, Object?> context = const <String, Object?>{},
}) {
  final sink = LxMathTelemetry.onEvent;
  if (sink == null) {
    return body();
  }
  final stopwatch = Stopwatch()..start();
  try {
    final result = body();
    stopwatch.stop();
    LxMathTelemetry.emit(
      LxMathEvent(
        operation: operation,
        name: name,
        timestamp: DateTime.now().toUtc(),
        elapsedUs: stopwatch.elapsedMicroseconds,
        context: context,
      ),
    );
    return result;
  } on Object catch (error) {
    stopwatch.stop();
    LxMathTelemetry.emit(
      LxMathEvent(
        operation: operation,
        name: name,
        timestamp: DateTime.now().toUtc(),
        elapsedUs: stopwatch.elapsedMicroseconds,
        error: error,
        context: context,
      ),
    );
    rethrow;
  }
}

/// Measures [body] the same way [lxMeasureMath] does, but forwards the
/// result to [onResult] before reporting so callers can enrich the event
/// context with result-dependent metadata.
T lxMeasureMathWithResult<T>(
  LxMathOperation operation,
  String name,
  T Function() body, {
  required void Function(T result, Map<String, Object?> context) onResult,
  Map<String, Object?> context = const <String, Object?>{},
}) {
  final sink = LxMathTelemetry.onEvent;
  if (sink == null) {
    return body();
  }
  final stopwatch = Stopwatch()..start();
  final measured = Map<String, Object?>.of(context);
  try {
    final result = body();
    stopwatch.stop();
    onResult(result, measured);
    LxMathTelemetry.emit(
      LxMathEvent(
        operation: operation,
        name: name,
        timestamp: DateTime.now().toUtc(),
        elapsedUs: stopwatch.elapsedMicroseconds,
        context: measured,
      ),
    );
    return result;
  } on Object catch (error) {
    stopwatch.stop();
    LxMathTelemetry.emit(
      LxMathEvent(
        operation: operation,
        name: name,
        timestamp: DateTime.now().toUtc(),
        elapsedUs: stopwatch.elapsedMicroseconds,
        error: error,
        context: measured,
      ),
    );
    rethrow;
  }
}
