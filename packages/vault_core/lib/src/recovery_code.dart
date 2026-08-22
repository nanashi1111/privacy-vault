import 'crypto.dart';

/// Human-friendly recovery codes: 160 random bits in Crockford base32,
/// grouped as `XXXX-XXXX-XXXX-XXXX-XXXX-XXXX-XXXX-XXXX` (32 symbols).
abstract final class RecoveryCode {
  static const _alphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';

  static String generate() {
    final bytes = VaultCrypto.randomBytes(20);
    final sb = StringBuffer();
    var buffer = 0, bits = 0, count = 0;
    for (final b in bytes) {
      buffer = (buffer << 8) | b;
      bits += 8;
      while (bits >= 5) {
        bits -= 5;
        if (count > 0 && count % 4 == 0) sb.write('-');
        sb.write(_alphabet[(buffer >> bits) & 31]);
        count++;
      }
    }
    VaultCrypto.wipe(bytes);
    return sb.toString();
  }

  /// Canonical form used as KDF input: uppercase, no separators/spaces,
  /// Crockford aliases (O→0, I/L→1) applied.
  static String normalize(String input) {
    final s = input.toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
    return s.replaceAll('O', '0').replaceAll(RegExp('[IL]'), '1');
  }

  static bool looksValid(String input) {
    final n = normalize(input);
    return n.length == 32 && n.split('').every(_alphabet.contains);
  }
}
