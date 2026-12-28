import 'dart:math';

import 'package:logixa_math/logixa_math.dart';
import 'package:test/test.dart';

void main() {
  group('Numbers', () {
    test('clamp', () {
      expect(Numbers.clamp(5, 0, 10), 5);
      expect(Numbers.clamp(-3, 0, 10), 0);
      expect(Numbers.clamp(15, 0, 10), 10);
    });

    test('roundTo', () {
      expect(Numbers.roundTo(3.14159, 2), 3.14);
      expect(Numbers.roundTo(3.145, 2), 3.15);
      expect(Numbers.roundTo(3.1, 0), 3);
    });

    test('ceilTo and floorTo', () {
      expect(Numbers.ceilTo(3.1, 0), 4);
      expect(Numbers.floorTo(3.9, 0), 3);
    });

    test('bankersRoundTo', () {
      expect(Numbers.bankersRoundTo(2.5, 0), 2);
      expect(Numbers.bankersRoundTo(3.5, 0), 4);
    });

    test('toSigFigs', () {
      expect(Numbers.toSigFigs(1234.5, 2), closeTo(1200, 1));
      expect(Numbers.toSigFigs(0.001234, 3), closeTo(0.00123, 0.000001));
    });

    test('factorial', () {
      expect(Numbers.factorial(0), 1);
      expect(Numbers.factorial(5), 120);
      expect(Numbers.factorial(-1), 0);
    });

    test('gcd and lcm', () {
      expect(Numbers.gcd(48, 18), 6);
      expect(Numbers.gcd(17, 5), 1);
      expect(Numbers.lcm(12, 18), 36);
      expect(Numbers.lcm(0, 5), 0);
    });

    test('extendedGcd', () {
      final result = Numbers.extendedGcd(35, 15);
      expect(result['gcd'], 5);
      // 35*x + 15*y = 5
      expect(35 * result['x']! + 15 * result['y']!, 5);
    });

    test('modPow and modInverse', () {
      expect(Numbers.modPow(2, 10, 1000), 24);
      expect(Numbers.modInverse(3, 11), 4); // 3*4 = 12 = 1 mod 11
      expect(Numbers.modInverse(2, 4), null); // no inverse
    });

    test('isPrime', () {
      expect(Numbers.isPrime(2), isTrue);
      expect(Numbers.isPrime(17), isTrue);
      expect(Numbers.isPrime(1), isFalse);
      expect(Numbers.isPrime(100), isFalse);
    });

    test('primeFactors', () {
      expect(Numbers.primeFactors(60), [2, 2, 3, 5]);
      expect(Numbers.primeFactors(13), [13]);
      expect(Numbers.primeFactors(1), <int>[]);
    });

    test('nthPrime', () {
      expect(Numbers.nthPrime(1), 2);
      expect(Numbers.nthPrime(6), 13);
      expect(Numbers.nthPrime(0), 0);
    });

    test('isPerfectSquare and isqrt', () {
      expect(Numbers.isPerfectSquare(25), isTrue);
      expect(Numbers.isPerfectSquare(26), isFalse);
      expect(Numbers.isqrt(26), 5);
      expect(Numbers.isqrt(-1), 0);
    });

    test('isEven and isOdd', () {
      expect(Numbers.isEven(4), isTrue);
      expect(Numbers.isOdd(7), isTrue);
    });

    test('fibonacci', () {
      expect(Numbers.fibonacci(0), 0);
      expect(Numbers.fibonacci(1), 1);
      expect(Numbers.fibonacci(10), 55);
      expect(Numbers.fibonacciSequence(5), [0, 1, 1, 2, 3, 5]);
    });

    test('catalan and binomial', () {
      expect(Numbers.catalan(3), 5);
      expect(Numbers.binomial(5, 2), 10);
      expect(Numbers.binomial(5, 6), 0);
    });

    test('permutations', () {
      expect(Numbers.permutations(5, 3), 60);
      expect(Numbers.permutations(5, 6), 0);
    });

    test('digit utilities', () {
      expect(Numbers.digitSum(123), 6);
      expect(Numbers.reverseDigits(123), 321);
      expect(Numbers.reverseDigits(-123), -321);
      expect(Numbers.isPalindromeNumber(121), isTrue);
      expect(Numbers.isPalindromeNumber(123), isFalse);
      expect(Numbers.isArmstrong(153), isTrue); // 1+125+27=153
      expect(Numbers.isArmstrong(10), isFalse);
    });

    test('sum and average', () {
      expect(Numbers.sum([1, 2, 3]), 6);
      expect(Numbers.average([1, 2, 3, 4]), 2.5);
      expect(Numbers.sumOfSquares([1, 2, 3]), 14);
    });

    test('clampInt', () {
      expect(Numbers.clampInt(5, 0, 10), 5);
      expect(Numbers.clampInt(-1, 0, 10), 0);
      expect(Numbers.clampInt(15, 0, 10), 10);
    });
  });

  group('Sort', () {
    test('quickSort', () {
      final list = [3, 1, 4, 1, 5, 9, 2, 6];
      expect(Sort.quickSort(list), [1, 1, 2, 3, 4, 5, 6, 9]);
      expect(Sort.quickSort(<int>[]), <int>[]);
      expect(Sort.quickSort([1]), [1]);
    });

    test('mergeSort', () {
      final list = ['banana', 'apple', 'cherry'];
      expect(Sort.mergeSort(list), ['apple', 'banana', 'cherry']);
    });
  });

  group('Search', () {
    test('linearSearch', () {
      expect(Search.linearSearch([3, 1, 4], 4), 2);
      expect(Search.linearSearch([3, 1, 4], 5), -1);
      expect(Search.linearSearch(['a', 'b'], 'a'), 0);
    });

    test('binarySearch', () {
      final sorted = [1, 3, 5, 7, 9];
      expect(Search.binarySearch(sorted, 7), 3);
      expect(Search.binarySearch(sorted, 4), -1);
    });

    test('lowerBound and upperBound', () {
      final sorted = [1, 2, 2, 3, 5];
      expect(Search.lowerBound(sorted, 2), 1);
      expect(Search.upperBound(sorted, 2), 3);
      expect(Search.lowerBound(sorted, 4), 4);
    });
  });

  group('Graph', () {
    final adj = {
      0: [1, 2],
      1: [0, 3],
      2: [0, 3],
      3: [1, 2],
    };

    test('bfs', () {
      expect(Graph.bfs(adj, 0), [0, 1, 2, 3]);
    });

    test('dfs', () {
      expect(Graph.dfs(adj, 0).toSet(), {0, 1, 2, 3});
    });

    test('dijkstra', () {
      final edges = [
        const Edge(0, 1, 4),
        const Edge(0, 2, 1),
        const Edge(2, 1, 2),
        const Edge(1, 3, 1),
        const Edge(2, 3, 5),
      ];
      final dist = Graph.dijkstra(edges, 0, 4);
      expect(dist[3], 4); // 0->2->1->3 = 1+2+1 = 4
    });

    test('prim', () {
      final edges = [
        const Edge(0, 1, 4),
        const Edge(0, 2, 1),
        const Edge(1, 2, 2),
        const Edge(1, 3, 5),
        const Edge(2, 3, 1),
      ];
      expect(Graph.prim(edges, 4), 4); // 0-2(1) + 2-1(2) + 2-3(1) = 4
    });
  });

  group('Strings', () {
    test('kmp', () {
      expect(Strings.kmp('ababcabcabababd', 'ababd'), 10);
      expect(Strings.kmp('hello', 'x'), -1);
    });

    test('rabinKarp', () {
      expect(Strings.rabinKarp('hello world', 'world'), 6);
      expect(Strings.rabinKarp('aaaa', 'aa'), 0);
    });

    test('lcsLength and lisLength', () {
      expect(Strings.lcsLength('ABCBDAB', 'BDCABA'), 4);
      expect(Strings.lisLength([10, 9, 2, 5, 3, 7, 101, 18]), 4);
    });

    test('editDistance', () {
      expect(Strings.editDistance('kitten', 'sitting'), 3);
      expect(Strings.editDistance('', 'abc'), 3);
    });

    test('countOccurrences', () {
      expect(Strings.countOccurrences('ababab', 'ab'), 3);
      expect(Strings.countOccurrences('hello', 'x'), 0);
    });
  });

  group('DynamicProgramming', () {
    test('knapsack', () {
      expect(DynamicProgramming.knapsack([2, 3, 4], [3, 4, 5], 5), 7);
    });

    test('coinChange', () {
      expect(DynamicProgramming.coinChange([1, 2, 5], 11), 3);
      expect(DynamicProgramming.coinChange([2], 3), -1);
    });

    test('coinChangeCombinations', () {
      expect(DynamicProgramming.coinChangeCombinations([1, 2, 5], 5), 4);
    });

    test('lcs string', () {
      final result = DynamicProgramming.lcs('ABCBDAB', 'BDCABA');
      expect(result.length, 4);
    });
  });

  group('Bit', () {
    test('countSetBits', () {
      expect(Bit.countSetBits(11), 3);
      expect(Bit.countSetBits(0), 0);
    });

    test('isPowerOfTwo', () {
      expect(Bit.isPowerOfTwo(8), isTrue);
      expect(Bit.isPowerOfTwo(6), isFalse);
    });

    test('nextPowerOfTwo', () {
      expect(Bit.nextPowerOfTwo(5), 8);
      expect(Bit.nextPowerOfTwo(16), 16);
    });

    test('bit get/set/clear/toggle', () {
      expect(Bit.getBit(10, 1), isTrue);
      expect(Bit.setBit(10, 0), 11);
      expect(Bit.clearBit(10, 1), 8);
      expect(Bit.toggleBit(10, 0), 11);
    });
  });

  group('Heap', () {
    test('min heap push/pop order', () {
      final heap = Heap<int>()
        ..push(5)
        ..push(1)
        ..push(3)
        ..push(2);
      expect(heap.pop(), 1);
      expect(heap.pop(), 2);
      expect(heap.pop(), 3);
      expect(heap.pop(), 5);
    });

    test('heapify', () {
      final heap = Heap.heapify([5, 1, 4, 2, 3]);
      final sorted = <int>[];
      while (heap.isNotEmpty) {
        sorted.add(heap.pop()!);
      }
      expect(sorted, [1, 2, 3, 4, 5]);
    });
  });

  group('Stats', () {
    final data = [1.0, 2.0, 3.0, 4.0, 5.0];

    test('mean and median', () {
      expect(Stats.mean(data), 3.0);
      expect(Stats.median(data), 3.0);
      expect(Stats.median([1, 2, 3, 4]), 2.5);
    });

    test('mode', () {
      expect(Stats.mode([1, 2, 2, 3]), 2);
    });

    test('variance and stdDev', () {
      expect(Stats.variance(data), 2.0);
      expect(Stats.stdDev(data), closeTo(sqrt(2), 0.0001));
    });

    test('min max range sum', () {
      expect(Stats.min(data), 1);
      expect(Stats.max(data), 5);
      expect(Stats.range(data), 4);
      expect(Stats.sum(data), 15);
    });

    test('percentile and quantile', () {
      expect(Stats.percentile(data, 50), 3);
      expect(Stats.quantile(data, 0.5), 3);
    });

    test('iqr skewness kurtosis', () {
      expect(Stats.iqr(data), 2);
    });

    test('covariance correlation', () {
      final x = [1.0, 2.0, 3.0, 4.0, 5.0];
      final y = [2.0, 4.0, 6.0, 8.0, 10.0];
      expect(Stats.correlation(x, y), closeTo(1, 1e-9));
    });

    test('empty returns zero', () {
      expect(Stats.mean([]), 0);
      expect(Stats.median([]), 0);
      expect(Stats.mode([]), 0);
    });
  });

  group('Distributions', () {
    test('normalPdf and normalCdf', () {
      expect(Distributions.normalPdf(0), closeTo(1 / sqrt(2 * pi), 1e-9));
      expect(Distributions.normalCdf(0), closeTo(0.5, 1e-6));
    });

    test('zScore', () {
      expect(Distributions.zScore(6, 5, 2), 0.5);
      expect(Distributions.zScore(5, 5, 0), 0);
    });

    test('poisson', () {
      expect(Distributions.poissonPmf(0, 1), 1 / 2.718281828459045);
      expect(Distributions.poissonCdf(0, 1), Distributions.poissonPmf(0, 1));
    });

    test('binomial', () {
      expect(Distributions.binomialPmf(1, 2, 0.5), 0.5);
      expect(Distributions.binomialCdf(2, 2, 0.5), 1);
    });
  });

  group('Regression', () {
    test('simpleLinear', () {
      final x = [1.0, 2.0, 3.0, 4.0, 5.0];
      final y = [2.0, 4.0, 6.0, 8.0, 10.0];
      final model = Regression.simpleLinear(x, y);
      expect(model['slope'], 2);
      expect(model['intercept'], 0);
      expect(model['rSquared'], 1);
      expect(Regression.predict(model, 6), 12);
    });
  });
}
