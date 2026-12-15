import 'package:material_ui/material_ui.dart';

import 'package:depot_telur_36/core/theme/app_theme.dart';
import 'package:depot_telur_36/screens/transaksi/detail_nota_screen.dart';
import 'package:depot_telur_36/screens/transaksi/kasir_nota_screen.dart';
import 'package:depot_telur_36/viewmodels/transaction_crud_view_model.dart';
import 'package:depot_telur_36/widgets/auth_interactive_widgets.dart';
import 'package:depot_telur_36/widgets/master_crud_widgets.dart';
import 'package:depot_telur_36/widgets/transaction_widgets.dart';

/// Layar standalone Pendev `16 Riwayat Nota (Kasir)` untuk melihat & mencari semua Nota.
class RiwayatNotaScreen extends StatelessWidget {
  const RiwayatNotaScreen({
    super.key,
    required this.viewModel,
    this.onCreateNota,
    this.onTransactionChanged,
  });

  final TransactionCrudViewModel viewModel;
  final VoidCallback? onCreateNota;
  final Future<void> Function()? onTransactionChanged;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceWarm,
      body: RiwayatNotaView(
        viewModel: viewModel,
        embedded: false,
        onCreateNota: onCreateNota,
        onTransactionChanged: onTransactionChanged,
      ),
    );
  }
}

/// Konten Pendev `16 Riwayat Nota (Kasir)` untuk tab `Nota` Owner maupun layar penuh.
class RiwayatNotaView extends StatefulWidget {
  const RiwayatNotaView({
    super.key,
    required this.viewModel,
    this.embedded = true,
    this.onCreateNota,
    this.onTransactionChanged,
  });

  final TransactionCrudViewModel viewModel;
  final bool embedded;
  final VoidCallback? onCreateNota;
  final Future<void> Function()? onTransactionChanged;

  @override
  State<RiwayatNotaView> createState() => _RiwayatNotaViewState();
}

