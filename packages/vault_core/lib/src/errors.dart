/// Base class for all vault_core errors.
sealed class VaultException implements Exception {
  const VaultException(this.message);
  final String message;
  @override
  String toString() => '$runtimeType: $message';
}

/// The supplied password / recovery code / key does not open this vault.
class WrongCredentialsException extends VaultException {
  const WrongCredentialsException() : super('Wrong password or recovery code');
}

/// Authentication tag mismatch, truncation, bad magic, malformed structure.
class VaultCorruptedException extends VaultException {
  const VaultCorruptedException(super.message);
}

/// Operation requires an unlocked vault.
class VaultLockedException extends VaultException {
  const VaultLockedException() : super('Vault is locked');
}

/// Another process holds the vault lock file.
class VaultInUseException extends VaultException {
  const VaultInUseException() : super('Vault is open in another process');
}

/// The file on disk was written by a newer, unknown format version.
class UnsupportedVaultVersionException extends VaultException {
  const UnsupportedVaultVersionException(int v)
      : super('Unsupported vault format version $v');
}

/// Directory is not a vault (no header) or already contains one.
class VaultNotFoundException extends VaultException {
  const VaultNotFoundException(super.message);
}
