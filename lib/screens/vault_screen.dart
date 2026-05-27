import 'package:calculator_vault/l10n/app_localizations.dart';
import 'package:calculator_vault/main.dart' show isFakeVaultMode, isVaultVisible;
import 'package:calculator_vault/services/analytics_service.dart';
import 'package:calculator_vault/services/file_service.dart';
import 'package:calculator_vault/theme/app_theme.dart';
import 'package:calculator_vault/widgets/app_scaffold.dart';
import 'package:calculator_vault/widgets/vault_fab_menu.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_ads_kit/google_ads_kit.dart';

enum _BrowseViewMode { grid, list }

/// Main vault screen showing category cards in a 2-column grid, a storage
/// status bar, and a FAB that opens the full-screen grid overlay.
class VaultScreen extends StatefulWidget {
  const VaultScreen({super.key});

  @override
  State<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends State<VaultScreen> {
  _BrowseViewMode _viewMode = _BrowseViewMode.grid;
  late final BannerAdController _collapsibleBannerController;

  int? _screenWidth;

  @override
  void initState() {
    super.initState();
    AnalyticsService.instance.logScreenView('vault');
    FileService.dataVersion.addListener(_onDataChanged);
    _collapsibleBannerController = BannerAdController(
      size: BannerSize.adaptiveBanner,
      collapsible: CollapsiblePosition.bottom,
    );
    _collapsibleBannerController.addListener(_onDataChanged);
    isVaultVisible.addListener(_onVaultVisibilityChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final newWidth = MediaQuery.sizeOf(context).width.truncate();
    if (_screenWidth == null && isVaultVisible.value) {
      _screenWidth = newWidth;
      _collapsibleBannerController.load(adaptiveWidth: newWidth);
    } else {
      _screenWidth = newWidth;
    }
  }

  @override
  void dispose() {
    FileService.dataVersion.removeListener(_onDataChanged);
    isVaultVisible.removeListener(_onVaultVisibilityChanged);
    _collapsibleBannerController.removeListener(_onDataChanged);
    _collapsibleBannerController.dispose();
    super.dispose();
  }

  void _onVaultVisibilityChanged() {
    if (isVaultVisible.value) {
      _collapsibleBannerController.load(adaptiveWidth: _screenWidth);
    } else {
      _collapsibleBannerController.clear();
    }
  }

  void _onDataChanged() {
    if (mounted) setState(() {});
  }

  List<_VaultCategory> _categories(AppLocalizations l) {
    final isFake = isFakeVaultMode.value;
    final cats = <_VaultCategory>[
      _VaultCategory(
        l.pictures,
        'Pictures',
        isFake ? 0 : FileService.getFolderCount('Pictures'),
        Icons.photo_library,
        AppTheme.primaryContainer,
        false,
      ),
      _VaultCategory(
        l.videos,
        'Videos',
        isFake ? 0 : FileService.getFolderCount('Videos'),
        Icons.videocam,
        const Color(0xFF8B2500),
        false,
      ),
      _VaultCategory(
        l.files,
        'Files',
        isFake ? 0 : FileService.getFolderCount('Files'),
        Icons.inventory_2,
        const Color(0xFF7B5EA7),
        false,
      ),
    ];
    if (!isFake) {
      final custom = FileService.getCustomFolders();
      for (int i = 0; i < custom.length; i++) {
        // Skip subfolders — they contain '/' and belong inside their parent
        if (custom[i].contains('/')) continue;
        cats.add(
          _VaultCategory(
            custom[i],
            custom[i],
            FileService.getFolderCount(custom[i]),
            Icons.folder,
            AppTheme.primaryContainer,
            true,
          ),
        );
      }
    }
    return cats;
  }

  Future<void> _showCreateFolderDialog() async {
    final l = AppLocalizations.of(context);
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          l.createNewFolder,
          style: AppTheme.appFont(
            color: AppTheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: TextStyle(color: AppTheme.onSurface),
          decoration: InputDecoration(
            hintText: l.folderName,
            hintStyle: TextStyle(
              color: AppTheme.onSurfaceVariant.withAlpha(120),
            ),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(
                color: AppTheme.onSurfaceVariant.withAlpha(80),
              ),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: AppTheme.primary),
            ),
          ),
          onSubmitted: (value) {
            FocusScope.of(ctx).unfocus();
            Navigator.pop(ctx, value);
          },
        ),
        actions: [
          TextButton(
            onPressed: () {
              FocusScope.of(ctx).unfocus();
              Navigator.pop(ctx);
            },
            child: Text(
              l.cancel,
              style: AppTheme.appFont(color: AppTheme.onSurfaceVariant),
            ),
          ),
          TextButton(
            onPressed: () {
              FocusScope.of(ctx).unfocus();
              Navigator.pop(ctx, controller.text);
            },
            child: Text(
              l.create,
              style: AppTheme.appFont(color: AppTheme.primary),
            ),
          ),
        ],
      ),
    );

    if (name == null || name.trim().isEmpty || !mounted) return;

    final created = await FileService.createFolder(name.trim());
    if (!mounted) return;

    if (created) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.folderCreated(name.trim())),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.folderAlreadyExists),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _showDeleteFolderDialog(_VaultCategory category) async {
    final l = AppLocalizations.of(context);
    final fileCount = category.count;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          l.deleteFolder,
          style: AppTheme.appFont(
            color: AppTheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Text(
          fileCount > 0
              ? l.deleteFolderWithFiles(category.displayLabel, fileCount)
              : l.deleteEmptyFolderQ(category.displayLabel),
          style: AppTheme.appFont(
            color: AppTheme.onSurfaceVariant,
            fontSize: 13,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              l.cancel,
              style: AppTheme.appFont(color: AppTheme.onSurfaceVariant),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              l.delete,
              style: AppTheme.appFont(color: AppTheme.error),
            ),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    final deletedCount = await FileService.deleteFolder(category.label);
    if (!mounted) return;

    setState(() {});

    final msg = deletedCount > 0
        ? l.folderDeletedWithFilesMsg(category.label, deletedCount)
        : l.folderDeletedMsg(category.label);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  void _openFabMenu() {
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.transparent,
      transitionDuration: Duration.zero,
      pageBuilder: (_, __, ___) => const VaultFabMenu(),
    ).then((_) {
      if (mounted) setState(() {}); // refresh counts after files added
    });
  }

  void _showInfoDialog(BuildContext context) {
    final l = AppLocalizations.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          l.veryImportant,
          style: AppTheme.appFont(
            color: AppTheme.onSurface,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _infoParagraph(l.infoRecoveryCode),
              const SizedBox(height: 14),
              _infoParagraph(l.infoReinstall),
              const SizedBox(height: 14),
              _infoParagraph(l.infoStoragePath),
              const SizedBox(height: 14),
              _infoParagraph(l.infoFilesOnDevice),
              const SizedBox(height: 14),
              _infoParagraph(l.infoBackupData),
              const SizedBox(height: 14),
              _infoParagraph(l.infoDoNotClean),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              l.gotIt,
              style: AppTheme.appFont(
                color: AppTheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _infoParagraph(String text) {
    return Text(
      text,
      style: AppTheme.appFont(
        color: AppTheme.onSurfaceVariant,
        fontSize: 13,
        height: 1.6,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final l = AppLocalizations.of(context);
    return AppScaffold(
      title: l.vault,
      showBannerAd: false,
      actions: [
        IconButton(
          icon: Icon(Icons.info_outline, color: AppTheme.onSurface),
          onPressed: () => _showInfoDialog(context),
        ),
        if (!isFakeVaultMode.value)
          IconButton(
            icon: Icon(Icons.create_new_folder, color: AppTheme.onSurface),
            onPressed: _showCreateFolderDialog,
          ),
        PopupMenuButton<String>(
          icon: Icon(Icons.more_vert, color: AppTheme.onSurface),
          color: AppTheme.surfaceContainerHigh,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          onSelected: (value) {
            if (value == 'view_mode') {
              setState(() {
                _viewMode = _viewMode == _BrowseViewMode.grid
                    ? _BrowseViewMode.list
                    : _BrowseViewMode.grid;
              });
            }
          },
          itemBuilder: (_) {
            final isGrid = _viewMode == _BrowseViewMode.grid;
            return [
              PopupMenuItem(
                value: 'view_mode',
                child: Row(
                  children: [
                    Icon(
                      isGrid ? Icons.view_list : Icons.grid_view,
                      color: AppTheme.onSurface,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      isGrid ? l.listView : l.gridView,
                      style: TextStyle(color: AppTheme.onSurface),
                    ),
                  ],
                ),
              ),
            ];
          },
        ),
      ],
      floatingActionButton: isFakeVaultMode.value
          ? null
          : Padding(
              padding: EdgeInsets.only(
                bottom: _collapsibleBannerController.isLoaded ? 100 : 0,
              ),
              child: FloatingActionButton(
                backgroundColor: AppTheme.primaryContainer,
                onPressed: _openFabMenu,
                child: const Icon(Icons.add, color: Colors.white),
              ),
            ),
      body: Column(
        children: [
          Expanded(child: _buildBody()),
          BannerAdWidget(controller: _collapsibleBannerController),
        ],
      ),
    );
  }

  // ---------- Body ----------

  Widget _buildBody() {
    return _viewMode == _BrowseViewMode.grid
        ? _buildCategoryGrid()
        : _buildFileList();
  }

  Widget _buildCategoryGrid() {
    final l = AppLocalizations.of(context);
    final cats = _categories(l);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        children: [
          // ---- category grid ----
          Expanded(
            child: GridView.builder(
              itemCount: cats.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 0.85,
              ),
              itemBuilder: (context, index) {
                final cat = cats[index];
                return _CategoryCard(
                  category: cat,
                  onLongPress: cat.isCustom
                      ? () => _showDeleteFolderDialog(cat)
                      : null,
                );
              },
            ),
          ),

          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildFileList() {
    final l = AppLocalizations.of(context);
    final cats = _categories(l);
    if (cats.isEmpty) {
      return Center(
        child: Text(
          l.noFoldersInVault,
          style: AppTheme.appFont(
            color: AppTheme.onSurfaceVariant,
            fontSize: 16,
          ),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      itemCount: cats.length,
      separatorBuilder: (_, __) =>
          Divider(height: 1, color: AppTheme.surfaceContainerHigh),
      itemBuilder: (context, index) {
        final cat = cats[index];
        return _CategoryListItem(
          category: cat,
          onTap: () async {
            await context.push('/vault/folder/${cat.label}');
            if (mounted) setState(() {});
          },
          onLongPress: cat.isCustom ? () => _showDeleteFolderDialog(cat) : null,
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Data model
// ---------------------------------------------------------------------------

class _VaultCategory {
  final String label;
  final String displayLabel;
  final int count;
  final IconData icon;
  final Color color;
  final bool isCustom;

  const _VaultCategory(
    this.displayLabel,
    this.label,
    this.count,
    this.icon,
    this.color,
    this.isCustom,
  );
}

// ---------------------------------------------------------------------------
// Category card widget
// ---------------------------------------------------------------------------

class _CategoryCard extends StatelessWidget {
  final _VaultCategory category;
  final VoidCallback? onLongPress;

  const _CategoryCard({required this.category, this.onLongPress});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: onLongPress,
      onTap: () async {
        await context.push('/vault/folder/${category.label}');
        if (context.mounted) {
          (context as Element).markNeedsBuild();
        }
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ---- icon area ----
            Expanded(
              child: Container(
                color: category.color,
                child: Center(
                  child: Icon(category.icon, size: 56, color: Colors.white),
                ),
              ),
            ),

            // ---- label strip ----
            Container(
              color: AppTheme.surfaceContainer,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Text(
                '${category.displayLabel} (${category.count})',
                style: TextStyle(
                  color: AppTheme.onSurface,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Category list item (for List view mode on the root browse screen)
// ---------------------------------------------------------------------------

class _CategoryListItem extends StatelessWidget {
  final _VaultCategory category;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const _CategoryListItem({
    required this.category,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            // Folder icon
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: category.color.withAlpha(30),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: Icon(category.icon, color: category.color, size: 26),
              ),
            ),
            const SizedBox(width: 14),
            // Folder name + file count
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    category.displayLabel,
                    style: AppTheme.appFont(
                      color: AppTheme.onSurface,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${category.count} file${category.count == 1 ? '' : 's'}',
                    style: AppTheme.appFont(
                      color: AppTheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            // Arrow
            Icon(
              Icons.chevron_right,
              color: AppTheme.onSurfaceVariant,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}
