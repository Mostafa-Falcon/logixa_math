import 'dart:math';

/// Dynamic programming algorithms for optimization and sequence problems.
class DynamicProgramming {
  /// 0/1 Knapsack: maximum total value within [capacity] given [weights] and [values].
  static int knapsack(List<int> weights, List<int> values, int capacity) {
    if (capacity <= 0 || weights.isEmpty || weights.length != values.length) {
      return 0;
    }
    final n = weights.length;
    final dp = List.generate(n + 1, (_) => List<int>.filled(capacity + 1, 0));
    for (var i = 1; i <= n; i++) {
      for (var w = 0; w <= capacity; w++) {
        if (weights[i - 1] <= w) {
          dp[i][w] = max(
            dp[i - 1][w],
            dp[i - 1][w - weights[i - 1]] + values[i - 1],
          );
        } else {
          dp[i][w] = dp[i - 1][w];
        }
      }
    }
    return dp[n][capacity];
  }

  /// Coin change: minimum number of coins to make [amount] using [coins].
  ///
  /// Returns `-1` if [amount] cannot be formed.
  static int coinChange(List<int> coins, int amount) {
    if (amount < 0) return -1;
    final dp = List<int>.filled(amount + 1, amount + 1);
    dp[0] = 0;
    for (var i = 1; i <= amount; i++) {
      for (final coin in coins) {
        if (coin > 0 && coin <= i) {
          dp[i] = min(dp[i], dp[i - coin] + 1);
        }
      }
    }
    return dp[amount] > amount ? -1 : dp[amount];
  }

  /// Coin change: number of combinations to form [amount] using [coins].
  static int coinChangeCombinations(List<int> coins, int amount) {
    if (amount < 0) return 0;
    final dp = List<int>.filled(amount + 1, 0);
    dp[0] = 1;
    for (final coin in coins) {
      if (coin <= 0) continue;
      for (var i = coin; i <= amount; i++) {
        dp[i] += dp[i - coin];
      }
    }
    return dp[amount];
  }

  /// Longest Common Subsequence string of [a] and [b].
  static String lcs(String a, String b) {
    final dp = List.generate(
      a.length + 1,
      (_) => List<int>.filled(b.length + 1, 0),
    );
    for (var i = 1; i <= a.length; i++) {
      for (var j = 1; j <= b.length; j++) {
        if (a[i - 1] == b[j - 1]) {
          dp[i][j] = dp[i - 1][j - 1] + 1;
        } else {
          dp[i][j] = max(dp[i - 1][j], dp[i][j - 1]);
        }
      }
    }
    var i = a.length;
    var j = b.length;
    final result = StringBuffer();
    while (i > 0 && j > 0) {
      if (a[i - 1] == b[j - 1]) {
        result.write(a[i - 1]);
        i--;
        j--;
      } else if (dp[i - 1][j] > dp[i][j - 1]) {
        i--;
      } else {
        j--;
      }
    }
    return result.toString().split('').reversed.join();
  }

  /// Rod cutting: maximum obtainable value for a rod of [length] given [prices]
  /// where `prices[i]` is the price of a piece of length `i + 1`.
  static int rodCutting(List<int> prices, int length) {
    if (length <= 0 || prices.isEmpty) return 0;
    final dp = List<int>.filled(length + 1, 0);
    for (var len = 1; len <= length; len++) {
      var best = 0;
      for (var cut = 1; cut <= min(len, prices.length); cut++) {
        best = max(best, prices[cut - 1] + dp[len - cut]);
      }
      dp[len] = best;
    }
    return dp[length];
  }

  /// Reconstructs a strictly Longest Increasing Subsequence of [nums] (`O(n log n)`).
  static List<int> longestIncreasingSubsequence(List<int> nums) {
    if (nums.isEmpty) return const [];
    final n = nums.length;
    final tailIndices = <int>[];
    final prev = List<int>.filled(n, -1);

    for (var i = 0; i < n; i++) {
      var lo = 0;
      var hi = tailIndices.length;
      while (lo < hi) {
        final mid = (lo + hi) >> 1;
        if (nums[tailIndices[mid]] < nums[i]) {
          lo = mid + 1;
        } else {
          hi = mid;
        }
      }
      if (lo > 0) prev[i] = tailIndices[lo - 1];
      if (lo == tailIndices.length) {
        tailIndices.add(i);
      } else {
        tailIndices[lo] = i;
      }
    }

    final lis = <int>[];
    for (var curr = tailIndices.last; curr != -1; curr = prev[curr]) {
      lis.add(nums[curr]);
    }
    return lis.reversed.toList();
  }
}
