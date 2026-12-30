// Benchmark prints reproducible throughput measurements to stdout.
// ignore_for_file: avoid_print

import 'package:logixa_math/logixa_math.dart';

void main() {
  // 1. FFT 4096-point benchmark
  final signal = List<double>.generate(4096, (i) => (i % 64) / 64.0);
  for (var i = 0; i < 10; i++) {
    Numeric.fft(signal);
  }
  final swFft = Stopwatch()..start();
  const fftRuns = 200;
  for (var i = 0; i < fftRuns; i++) {
    Numeric.fft(signal);
  }
  swFft.stop();
  print(
    'FFT(4096) x$fftRuns: ${swFft.elapsedMilliseconds} ms '
    '(${(swFft.elapsedMicroseconds / fftRuns).toStringAsFixed(1)} us/op)',
  );

  // 2. Vincenty geodesic distance benchmark
  for (var i = 0; i < 1000; i++) {
    Distance.vincenty(30.0444, 31.2357, 31.2001, 29.9187);
  }
  final swGeo = Stopwatch()..start();
  const geoRuns = 20000;
  for (var i = 0; i < geoRuns; i++) {
    Distance.vincenty(30.0444, 31.2357, 31.2001, 29.9187);
  }
  swGeo.stop();
  print(
    'Distance.vincenty x$geoRuns: ${swGeo.elapsedMilliseconds} ms '
    '(${(swGeo.elapsedMicroseconds / geoRuns).toStringAsFixed(2)} us/op)',
  );

  // 3. Matrix 64x64 multiply
  final m = Matrix.fromRows(
    List<List<double>>.generate(
      64,
      (r) => List<double>.generate(64, (c) => ((r + c) % 13) + 1.0),
    ),
  );
  final swMat = Stopwatch()..start();
  const matRuns = 20;
  var traceAcc = 0.0;
  for (var i = 0; i < matRuns; i++) {
    traceAcc += (m * m).trace;
  }
  swMat.stop();
  print(
    'Matrix(64x64) multiply x$matRuns: ${swMat.elapsedMilliseconds} ms '
    '(${(swMat.elapsedMicroseconds / matRuns).toStringAsFixed(1)} us/op, '
    'checksum=${traceAcc.toStringAsFixed(0)})',
  );

  // 4. Inverse Normal CDF
  final swNorm = Stopwatch()..start();
  const normRuns = 100000;
  for (var i = 0; i < normRuns; i++) {
    Distributions.normalInvCdf(0.01 + (i % 98) * 0.01);
  }
  swNorm.stop();
  print(
    'normalInvCdf x$normRuns: ${swNorm.elapsedMilliseconds} ms '
    '(${(swNorm.elapsedMicroseconds / normRuns).toStringAsFixed(2)} us/op)',
  );
}
