import 'dart:math';

/// String matching, subsequence, edit-distance, and fuzzy similarity algorithms.
class Strings {
  /// Knuth-Morris-Pratt search. Returns the first index of [pattern] in [text] or `-1`.
  static int kmp(String text, String pattern) {
    if (pattern.isEmpty) return 0;
    final lps = _computeLPS(pattern);
    var i = 0;
    var j = 0;
    while (i < text.length) {
      if (text[i] == pattern[j]) {
        i++;
        j++;
      }
      if (j == pattern.length) return i - j;
      if (i < text.length && text[i] != pattern[j]) {
        if (j != 0) {
          j = lps[j - 1];
        } else {
          i++;
        }
      }
    }
    return -1;
  }

  static List<int> _computeLPS(String pattern) {
    final lps = List<int>.filled(pattern.length, 0);
    var len = 0;
    var i = 1;
    while (i < pattern.length) {
      if (pattern[i] == pattern[len]) {
        len++;
        lps[i] = len;
        i++;
      } else if (len != 0) {
        len = lps[len - 1];
      } else {
        lps[i] = 0;
        i++;
      }
    }
    return lps;
  }

  /// Rabin-Karp rolling-hash search. Returns the first index of [pattern] in [text] or `-1`.
  static int rabinKarp(String text, String pattern) {
    final n = text.length;
    final m = pattern.length;
    if (m == 0) return 0;
    if (m > n) return -1;
    const d = 256;
    const q = 101;
    var h = 1;
    for (var i = 0; i < m - 1; i++) {
      h = (h * d) % q;
    }
    var p = 0;
    var t = 0;
    for (var i = 0; i < m; i++) {
      p = (d * p + pattern.codeUnitAt(i)) % q;
      t = (d * t + text.codeUnitAt(i)) % q;
    }
    for (var i = 0; i <= n - m; i++) {
      if (p == t) {
        var match = true;
        for (var j = 0; j < m; j++) {
          if (text[i + j] != pattern[j]) {
            match = false;
            break;
          }
        }
        if (match) return i;
      }
      if (i < n - m) {
        t = (d * (t - text.codeUnitAt(i) * h) + text.codeUnitAt(i + m)) % q;
        if (t < 0) t += q;
      }
    }
    return -1;
  }

  /// Finds all starting indices of [pattern] in [text] (including overlapping matches)
  /// using the linear-time Z-algorithm (`O(n + m)`).
  static List<int> zAlgorithm(String text, String pattern) {
    if (pattern.isEmpty) return const [];
    final combined = '$pattern\u0000$text';
    final n = combined.length;
    final z = List<int>.filled(n, 0);
    var l = 0;
    var r = 0;
    for (var i = 1; i < n; i++) {
      if (i <= r) {
        z[i] = min(r - i + 1, z[i - l]);
      }
      while (i + z[i] < n && combined[z[i]] == combined[i + z[i]]) {
        z[i]++;
      }
      if (i + z[i] - 1 > r) {
        l = i;
        r = i + z[i] - 1;
      }
    }
    final m = pattern.length;
    final indices = <int>[];
    for (var i = m + 1; i < n; i++) {
      if (z[i] == m) indices.add(i - m - 1);
    }
    return indices;
  }

  /// Longest Common Subsequence length of [a] and [b].
  static int lcsLength(String a, String b) {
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
    return dp[a.length][b.length];
  }

  /// Longest Increasing Subsequence length of [nums] (`O(n log n)`).
  static int lisLength(List<int> nums) {
    final tails = <int>[];
    for (final x in nums) {
      var lo = 0;
      var hi = tails.length;
      while (lo < hi) {
        final mid = (lo + hi) ~/ 2;
        if (tails[mid] < x) {
          lo = mid + 1;
        } else {
          hi = mid;
        }
      }
      if (lo == tails.length) {
        tails.add(x);
      } else {
        tails[lo] = x;
      }
    }
    return tails.length;
  }

  /// Levenshtein edit distance between [a] and [b].
  static int editDistance(String a, String b) {
    final dp = List.generate(
      a.length + 1,
      (_) => List<int>.filled(b.length + 1, 0),
    );
    for (var i = 0; i <= a.length; i++) {
      dp[i][0] = i;
    }
    for (var j = 0; j <= b.length; j++) {
      dp[0][j] = j;
    }
    for (var i = 1; i <= a.length; i++) {
      for (var j = 1; j <= b.length; j++) {
        if (a[i - 1] == b[j - 1]) {
          dp[i][j] = dp[i - 1][j - 1];
        } else {
          dp[i][j] = 1 + min(min(dp[i - 1][j], dp[i][j - 1]), dp[i - 1][j - 1]);
        }
      }
    }
    return dp[a.length][b.length];
  }

  /// Normalized Levenshtein similarity in `[0.0, 1.0]` (`1.0` = identical).
  static double normalizedLevenshtein(String a, String b) {
    final maxLen = max(a.length, b.length);
    if (maxLen == 0) return 1;
    return 1.0 - editDistance(a, b) / maxLen;
  }

  /// Jaro similarity in `[0.0, 1.0]` between [a] and [b].
  static double jaroSimilarity(String a, String b) {
    if (a == b) return 1;
    if (a.isEmpty || b.isEmpty) return 0;

    final matchDistance = max(0, (max(a.length, b.length) ~/ 2) - 1);
    final aMatches = List<bool>.filled(a.length, false);
    final bMatches = List<bool>.filled(b.length, false);

    var matches = 0;
    for (var i = 0; i < a.length; i++) {
      final start = max(0, i - matchDistance);
      final end = min(i + matchDistance + 1, b.length);
      for (var j = start; j < end; j++) {
        if (!bMatches[j] && a[i] == b[j]) {
          aMatches[i] = true;
          bMatches[j] = true;
          matches++;
          break;
        }
      }
    }
    if (matches == 0) return 0;

    var transpositions = 0;
    var k = 0;
    for (var i = 0; i < a.length; i++) {
      if (!aMatches[i]) continue;
      while (!bMatches[k]) {
        k++;
      }
      if (a[i] != b[k]) transpositions++;
      k++;
    }

    return ((matches / a.length) +
            (matches / b.length) +
            ((matches - transpositions / 2.0) / matches)) /
        3.0;
  }

  /// Jaro-Winkler similarity in `[0.0, 1.0]`, favoring shared prefixes.
  static double jaroWinklerSimilarity(
    String a,
    String b, {
    double prefixScale = 0.1,
  }) {
    final jaro = jaroSimilarity(a, b);
    var prefix = 0;
    final limit = min(4, min(a.length, b.length));
    while (prefix < limit && a[prefix] == b[prefix]) {
      prefix++;
    }
    return jaro + prefix * prefixScale * (1 - jaro);
  }

  /// Counts non-overlapping occurrences of [pattern] in [text].
  static int countOccurrences(String text, String pattern) {
    if (pattern.isEmpty) return 0;
    var count = 0;
    var pos = 0;
    while ((pos = text.indexOf(pattern, pos)) != -1) {
      count++;
      pos += pattern.length;
    }
    return count;
  }
}
