import 'dart:math' as math;
import 'dart:typed_data';

import 'package:logixa_math/logixa_math.dart';
import 'package:test/test.dart';

void main() {
  group('Quat', () {
    test('axis-angle rotation matches expected vector', () {
      final q = Quat.fromAxisAngle(0, 0, 1, math.pi / 2);
      final (x, y, z) = q.rotate(1, 0, 0);
      expect(x, closeTo(0, 1e-9));
      expect(y, closeTo(1, 1e-9));
      expect(z, closeTo(0, 1e-9));
    });

    test('identity does not rotate and conjugate inverts', () {
      const v = (1.0, 2.0, 3.0);
      expect(Quat.identity.rotate(v.$1, v.$2, v.$3), (1.0, 2.0, 3.0));

      final q = Quat.fromAxisAngle(1, 1, 1, 1.2);
      final r = q.rotate(1, 0, 0);
      final back = q.conjugate().rotate(r.$1, r.$2, r.$3);
      expect(back.$1, closeTo(1, 1e-9));
      expect(back.$2, closeTo(0, 1e-9));
      expect(back.$3, closeTo(0, 1e-9));
    });

    test('multiplication composes rotations', () {
      final a = Quat.fromAxisAngle(0, 0, 1, math.pi / 2);
      final b = Quat.fromAxisAngle(0, 0, 1, math.pi / 2);
      final c = a * b; // 180° around Z
      final (x, y, z) = c.rotate(1, 0, 0);
      expect(x, closeTo(-1, 1e-9));
      expect(y, closeTo(0, 1e-9));
      expect(z, closeTo(0, 1e-9));
    });

    test('slerp interpolates halfway between two rotations', () {
      final a = Quat.fromAxisAngle(0, 0, 1, 0);
      final b = Quat.fromAxisAngle(0, 0, 1, math.pi / 2);
      final mid = Quat.slerp(a, b, 0.5);
      final (x, y, _) = mid.rotate(1, 0, 0);
      expect(x, closeTo(math.cos(math.pi / 4), 1e-9));
      expect(y, closeTo(math.sin(math.pi / 4), 1e-9));
    });

    test('euler round trip preserves rotation', () {
      final q = Quat.fromEuler(0.3, -0.7, 1.1);
      final (rx, ry, rz) = q.toEuler();
      final rt = Quat.fromEuler(rx, ry, rz);
      expect(rt.nearlyEquals(q), isTrue);
    });

    test('fromRotationBetween maps a onto b', () {
      final q = Quat.fromRotationBetween(1, 0, 0, 0, 1, 0);
      final (x, y, z) = q.rotate(1, 0, 0);
      expect(x, closeTo(0, 1e-9));
      expect(y, closeTo(1, 1e-9));
      expect(z, closeTo(0, 1e-9));
    });

    test('fromRotationBetween handles antiparallel vectors', () {
      final q = Quat.fromRotationBetween(1, 0, 0, -1, 0, 0);
      final (x, y, z) = q.rotate(1, 0, 0);
      expect(x, closeTo(-1, 1e-9));
      expect(y, closeTo(0, 1e-9));
      expect(z, closeTo(0, 1e-9));
    });
  });

  group('Complex extended', () {
    test('tan, sinh, cosh, tanh match classical identities', () {
      const z = Complex(0.5, 0.25);
      // tan(z) = sin(z) / cos(z)
      expect(z.tan().nearlyEquals(z.sin() / z.cos(), epsilon: 1e-12), isTrue);
      expect(z.tan().real, closeTo(0.504500702698564, 1e-15));

      // sinh(z) = (e^z - e^-z) / 2, cosh(z) = (e^z + e^-z) / 2
      final invExp = z.exp().reciprocal();
      final sinhViaExp = (z.exp() - invExp).scale(0.5);
      final coshViaExp = (z.exp() + invExp).scale(0.5);
      expect(z.sinh().nearlyEquals(sinhViaExp, epsilon: 1e-12), isTrue);
      expect(z.cosh().nearlyEquals(coshViaExp, epsilon: 1e-12), isTrue);
      expect(z.sinh().real, closeTo(0.504895714387995, 1e-12));
      expect(z.cosh().real, closeTo(1.0925708047319176, 1e-12));

      // tanh(z) = sinh(z) / cosh(z)
      expect(
        z.tanh().nearlyEquals(z.sinh() / z.cosh(), epsilon: 1e-12),
        isTrue,
      );
    });

    test('reciprocal is the multiplicative inverse', () {
      const z = Complex(3, 4);
      final inv = z.reciprocal();
      expect(
        inv.nearlyEquals(const Complex(0.12, -0.16), epsilon: 1e-12),
        isTrue,
      );
      expect((z * inv).nearlyEquals(Complex.one, epsilon: 1e-12), isTrue);
      expect(() => Complex.zero.reciprocal(), throwsArgumentError);
    });

    test('log of zero returns -infinity and log(exp(z)) == z', () {
      final logZero = Complex.zero.log();
      expect(logZero.real, double.negativeInfinity);
      const z = Complex(0.3, -0.4);
      expect(z.exp().log().nearlyEquals(z), isTrue);
    });
  });

  group('Numeric', () {
    test('primeBitset / primesUpTo', () {
      final primes = Numeric.primesUpTo(30);
      expect(primes, [2, 3, 5, 7, 11, 13, 17, 19, 23, 29]);
      expect(Numeric.primesUpTo(1), isEmpty);
    });

    test('rollingMean matches moving average', () {
      final out = Numeric.rollingMean([1, 2, 3, 4, 5], 3);
      expect(out.sublist(0, 2), [null, null]);
      expect(out[2], 2);
      expect(out[3], 3);
      expect(out[4], 4);
    });

    test('welfordStdDev matches two-pass calculation', () {
      final data = [2.0, 4.0, 4.0, 4.0, 5.0, 5.0, 7.0, 9.0];
      expect(Numeric.welfordStdDev(data), closeTo(Stats.stdDev(data), 1e-12));
    });

    test('kMeans1D separates two clusters', () {
      final data = [
        0.0, 0.1, 0.2, 0.15, 9.8, 10.0, 10.2, 9.9, //
      ];
      final centroids = Numeric.kMeans1D(data, 2);
      expect(centroids, hasLength(2));
      expect(centroids[0], closeTo(0.11, 0.2));
      expect(centroids[1], closeTo(9.97, 0.2));
    });

    test('kNearest returns closest indices', () {
      final points = [
        [0.0, 0.0],
        [5.0, 5.0],
        [1.0, 0.0],
        [3.0, 3.0],
      ];
      expect(Numeric.kNearest(points, [0.2, 0.0], 2), [0, 2]);
    });

    test('fft/ifft round-trips a real signal', () {
      const signal = [1.0, 2.0, 3.0, 4.0];
      final (re, im) = Numeric.fft(signal);
      expect(re.length, 4);
      final mags = Numeric.magnitudes(re, im);
      expect(mags[0], closeTo(10, 1e-9));
      final (restored, _) = Numeric.ifft(re, im);
      for (var i = 0; i < signal.length; i++) {
        expect(restored[i], closeTo(signal[i], 1e-9));
      }
    });

    test('fft pads non power-of-two signals', () {
      final (re, _) = Numeric.fft([1.0, 2.0, 3.0]);
      expect(re.length, 4);
    });
  });

  group('Distributions extended', () {
    test('logGamma matches known values', () {
      expect(Distributions.logGamma(1), closeTo(0, 1e-12));
      expect(Distributions.logGamma(5), closeTo(math.log(24), 1e-12));
      expect(
        Distributions.logGamma(0.5),
        closeTo(math.log(math.sqrt(math.pi)), 1e-12),
      );
    });

    test('studentTPdf integrates to 1 (df=1 Cauchy)', () {
      // Integral over a wide range of the standard Cauchy density is ~1.
      var sum = 0.0;
      const steps = 4000;
      const lo = -2000.0;
      const h = (2 * 2000.0) / steps;
      for (var i = 0; i < steps; i++) {
        final x = lo + (i + 0.5) * h;
        sum += Distributions.studentTPdf(x, 1) * h;
      }
      expect(sum, closeTo(1, 6e-3));
    });

    test('gammaPdf and chiSquarePdf', () {
      expect(Distributions.gammaPdf(2, 2, 2), closeTo(0.1839397, 1e-5));
      expect(Distributions.chiSquarePdf(2, 2), closeTo(0.1839397, 1e-5));
      expect(Distributions.gammaPdf(-1, 2, 2), 0);
    });
  });

  group('Finance loan schedule', () {
    test('loanSchedule amortizes to zero without balloon', () {
      const loan = Loan(principal: 12000, annualRate: 0.12, years: 1);
      final schedule = Finance.loanSchedule(loan);
      expect(schedule, hasLength(12));
      expect(schedule.last.remainingBalance, closeTo(0, 1e-6));
      final totalInterest = schedule.fold<double>(0, (s, e) => s + e.interest);
      expect(totalInterest, greaterThan(0));
    });

    test('loanSchedule handles interest-only grace periods', () {
      const loan = Loan(
        principal: 10000,
        annualRate: 0.06,
        years: 1,
        gracePeriods: 2,
      );
      final schedule = Finance.loanSchedule(loan);
      expect(schedule.take(2).every((e) => e.principal == 0), isTrue);
      expect(schedule[0].interest, closeTo(10000 * 0.06 / 12, 1e-9));
      expect(schedule.last.remainingBalance, closeTo(0, 1e-6));
    });

    test('loanSchedule adds balloon to final installment', () {
      const loan = Loan(
        principal: 10000,
        annualRate: 0.12,
        years: 1,
        balloon: 5000,
      );
      final schedule = Finance.loanSchedule(loan);
      expect(schedule.last.payment, greaterThan(schedule.first.payment));
      expect(schedule.last.remainingBalance, closeTo(0, 1e-6));
    });
  });

  group('performance', () {
    test('fft of 1024 samples stays fast', () {
      final signal = Float64List.fromList(
        List.generate(1024, (i) => math.sin(i * 0.1)),
      );
      final sw = Stopwatch()..start();
      final (re, im) = Numeric.fft(signal);
      sw.stop();
      expect(re.length, 1024);
      expect(sw.elapsedMilliseconds, lessThan(200));
      expect(im.length, 1024);
    });
  });
}
