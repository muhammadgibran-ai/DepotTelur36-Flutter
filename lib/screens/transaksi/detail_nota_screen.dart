import 'package:material_ui/material_ui.dart';

import 'package:depot_telur_36/core/theme/app_theme.dart';
import 'package:depot_telur_36/models/barang.dart';
import 'package:depot_telur_36/models/dashboard_models.dart';
import 'package:depot_telur_36/models/sync_status.dart';
import 'package:depot_telur_36/models/transaksi.dart';
import 'package:depot_telur_36/viewmodels/transaction_crud_view_model.dart';
import 'package:depot_telur_36/widgets/auth_interactive_widgets.dart';
import 'package:depot_telur_36/widgets/barang_thumbnail.dart';
import 'package:depot_telur_36/widgets/master_crud_widgets.dart';
import 'package:depot_telur_36/widgets/transaction_widgets.dart';

/// Layar Audit Read-Only `Detail Nota` dengan mekanisme Pengarsipan
/// Segregation of Duties (tanpa fitur edit maupun hapus permanen).
class DetailNotaScreen extends StatefulWidget {
  const DetailNotaScreen({
    super.key,
    required this.viewModel,
    required this.nota,
  });

  final TransactionCrudViewModel viewModel;
  final Nota nota;

  @override
  State<DetailNotaScreen> createState() => _DetailNotaScreenState();
}

class _DetailNotaScreenState extends State<DetailNotaScreen> {
  late Nota _nota;
  bool _hasChanged = false;

