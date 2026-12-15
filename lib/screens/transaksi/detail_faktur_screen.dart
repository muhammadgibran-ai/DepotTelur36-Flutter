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

/// Layar Audit Read-Only `Detail Faktur Masuk` dengan mekanisme Pengarsipan
/// Segregation of Duties (tanpa fitur edit maupun hapus permanen).
class DetailFakturScreen extends StatefulWidget {
  const DetailFakturScreen({
    super.key,
    required this.viewModel,
    required this.faktur,
  });

  final TransactionCrudViewModel viewModel;
  final Faktur faktur;

  @override
  State<DetailFakturScreen> createState() => _DetailFakturScreenState();
}

class _DetailFakturScreenState extends State<DetailFakturScreen> {
  late Faktur _faktur;
  bool _hasChanged = false;

  @override
  void initState() {
    super.initState();
    _faktur = widget.faktur;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
        widget.viewModel.clearMessages();
        _refreshLatestFaktur();
      }
    });
  }

  Future<void> _refreshLatestFaktur() async {
    final id = _faktur.idFaktur;
    if (id == null) return;
    final fresh = await widget.viewModel.reloadFakturById(id);
    if (!mounted || fresh == null) return;
    setState(() => _faktur = fresh);
  }

  Barang? _findLiveMasterBarang(int idBarang) {
    for (final b in widget.viewModel.barangs) {
      if (b.idBarang == idBarang) return b;
    }
    return null;
  }

  Faktur _resolveCurrentFaktur(TransactionCrudViewModel vm) {
    final id = _faktur.idFaktur;
    if (id != null) {
      for (final item in vm.fakturs) {
        if (item.idFaktur == id) return item;
      }
    }
    return _faktur;
  }

  Barang _resolveDisplayBarang(DetailFaktur detail, Faktur faktur) {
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
      updatedAt: faktur.updatedAt,
    );
  }

  bool _isPriceDifferentFromMaster(DetailFaktur detail) {
    final live = _findLiveMasterBarang(detail.idBarang);
    if (live == null) return false;
    return (live.hargaSatuan - detail.hargaSatuanSnapshot).abs() > 0.0001;
  }

  String _resolveSupplierName(Faktur faktur) {
    if ((faktur.namaSupplier ?? '').trim().isNotEmpty) {
      return faktur.namaSupplier!.trim();
    }
    for (final s in widget.viewModel.suppliers) {
      if (s.idSupplier == faktur.idSupplier) return s.namaSupplier;
    }
    return 'Supplier';
  }

  String _resolvePetugasName(Faktur faktur) {
    if ((faktur.namaPetugas ?? '').trim().isNotEmpty) {
      return faktur.namaPetugas!.trim();
    }
    for (final p in widget.viewModel.petugasList) {
      if (p.idPetugas == faktur.idPetugas) return p.namaPetugas;
    }
    return 'Petugas';
  }

  Future<void> _handleRequestArchive(String reason) async {
    final current = _resolveCurrentFaktur(widget.viewModel);
    final ok = await widget.viewModel.requestArchiveFakturRecord(
      faktur: current,
      reason: reason,
    );
    if (!mounted || !ok) return;
    _hasChanged = true;
    await _refreshLatestFaktur();
  }

  Future<void> _handleDirectArchive(String reason) async {
    final current = _resolveCurrentFaktur(widget.viewModel);
    final ok = await widget.viewModel.approveArchiveFakturRecord(
      faktur: current,
      reasonOverride: reason,
      directArchive: true,
    );
    if (!mounted || !ok) return;
    _hasChanged = true;
    await _refreshLatestFaktur();
  }

  Future<void> _handleApproveArchive(String? decisionNote) async {
    final current = _resolveCurrentFaktur(widget.viewModel);
    final ok = await widget.viewModel.approveArchiveFakturRecord(
      faktur: current,
      decisionNote: decisionNote,
      directArchive: false,
    );
    if (!mounted || !ok) return;
    _hasChanged = true;
    await _refreshLatestFaktur();
  }

  Future<void> _handleRejectArchive(String? decisionNote) async {
    final current = _resolveCurrentFaktur(widget.viewModel);
    final ok = await widget.viewModel.rejectArchiveFakturRecord(
      faktur: current,
      decisionNote: decisionNote,
    );
    if (!mounted || !ok) return;
    _hasChanged = true;
    await _refreshLatestFaktur();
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
            final faktur = _resolveCurrentFaktur(vm);
            final details = faktur.details;
            final badgeLabel = switch (faktur.archiveStatus) {
              TransactionArchiveStatus.archived => 'DIARSIPKAN · PERMANEN',
              TransactionArchiveStatus.pendingApproval =>
                'MENUNGGU PERSETUJUAN OWNER',
              TransactionArchiveStatus.active => 'AUDIT READ-ONLY',
            };

            return Column(
              children: [
                MasterAmberHeader(
                  title: 'Detail Faktur',
                  subtitle: faktur.noFaktur,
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
                        key: const ValueKey('faktur_immutable_notice'),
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
                                'Demi integritas audit, isi faktur masuk yang sudah tercatat bersifat final dan tidak dapat diedit maupun dihapus.',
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
                              'Informasi Faktur Masuk',
                              style: AppTypography.heading(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 10),
                            _FakturInfoRow(
                              label: 'Nomor Faktur',
                              value: faktur.noFaktur,
                            ),
                            _FakturInfoRow(
                              label: 'Supplier',
                              value: _resolveSupplierName(faktur),
                            ),
                            _FakturInfoRow(
                              label: 'Tanggal Faktur',
                              value: TransactionCrudViewModel.formatDisplayDate(
                                faktur.tanggalFaktur,
                              ),
                            ),
                            _FakturInfoRow(
                              label: 'Petugas Penerima',
                              value: _resolvePetugasName(faktur),
                            ),
                            _FakturInfoRow(
                              label: 'Status Sinkronisasi',
                              value: faktur.syncStatus == SyncStatus.synced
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
                              'Rincian Barang Masuk (${details.length} item)',
                              style: AppTypography.heading(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 10),
                            for (var i = 0; i < details.length; i++) ...[
                              _FakturItemRow(
                                barang: _resolveDisplayBarang(details[i], faktur),
                                qty: details[i].quantity,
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
                                    'Total Faktur',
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
                                      formatRupiah(faktur.total),
                                      style: AppTypography.heading(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                        color: faktur.isArchived
                                            ? AppColors.textSecondary
                                            : AppColors.ink,
                                      ).copyWith(
                                        decoration: faktur.isArchived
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
                        docLabel: 'Faktur',
                        stockImpactDescription:
                            'Saat disetujui/diarsipkan, penambahan stok ${details.length} barang akan dikurangi kembali secara atomik (jika stok masih mencukupi) dan faktur dikeluarkan dari rekap belanja.',
                        archiveStatus: faktur.archiveStatus,
                        isOwner: vm.isOwner,
                        isSubmitting: vm.isSubmitting,
                        archiveRequestedBy: faktur.archiveRequestedBy,
                        archiveRequestedAt: faktur.archiveRequestedAt,
                        archiveReason: faktur.archiveReason,
                        archivedBy: faktur.archivedBy,
                        archivedAt: faktur.archivedAt,
                        archiveDecisionNote: faktur.archiveDecisionNote,
                        archiveRejectedBy: faktur.archiveRejectedBy,
                        archiveRejectedAt: faktur.archiveRejectedAt,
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

class _FakturInfoRow extends StatelessWidget {
  const _FakturInfoRow({required this.label, required this.value});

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

class _FakturItemRow extends StatelessWidget {
  const _FakturItemRow({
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
