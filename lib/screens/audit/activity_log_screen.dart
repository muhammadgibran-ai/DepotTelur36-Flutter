import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:depot_telur_36/core/theme/app_theme.dart';
import 'package:depot_telur_36/models/activity_log.dart';
import 'package:depot_telur_36/models/sync_status.dart';
import 'package:depot_telur_36/viewmodels/activity_log_view_model.dart';
import 'package:depot_telur_36/widgets/auth_interactive_widgets.dart';
import 'package:depot_telur_36/widgets/master_crud_widgets.dart';
import 'package:depot_telur_36/widgets/transaction_widgets.dart';

/// Layar Audit `Log Aktivitas` khusus Owner: menampilkan siapa yang baru saja
/// melakukan operasional, aktivitas apa, serta hari, tanggal, dan jam lengkap.
class ActivityLogScreen extends StatefulWidget {
  const ActivityLogScreen({
    super.key,
    required this.viewModel,
  });

  final ActivityLogViewModel viewModel;

  @override
  State<ActivityLogScreen> createState() => _ActivityLogScreenState();
}

class _ActivityLogScreenState extends State<ActivityLogScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.viewModel.searchQuery;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.viewModel.loadData(silent: widget.viewModel.allLogs.isNotEmpty);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _handleExportCsv() async {
    final result = await widget.viewModel.exportCsvToFile();
    if (!mounted || result == null) return;
    HapticFeedback.lightImpact();
    await Clipboard.setData(ClipboardData(text: result.csvContent));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            'CSV disimpan (${result.fileName}) & disalin ke clipboard.',
          ),
        ),
      );
  }

  String _daySectionHeader(DateTime dt, DateTime now) {
    final local = dt.toLocal();
    final today = DateTime(now.year, now.month, now.day);
    final logDay = DateTime(local.year, local.month, local.day);
    final diff = today.difference(logDay).inDays;
    final formatted = formatHariTanggal(local);
    if (diff == 0) return 'Hari Ini · $formatted';
    if (diff == 1) return 'Kemarin · $formatted';
    return formatted;
  }

  void _openLogDetail(ActivityLog log) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.borderSubtle,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  log.action.label,
                  style: AppTypography.heading(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                _DetailSheetRow(label: 'Pelaku', value: log.actorName),
                _DetailSheetRow(label: 'Peran', value: log.actorRole.label),
                _DetailSheetRow(label: 'Modul', value: log.module.label),
                _DetailSheetRow(
                  label: 'Hari & Waktu',
                  value: formatHariTanggalJamDetik(log.createdAt),
                ),
                if (log.entityLabel.trim().isNotEmpty)
                  _DetailSheetRow(label: 'Objek', value: log.entityLabel),
                _DetailSheetRow(
                  label: 'Status Sync',
                  value: log.syncStatus == SyncStatus.synced
                      ? 'Tersinkron ke Cloud'
                      : 'Pending Sync (Lokal)',
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceWarm,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: Text(
                    log.description,
                    style: AppTypography.body(
                      fontSize: 13,
                      color: AppColors.textPrimary,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceWarm,
      body: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          final vm = widget.viewModel;
          if (!vm.isAuthorized) {
            return Column(
              children: [
                const MasterAmberHeader(
                  showBackButton: true,
                  title: 'Log Aktivitas',
                  subtitle: 'Akses audit khusus Owner DepotTelur36',
                ),
                const Expanded(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(
                      child: MasterEmptyStateCard(
                        icon: Icons.lock_outline_rounded,
                        title: 'Khusus Owner DepotTelur36',
                        subtitle:
                            'Seluruh Log Aktivitas sistem hanya dapat dilihat oleh peran Owner.',
                      ),
                    ),
                  ),
                ),
              ],
            );
          }

          final logs = vm.filteredLogs;
          final now = DateTime.now();

          return Column(
            children: [
              MasterAmberHeader(
                title: 'Log Aktivitas',
                subtitle: 'Riwayat aktivitas toko',
                showBackButton: true,
                badgeLabel: 'OWNER',
                actionLabel: vm.isExporting ? '...' : 'CSV',
                actionIcon: Icons.download_rounded,
                onAction: vm.isExporting ? null : _handleExportCsv,
              ),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.ink,
                  backgroundColor: AppColors.surface,
                  onRefresh: () => vm.loadData(),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      16,
                      14,
                      16,
                      MediaQuery.paddingOf(context).bottom + 24,
                    ),
                    children: [
                      MasterSearchField(
                        controller: _searchController,
                        hintText: 'Cari pelaku, aktivitas, nota, atau hari...',
                        onChanged: vm.setSearchQuery,
                        onClear: () {
                          _searchController.clear();
                          vm.setSearchQuery('');
                        },
                      ),
                      const SizedBox(height: 10),
                      TransactionFilterChipBar<ActivityLogModuleFilter>(
                        options: [
                          for (final f in ActivityLogModuleFilter.values)
                            (value: f, label: f.label),
                        ],
                        selectedValue: vm.moduleFilter,
                        onSelected: vm.setModuleFilter,
                      ),
                      const SizedBox(height: 6),
                      TransactionFilterChipBar<ActivityLogRoleFilter>(
                        options: [
                          for (final r in ActivityLogRoleFilter.values)
                            (value: r, label: r.label),
                        ],
                        selectedValue: vm.roleFilter,
                        onSelected: vm.setRoleFilter,
                      ),
                      const SizedBox(height: 12),
                      AuthFeedbackBanner(
                        errorMessage: vm.errorMessage,
                        infoMessage: vm.feedbackMessage,
                        onDismiss: vm.clearMessages,
                      ),
                      if (vm.isLoading && vm.allLogs.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 40),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: AppColors.ink,
                            ),
                          ),
                        )
                      else if (logs.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppColors.borderSubtle),
                          ),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.history_toggle_off_rounded,
                                size: 34,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Belum ada catatan aktivitas',
                                style: AppTypography.heading(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Setiap login, pembuatan transaksi, pengajuan arsip, dan perubahan master data akan tercatat otomatis di sini.',
                                textAlign: TextAlign.center,
                                style: AppTypography.body(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        ..._buildGroupedLogItems(logs, now),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _buildGroupedLogItems(List<ActivityLog> logs, DateTime now) {
    final widgets = <Widget>[];
    String? lastGroupLabel;

    for (var i = 0; i < logs.length; i++) {
      final log = logs[i];
      final groupLabel = _daySectionHeader(log.createdAt, now);
      if (groupLabel != lastGroupLabel) {
        if (widgets.isNotEmpty) {
          widgets.add(const SizedBox(height: 10));
        }
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 8, left: 2),
            child: Text(
              groupLabel,
              style: AppTypography.heading(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        );
        lastGroupLabel = groupLabel;
      }

      widgets.add(
        _ActivityLogCard(
          log: log,
          onTap: () => _openLogDetail(log),
        ),
      );
      widgets.add(const SizedBox(height: 8));
    }
    return widgets;
  }
}

class _ActivityLogCard extends StatelessWidget {
  const _ActivityLogCard({
    required this.log,
    required this.onTap,
  });

  final ActivityLog log;
  final VoidCallback onTap;

  ({IconData icon, Color bg, Color fg}) _styleForAction(ActivityAction action) {
    return switch (action) {
      ActivityAction.createNota ||
      ActivityAction.createFaktur ||
      ActivityAction.createBarang ||
      ActivityAction.createSupplier ||
      ActivityAction.createCustomer ||
      ActivityAction.createPetugas ||
      ActivityAction.login =>
        (
          icon: Icons.add_task_rounded,
          bg: AppColors.successBg,
          fg: AppColors.success,
        ),
      ActivityAction.requestArchiveNota ||
      ActivityAction.requestArchiveFaktur ||
      ActivityAction.approveArchiveNota ||
      ActivityAction.approveArchiveFaktur ||
      ActivityAction.archiveNota ||
      ActivityAction.archiveFaktur =>
        (
          icon: Icons.archive_outlined,
          bg: const Color(0xFFFEF3C7),
          fg: const Color(0xFF92400E),
        ),
      ActivityAction.rejectArchiveNota ||
      ActivityAction.rejectArchiveFaktur ||
      ActivityAction.deleteBarang ||
      ActivityAction.deleteSupplier ||
      ActivityAction.deleteCustomer ||
      ActivityAction.deletePetugas =>
        (
          icon: Icons.gpp_maybe_outlined,
          bg: AppColors.dangerBg,
          fg: AppColors.danger,
        ),
      ActivityAction.logout => (
        icon: Icons.logout_rounded,
        bg: AppColors.inputBg,
        fg: AppColors.textSecondary,
      ),
      _ => (
        icon: Icons.edit_note_rounded,
        bg: AppColors.yolkSoft,
        fg: AppColors.ink,
      ),
    };
  }

  String _compactSummary(ActivityLog log) {
    final raw = log.description.trim();
    if (raw.isEmpty) return log.entityLabel;

    // Ringkas otomatis format log lama yang tersimpan di SQLite/Firestore
    if (log.action == ActivityAction.logout) {
      return 'Keluar dari aplikasi';
    }
    if (log.action == ActivityAction.login) {
      final emailMatch = RegExp(r'\(([^)]+@[^)]+)\)').firstMatch(raw);
      if (raw.contains('Google')) {
        return emailMatch != null ? 'Via Google (${emailMatch.group(1)})' : 'Via Google';
      }
      if (raw.contains('Email/ID Akun')) {
        return emailMatch != null ? 'Via Email (${emailMatch.group(1)})' : 'Via Email';
      }
      if (raw.contains('offline')) return 'Login offline';
      if (raw.contains('lokal')) return 'Login lokal';
    }

    var text = raw
        .replaceFirst(RegExp(r'^Mengajukan pengarsipan\s+'), '')
        .replaceFirst(RegExp(r'^Mengarsipkan\s+'), '')
        .replaceFirst(RegExp(r'^Menyetujui pengajuan arsip\s+'), '')
        .replaceFirst(RegExp(r'^Menolak pengajuan arsip\s+'), '')
        .replaceFirst(RegExp(r'^Membuat\s+'), '')
        .replaceFirst(RegExp(r'^Mencatat\s+'), '')
        .replaceAll(' untuk menunggu persetujuan Owner.', ' ·')
        .replaceAll(
          ' secara langsung; stok terjual dikembalikan dan dikeluarkan dari omzet.',
          ' ·',
        )
        .replaceAll(
          '; stok terjual dikembalikan dan dikeluarkan dari omzet.',
          ' ·',
        )
        .replaceAll(' secara langsung; stok masuk dikurangi kembali.', ' ·')
        .replaceAll('; stok masuk dikurangi kembali.', ' ·')
        .replaceAll('; transaksi tetap aktif.', '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (text.endsWith('·')) {
      text = text.substring(0, text.length - 1).trim();
    }
    return text;
  }

  @override
  Widget build(BuildContext context) {
    final badge = _styleForAction(log.action);
    final isOwnerActor = log.actorRole == UserRole.owner;
    final roleShort = isOwnerActor ? 'Owner' : 'Petugas';
    final summary = _compactSummary(log);

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        key: ValueKey('activity_log_card_${log.remoteId}'),
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: badge.bg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(badge.icon, size: 18, color: badge.fg),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            log.action.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.heading(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          formatJamMenit(log.createdAt),
                          style: AppTypography.body(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Wrap(
                      spacing: 6,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          log.actorName,
                          style: AppTypography.body(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: isOwnerActor
                                ? AppColors.ink
                                : AppColors.inputBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            roleShort,
                            style: AppTypography.body(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: isOwnerActor
                                  ? AppColors.yolk
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (summary.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        summary,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.body(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailSheetRow extends StatelessWidget {
  const _DetailSheetRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 104,
            child: Text(
              label,
              style: AppTypography.body(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: AppTypography.body(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
