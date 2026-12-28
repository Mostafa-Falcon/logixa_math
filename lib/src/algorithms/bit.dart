/// Bit manipulation utilities.
class Bit {
  /// Counts set bits (population count) of [n] (32-bit unsigned view).
  static int countSetBits(int n) {
    var value = n & 0xFFFFFFFF;
    var count = 0;
    while (value != 0) {
      count += value & 1;
      value >>= 1;
    }
    return count;
  }

  /// Hamming distance (number of differing bits) between [a] and [b] (32-bit view).
  static int hammingDistance(int a, int b) => countSetBits(a ^ b);

  /// Returns `true` if [n] has odd parity (an odd number of set bits).
  static bool parity(int n) => countSetBits(n).isOdd;

  /// Returns `true` if [n] is a power of two (`n > 0`).
  static bool isPowerOfTwo(int n) => n > 0 && (n & (n - 1)) == 0;

  /// Returns the smallest power of two `>= [n]`. Returns `1` for `n <= 1`.
  static int nextPowerOfTwo(int n) {
    if (n <= 1) return 1;
    var value = n - 1;
    value |= value >> 1;
    value |= value >> 2;
    value |= value >> 4;
    value |= value >> 8;
    value |= value >> 16;
    value |= value >> 32;
    return value + 1;
  }

  /// Clears the lowest set bit of [n].
  static int clearLowestSetBit(int n) => n & (n - 1);

  /// Isolates the lowest set bit of [n].
  static int isolateLowestSetBit(int n) => n & -n;

  /// Returns `true` if the bit at [position] (0-indexed from LSB) is set.
  static bool getBit(int n, int position) => ((n >> position) & 1) == 1;

  /// Sets the bit at [position] (0-indexed from LSB).
  static int setBit(int n, int position) => n | (1 << position);

  /// Clears the bit at [position] (0-indexed from LSB).
  static int clearBit(int n, int position) => n & ~(1 << position);

  /// Toggles the bit at [position] (0-indexed from LSB).
  static int toggleBit(int n, int position) => n ^ (1 << position);

  /// Reverses the bits of [n] treating it as a 32-bit unsigned integer.
  static int reverseBits(int n) {
    var value = n & 0xFFFFFFFF;
    var result = 0;
    for (var i = 0; i < 32; i++) {
      result = (result << 1) | (value & 1);
      value >>= 1;
    }
    return result;
  }

  /// Swaps the lower two nibbles (4-bit groups) of [n].
  static int swapNibbles(int n) => ((n & 0x0F) << 4) | ((n >> 4) & 0x0F);

  /// Returns the 0-indexed position of the lowest set bit, or `-1` if `n == 0`.
  static int lowestSetBitPosition(int n) {
    if (n == 0) return -1;
    var value = n;
    var pos = 0;
    while ((value & 1) == 0) {
      value >>= 1;
      pos++;
    }
    return pos;
  }
}
