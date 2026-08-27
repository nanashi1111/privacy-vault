/// Privacy Vault core: vault format v2 (Argon2id key slots, chunked
/// ChaCha20-Poly1305 blobs, encrypted atomic index), backups and the
/// CalcSafe v1 importer. Pure Dart — shared by desktop and mobile apps.
library;

export 'src/atomic_file.dart';
export 'src/backup.dart';
export 'src/blob.dart';
export 'src/calcsafe_v1.dart';
export 'src/crypto.dart';
export 'src/errors.dart';
export 'src/header.dart';
export 'src/models.dart';
export 'src/recovery_code.dart';
export 'src/vault.dart';