  @override
  void initState() {
    super.initState();
    _nota = widget.nota;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
        widget.viewModel.clearMessages();
        _refreshLatestNota();
      }
    });
  }

  Future<void> _refreshLatestNota() async {
    final id = _nota.idNota;
    if (id == null) return;
    final fresh = await widget.viewModel.reloadNotaById(id);
    if (!mounted || fresh == null) return;
    setState(() => _nota = fresh);
  }

  Barang? _findLiveMasterBarang(int idBarang) {
    for (final b in widget.viewModel.barangs) {
      if (b.idBarang == idBarang) return b;
    }
    return null;
  }

  Nota _resolveCurrentNota(TransactionCrudViewModel vm) {
    final id = _nota.idNota;
    if (id != null) {
      for (final item in vm.notas) {
        if (item.idNota == id) return item;
      }
    }
    return _nota;
  }

  Barang _resolveDisplayBarang(DetailNota detail, Nota nota) {
    final live = _findLiveMasterBarang(detail.idBarang);
    if (live != null) {
      return live.copyWith(hargaSatuan: detail.hargaSatuanSnapshot);
    }
    return Barang(
      idBarang: detail.idBarang,
      namaBarang: detail.namaBarang ?? 'Barang #${detail.idBarang}',
      stokBarang: 0,
      satuan: detail.satuan ?? 'Unit',
      hargaSatuan: detail.hargaSatuanSnapshot,
      remoteId: detail.barangRemoteId ?? 'local-${detail.idBarang}',
      syncStatus: SyncStatus.synced,
      updatedAt: nota.updatedAt,
    );
  }

  bool _isPriceDifferentFromMaster(DetailNota detail) {
    final live = _findLiveMasterBarang(detail.idBarang);
    if (live == null) return false;
    return (live.hargaSatuan - detail.hargaSatuanSnapshot).abs() > 0.0001;
  }

  String _resolveCustomerName(Nota nota) {
    if ((nota.namaCustomer ?? '').trim().isNotEmpty) {
      return nota.namaCustomer!.trim();
    }
    for (final c in widget.viewModel.customers) {
      if (c.idCustomer == nota.idCustomer) return c.namaCustomer;
    }
    return 'Pelanggan Umum';
  }

  String _resolvePetugasName(Nota nota) {
    if ((nota.namaPetugas ?? '').trim().isNotEmpty) {
      return nota.namaPetugas!.trim();
    }
    for (final p in widget.viewModel.petugasList) {
      if (p.idPetugas == nota.idPetugas) return p.namaPetugas;
    }
    return 'Kasir';
  }

  Future<void> _handleRequestArchive(String reason) async {
    final current = _resolveCurrentNota(widget.viewModel);
    final ok = await widget.viewModel.requestArchiveNotaRecord(
      nota: current,
      reason: reason,
    );
    if (!mounted || !ok) return;
    _hasChanged = true;
    await _refreshLatestNota();
  }

  Future<void> _handleDirectArchive(String reason) async {
    final current = _resolveCurrentNota(widget.viewModel);
    final ok = await widget.viewModel.approveArchiveNotaRecord(
      nota: current,
      reasonOverride: reason,
      directArchive: true,
    );
    if (!mounted || !ok) return;
    _hasChanged = true;
    await _refreshLatestNota();
  }

  Future<void> _handleApproveArchive(String? decisionNote) async {
    final current = _resolveCurrentNota(widget.viewModel);
    final ok = await widget.viewModel.approveArchiveNotaRecord(
      nota: current,
      decisionNote: decisionNote,
      directArchive: false,
    );
    if (!mounted || !ok) return;
    _hasChanged = true;
    await _refreshLatestNota();
  }

  Future<void> _handleRejectArchive(String? decisionNote) async {
    final current = _resolveCurrentNota(widget.viewModel);
    final ok = await widget.viewModel.rejectArchiveNotaRecord(
      nota: current,
      decisionNote: decisionNote,
    );
    if (!mounted || !ok) return;
    _hasChanged = true;
    await _refreshLatestNota();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.of(context).pop(_hasChanged);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.surfaceWarm,
        body: ListenableBuilder(
          listenable: widget.viewModel,
          builder: (context, _) {
            final vm = widget.viewModel;
            final nota = _resolveCurrentNota(vm);
            final details = nota.details;
            final badgeLabel = switch (nota.archiveStatus) {
              TransactionArchiveStatus.archived => 'DIARSIPKAN · PERMANEN',
              TransactionArchiveStatus.pendingApproval =>
                'MENUNGGU PERSETUJUAN OWNER',
              TransactionArchiveStatus.active => 'AUDIT READ-ONLY',
            };

            return Column(
              children: [
                MasterAmberHeader(
                  title: 'Detail Nota #${nota.idNota ?? '-'}',
                  subtitle: 'Dokumen penjualan final (tidak dapat diubah atau dihapus)',
                  showBackButton: true,
                  onBack: () => Navigator.of(context).pop(_hasChanged),
                  badgeLabel: badgeLabel,
                ),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      14,
                      16,
                      MediaQuery.paddingOf(context).bottom + 24,
                    ),
                    children: [
                      AuthFeedbackBanner(
                        errorMessage: vm.errorMessage,
                        infoMessage: vm.successMessage,
                        onDismiss: vm.clearMessages,
                      ),
                      Container(
                        key: const ValueKey('nota_immutable_notice'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.borderSubtle),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 1),
                              child: Icon(
                                Icons.lock_outline_rounded,
                                size: 17,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Demi integritas audit, isi nota yang sudah tercatat bersifat final dan tidak dapat diedit maupun dihapus.',
                                style: AppTypography.body(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.borderSubtle),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Informasi Nota',
                              style: AppTypography.heading(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 10),
                            _ReadOnlyInfoRow(
                              label: 'Nomor Nota',
                              value: 'Nota #${nota.idNota ?? '-'}',
                            ),
                            _ReadOnlyInfoRow(
                              label: 'Pelanggan',
                              value: _resolveCustomerName(nota),
                            ),
                            _ReadOnlyInfoRow(
                              label: 'Tanggal Transaksi',
                              value: TransactionCrudViewModel.formatDisplayDate(
                                nota.tanggalNota,
                              ),
                            ),
                            _ReadOnlyInfoRow(
                              label: 'Petugas Kasir',
                              value: _resolvePetugasName(nota),
                            ),
                            _ReadOnlyInfoRow(
                              label: 'Status Sinkronisasi',
                              value: nota.syncStatus == SyncStatus.synced
                                  ? 'Tersinkron ke Cloud'
                                  : 'Pending Sync (Tersimpan Lokal)',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.borderSubtle),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Rincian Barang (${details.length} item)',
                              style: AppTypography.heading(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 10),
                            for (var i = 0; i < details.length; i++) ...[
                              _ReadOnlyItemRow(
                                barang: _resolveDisplayBarang(details[i], nota),
                                qty: details[i].banyaknya,
                                unitPrice: details[i].hargaSatuanSnapshot,
                                subtotal: details[i].jumlah,
                                priceChangedFromMaster:
                                    _isPriceDifferentFromMaster(details[i]),
                              ),
                              if (i < details.length - 1)
                                const Divider(
                                  height: 18,
                                  color: AppColors.borderSubtle,
                                ),
                            ],
                            const Divider(
                              height: 22,
                              color: AppColors.borderSubtle,
                            ),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Total Nota',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.body(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerRight,
                                    child: Text(
                                      formatRupiah(nota.total),
                                      style: AppTypography.heading(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                        color: nota.isArchived
                                            ? AppColors.textSecondary
                                            : AppColors.ink,
                                      ).copyWith(
                                        decoration: nota.isArchived
                                            ? TextDecoration.lineThrough
                                            : TextDecoration.none,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      TransactionArchiveAuditPanel(
                        docLabel: 'Nota',
                        stockImpactDescription:
                            'Saat disetujui/diarsipkan, stok ${details.length} barang terjual dikembalikan otomatis dan nota dikeluarkan dari rekap omzet.',
                        archiveStatus: nota.archiveStatus,
                        isOwner: vm.isOwner,
                        isSubmitting: vm.isSubmitting,
                        archiveRequestedBy: nota.archiveRequestedBy,
                        archiveRequestedAt: nota.archiveRequestedAt,
                        archiveReason: nota.archiveReason,
                        archivedBy: nota.archivedBy,
                        archivedAt: nota.archivedAt,
                        archiveDecisionNote: nota.archiveDecisionNote,
                        archiveRejectedBy: nota.archiveRejectedBy,
                        archiveRejectedAt: nota.archiveRejectedAt,
                        onRequestArchive: _handleRequestArchive,
                        onDirectArchive: _handleDirectArchive,
                        onApproveArchive: _handleApproveArchive,
                        onRejectArchive: _handleRejectArchive,
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ReadOnlyInfoRow extends StatelessWidget {
  const _ReadOnlyInfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 122,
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

class _ReadOnlyItemRow extends StatelessWidget {
  const _ReadOnlyItemRow({
    required this.barang,
    required this.qty,
    required this.unitPrice,
    required this.subtotal,
    required this.priceChangedFromMaster,
  });

  final Barang barang;
  final int qty;
  final double unitPrice;
  final double subtotal;
  final bool priceChangedFromMaster;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BarangThumbnail(barang: barang, size: 42, radius: 10),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                barang.namaBarang,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.heading(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$qty ${barang.satuan} × ${formatRupiah(unitPrice)}',
                style: AppTypography.body(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              if (priceChangedFromMaster)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(
                    'Harga historis saat transaksi',
                    style: AppTypography.body(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF92400E),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          formatRupiah(subtotal),
          style: AppTypography.heading(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
      ],
    );
  }
}
