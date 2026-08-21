import 'package:path/path.dart' as p;

enum ItemKind { image, video, audio, pdf, text, archive, document, other }

const _extKinds = <String, ItemKind>{
  'jpg': ItemKind.image, 'jpeg': ItemKind.image, 'png': ItemKind.image,
  'gif': ItemKind.image, 'webp': ItemKind.image, 'bmp': ItemKind.image,
  'heic': ItemKind.image, 'heif': ItemKind.image, 'tif': ItemKind.image,
  'tiff': ItemKind.image, 'ico': ItemKind.image,
  'mp4': ItemKind.video, 'mov': ItemKind.video, 'm4v': ItemKind.video,
  'mkv': ItemKind.video, 'webm': ItemKind.video, 'avi': ItemKind.video,
  'wmv': ItemKind.video, 'flv': ItemKind.video, '3gp': ItemKind.video,
  '3g2': ItemKind.video, 'mpg': ItemKind.video, 'mpeg': ItemKind.video,
  'm2v': ItemKind.video, 'ts': ItemKind.video, 'm2ts': ItemKind.video,
  'mts': ItemKind.video, 'vob': ItemKind.video, 'ogv': ItemKind.video,
  'f4v': ItemKind.video, 'asf': ItemKind.video, 'divx': ItemKind.video,
  'rm': ItemKind.video, 'rmvb': ItemKind.video, 'mxf': ItemKind.video,
  'mp3': ItemKind.audio, 'wav': ItemKind.audio, 'aac': ItemKind.audio,
  'flac': ItemKind.audio, 'ogg': ItemKind.audio, 'm4a': ItemKind.audio,
  'opus': ItemKind.audio, 'wma': ItemKind.audio, 'aiff': ItemKind.audio,
  'aif': ItemKind.audio, 'alac': ItemKind.audio, 'amr': ItemKind.audio,
  'pdf': ItemKind.pdf,
  'txt': ItemKind.text, 'md': ItemKind.text, 'log': ItemKind.text,
  'csv': ItemKind.text, 'json': ItemKind.text, 'xml': ItemKind.text,
  'yaml': ItemKind.text, 'yml': ItemKind.text, 'ini': ItemKind.text,
  'dart': ItemKind.text, 'py': ItemKind.text, 'js': ItemKind.text,
  'html': ItemKind.text, 'css': ItemKind.text,
  'sh': ItemKind.text, 'java': ItemKind.text, 'kt': ItemKind.text,
  'swift': ItemKind.text, 'c': ItemKind.text, 'cpp': ItemKind.text,
  'h': ItemKind.text, 'rs': ItemKind.text, 'go': ItemKind.text,
  'zip': ItemKind.archive, 'rar': ItemKind.archive, '7z': ItemKind.archive,
  'tar': ItemKind.archive, 'gz': ItemKind.archive, 'bz2': ItemKind.archive,
  'xz': ItemKind.archive,
  'doc': ItemKind.document, 'docx': ItemKind.document,
  'xls': ItemKind.document, 'xlsx': ItemKind.document,
  'ppt': ItemKind.document, 'pptx': ItemKind.document,
  'odt': ItemKind.document, 'ods': ItemKind.document,
  'rtf': ItemKind.document, 'pages': ItemKind.document,
  'numbers': ItemKind.document, 'key': ItemKind.document,
};

ItemKind kindForName(String name) {
  final ext = p.extension(name).replaceFirst('.', '').toLowerCase();
  return _extKinds[ext] ?? ItemKind.other;
}

DateTime? _date(Object? v) => v == null ? null : DateTime.parse(v as String);
String? _iso(DateTime? d) => d?.toUtc().toIso8601String();

/// A file stored in the vault. Its content lives in `blobs/<id>.pvb`.
class VaultItem {
  VaultItem({
    required this.id,
    required this.name,
    required this.size,
    required this.addedAt,
    this.folderId,
    this.modifiedAt,
    this.deletedAt,
    this.hasThumb = false,
    this.favorite = false,
    this.width,
    this.height,
    this.durationMs,
  });

  final String id;
  String name;
  String? folderId; // null = root
  final int size;
  final DateTime addedAt;
  DateTime? modifiedAt; // original file mtime if known
  DateTime? deletedAt; // non-null = in trash
  bool hasThumb;
  bool favorite;
  int? width;
  int? height;
  int? durationMs;

