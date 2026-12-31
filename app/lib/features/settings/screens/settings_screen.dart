import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show Supabase, OtpType, UserAttributes;

import '../../../core/router/app_router.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/library_backup.dart';
import '../../../core/sync/cloud_restore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/locale_controller.dart';
import '../../../core/preferences/app_preferences.dart';
import '../../../core/sync/cloud_sync_service.dart';
import '../../../core/theme/theme_mode_controller.dart';
import '../../../design/components/primary_button.dart';
import '../../../design/tokens/colors.dart';
import '../../../design/tokens/spacing.dart';
import '../../../design/tokens/typography.dart';
import '../../../l10n/app_localizations.dart';
import '../../analytics/screens/archivist_wrapped_screen.dart';
import '../../analytics/services/collection_analytics_service.dart';
import '../../library/data/library_repository.dart';
import '../services/export_service.dart';

export '../../../core/preferences/app_preferences.dart'
    show cloudSyncEnabledProvider;

/// Settings screen per SPINE_BLUEPRINT.md Faz 9.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key, this.exportService = const ExportService()});

  final ExportService exportService;

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _isExporting = false;
  bool _isSyncing = false;

  LibraryBackup get _backup => LibraryBackup(ref.read(appDatabaseProvider));

  void _notice(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<String?> _prompt(String title, {required bool code}) async {
    final strings = AppLocalizations.of(context)!;
    var value = '';
    return showAdaptiveDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog.adaptive(
        title: Text(title),
        content: Material(
          color: Colors.transparent,
          child: TextField(
            autofocus: true,
            autocorrect: false,
            keyboardType: code
                ? TextInputType.number
                : TextInputType.emailAddress,
            autofillHints: [
              code ? AutofillHints.oneTimeCode : AutofillHints.email,
            ],
            onChanged: (text) => value = text.trim(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(strings.cancel),
          ),
          TextButton(
            onPressed: () {
              if (value.isNotEmpty) Navigator.pop(ctx, value);
            },
            child: Text(strings.confirm),
          ),
        ],
      ),
    );
  }

  Future<bool> _authenticate({required bool restore}) async {
    if (ref.read(remoteSyncGatewayProvider) is! SupabaseRemoteSyncGateway) {
      return true;
    }
    final auth = Supabase.instance.client.auth;
    final user = auth.currentUser;
    if (user != null && !user.isAnonymous) return true;
    final strings = AppLocalizations.of(context)!;
    final email = await _prompt(strings.backupEmail, code: false);
    if (email == null || !mounted) return false;
    if (user == null) {
      await auth.signInWithOtp(email: email, shouldCreateUser: !restore);
    } else {
      await auth.updateUser(UserAttributes(email: email));
    }
    if (!mounted) return false;
    final code = await _prompt(strings.backupCode, code: true);
    if (code == null) return false;
    await auth.verifyOTP(
      email: email,
      token: code,
      type: user == null ? OtpType.email : OtpType.emailChange,
    );
    if (auth.currentUser?.isAnonymous != false) throw const FormatException();
    return true;
  }

  Future<void> _toggleSync(bool enabled) async {
    if (_isSyncing) return;
    final strings = AppLocalizations.of(context);
    setState(() => _isSyncing = true);
    try {
      if (enabled && !await _authenticate(restore: false)) return;
      if (!mounted) return;
      ref.read(cloudSyncEnabledProvider.notifier).setEnabled(enabled);
    } catch (_) {
      _notice(strings?.backupFailed ?? 'Yedekleme işlemi tamamlanamadı.');
      return;
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
    if (enabled && mounted) await _syncNow();
  }

  Future<void> _restore({required bool cloud}) async {
    if (_isSyncing) return;
    final strings = AppLocalizations.of(context);
    if (!cloud && ref.read(cloudSyncEnabledProvider)) {
      _notice(strings?.disableSyncFirst ?? 'Önce bulut senkronizasyonunu kapatın.');
      return;
    }
    setState(() => _isSyncing = true);
    try {
      final backup = _backup;
      await backup.requireEmpty();
      if (!mounted) return;
      if (cloud) {
        if (!await _authenticate(restore: true) || !mounted) return;
        await CloudRestore.supabase(backup, Supabase.instance.client).run();
      } else {
        final file = await openFile(
          acceptedTypeGroups: const [
            XTypeGroup(
              label: 'JSON',
              extensions: ['json'],
              uniformTypeIdentifiers: ['public.json'],
              mimeTypes: ['application/json'],
            ),
          ],
        );
        if (file == null || !mounted) return;
        if (await file.length() > 32 * 1024 * 1024) {
          throw const FormatException();
        }
        await backup.importJson(await file.readAsString());
      }
      _notice(strings?.restoreDone ?? 'Yedek geri yüklendi.');
    } on LibraryNotEmpty {
      _notice(strings?.restoreEmpty ?? 'Geri yükleme için kütüphane boş olmalıdır.');
    } catch (_) {
      _notice(strings?.backupFailed ?? 'Yedekleme işlemi tamamlanamadı.');
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  Future<void> _syncNow() async {
    if (_isSyncing) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _isSyncing = true);

    try {
      final report = await ref.read(cloudSyncServiceProvider).syncPending();
      if (!mounted) return;
      if (report.hasErrors) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10n?.cloudSyncFailed(report.lastError ?? 'error') ??
                  'Senkronizasyon tamamlanamadı: ${report.lastError}',
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10n?.cloudSyncSuccess(report.synced) ??
                  '${report.synced} kayıt bulutla senkronize edildi.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  Future<void> _exportCsv() async {
    if (_isExporting) return;
    setState(() => _isExporting = true);

    try {
      final repo = ref.read(libraryRepositoryProvider);
      final books = await repo.getAllBooks();
      final csv = widget.exportService.generateCsv(books);
      await widget.exportService.shareExport(
        csv,
        filename: 'rafca_library.csv',
        mimeType: 'text/csv',
        subject: 'Rafça Library Export (CSV)',
      );
    } catch (_) {
      if (mounted) {
        _notice(
          AppLocalizations.of(context)?.backupFailed ??
              'Yedekleme işlemi tamamlanamadı.',
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _exportJson() async {
    if (_isExporting) return;
    setState(() => _isExporting = true);

    try {
      final json = await _backup.exportJson();
      if (!mounted) return;
      await widget.exportService.shareExport(
        json,
        filename: 'rafca_library.json',
        mimeType: 'application/json',
        subject: 'Rafça Library Export (JSON)',
      );
    } catch (_) {
      if (mounted) {
        _notice(
          AppLocalizations.of(context)?.backupFailed ??
              'Yedekleme işlemi tamamlanamadı.',
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _showClearLibraryDialog() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n?.clearLibraryConfirmTitle ?? 'Kütüphaneyi Sıfırla?'),
        content: Text(
          l10n?.clearLibraryConfirmMessage ??
              'Bu işlem tüm yerel verilerinizi kalıcı olarak silecektir. Bu işlem geri alınamaz!',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n?.cancel ?? 'İPTAL'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(ctx).colorScheme.error,
            ),
            child: Text(l10n?.delete ?? 'SİL'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await ref.read(libraryRepositoryProvider).clearAllData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n?.libraryCleared ?? 'Kütüphane temizlendi.'),
          ),
        );
      }
    }
  }

  void _showPrivacyDialog() {
    final l10n = AppLocalizations.of(context);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n?.privacyStatement ?? 'Gizlilik Sözleşmesi'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n?.privacyContent ??
                    'Fotoğraflar ve sırt kırpımları yalnızca cihazınızda saklanır. Sunucuya yalnızca OCR ile okunan düz metin gönderilir — o da yalnızca eşleştirme için.',
                style: SpineTypography.bodyMedium,
              ),
              const SizedBox(height: SpineSpacing.md),
              if (l10n?.cloudNotice != null) ...[
                Text(l10n!.cloudNotice, style: SpineTypography.bodyMedium),
                const SizedBox(height: SpineSpacing.md),
              ],
              Text(
                l10n?.privacyBullets ??
                    '• Kameralar yalnızca raf analizi anında kullanılır; video kaydı tutulmaz.\n'
                        '• Ham görüntüler buluta aktarılmaz.\n'
                        '• Eşleştirme servisi açık kaynaklı ve yerel önceliklidir.',
                style: SpineTypography.bodyMedium.copyWith(
                  color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        actions: [
          PrimaryButton(
            label: l10n?.close ?? 'KAPAT',
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final semantic = context.spineColors;
    final themeMode = ref.watch(themeModeControllerProvider);
    final currentLocale = ref.watch(localeControllerProvider);
    final cloudSyncEnabled = ref.watch(cloudSyncEnabledProvider);
    final syncService = ref.watch(cloudSyncServiceProvider);
    final syncConfigured = syncService.isConfigured;
    final pendingSyncCount = ref.watch(pendingSyncCountProvider).value ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n?.settingsTitle ?? 'Ayarlar',
          style: SpineTypography.headlineMedium,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: SpineSpacing.pageMargin,
          vertical: SpineSpacing.md,
        ),
        children: [
          // Section: Appearance
          _SectionHeader(title: l10n?.appearanceSection ?? 'Görünüm'),
          Card(
            margin: const EdgeInsets.only(bottom: SpineSpacing.lg),
            child: Padding(
              padding: const EdgeInsets.all(SpineSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n?.themeLabel ?? 'Tema',
                    style: SpineTypography.metadataCaps,
                  ),
                  const SizedBox(height: SpineSpacing.sm),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment(
                          value: ThemeMode.dark,
                          label: Text(
                            l10n?.themeDark ?? 'Koyu',
                            overflow: TextOverflow.ellipsis,
                          ),
                          icon: const Icon(Icons.dark_mode_outlined),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          label: Text(
                            l10n?.themeLight ?? 'Açık',
                            overflow: TextOverflow.ellipsis,
                          ),
                          icon: const Icon(Icons.light_mode_outlined),
                        ),
                        ButtonSegment(
                          value: ThemeMode.system,
                          label: Text(
                            l10n?.themeSystem ?? 'Sistem',
                            overflow: TextOverflow.ellipsis,
                          ),
                          icon: const Icon(Icons.brightness_auto_outlined),
                        ),
                      ],
                      selected: {themeMode},
                      onSelectionChanged: (selected) {
                        ref
                            .read(themeModeControllerProvider.notifier)
                            .set(selected.first);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Section: Language
          _SectionHeader(title: l10n?.languageSection ?? 'Dil / Language'),
          Card(
            margin: const EdgeInsets.only(bottom: SpineSpacing.lg),
            child: Padding(
              padding: const EdgeInsets.all(SpineSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n?.languageLabel ?? 'Uygulama Dili',
                    style: SpineTypography.metadataCaps,
                  ),
                  const SizedBox(height: SpineSpacing.sm),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<String>(
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment(
                          value: 'tr',
                          label: Text(
                            l10n?.langTurkish ?? 'Türkçe',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        ButtonSegment(
                          value: 'en',
                          label: Text(
                            l10n?.langEnglish ?? 'English',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        ButtonSegment(
                          value: 'system',
                          label: Text(
                            l10n?.langSystem ?? 'Sistem',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                      selected: {
                        if (currentLocale == null)
                          'system'
                        else if (currentLocale.languageCode == 'tr')
                          'tr'
                        else
                          'en',
                      },
                      onSelectionChanged: (selected) {
                        final val = selected.first;
                        if (val == 'system') {
                          ref
                              .read(localeControllerProvider.notifier)
                              .setLanguage(RafcaLanguage.system);
                        } else if (val == 'tr') {
                          ref
                              .read(localeControllerProvider.notifier)
                              .setLanguage(RafcaLanguage.turkish);
                        } else {
                          ref
                              .read(localeControllerProvider.notifier)
                              .setLanguage(RafcaLanguage.english);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Section: Cloud Sync
          _SectionHeader(title: l10n?.syncSection ?? 'Bulut ve Yedekleme'),
          Card(
            margin: const EdgeInsets.only(bottom: SpineSpacing.lg),
            child: Column(
              children: [
                SwitchListTile(
                  title: Text(
                    l10n?.cloudSync ?? 'Bulut Senkronizasyonu',
                    style: SpineTypography.bodyLarge,
                  ),
                  subtitle: Text(
                    !syncConfigured
                        ? (l10n?.cloudSyncNotConfigured ??
                              'Bu derlemede bulut sunucusu yapılandırılmamış; verileriniz yalnızca cihazda saklanır.')
                        : (pendingSyncCount > 0
                              ? (l10n?.cloudSyncPendingCount(
                                      pendingSyncCount,
                                    ) ??
                                    '$pendingSyncCount değişiklik senkronizasyon bekliyor')
                              : (l10n?.cloudSyncSubtitle ??
                                    'Değişiklikleri şifreli Supabase bulutuna yedekle')),
                    style: SpineTypography.bodyMedium.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  value: syncConfigured && cloudSyncEnabled,
                  activeThumbColor: Colors.white,
                  activeTrackColor: const Color(0xFF34C759),
                  onChanged: syncConfigured && !_isSyncing ? _toggleSync : null,
                ),
                if (syncConfigured)
                  ListTile(
                    leading: const Icon(Icons.cloud_download_outlined),
                    title: Text(l10n?.restoreCloud ?? 'Buluttan Geri Yükle'),
                    subtitle: Text(
                      l10n?.cloudNotice ?? 'Şifreli bulut yedeğinden geri yükle',
                    ),
                    onTap: _isSyncing ? null : () => _restore(cloud: true),
                  ),
                if (syncConfigured && cloudSyncEnabled) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      Icons.cloud_sync_outlined,
                      color: semantic.brass,
                    ),
                    title: Text(
                      _isSyncing
                          ? (l10n?.cloudSyncInProgress ??
                                'Senkronize ediliyor...')
                          : (l10n?.cloudSyncNow ?? 'Şimdi Senkronize Et'),
                    ),
                    subtitle: Text(
                      pendingSyncCount > 0
                          ? (l10n?.cloudSyncPendingCount(pendingSyncCount) ??
                                '$pendingSyncCount değişiklik bekliyor')
                          : (l10n?.cloudSyncUpToDate ??
                                'Tüm kayıtlar bulutla güncel'),
                    ),
                    trailing: _isSyncing
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.chevron_right),
                    onTap: _isSyncing ? null : _syncNow,
                  ),
                ],
              ],
            ),
          ),

          // Section: Data Management
          _SectionHeader(title: l10n?.dataSection ?? 'Veri Yönetimi'),
          Card(
            margin: const EdgeInsets.only(bottom: SpineSpacing.lg),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.auto_stories_outlined,
                    color: semantic.brass,
                  ),
                  title: Text(
                    l10n?.archivistWrappedTitle ??
                        'Arşiv Özeti (Archivist Wrapped)',
                  ),
                  subtitle: Text(
                    l10n?.colorHarmonyTitle ??
                        'Kütüphane DNA’sı ve infografik kart',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    final analytics = ref.read(collectionAnalyticsProvider);
                    ArchivistWrappedBottomSheet.show(
                      context,
                      analytics: analytics,
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.table_chart_outlined,
                    color: semantic.brass,
                  ),
                  title: Text(l10n?.exportCsv ?? 'CSV Olarak Dışa Aktar'),
                  subtitle: Text(
                    l10n?.exportCsvSubtitle ??
                        'Elektronik tablo formatında indir',
                  ),
                  trailing: _isExporting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.chevron_right),
                  onTap: _isExporting ? null : _exportCsv,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.code_rounded, color: semantic.brass),
                  title: Text(l10n?.exportJson ?? 'JSON Olarak Dışa Aktar'),
                  subtitle: Text(l10n?.exportJsonSubtitle ?? 'Tam veri dökümü'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _isExporting ? null : _exportJson,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.restore, color: semantic.brass),
                  title: Text(l10n?.restoreFile ?? 'Dosyadan Geri Yükle'),
                  subtitle: Text(
                    l10n?.restoreEmpty ?? 'Geri yükleme için kütüphane boş olmalıdır.',
                  ),
                  onTap: _isSyncing ? null : () => _restore(cloud: false),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.delete_forever_outlined,
                    color: theme.colorScheme.error,
                  ),
                  title: Text(
                    l10n?.clearLibrary ?? 'Kütüphaneyi Sıfırla',
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                  subtitle: Text(
                    l10n?.clearLibrarySubtitle ?? 'Tüm verileri sil',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: (_isSyncing || _isExporting)
                      ? null
                      : _showClearLibraryDialog,
                ),
              ],
            ),
          ),

          // Section: About & Privacy
          _SectionHeader(title: l10n?.aboutSection ?? 'Hakkında & Gizlilik'),
          Card(
            margin: const EdgeInsets.only(bottom: SpineSpacing.xxl),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.play_circle_outline_rounded,
                    color: semantic.brass,
                  ),
                  title: Text(l10n?.tourReplay ?? 'Turu yeniden izle'),
                  subtitle: Text(
                    l10n?.tourReplaySubtitle ??
                        'Örnek kitaplıkla açılır, kitaplarınıza dokunmaz',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    ref.read(onboardingCompletedProvider.notifier).reset();
                    context.go(Routes.onboarding);
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.security_outlined, color: semantic.brass),
                  title: Text(l10n?.privacyStatement ?? 'Gizlilik Sözleşmesi'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _showPrivacyDialog,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.auto_stories_outlined,
                    color: semantic.brass,
                  ),
                  title: Text(l10n?.appName ?? 'Rafça'),
                  subtitle: Text(
                    l10n?.nocturnalArchivist ??
                        'Nocturnal Archivist Tasarım Sistemi',
                  ),
                  trailing: Text('v1.0.0', style: SpineTypography.metadataCaps),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(
        left: SpineSpacing.md,
        bottom: SpineSpacing.xs,
      ),
      child: Text(
        uppercaseForLocale(title, Localizations.maybeLocaleOf(context)),
        style: SpineTypography.metadataCaps.copyWith(
          color: scheme.onSurfaceVariant,
          fontSize: 12,
          letterSpacing: 0.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
