import 'package:material_ui/material_ui.dart';

import 'package:depot_telur_36/core/theme/app_theme.dart';
import 'package:depot_telur_36/models/transaksi.dart';
import 'package:depot_telur_36/screens/transaksi/detail_faktur_screen.dart';
import 'package:depot_telur_36/screens/transaksi/faktur_masuk_screen.dart';
import 'package:depot_telur_36/viewmodels/transaction_crud_view_model.dart';
import 'package:depot_telur_36/widgets/auth_interactive_widgets.dart';
import 'package:depot_telur_36/widgets/master_crud_widgets.dart';
import 'package:depot_telur_36/widgets/transaction_widgets.dart';

/// Layar standalone Pendev `18 Riwayat Faktur Masuk` untuk melihat & audit Faktur.
class RiwayatFakturScreen extends StatefulWidget {
  const RiwayatFakturScreen({
    super.key,
    required this.viewModel,
    this.onCreateFaktur,
    this.onTransactionChanged,
  });

  final TransactionCrudViewModel viewModel;
  final VoidCallback? onCreateFaktur;
  final Future<void> Function()? onTransactionChanged;

  @override
  State<RiwayatFakturScreen> createState() => _RiwayatFakturScreenState();
}

class _RiwayatFakturScreenState extends State<RiwayatFakturScreen> {
  final TextEditingController _searchController = TextEditingController();
  String? _dismissedMessage;
  bool _isViewingHiddenArchive = false;
  bool _isSelectingArchive = false;
  final Set<String> _selectedArchiveKeys = <String>{};

  String _selectionKeyFor(Faktur faktur) {
    final remote = faktur.remoteId.trim();
    if (remote.isNotEmpty) return remote;
    return 'id:${faktur.idFaktur ?? 0}';
  }

  void _exitSelectionMode() {
    if (!_isSelectingArchive && _selectedArchiveKeys.isEmpty) return;
    setState(() {
      _isSelectingArchive = false;
      _selectedArchiveKeys.clear();
    });
  }

  void _enterHiddenArchiveView() {
    setState(() {
      _isViewingHiddenArchive = true;
      _isSelectingArchive = false;
      _selectedArchiveKeys.clear();
    });
  }

  void _exitHiddenArchiveView() {
    if (!_isViewingHiddenArchive &&
        !_isSelectingArchive &&
        _selectedArchiveKeys.isEmpty) {
      return;
    }
    setState(() {
      _isViewingHiddenArchive = false;
      _isSelectingArchive = false;
      _selectedArchiveKeys.clear();
    });
  }

  void _toggleSelectFaktur(Faktur faktur) {
    final key = _selectionKeyFor(faktur);
    setState(() {
      if (_selectedArchiveKeys.contains(key)) {
        _selectedArchiveKeys.remove(key);
      } else {
        _selectedArchiveKeys.add(key);
      }
    });
  }