  ItemKind get kind => kindForName(name);
  bool get isDeleted => deletedAt != null;
  String get extension => p.extension(name).replaceFirst('.', '').toLowerCase();

  static String blobPathFor(String id) => 'blobs/${id.substring(0, 2)}/$id.pvb';
  String get blobPath => blobPathFor(id);
  String get thumbPath => 'thumbs/${id.substring(0, 2)}/$id.pvb';

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'folderId': folderId,
        'size': size,
        'addedAt': _iso(addedAt),
        'modifiedAt': _iso(modifiedAt),
        'deletedAt': _iso(deletedAt),
        'hasThumb': hasThumb,
        'favorite': favorite,
        'width': width,
        'height': height,
        'durationMs': durationMs,
      };

  factory VaultItem.fromJson(Map<String, dynamic> j) => VaultItem(
        id: j['id'] as String,
        name: j['name'] as String,
        folderId: j['folderId'] as String?,
        size: j['size'] as int,
        addedAt: _date(j['addedAt'])!,
        modifiedAt: _date(j['modifiedAt']),
        deletedAt: _date(j['deletedAt']),
        hasThumb: j['hasThumb'] as bool? ?? false,
        favorite: j['favorite'] as bool? ?? false,
        width: j['width'] as int?,
        height: j['height'] as int?,
        durationMs: j['durationMs'] as int?,
      );
}

class VaultFolder {
  VaultFolder({
    required this.id,
    required this.name,
    required this.createdAt,
    this.parentId,
  });

  final String id;
  String name;
  String? parentId;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'parentId': parentId,
        'createdAt': _iso(createdAt),
      };

  factory VaultFolder.fromJson(Map<String, dynamic> j) => VaultFolder(
        id: j['id'] as String,
        name: j['name'] as String,
        parentId: j['parentId'] as String?,
        createdAt: _date(j['createdAt'])!,
      );
}

class VaultNote {
  VaultNote({
    required this.id,
    required this.title,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.pinned = false,
  });

  final String id;
  String title;
  String content;
  final DateTime createdAt;
  DateTime updatedAt;
  DateTime? deletedAt;
  bool pinned;

  bool get isDeleted => deletedAt != null;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'content': content,
        'createdAt': _iso(createdAt),
        'updatedAt': _iso(updatedAt),
        'deletedAt': _iso(deletedAt),
        'pinned': pinned,
      };

  factory VaultNote.fromJson(Map<String, dynamic> j) => VaultNote(
        id: j['id'] as String,
        title: j['title'] as String,
        content: j['content'] as String,
        createdAt: _date(j['createdAt'])!,
        updatedAt: _date(j['updatedAt'])!,
        deletedAt: _date(j['deletedAt']),
        pinned: j['pinned'] as bool? ?? false,
      );
}

/// Everything that is not file content: names, folders, notes, per-vault
/// preferences. Serialized to JSON and stored encrypted as `index.pvb`.
class VaultIndex {
  VaultIndex({
    List<VaultItem>? items,
    List<VaultFolder>? folders,
    List<VaultNote>? notes,
    Map<String, dynamic>? prefs,
    this.revision = 0,
  })  : items = items ?? [],
        folders = folders ?? [],
        notes = notes ?? [],
        prefs = prefs ?? {};

  final List<VaultItem> items;
  final List<VaultFolder> folders;
  final List<VaultNote> notes;
  final Map<String, dynamic> prefs;
  int revision;

  Map<String, dynamic> toJson() => {
        'schema': 1,
        'revision': revision,
        'items': items.map((e) => e.toJson()).toList(),
        'folders': folders.map((e) => e.toJson()).toList(),
        'notes': notes.map((e) => e.toJson()).toList(),
        'prefs': prefs,
      };

  factory VaultIndex.fromJson(Map<String, dynamic> j) {
    List<Map<String, dynamic>> list(String k) => ((j[k] as List?) ?? const [])
        .map((e) => (e as Map).cast<String, dynamic>())
        .toList();
    return VaultIndex(
      revision: j['revision'] as int? ?? 0,
      items: list('items').map(VaultItem.fromJson).toList(),
      folders: list('folders').map(VaultFolder.fromJson).toList(),
      notes: list('notes').map(VaultNote.fromJson).toList(),
      prefs: ((j['prefs'] as Map?) ?? const {}).cast<String, dynamic>(),
    );
  }
}