class _RiwayatNotaViewState extends State<RiwayatNotaView> {
  final TextEditingController _searchController = TextEditingController();
  String? _dismissedMessage;

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.viewModel.notaHistoryQuery;
  }

  @override
  void didUpdateWidget(covariant RiwayatNotaView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.viewModel.notaHistoryQuery != _searchController.text) {
      _searchController.text = widget.viewModel.notaHistoryQuery;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openCreateNota() async {
    if (widget.onCreateNota != null) {
      widget.onCreateNota!();
      return;
    }
    await Navigator.of(context).push<void>(
      buildAuthRoute<void>(
        KasirNotaScreen(
          viewModel: widget.viewModel,
          onTransactionSaved: widget.onTransactionChanged,
        ),
      ),
    );
  }

  Future<void> _openDetail(int index) async {
    final nota = widget.viewModel.filteredNotas[index];
    final changed = await Navigator.of(context).push<bool>(
      buildAuthRoute<bool>(
        DetailNotaScreen(viewModel: widget.viewModel, nota: nota),
      ),
    );
    if (changed == true && mounted) {
      _dismissedMessage = null;
      await widget.onTransactionChanged?.call();
    }
  }

  Future<void> _confirmClearArchivedView() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Bersihkan tampilan arsip?',
          style: AppTypography.heading(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          'Kartu arsip akan disembunyikan dari daftar ini. Data tetap tersimpan untuk audit dan bisa ditampilkan lagi kapan saja.',
          style: AppTypography.body(
            fontSize: 13,
            color: AppColors.textSecondary,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const ValueKey('confirm_clear_archived_nota_btn'),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: FilledButton.styleFrom(
              minimumSize: const Size(88, 48),
              backgroundColor: AppColors.ink,
              foregroundColor: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Bersihkan'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      _dismissedMessage = null;
      await widget.viewModel.clearVisibleArchivedNotas();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final notas = vm.filteredNotas;
        final activeSuccess = vm.successMessage;
        final bannerMsg =
            (activeSuccess != null && activeSuccess != _dismissedMessage)
                ? activeSuccess
                : null;

        return Column(
          children: [
            MasterAmberHeader(
              title: 'Riwayat Nota',
              subtitle: 'Pantau dan kelola transaksi penjualan kasir',
              showBackButton: !widget.embedded,
              badgeLabel: widget.embedded ? 'Khusus Owner · Audit Nota' : null,
              actionLabel: '+ Nota',
              onAction: _openCreateNota,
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
                      hintText: 'Cari pelanggan, no nota, atau tanggal...',
                      onChanged: vm.setNotaHistoryQuery,
                      onClear: () {
                        _searchController.clear();
                        vm.setNotaHistoryQuery('');
                      },
                    ),
                    const SizedBox(height: 10),
                    TransactionFilterChipBar<TransactionArchiveFilter>(
                      options: [
                        (
                          value: TransactionArchiveFilter.aktif,
                          label: 'Aktif (${vm.activeNotaCount})',
                        ),
                        (
                          value: TransactionArchiveFilter.menungguPersetujuan,
                          label: 'Menunggu ACC (${vm.pendingArchiveNotaCount})',
                        ),
                        (
                          value: TransactionArchiveFilter.arsip,
                          label: 'Arsip (${vm.archivedNotaCount})',
                        ),
                      ],
                      selectedValue: vm.notaArchiveFilter,
                      onSelected: vm.setNotaArchiveFilter,
                    ),
                    const SizedBox(height: 6),
                    TransactionFilterChipBar<NotaHistoryDateFilter>(
                      options: [
                        for (final f in NotaHistoryDateFilter.values)
                          (value: f, label: f.label),
                      ],
                      selectedValue: vm.notaDateFilter,
                      onSelected: vm.setNotaDateFilter,
                    ),
                    const SizedBox(height: 12),
                    AuthFeedbackBanner(
                      infoMessage: bannerMsg,
                      onDismiss: () {
                        setState(() => _dismissedMessage = bannerMsg);
                        vm.clearMessages();
                      },
                    ),
                    if (vm.isOwner &&
                        vm.notaArchiveFilter ==
                            TransactionArchiveFilter.arsip &&
                        vm.archivedNotaCount > 0) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.borderSubtle),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Data arsip tetap aman untuk audit',
                                style: AppTypography.body(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                            TextButton.icon(
                              key: const ValueKey('clear_archived_nota_btn'),
                              onPressed: _confirmClearArchivedView,
                              icon: const Icon(
                                Icons.cleaning_services_outlined,
                                size: 16,
                              ),
                              label: const Text('Bersihkan'),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.ink,
                                minimumSize: const Size(48, 48),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (vm.isLoading && vm.notas.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.ink,
                          ),
                        ),
                      )
                    else if (notas.isEmpty)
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
                              Icons.receipt_long_rounded,
                              size: 34,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              switch (vm.notaArchiveFilter) {
                                TransactionArchiveFilter.aktif =>
                                  'Belum ada nota aktif',
                                TransactionArchiveFilter.menungguPersetujuan =>
                                  'Tidak ada pengajuan arsip',
                                TransactionArchiveFilter.arsip =>
                                  vm.hiddenArchivedNotaCount > 0
                                      ? 'Tampilan arsip bersih'
                                      : 'Belum ada nota yang diarsipkan',
                              },
                              style: AppTypography.heading(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              switch (vm.notaArchiveFilter) {
                                TransactionArchiveFilter.aktif =>
                                  'Transaksi kasir yang tercatat akan tampil di sini.',
                                TransactionArchiveFilter.menungguPersetujuan =>
                                  'Pengajuan arsip dari petugas akan muncul di sini.',
                                TransactionArchiveFilter.arsip =>
                                  vm.hiddenArchivedNotaCount > 0
                                      ? '${vm.hiddenArchivedNotaCount} arsip disembunyikan. Data tetap aman untuk audit.'
                                      : 'Nota yang diarsipkan tersimpan di sini tanpa memengaruhi omzet.',
                              },
                              textAlign: TextAlign.center,
                              style: AppTypography.body(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            if (vm.isOwner &&
                                vm.notaArchiveFilter ==
                                    TransactionArchiveFilter.arsip &&
                                vm.hiddenArchivedNotaCount > 0) ...[
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                key: const ValueKey(
                                  'restore_hidden_archived_nota_btn',
                                ),
                                onPressed: () {
                                  _dismissedMessage = null;
                                  vm.restoreHiddenArchivedNotas();
                                },
                                icon: const Icon(
                                  Icons.visibility_outlined,
                                  size: 17,
                                ),
                                label: Text(
                                  'Tampilkan ${vm.hiddenArchivedNotaCount} arsip tersembunyi',
                                ),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                  foregroundColor: AppColors.ink,
                                  side: const BorderSide(
                                    color: AppColors.borderSubtle,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      )
                    else ...[
                      for (var i = 0; i < notas.length; i++) ...[
                        Builder(
                          builder: (context) {
                            final nota = notas[i];
                            final customer =
                                (nota.namaCustomer ?? '').trim().isNotEmpty
                                    ? nota.namaCustomer!
                                    : 'Pelanggan';
                            final petugas =
                                (nota.namaPetugas ?? '').trim().isNotEmpty
                                    ? nota.namaPetugas!
                                    : 'Kasir';
                            String? archiveHint;
                            if (nota.isPendingArchive) {
                              archiveHint =
                                  'Diajukan oleh ${nota.archiveRequestedBy ?? 'Petugas'}: ${nota.archiveReason ?? '-'}';
                            } else if (nota.isArchived) {
                              archiveHint =
                                  'Diarsipkan oleh ${nota.archivedBy ?? 'Owner'} · ${nota.archiveReason ?? '-'}';
                            }
                            return TransactionHistoryCard(
                              cardKey: ValueKey('nota_card_${nota.idNota}'),
                              title:
                                  'Nota #${nota.idNota ?? '-'} · $customer',
                              metaText:
                                  '${TransactionCrudViewModel.formatDisplayDate(nota.tanggalNota)} · Kasir: $petugas',
                              itemsSummary: buildTransactionItemsSummary(
                                nota.details
                                    .map(
                                      (d) => (
                                        nama: d.namaBarang,
                                        qty: d.banyaknya,
                                        satuan: d.satuan,
                                      ),
                                    )
                                    .toList(growable: false),
                              ),
                              totalAmount: nota.total,
                              syncStatus: nota.syncStatus,
                              archiveStatus: nota.archiveStatus,
                              archiveHintText: archiveHint,
                              onTap: () => _openDetail(i),
                            );
                          },
                        ),
                        const SizedBox(height: 10),
                      ],
                      if (vm.isOwner &&
                          vm.notaArchiveFilter ==
                              TransactionArchiveFilter.arsip &&
                          vm.hiddenArchivedNotaCount > 0)
                        Center(
                          child: TextButton.icon(
                            key: const ValueKey(
                              'restore_hidden_archived_nota_btn',
                            ),
                            onPressed: () {
                              _dismissedMessage = null;
                              vm.restoreHiddenArchivedNotas();
                            },
                            icon: const Icon(
                              Icons.visibility_outlined,
                              size: 16,
                            ),
                            label: Text(
                              'Tampilkan ${vm.hiddenArchivedNotaCount} arsip tersembunyi',
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.textSecondary,
                              minimumSize: const Size(48, 48),
                            ),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