  void _toggleSelectAll(List<Faktur> visibleFakturs) {
    final visibleKeys = visibleFakturs.map(_selectionKeyFor).toSet();
    final allSelected =
        visibleKeys.isNotEmpty && visibleKeys.every(_selectedArchiveKeys.contains);
    setState(() {
      if (allSelected) {
        _selectedArchiveKeys.removeAll(visibleKeys);
      } else {
        _selectedArchiveKeys.addAll(visibleKeys);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.viewModel.fakturHistoryQuery;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openCreateFaktur() async {
    if (widget.onCreateFaktur != null) {
      widget.onCreateFaktur!();
      return;
    }
    await Navigator.of(context).push<void>(
      buildAuthRoute<void>(
        FakturMasukScreen(
          viewModel: widget.viewModel,
          onTransactionSaved: widget.onTransactionChanged,
        ),
      ),
    );
  }

  Future<void> _openDetail(Faktur faktur) async {
    final changed = await Navigator.of(context).push<bool>(
      buildAuthRoute<bool>(
        DetailFakturScreen(viewModel: widget.viewModel, faktur: faktur),
      ),
    );
    if (changed == true && mounted) {
      _dismissedMessage = null;
      await widget.onTransactionChanged?.call();
    }
  }

  Future<void> _restoreSelectedHiddenArchived(
    List<Faktur> hiddenFakturs,
  ) async {
    final selectedFakturs = hiddenFakturs
        .where((f) => _selectedArchiveKeys.contains(_selectionKeyFor(f)))
        .toList(growable: false);
    if (selectedFakturs.isEmpty) return;

    _dismissedMessage = null;
    final ok = await widget.viewModel.restoreSelectedHiddenArchivedFakturs(
      selectedFakturs,
    );
    if (ok && mounted) {
      setState(() {
        _isSelectingArchive = false;
        _selectedArchiveKeys.clear();
        if (widget.viewModel.hiddenArchivedFakturCount == 0) {
          _isViewingHiddenArchive = false;
        }
      });
    }
  }

  Future<void> _confirmClearSelectedArchived(
    List<Faktur> visibleFakturs,
  ) async {
    final selectedFakturs = visibleFakturs
        .where((f) => _selectedArchiveKeys.contains(_selectionKeyFor(f)))
        .toList(growable: false);
    if (selectedFakturs.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Bersihkan ${selectedFakturs.length} arsip terpilih?',
          style: AppTypography.heading(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          'Kartu arsip terpilih akan disembunyikan dari daftar ini. Data tetap tersimpan untuk audit dan bisa ditampilkan lagi kapan saja.',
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
            key: const ValueKey('confirm_clear_archived_faktur_btn'),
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
      final ok = await widget.viewModel.hideArchivedFakturs(selectedFakturs);
      if (ok && mounted) {
        _exitSelectionMode();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceWarm,
      body: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          final vm = widget.viewModel;
          final isHiddenView =
              vm.isOwner &&
              vm.fakturArchiveFilter == TransactionArchiveFilter.arsip &&
              _isViewingHiddenArchive;
          final fakturs = isHiddenView
              ? vm.filteredHiddenArchivedFakturs
              : vm.filteredFakturs;
          final activeSuccess = vm.successMessage;
          final bannerMsg =
              (activeSuccess != null && activeSuccess != _dismissedMessage)
                  ? activeSuccess
                  : null;

          final supplierOptions = <({String? value, String label})>[
            (value: null, label: 'Semua'),
            for (final s in vm.suppliers)
              (value: s.remoteId, label: s.namaSupplier),
          ];

          return Column(
            children: [
              MasterAmberHeader(
                title: 'Riwayat Faktur Masuk',
                subtitle: 'Daftar penerimaan stok barang dari supplier',
                showBackButton: true,
                actionLabel: '+ Faktur',
                onAction: _openCreateFaktur,
              ),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.ink,
                  backgroundColor: AppColors.surface,
                  onRefresh: () => vm.loadData(),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                    children: [
                      MasterSearchField(
                        controller: _searchController,
                        hintText: 'Cari no. faktur atau nama supplier...',
                        onChanged: vm.setFakturHistoryQuery,
                        onClear: () {
                          _searchController.clear();
                          vm.setFakturHistoryQuery('');
                        },
                      ),
                      const SizedBox(height: 10),
                      TransactionFilterChipBar<TransactionArchiveFilter>(
                        options: [
                          (
                            value: TransactionArchiveFilter.aktif,
                            label: 'Aktif (${vm.activeFakturCount})',
                          ),
                          (
                            value: TransactionArchiveFilter.menungguPersetujuan,
                            label:
                                'Menunggu ACC (${vm.pendingArchiveFakturCount})',
                          ),
                          (
                            value: TransactionArchiveFilter.arsip,
                            label: 'Arsip (${vm.archivedFakturCount})',
                          ),
                        ],
                        selectedValue: vm.fakturArchiveFilter,
                        onSelected: (filter) {
                          _exitHiddenArchiveView();
                          vm.setFakturArchiveFilter(filter);
                        },
                      ),
                      const SizedBox(height: 6),
                      TransactionFilterChipBar<String?>(
                        options: supplierOptions,
                        selectedValue: vm.fakturSupplierFilterRemoteId,
                        onSelected: vm.setFakturSupplierFilter,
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
                          vm.fakturArchiveFilter ==
                              TransactionArchiveFilter.arsip &&
                          (isHiddenView || fakturs.isNotEmpty)) ...[
                        Builder(
                          builder: (context) {
                            final visibleKeys =
                                fakturs.map(_selectionKeyFor).toSet();
                            final selectedCount = visibleKeys
                                .where(_selectedArchiveKeys.contains)
                                .length;
                            final allSelected =
                                visibleKeys.isNotEmpty &&
                                selectedCount == visibleKeys.length;
                            if (isHiddenView) {
                              if (!_isSelectingArchive) {
                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: AppColors.borderSubtle,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: InkWell(
                                          key: const ValueKey(
                                            'back_to_visible_archived_faktur_btn',
                                          ),
                                          onTap: _exitHiddenArchiveView,
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 4,
                                              vertical: 10,
                                            ),
                                            child: Row(
                                              children: [
                                                const Icon(
                                                  Icons.arrow_back_rounded,
                                                  size: 18,
                                                  color: AppColors.ink,
                                                ),
                                                const SizedBox(width: 6),
                                                Flexible(
                                                  child: Text(
                                                    'Arsip Tersembunyi (${vm.hiddenArchivedFakturCount})',
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style:
                                                        AppTypography.heading(
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      if (fakturs.isNotEmpty)
                                        TextButton.icon(
                                          key: const ValueKey(
                                            'select_hidden_archived_faktur_btn',
                                          ),
                                          onPressed: () {
                                            setState(() {
                                              _isSelectingArchive = true;
                                              _selectedArchiveKeys.clear();
                                            });
                                          },
                                          icon: const Icon(
                                            Icons.visibility_outlined,
                                            size: 17,
                                          ),
                                          label: const Text('Tampilkan'),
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
                                );
                              }
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFFBEB),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: const Color(0xFFF59E0B),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            selectedCount == 0
                                                ? 'Pilih arsip untuk ditampilkan kembali'
                                                : '$selectedCount arsip dipilih',
                                            style: AppTypography.body(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                        ),
                                        TextButton(
                                          key: const ValueKey(
                                            'select_all_hidden_archived_faktur_btn',
                                          ),
                                          onPressed: () =>
                                              _toggleSelectAll(fakturs),
                                          style: TextButton.styleFrom(
                                            foregroundColor: AppColors.ink,
                                            minimumSize: const Size(48, 48),
                                          ),
                                          child: Text(
                                            allSelected
                                                ? 'Batal Pilih'
                                                : 'Pilih Semua',
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    SizedBox(
                                      width: double.infinity,
                                      child: Wrap(
                                        alignment: WrapAlignment.end,
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: [
                                          TextButton(
                                            key: const ValueKey(
                                              'cancel_select_hidden_archived_faktur_btn',
                                            ),
                                            onPressed: _exitSelectionMode,
                                            style: TextButton.styleFrom(
                                              foregroundColor:
                                                  AppColors.textSecondary,
                                              minimumSize: const Size(48, 48),
                                            ),
                                            child: const Text('Batal'),
                                          ),
                                          FilledButton.icon(
                                            key: const ValueKey(
                                              'restore_selected_archived_faktur_btn',
                                            ),
                                            onPressed: selectedCount == 0
                                                ? null
                                                : () =>
                                                    _restoreSelectedHiddenArchived(
                                                      fakturs,
                                                    ),
                                            icon: const Icon(
                                              Icons.visibility_outlined,
                                              size: 16,
                                            ),
                                            label: Text(
                                              selectedCount == 0
                                                  ? 'Tampilkan'
                                                  : 'Tampilkan ($selectedCount)',
                                            ),
                                            style: FilledButton.styleFrom(
                                              minimumSize: const Size(110, 48),
                                              backgroundColor: AppColors.ink,
                                              foregroundColor:
                                                  AppColors.surface,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }
                            if (!_isSelectingArchive) {
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: AppColors.borderSubtle,
                                  ),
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
                                      key: const ValueKey(
                                        'select_archived_faktur_btn',
                                      ),
                                      onPressed: () {
                                        setState(() {
                                          _isSelectingArchive = true;
                                          _selectedArchiveKeys.clear();
                                        });
                                      },
                                      icon: const Icon(
                                        Icons.cleaning_services_outlined,
                                        size: 17,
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
                              );
                            }
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFFBEB),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0xFFF59E0B),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          selectedCount == 0
                                              ? 'Pilih arsip yang ingin dibersihkan'
                                              : '$selectedCount arsip dipilih',
                                          style: AppTypography.body(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ),
                                      TextButton(
                                        key: const ValueKey(
                                          'select_all_archived_faktur_btn',
                                        ),
                                        onPressed: () =>
                                            _toggleSelectAll(fakturs),
                                        style: TextButton.styleFrom(
                                          foregroundColor: AppColors.ink,
                                          minimumSize: const Size(48, 48),
                                        ),
                                        child: Text(
                                          allSelected
                                              ? 'Batal Pilih'
                                              : 'Pilih Semua',
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  SizedBox(
                                    width: double.infinity,
                                    child: Wrap(
                                      alignment: WrapAlignment.end,
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        TextButton(
                                          key: const ValueKey(
                                            'cancel_select_archived_faktur_btn',
                                          ),
                                          onPressed: _exitSelectionMode,
                                          style: TextButton.styleFrom(
                                            foregroundColor:
                                                AppColors.textSecondary,
                                            minimumSize: const Size(48, 48),
                                          ),
                                          child: const Text('Batal'),
                                        ),
                                        FilledButton.icon(
                                          key: const ValueKey(
                                            'clear_archived_faktur_btn',
                                          ),
                                          onPressed: selectedCount == 0
                                              ? null
                                              : () =>
                                                  _confirmClearSelectedArchived(
                                                    fakturs,
                                                  ),
                                          icon: const Icon(
                                            Icons.cleaning_services_outlined,
                                            size: 16,
                                          ),
                                          label: Text(
                                            selectedCount == 0
                                                ? 'Bersihkan'
                                                : 'Bersihkan ($selectedCount)',
                                          ),
                                          style: FilledButton.styleFrom(
                                            minimumSize: const Size(110, 48),
                                            backgroundColor: AppColors.ink,
                                            foregroundColor: AppColors.surface,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 10),
                      ],
                      if (vm.isLoading && vm.fakturs.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 40),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: AppColors.ink,
                            ),
                          ),
                        )
                      else if (fakturs.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppColors.borderSubtle),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                isHiddenView
                                    ? Icons.visibility_off_outlined
                                    : Icons.inventory_rounded,
                                size: 34,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                isHiddenView
                                    ? (vm.hiddenArchivedFakturCount == 0
                                        ? 'Tidak ada arsip tersembunyi'
                                        : 'Arsip tersembunyi tidak cocok filter')
                                    : switch (vm.fakturArchiveFilter) {
                                        TransactionArchiveFilter.aktif =>
                                          'Belum ada faktur aktif',
                                        TransactionArchiveFilter
                                            .menungguPersetujuan =>
                                          'Tidak ada pengajuan arsip',
                                        TransactionArchiveFilter.arsip =>
                                          vm.hiddenArchivedFakturCount > 0
                                              ? 'Tampilan arsip bersih'
                                              : 'Belum ada faktur yang diarsipkan',
                                      },
                                style: AppTypography.heading(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                isHiddenView
                                    ? (vm.hiddenArchivedFakturCount == 0
                                        ? 'Semua arsip faktur sudah tampil di daftar arsip.'
                                        : 'Ubah pencarian atau filter supplier untuk melihat arsip tersembunyi.')
                                    : switch (vm.fakturArchiveFilter) {
                                        TransactionArchiveFilter.aktif =>
                                          'Faktur pembelian stok masuk dari supplier akan tampil di sini.',
                                        TransactionArchiveFilter
                                            .menungguPersetujuan =>
                                          'Pengajuan arsip faktur akan muncul di sini.',
                                        TransactionArchiveFilter.arsip =>
                                          vm.hiddenArchivedFakturCount > 0
                                              ? '${vm.hiddenArchivedFakturCount} arsip disembunyikan. Data tetap aman untuk audit.'
                                              : 'Faktur yang diarsipkan tersimpan di sini tanpa memengaruhi stok maupun belanja.',
                                      },
                                textAlign: TextAlign.center,
                                style: AppTypography.body(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              if (isHiddenView) ...[
                                const SizedBox(height: 12),
                                OutlinedButton.icon(
                                  onPressed: _exitHiddenArchiveView,
                                  icon: const Icon(
                                    Icons.arrow_back_rounded,
                                    size: 17,
                                  ),
                                  label: const Text('Kembali ke Arsip'),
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
                              ] else if (vm.isOwner &&
                                  vm.fakturArchiveFilter ==
                                      TransactionArchiveFilter.arsip &&
                                  vm.hiddenArchivedFakturCount > 0) ...[
                                const SizedBox(height: 12),
                                OutlinedButton.icon(
                                  key: const ValueKey(
                                    'restore_hidden_archived_faktur_btn',
                                  ),
                                  onPressed: _enterHiddenArchiveView,
                                  icon: const Icon(
                                    Icons.visibility_outlined,
                                    size: 17,
                                  ),
                                  label: Text(
                                    'Tampilkan ${vm.hiddenArchivedFakturCount} arsip tersembunyi',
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
                        for (var i = 0; i < fakturs.length; i++) ...[
                          Builder(
                            builder: (context) {
                              final faktur = fakturs[i];
                              final supplier =
                                  (faktur.namaSupplier ?? '').trim().isNotEmpty
                                      ? faktur.namaSupplier!
                                      : 'Supplier';
                              final petugas =
                                  (faktur.namaPetugas ?? '').trim().isNotEmpty
                                      ? faktur.namaPetugas!
                                      : 'Petugas';
                              String? archiveHint;
                              if (faktur.isPendingArchive) {
                                archiveHint =
                                    'Diajukan oleh ${faktur.archiveRequestedBy ?? 'Petugas'}: ${faktur.archiveReason ?? '-'}';
                              } else if (faktur.isArchived) {
                                archiveHint =
                                    'Diarsipkan oleh ${faktur.archivedBy ?? 'Owner'} · ${faktur.archiveReason ?? '-'}';
                              }
                              final isSelecting =
                                  _isSelectingArchive &&
                                  vm.isOwner &&
                                  vm.fakturArchiveFilter ==
                                      TransactionArchiveFilter.arsip;
                              final isSelected =
                                  isSelecting &&
                                  _selectedArchiveKeys.contains(
                                    _selectionKeyFor(faktur),
                                  );
                              final card = TransactionHistoryCard(
                                cardKey: ValueKey(
                                  'faktur_card_${faktur.idFaktur}',
                                ),
                                title: '${faktur.noFaktur} · $supplier',
                                metaText:
                                    '${TransactionCrudViewModel.formatDisplayDate(faktur.tanggalFaktur)} · Penerima: $petugas',
                                itemsSummary: buildTransactionItemsSummary(
                                  faktur.details
                                      .map(
                                        (d) => (
                                          nama: d.namaBarang,
                                          qty: d.quantity,
                                          satuan: d.satuan,
                                        ),
                                      )
                                      .toList(growable: false),
                                ),
                                totalAmount: faktur.total,
                                syncStatus: faktur.syncStatus,
                                archiveStatus: faktur.archiveStatus,
                                archiveHintText: archiveHint,
                                onTap: isSelecting
                                    ? () => _toggleSelectFaktur(faktur)
                                    : () => _openDetail(faktur),
                              );
                              if (!isSelecting) return card;
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Checkbox(
                                    key: ValueKey(
                                      'select_faktur_checkbox_${faktur.idFaktur}',
                                    ),
                                    value: isSelected,
                                    activeColor: AppColors.ink,
                                    checkColor: AppColors.yolk,
                                    onChanged: (_) =>
                                        _toggleSelectFaktur(faktur),
                                  ),
                                  Expanded(child: card),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 10),
                        ],
                        if (!isHiddenView &&
                            vm.isOwner &&
                            vm.fakturArchiveFilter ==
                                TransactionArchiveFilter.arsip &&
                            vm.hiddenArchivedFakturCount > 0)
                          Center(
                            child: TextButton.icon(
                              key: const ValueKey(
                                'restore_hidden_archived_faktur_btn',
                              ),
                              onPressed: _enterHiddenArchiveView,
                              icon: const Icon(
                                Icons.visibility_outlined,
                                size: 16,
                              ),
                              label: Text(
                                'Tampilkan ${vm.hiddenArchivedFakturCount} arsip tersembunyi',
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
      ),
    );
  }
}
