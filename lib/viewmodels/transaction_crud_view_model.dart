import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:depot_telur_36/models/auth_session.dart';
import 'package:depot_telur_36/models/barang.dart';
import 'package:depot_telur_36/models/customer.dart';
import 'package:depot_telur_36/models/dashboard_models.dart';
import 'package:depot_telur_36/models/petugas.dart';
import 'package:depot_telur_36/models/supplier.dart';
import 'package:depot_telur_36/models/transaksi.dart';
import 'package:depot_telur_36/repositories/inventory_repository.dart';
import 'package:depot_telur_36/viewmodels/dashboard_view_model.dart';

/// Filter rentang tanggal pada layar `Riwayat Nota Penjualan`.
enum NotaHistoryDateFilter {
  semua('Semua'),
  hariIni('Hari Ini'),
  tujuhHari('7 Hari');

  const NotaHistoryDateFilter(this.label);

  final String label;
}

/// Filter status pengarsipan transaksi (Segregation of Duties).
enum TransactionArchiveFilter {
  aktif('Aktif'),
  menungguPersetujuan('Menunggu ACC'),
  arsip('Arsip');

  const TransactionArchiveFilter(this.label);

  final String label;
}

/// Baris draft item transaksi yang aktif pada keranjang Nota/Faktur.
class CartLineDraft {
  const CartLineDraft({
    required this.barang,
    required this.qty,
  });

  final Barang barang;
  final int qty;

  double get subtotal => barang.hargaSatuan * qty;
}

/// Abstraksi sumber data transaksi agar ViewModel dapat diuji terisolasi.
abstract class TransactionCrudDataSource {
  Stream<void> get onDataChanged;

  Future<List<Barang>> getAllBarang();
  Future<List<Supplier>> getAllSupplier();
  Future<List<Customer>> getAllCustomer();
  Future<List<Petugas>> getAllPetugas();
  Future<List<Faktur>> getAllFaktur();
  Future<List<Nota>> getAllNota();
  Future<Faktur?> getFakturById(int idFaktur);
  Future<Nota?> getNotaById(int idNota);
  Future<String> generateNextNoFaktur({DateTime? date});

  Future<int> createFaktur({
    required String noFaktur,
    required String tanggalFaktur,
    required Supplier supplier,
    required Petugas petugas,
    required List<({Barang barang, int quantity})> items,
  });

  Future<void> requestArchiveFaktur({
    required Faktur faktur,
    required String reason,
    required AuthSession actor,
  });

  Future<void> approveArchiveFaktur({
    required Faktur faktur,
    required AuthSession actor,
    String? reasonOverride,
    String? decisionNote,
    bool directArchive = false,
  });

  Future<void> rejectArchiveFaktur({
    required Faktur faktur,
    required AuthSession actor,
    String? decisionNote,
  });

  Future<int> createNota({
    required String tanggalNota,
    required Customer customer,
    required Petugas petugas,
    required List<({Barang barang, int banyaknya})> items,
  });

  Future<void> requestArchiveNota({
    required Nota nota,
    required String reason,
    required AuthSession actor,
  });

  Future<void> approveArchiveNota({
    required Nota nota,
    required AuthSession actor,
    String? reasonOverride,
    String? decisionNote,
    bool directArchive = false,
  });

  Future<void> rejectArchiveNota({
    required Nota nota,
    required AuthSession actor,
    String? decisionNote,
  });
}

/// Implementasi sumber data transaksi terhubung langsung ke [InventoryRepository].
class RepositoryTransactionCrudDataSource
    implements TransactionCrudDataSource {
  RepositoryTransactionCrudDataSource(this._repository);

  final InventoryRepository _repository;

  @override
  Stream<void> get onDataChanged => _repository.onDataChanged;

  @override
  Future<List<Barang>> getAllBarang() => _repository.getAllBarang();

  @override
  Future<List<Supplier>> getAllSupplier() => _repository.getAllSupplier();

  @override
  Future<List<Customer>> getAllCustomer() => _repository.getAllCustomer();

  @override
  Future<List<Petugas>> getAllPetugas() => _repository.getAllPetugas();

  @override
  Future<List<Faktur>> getAllFaktur() => _repository.getAllFaktur();

  @override
  Future<List<Nota>> getAllNota() => _repository.getAllNota();

  @override
  Future<Faktur?> getFakturById(int idFaktur) =>
      _repository.getFakturById(idFaktur);

  @override
  Future<Nota?> getNotaById(int idNota) => _repository.getNotaById(idNota);

  @override
  Future<String> generateNextNoFaktur({DateTime? date}) =>
      _repository.generateNextNoFaktur(date: date);

  @override
  Future<int> createFaktur({
    required String noFaktur,
    required String tanggalFaktur,
    required Supplier supplier,
    required Petugas petugas,
    required List<({Barang barang, int quantity})> items,
  }) {
    return _repository.createFaktur(
      noFaktur: noFaktur,
      tanggalFaktur: tanggalFaktur,
      supplier: supplier,
      petugas: petugas,
      items: items,
    );
  }

  @override
  Future<void> requestArchiveFaktur({
    required Faktur faktur,
    required String reason,
    required AuthSession actor,
  }) {
    return _repository.requestArchiveFaktur(
      faktur: faktur,
      reason: reason,
      actor: actor,
    );
  }

  @override
  Future<void> approveArchiveFaktur({
    required Faktur faktur,
    required AuthSession actor,
    String? reasonOverride,
    String? decisionNote,
    bool directArchive = false,
  }) {
    return _repository.approveArchiveFaktur(
      faktur: faktur,
      actor: actor,
      reasonOverride: reasonOverride,
      decisionNote: decisionNote,
      directArchive: directArchive,
    );
  }

  @override
  Future<void> rejectArchiveFaktur({
    required Faktur faktur,
    required AuthSession actor,
    String? decisionNote,
  }) {
    return _repository.rejectArchiveFaktur(
      faktur: faktur,
      actor: actor,
      decisionNote: decisionNote,
    );
  }

  @override
  Future<int> createNota({
    required String tanggalNota,
    required Customer customer,
    required Petugas petugas,
    required List<({Barang barang, int banyaknya})> items,
  }) {
    return _repository.createNota(
      tanggalNota: tanggalNota,
      customer: customer,
      petugas: petugas,
      items: items,
    );
  }

  @override
  Future<void> requestArchiveNota({
    required Nota nota,
    required String reason,
    required AuthSession actor,
  }) {
    return _repository.requestArchiveNota(
      nota: nota,
      reason: reason,
      actor: actor,
    );
  }

  @override
  Future<void> approveArchiveNota({
    required Nota nota,
    required AuthSession actor,
    String? reasonOverride,
    String? decisionNote,
    bool directArchive = false,
  }) {
    return _repository.approveArchiveNota(
      nota: nota,
      actor: actor,
      reasonOverride: reasonOverride,
      decisionNote: decisionNote,
      directArchive: directArchive,
    );
  }

  @override
  Future<void> rejectArchiveNota({
    required Nota nota,
    required AuthSession actor,
    String? decisionNote,
  }) {
    return _repository.rejectArchiveNota(
      nota: nota,
      actor: actor,
      decisionNote: decisionNote,
    );
  }
}

/// Sumber data read-only dari [DashboardViewModel] untuk mode uji UI tanpa repo.
class ReadOnlyTransactionBridgeDataSource implements TransactionCrudDataSource {
  ReadOnlyTransactionBridgeDataSource(this._dashboardVm);

  final DashboardViewModel _dashboardVm;

  @override
  Stream<void> get onDataChanged => const Stream<void>.empty();

  @override
  Future<List<Barang>> getAllBarang() async => _dashboardVm.allBarang;

  @override
  Future<List<Supplier>> getAllSupplier() async => _dashboardVm.allSuppliers;

  @override
  Future<List<Customer>> getAllCustomer() async => _dashboardVm.allCustomers;

  @override
  Future<List<Petugas>> getAllPetugas() async => _dashboardVm.allPetugas;

  @override
  Future<List<Faktur>> getAllFaktur() async => _dashboardVm.allFakturs;

  @override
  Future<List<Nota>> getAllNota() async => _dashboardVm.allNotas;

  @override
  Future<Faktur?> getFakturById(int idFaktur) async {
    for (final f in _dashboardVm.allFakturs) {
      if (f.idFaktur == idFaktur) return f;
    }
    return null;
  }

  @override
  Future<Nota?> getNotaById(int idNota) async {
    for (final n in _dashboardVm.allNotas) {
      if (n.idNota == idNota) return n;
    }
    return null;
  }

  @override
  Future<String> generateNextNoFaktur({DateTime? date}) async {
    final now = date ?? DateTime.now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return 'FKT-$y$m$d-${(_dashboardVm.allFakturs.length + 1).toString().padLeft(3, '0')}';
  }

  Never _unsupported() {
    throw const MasterDataValidationException(
      'Penyimpanan transaksi belum tersedia pada mode pratinjau.',
    );
  }

  @override
  Future<int> createFaktur({
    required String noFaktur,
    required String tanggalFaktur,
    required Supplier supplier,
    required Petugas petugas,
    required List<({Barang barang, int quantity})> items,
  }) async =>
      _unsupported();

  @override
  Future<void> requestArchiveFaktur({
    required Faktur faktur,
    required String reason,
    required AuthSession actor,
  }) async =>
      _unsupported();

  @override
  Future<void> approveArchiveFaktur({
    required Faktur faktur,
    required AuthSession actor,
    String? reasonOverride,
    String? decisionNote,
    bool directArchive = false,
  }) async =>
      _unsupported();

  @override
  Future<void> rejectArchiveFaktur({
    required Faktur faktur,
    required AuthSession actor,
    String? decisionNote,
  }) async =>
      _unsupported();

  @override
  Future<int> createNota({
    required String tanggalNota,
    required Customer customer,
    required Petugas petugas,
    required List<({Barang barang, int banyaknya})> items,
  }) async =>
      _unsupported();

  @override
  Future<void> requestArchiveNota({
    required Nota nota,
    required String reason,
    required AuthSession actor,
  }) async =>
      _unsupported();

  @override
  Future<void> approveArchiveNota({
    required Nota nota,
    required AuthSession actor,
    String? reasonOverride,
    String? decisionNote,
    bool directArchive = false,
  }) async =>
      _unsupported();

  @override
  Future<void> rejectArchiveNota({
    required Nota nota,
    required AuthSession actor,
    String? decisionNote,
  }) async =>
      _unsupported();
}

/// ViewModel CRUD Transaksi untuk Kasir Nota, Faktur Masuk, Riwayat, dan Edit Detail.
class TransactionCrudViewModel extends ChangeNotifier {
  TransactionCrudViewModel({
    required AuthSession session,
    required TransactionCrudDataSource dataSource,
    DateTime Function()? nowProvider,
  }) : this._(
          session: session,
          dataSource: dataSource,
          now: nowProvider ?? DateTime.now,
        );

  TransactionCrudViewModel._({
    required this._session,
    required this._dataSource,
    required this._now,
  }) {
    final todayIso = toIsoDateString(_now());
    _selectedNotaDate = todayIso;
    _selectedFakturDate = todayIso;
    _noFakturInput = _fallbackNoFaktur(_now());
    _subscription = _dataSource.onDataChanged.listen(
      (_) => unawaited(loadData(silent: true)),
      onError: (_) {},
    );
  }

  factory TransactionCrudViewModel.fromRepository({
    required AuthSession session,
    required InventoryRepository repository,
    DateTime Function()? nowProvider,
  }) {
    return TransactionCrudViewModel(
      session: session,
      dataSource: RepositoryTransactionCrudDataSource(repository),
      nowProvider: nowProvider,
    );
  }

  final TransactionCrudDataSource _dataSource;
  final DateTime Function() _now;
  AuthSession _session;

  StreamSubscription<void>? _subscription;
  int _loadEpoch = 0;
  bool _disposed = false;

  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  String? _successMessage;
  int _errorShakePulse = 0;

  List<Barang> _barangs = const [];
  List<Supplier> _suppliers = const [];
  List<Customer> _customers = const [];
  List<Petugas> _petugasList = const [];
  List<Faktur> _fakturs = const [];
  List<Nota> _notas = const [];

  // Draft Kasir Nota (Screen 07)
  String _kasirSearchQuery = '';
  int? _selectedNotaCustomerId;
  late String _selectedNotaDate;
  final Map<int, int> _kasirCart = <int, int>{};

  // Draft Faktur Masuk (Screen 08)
  String _noFakturInput = '';
  bool _noFakturEditedByUser = false;
  int? _selectedFakturSupplierId;
  late String _selectedFakturDate;
  final Map<int, int> _fakturCart = <int, int>{};
  int? _pendingRestockBarangId;
  String? _pendingRestockBarangName;
  int _pendingRestockQty = 12;
  bool _pendingRestockOverrideExisting = false;
  int? _pendingRestockSupplierId;
  String? _pendingRestockSupplierRemoteId;

  static const String hiddenArchivedNotaIdsKey =
      'dt36_hidden_archived_nota_ids';
  static const String hiddenArchivedFakturIdsKey =
      'dt36_hidden_archived_faktur_ids';

  // Filter Riwayat Nota (Screen 16) & Riwayat Faktur (Screen 18)
  String _notaHistoryQuery = '';
  NotaHistoryDateFilter _notaDateFilter = NotaHistoryDateFilter.semua;
  TransactionArchiveFilter _notaArchiveFilter = TransactionArchiveFilter.aktif;
  String _fakturHistoryQuery = '';
  String? _fakturSupplierFilterRemoteId;
  TransactionArchiveFilter _fakturArchiveFilter =
      TransactionArchiveFilter.aktif;
  final Set<String> _hiddenArchivedNotaKeys = <String>{};
  final Set<String> _hiddenArchivedFakturKeys = <String>{};
  bool _hiddenArchivePrefsLoaded = false;

  // Getters
  AuthSession get session => _session;
  bool get isOwner => _session.isOwner;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;
  int get errorShakePulse => _errorShakePulse;

  List<Barang> get barangs => _barangs;
  List<Supplier> get suppliers => _suppliers;
  List<Customer> get customers => _customers;
  List<Petugas> get petugasList => _petugasList;
  List<Faktur> get fakturs => _fakturs;
  List<Nota> get notas => _notas;

  static String _notaArchiveKey(Nota nota) {
    final remote = nota.remoteId.trim();
    if (remote.isNotEmpty) return remote;
    return 'id:${nota.idNota ?? 0}';
  }

  static String _fakturArchiveKey(Faktur faktur) {
    final remote = faktur.remoteId.trim();
    if (remote.isNotEmpty) return remote;
    return 'id:${faktur.idFaktur ?? 0}';
  }

  bool _isNotaArchiveHidden(Nota nota) =>
      _hiddenArchivedNotaKeys.contains(_notaArchiveKey(nota));

  bool _isFakturArchiveHidden(Faktur faktur) =>
      _hiddenArchivedFakturKeys.contains(_fakturArchiveKey(faktur));

  int get activeNotaCount => _notas.where((n) => !n.isArchived).length;
  int get pendingArchiveNotaCount =>
      _notas.where((n) => n.isPendingArchive).length;
  int get archivedNotaCount =>
      _notas.where((n) => n.isArchived && !_isNotaArchiveHidden(n)).length;
  int get hiddenArchivedNotaCount =>
      _notas.where((n) => n.isArchived && _isNotaArchiveHidden(n)).length;

  int get activeFakturCount => _fakturs.where((f) => !f.isArchived).length;
  int get pendingArchiveFakturCount =>
      _fakturs.where((f) => f.isPendingArchive).length;
  int get archivedFakturCount =>
      _fakturs.where((f) => f.isArchived && !_isFakturArchiveHidden(f)).length;
  int get hiddenArchivedFakturCount =>
      _fakturs.where((f) => f.isArchived && _isFakturArchiveHidden(f)).length;
  int get totalPendingArchiveCount =>
      pendingArchiveNotaCount + pendingArchiveFakturCount;

  String get kasirSearchQuery => _kasirSearchQuery;
  int? get selectedNotaCustomerId => _selectedNotaCustomerId;
  String get selectedNotaDate => _selectedNotaDate;

  String get noFakturInput => _noFakturInput;
  int? get selectedFakturSupplierId => _selectedFakturSupplierId;
  String get selectedFakturDate => _selectedFakturDate;

  String get notaHistoryQuery => _notaHistoryQuery;
  NotaHistoryDateFilter get notaDateFilter => _notaDateFilter;
  TransactionArchiveFilter get notaArchiveFilter => _notaArchiveFilter;
  String get fakturHistoryQuery => _fakturHistoryQuery;
  String? get fakturSupplierFilterRemoteId => _fakturSupplierFilterRemoteId;
  TransactionArchiveFilter get fakturArchiveFilter => _fakturArchiveFilter;

  Customer? get selectedNotaCustomer => _findCustomer(_selectedNotaCustomerId);
  Supplier? get selectedFakturSupplier =>
      _findSupplier(_selectedFakturSupplierId);

  Petugas? get activePetugas {
    if (_petugasList.isEmpty) return null;
    final remoteId = _session.petugasRemoteId.trim();
    if (remoteId.isNotEmpty) {
      for (final p in _petugasList) {
        if (p.remoteId == remoteId && p.idPetugas != null) return p;
      }
    }
    final email = _session.email.trim().toLowerCase();
    if (email.isNotEmpty) {
      for (final p in _petugasList) {
        if (p.email.trim().toLowerCase() == email && p.idPetugas != null) {
          return p;
        }
      }
    }
    for (final p in _petugasList) {
      if (p.role == _session.role && p.idPetugas != null) return p;
    }
    for (final p in _petugasList) {
      if (p.idPetugas != null) return p;
    }
    return null;
  }

  List<Barang> get filteredKasirBarangs {
    final query = sanitizeSearchQuery(_kasirSearchQuery).toLowerCase();
    if (query.isEmpty) return _barangs;
    return _barangs.where((b) {
      return b.namaBarang.toLowerCase().contains(query) ||
          b.satuan.toLowerCase().contains(query);
    }).toList(growable: false);
  }

  int kasirQtyFor(Barang barang) {
    final id = barang.idBarang;
    if (id == null) return 0;
    return _kasirCart[id] ?? 0;
  }

  List<CartLineDraft> get kasirCartLines => _buildDraftLines(_kasirCart);

  int get kasirTotalUnits =>
      kasirCartLines.fold(0, (sum, line) => sum + line.qty);

  int get kasirItemCount => kasirCartLines.length;

  double get kasirGrandTotal =>
      kasirCartLines.fold(0.0, (sum, line) => sum + line.subtotal);

  int fakturQtyFor(Barang barang) {
    final id = barang.idBarang;
    if (id == null) return 0;
    return _fakturCart[id] ?? 0;
  }

  List<CartLineDraft> get fakturCartLines => _buildDraftLines(_fakturCart);

  int get fakturItemCount => fakturCartLines.length;

  double get fakturGrandTotal =>
      fakturCartLines.fold(0.0, (sum, line) => sum + line.subtotal);

  bool _matchesNotaQueryAndDate(
    Nota nota, {
    required String query,
    required String todayIso,
    required DateTime sevenDaysStart,
  }) {
    final matchesDate = switch (_notaDateFilter) {
      NotaHistoryDateFilter.semua => true,
      NotaHistoryDateFilter.hariIni => nota.tanggalNota == todayIso,
      NotaHistoryDateFilter.tujuhHari => _isIsoDateOnOrAfter(
          nota.tanggalNota,
          sevenDaysStart,
        ),
    };
    if (!matchesDate) return false;
    if (query.isEmpty) return true;
    final idStr = nota.idNota?.toString() ?? '';
    final customerName = (nota.namaCustomer ?? '').toLowerCase();
    final petugasName = (nota.namaPetugas ?? '').toLowerCase();
    final reason = (nota.archiveReason ?? '').toLowerCase();
    final itemsJoined = nota.details
        .map((d) => (d.namaBarang ?? '').toLowerCase())
        .join(' ');
    return idStr.contains(query) ||
        'nota #$idStr'.contains(query) ||
        customerName.contains(query) ||
        petugasName.contains(query) ||
        reason.contains(query) ||
        nota.tanggalNota.toLowerCase().contains(query) ||
        itemsJoined.contains(query);
  }

  List<Nota> get filteredNotas {
    final query = sanitizeSearchQuery(_notaHistoryQuery).toLowerCase();
    final today = _now();
    final todayIso = toIsoDateString(today);
    final sevenDaysStart = DateTime(today.year, today.month, today.day)
        .subtract(const Duration(days: 6));

    return _notas.where((nota) {
      final matchesArchive = switch (_notaArchiveFilter) {
        TransactionArchiveFilter.aktif => !nota.isArchived,
        TransactionArchiveFilter.menungguPersetujuan => nota.isPendingArchive,
        TransactionArchiveFilter.arsip =>
          nota.isArchived && !_isNotaArchiveHidden(nota),
      };
      if (!matchesArchive) return false;
      return _matchesNotaQueryAndDate(
        nota,
        query: query,
        todayIso: todayIso,
        sevenDaysStart: sevenDaysStart,
      );
    }).toList(growable: false);
  }

  List<Nota> get filteredHiddenArchivedNotas {
    final query = sanitizeSearchQuery(_notaHistoryQuery).toLowerCase();
    final today = _now();
    final todayIso = toIsoDateString(today);
    final sevenDaysStart = DateTime(today.year, today.month, today.day)
        .subtract(const Duration(days: 6));

    return _notas.where((nota) {
      if (!nota.isArchived || !_isNotaArchiveHidden(nota)) return false;
      return _matchesNotaQueryAndDate(
        nota,
        query: query,
        todayIso: todayIso,
        sevenDaysStart: sevenDaysStart,
      );
    }).toList(growable: false);
  }

  bool _matchesFakturQueryAndSupplier(
    Faktur faktur, {
    required String query,
    required String? supplierFilter,
  }) {
    if (supplierFilter != null &&
        supplierFilter.isNotEmpty &&
        faktur.supplierRemoteId != supplierFilter) {
      return false;
    }
    if (query.isEmpty) return true;
    final supplierName = (faktur.namaSupplier ?? '').toLowerCase();
    final petugasName = (faktur.namaPetugas ?? '').toLowerCase();
    final reason = (faktur.archiveReason ?? '').toLowerCase();
    final itemsJoined = faktur.details
        .map((d) => (d.namaBarang ?? '').toLowerCase())
        .join(' ');
    return faktur.noFaktur.toLowerCase().contains(query) ||
        supplierName.contains(query) ||
        petugasName.contains(query) ||
        reason.contains(query) ||
        faktur.tanggalFaktur.toLowerCase().contains(query) ||
        itemsJoined.contains(query);
  }

  List<Faktur> get filteredFakturs {
    final query = sanitizeSearchQuery(_fakturHistoryQuery).toLowerCase();
    final supplierFilter = _fakturSupplierFilterRemoteId;

    return _fakturs.where((faktur) {
      final matchesArchive = switch (_fakturArchiveFilter) {
        TransactionArchiveFilter.aktif => !faktur.isArchived,
        TransactionArchiveFilter.menungguPersetujuan => faktur.isPendingArchive,
        TransactionArchiveFilter.arsip =>
          faktur.isArchived && !_isFakturArchiveHidden(faktur),
      };
      if (!matchesArchive) return false;
      return _matchesFakturQueryAndSupplier(
        faktur,
        query: query,
        supplierFilter: supplierFilter,
      );
    }).toList(growable: false);
  }

  List<Faktur> get filteredHiddenArchivedFakturs {
    final query = sanitizeSearchQuery(_fakturHistoryQuery).toLowerCase();
    final supplierFilter = _fakturSupplierFilterRemoteId;

    return _fakturs.where((faktur) {
      if (!faktur.isArchived || !_isFakturArchiveHidden(faktur)) return false;
      return _matchesFakturQueryAndSupplier(
        faktur,
        query: query,
        supplierFilter: supplierFilter,
      );
    }).toList(growable: false);
  }

  static String toIsoDateString(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String formatDisplayDate(String isoDate, {bool short = false}) {
    final parsed = parseIsoDate(isoDate);
    if (parsed == null) return isoDate;
    const shortMonths = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    const fullMonths = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    final monthLabel = short
        ? shortMonths[parsed.month - 1]
        : fullMonths[parsed.month - 1];
    return short
        ? '${parsed.day} $monthLabel'
        : '${parsed.day} $monthLabel ${parsed.year}';
  }

  static DateTime? parseIsoDate(String raw) {
    final parts = raw.trim().split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    final dt = DateTime(y, m, d);
    if (dt.year != y || dt.month != m || dt.day != d) return null;
    return dt;
  }

  static bool _isIsoDateOnOrAfter(String isoDate, DateTime minDate) {
    final parsed = parseIsoDate(isoDate);
    if (parsed == null) return false;
    return !parsed.isBefore(minDate);
  }

  static String _fallbackNoFaktur(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return 'FKT-$y$m$d-001';
  }

  void updateSession(AuthSession nextSession) {
    if (_session == nextSession) return;
    final uidChanged = nextSession.uid != _session.uid;
    _session = nextSession;
    if (uidChanged) {
      _kasirSearchQuery = '';
      _kasirCart.clear();
      _fakturCart.clear();
      _noFakturEditedByUser = false;
      _noFakturInput = _fallbackNoFaktur(_now());
      _selectedNotaCustomerId = _firstValidCustomerId();
      _selectedFakturSupplierId = _firstValidSupplierId();
      _pendingRestockBarangId = null;
      _pendingRestockBarangName = null;
      _pendingRestockQty = 12;
      _pendingRestockOverrideExisting = false;
      _pendingRestockSupplierId = null;
      _pendingRestockSupplierRemoteId = null;
      _notaHistoryQuery = '';
      _notaDateFilter = NotaHistoryDateFilter.semua;
      _notaArchiveFilter = TransactionArchiveFilter.aktif;
      _fakturHistoryQuery = '';
      _fakturSupplierFilterRemoteId = null;
      _fakturArchiveFilter = TransactionArchiveFilter.aktif;
      _errorMessage = null;
      _successMessage = null;
    }
    _notifySafely();
  }

  void clearMessages() {
    if (_errorMessage == null && _successMessage == null) return;
    _errorMessage = null;
    _successMessage = null;
    _notifySafely();
  }

  Future<void> _loadHiddenArchivePrefsIfNeeded() async {
    if (_hiddenArchivePrefsLoaded) return;
    _hiddenArchivePrefsLoaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final notaIds = prefs.getStringList(hiddenArchivedNotaIdsKey);
      if (notaIds != null) {
        _hiddenArchivedNotaKeys
          ..clear()
          ..addAll(notaIds);
      }
      final fakturIds = prefs.getStringList(hiddenArchivedFakturIdsKey);
      if (fakturIds != null) {
        _hiddenArchivedFakturKeys
          ..clear()
          ..addAll(fakturIds);
      }
    } catch (_) {
      // Aman berjalan di lingkungan unit test tanpa plugin SharedPreferences.
    }
  }

  Future<void> _persistHiddenArchiveKeys() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        hiddenArchivedNotaIdsKey,
        _hiddenArchivedNotaKeys.toList(growable: false),
      );
      await prefs.setStringList(
        hiddenArchivedFakturIdsKey,
        _hiddenArchivedFakturKeys.toList(growable: false),
      );
    } catch (_) {
      // Abaikan bila SharedPreferences tidak tersedia di test unit.
    }
  }

  /// Menyembunyikan Nota arsip tertentu yang dipilih Owner dari tampilan daftar
  /// tanpa menghapus data audit di SQLite maupun Firestore.
  Future<bool> hideArchivedNotas(Iterable<Nota> selectedNotas) async {
    if (!isOwner) {
      _failValidation('Hanya Owner yang dapat membersihkan tampilan arsip.');
      return false;
    }
    final targets = selectedNotas
        .where((n) => n.isArchived && !_isNotaArchiveHidden(n))
        .toList(growable: false);
    if (targets.isEmpty) return false;
    for (final nota in targets) {
      _hiddenArchivedNotaKeys.add(_notaArchiveKey(nota));
    }
    await _persistHiddenArchiveKeys();
    if (_disposed) return true;
    _errorMessage = null;
    _successMessage =
        '${targets.length} arsip nota disembunyikan. Data tetap aman untuk audit.';
    _notifySafely();
    return true;
  }

  /// Menyembunyikan seluruh Nota berstatus arsip dari tampilan daftar (khusus Owner)
  /// tanpa menghapus satu pun data audit di SQLite maupun Firestore.
  Future<bool> clearVisibleArchivedNotas() {
    return hideArchivedNotas(
      _notas.where((n) => n.isArchived && !_isNotaArchiveHidden(n)),
    );
  }

  /// Menampilkan kembali Nota arsip tersembunyi tertentu yang dipilih Owner.
  Future<bool> restoreSelectedHiddenArchivedNotas(
    Iterable<Nota> selectedNotas,
  ) async {
    if (!isOwner) {
      _failValidation('Hanya Owner yang dapat menampilkan ulang arsip.');
      return false;
    }
    final targets = selectedNotas
        .where((n) => n.isArchived && _isNotaArchiveHidden(n))
        .toList(growable: false);
    if (targets.isEmpty) return false;
    for (final nota in targets) {
      _hiddenArchivedNotaKeys.remove(_notaArchiveKey(nota));
    }
    await _persistHiddenArchiveKeys();
    if (_disposed) return true;
    _errorMessage = null;
    _successMessage =
        '${targets.length} arsip nota ditampilkan kembali ke daftar arsip.';
    _notifySafely();
    return true;
  }

  /// Menampilkan kembali seluruh Nota arsip yang sebelumnya disembunyikan (khusus Owner).
  Future<bool> restoreHiddenArchivedNotas() async {
    if (!isOwner) {
      _failValidation('Hanya Owner yang dapat menampilkan ulang arsip.');
      return false;
    }
    if (_hiddenArchivedNotaKeys.isEmpty) return false;
    _hiddenArchivedNotaKeys.clear();
    await _persistHiddenArchiveKeys();
    if (_disposed) return true;
    _errorMessage = null;
    _successMessage = 'Arsip nota tersembunyi ditampilkan kembali.';
    _notifySafely();
    return true;
  }

  /// Menyembunyikan Faktur arsip tertentu yang dipilih Owner dari tampilan daftar
  /// tanpa menghapus data audit di SQLite maupun Firestore.
  Future<bool> hideArchivedFakturs(Iterable<Faktur> selectedFakturs) async {
    if (!isOwner) {
      _failValidation('Hanya Owner yang dapat membersihkan tampilan arsip.');
      return false;
    }
    final targets = selectedFakturs
        .where((f) => f.isArchived && !_isFakturArchiveHidden(f))
        .toList(growable: false);
    if (targets.isEmpty) return false;
    for (final faktur in targets) {
      _hiddenArchivedFakturKeys.add(_fakturArchiveKey(faktur));
    }
    await _persistHiddenArchiveKeys();
    if (_disposed) return true;
    _errorMessage = null;
    _successMessage =
        '${targets.length} arsip faktur disembunyikan. Data tetap aman untuk audit.';
    _notifySafely();
    return true;
  }

  /// Menyembunyikan seluruh Faktur berstatus arsip dari tampilan daftar (khusus Owner)
  /// tanpa menghapus data audit di SQLite maupun Firestore.
  Future<bool> clearVisibleArchivedFakturs() {
    return hideArchivedFakturs(
      _fakturs.where((f) => f.isArchived && !_isFakturArchiveHidden(f)),
    );
  }

  /// Menampilkan kembali Faktur arsip tersembunyi tertentu yang dipilih Owner.
  Future<bool> restoreSelectedHiddenArchivedFakturs(
    Iterable<Faktur> selectedFakturs,
  ) async {
    if (!isOwner) {
      _failValidation('Hanya Owner yang dapat menampilkan ulang arsip.');
      return false;
    }
    final targets = selectedFakturs
        .where((f) => f.isArchived && _isFakturArchiveHidden(f))
        .toList(growable: false);
    if (targets.isEmpty) return false;
    for (final faktur in targets) {
      _hiddenArchivedFakturKeys.remove(_fakturArchiveKey(faktur));
    }
    await _persistHiddenArchiveKeys();
    if (_disposed) return true;
    _errorMessage = null;
    _successMessage =
        '${targets.length} arsip faktur ditampilkan kembali ke daftar arsip.';
    _notifySafely();
    return true;
  }

  /// Menampilkan kembali seluruh Faktur arsip yang sebelumnya disembunyikan (khusus Owner).
  Future<bool> restoreHiddenArchivedFakturs() async {
    if (!isOwner) {
      _failValidation('Hanya Owner yang dapat menampilkan ulang arsip.');
      return false;
    }
    if (_hiddenArchivedFakturKeys.isEmpty) return false;
    _hiddenArchivedFakturKeys.clear();
    await _persistHiddenArchiveKeys();
    if (_disposed) return true;
    _errorMessage = null;
    _successMessage = 'Arsip faktur tersembunyi ditampilkan kembali.';
    _notifySafely();
    return true;
  }

  Future<void> loadData({bool silent = false}) async {
    final epoch = ++_loadEpoch;
    if (!silent) {
      _isLoading = true;
      _notifySafely();
    }
    try {
      final results = await Future.wait<dynamic>([
        _dataSource.getAllBarang(),
        _dataSource.getAllSupplier(),
        _dataSource.getAllCustomer(),
        _dataSource.getAllPetugas(),
        _dataSource.getAllFaktur(),
        _dataSource.getAllNota(),
        _dataSource.generateNextNoFaktur(date: _now()),
        _loadHiddenArchivePrefsIfNeeded(),
      ]);
      if (_disposed || epoch != _loadEpoch) return;

      _barangs = results[0] as List<Barang>;
      _suppliers = results[1] as List<Supplier>;
      _customers = results[2] as List<Customer>;
      _petugasList = results[3] as List<Petugas>;
      _fakturs = results[4] as List<Faktur>;
      _notas = results[5] as List<Nota>;
      final suggestedNoFaktur = results[6] as String;

      _syncDefaultsAfterLoad(suggestedNoFaktur);
      _errorMessage = null;
    } catch (e) {
      if (_disposed || epoch != _loadEpoch) return;
      _errorMessage = 'Gagal memuat data transaksi: $e';
    } finally {
      if (!_disposed && epoch == _loadEpoch) {
        _isLoading = false;
        _notifySafely();
      }
    }
  }

  void _syncDefaultsAfterLoad(String suggestedNoFaktur) {
    if (_selectedNotaCustomerId == null ||
        _findCustomer(_selectedNotaCustomerId) == null) {
      _selectedNotaCustomerId = _firstValidCustomerId();
    }
    if (_suppliers.isNotEmpty &&
        (_pendingRestockSupplierId != null ||
            (_pendingRestockSupplierRemoteId ?? '').isNotEmpty)) {
      final matchedSup = _matchSupplierByMeta(
        supplierId: _pendingRestockSupplierId,
        supplierRemoteId: _pendingRestockSupplierRemoteId,
      );
      _pendingRestockSupplierId = null;
      _pendingRestockSupplierRemoteId = null;
      if (matchedSup?.idSupplier != null) {
        _selectedFakturSupplierId = matchedSup!.idSupplier;
      }
    }
    if (_selectedFakturSupplierId == null ||
        _findSupplier(_selectedFakturSupplierId) == null) {
      _selectedFakturSupplierId = _firstValidSupplierId();
    }
    if (!_noFakturEditedByUser || _noFakturInput.trim().isEmpty) {
      _noFakturInput = suggestedNoFaktur;
    }

    final validBarangIds = <int>{
      for (final b in _barangs)
        if (b.idBarang != null) b.idBarang!,
    };
    _kasirCart.removeWhere((id, _) => !validBarangIds.contains(id));
    for (final b in _barangs) {
      final id = b.idBarang;
      if (id != null && _kasirCart.containsKey(id)) {
        final qty = _kasirCart[id]!;
        if (b.stokBarang <= 0) {
          _kasirCart.remove(id);
        } else if (qty > b.stokBarang) {
          _kasirCart[id] = b.stokBarang;
        }
      }
    }
    _fakturCart.removeWhere((id, _) => !validBarangIds.contains(id));

    if ((_pendingRestockBarangName != null || _pendingRestockBarangId != null) &&
        _barangs.isNotEmpty) {
      final pendingName = _pendingRestockBarangName ?? '';
      final pendingId = _pendingRestockBarangId;
      final pendingQty = _pendingRestockQty;
      final pendingOverride = _pendingRestockOverrideExisting;
      _pendingRestockBarangId = null;
      _pendingRestockBarangName = null;
      _pendingRestockQty = 12;
      _pendingRestockOverrideExisting = false;
      _applyRestockDraft(
        pendingName,
        barangId: pendingId,
        defaultQty: pendingQty,
        overrideExisting: pendingOverride,
      );
    }
  }

  int? _firstValidCustomerId() {
    for (final c in _customers) {
      if (c.idCustomer != null) return c.idCustomer;
    }
    return null;
  }

  int? _firstValidSupplierId() {
    for (final s in _suppliers) {
      if (s.idSupplier != null) return s.idSupplier;
    }
    return null;
  }

  Customer? _findCustomer(int? id) {
    if (id == null) return null;
    for (final c in _customers) {
      if (c.idCustomer == id) return c;
    }
    return null;
  }

  Supplier? _findSupplier(int? id) {
    if (id == null) return null;
    for (final s in _suppliers) {
      if (s.idSupplier == id) return s;
    }
    return null;
  }

  Barang? _findBarang(int id) {
    for (final b in _barangs) {
      if (b.idBarang == id) return b;
    }
    return null;
  }

  List<CartLineDraft> _buildDraftLines(Map<int, int> source) {
    final lines = <CartLineDraft>[];
    for (final entry in source.entries) {
      if (entry.value <= 0) continue;
      final barang = _findBarang(entry.key);
      if (barang != null) {
        lines.add(CartLineDraft(barang: barang, qty: entry.value));
      }
    }
    return lines;
  }

  // ==================== DRAFT KASIR NOTA (SCREEN 07) ====================

  void setKasirSearchQuery(String query) {
    _kasirSearchQuery = query;
    _notifySafely();
  }

  void selectNotaCustomer(int? idCustomer) {
    _selectedNotaCustomerId = idCustomer;
    _errorMessage = null;
    _notifySafely();
  }

  void selectNotaDate(DateTime date) {
    _selectedNotaDate = toIsoDateString(date);
    _errorMessage = null;
    _notifySafely();
  }

  bool incrementKasirQty(Barang barang) {
    final id = barang.idBarang;
    if (id == null) return false;
    final current = _kasirCart[id] ?? 0;
    if (current + 1 > barang.stokBarang) {
      _errorMessage =
          'Stok "${barang.namaBarang}" tersisa ${barang.stokBarang} ${barang.satuan}.';
      _errorShakePulse++;
      _notifySafely();
      return false;
    }
    _kasirCart[id] = current + 1;
    _errorMessage = null;
    _notifySafely();
    return true;
  }

  void decrementKasirQty(Barang barang) {
    final id = barang.idBarang;
    if (id == null) return;
    final current = _kasirCart[id] ?? 0;
    if (current <= 1) {
      _kasirCart.remove(id);
    } else {
      _kasirCart[id] = current - 1;
    }
    _errorMessage = null;
    _notifySafely();
  }

  bool setKasirQty(Barang barang, int qty) {
    final id = barang.idBarang;
    if (id == null) return false;
    if (qty <= 0) {
      _kasirCart.remove(id);
      _errorMessage = null;
      _notifySafely();
      return true;
    }
    if (qty > barang.stokBarang) {
      _errorMessage =
          'Stok "${barang.namaBarang}" tersisa ${barang.stokBarang} ${barang.satuan}.';
      _errorShakePulse++;
      _notifySafely();
      return false;
    }
    if (qty > _maxTransactionQty) {
      _failValidation(
        'Jumlah "${barang.namaBarang}" maksimal $_maxTransactionQty.',
      );
      return false;
    }
    _kasirCart[id] = qty;
    _errorMessage = null;
    _notifySafely();
    return true;
  }

  void resetKasirDraft() {
    _kasirCart.clear();
    _kasirSearchQuery = '';
    _errorMessage = null;
    _notifySafely();
  }

  Future<int?> submitKasirNota() async {
    if (_isSubmitting) return null;
    final lines = kasirCartLines;
    if (lines.isEmpty) {
      _failValidation('Pilih minimal 1 barang untuk membuat Nota.');
      return null;
    }
    final customer = selectedNotaCustomer;
    if (customer == null || customer.idCustomer == null) {
      _failValidation('Pilih pelanggan terlebih dahulu.');
      return null;
    }
    final petugas = activePetugas;
    if (petugas == null || petugas.idPetugas == null) {
      _failValidation('Data petugas aktif tidak ditemukan.');
      return null;
    }

    _isSubmitting = true;
    _errorMessage = null;
    _successMessage = null;
    _notifySafely();

    try {
      final idNota = await _dataSource.createNota(
        tanggalNota: _selectedNotaDate,
        customer: customer,
        petugas: petugas,
        items: lines
            .map((e) => (barang: e.barang, banyaknya: e.qty))
            .toList(growable: false),
      );
      if (_disposed) return idNota;
      _kasirCart.clear();
      _successMessage = 'Nota #$idNota berhasil disimpan.';
      _isSubmitting = false;
      _notifySafely();
      unawaited(loadData(silent: true));
      return idNota;
    } on MasterDataValidationException catch (e) {
      if (_disposed) return null;
      _isSubmitting = false;
      _failValidation(e.message);
      return null;
    } catch (e) {
      if (_disposed) return null;
      _isSubmitting = false;
      _failValidation('Gagal menyimpan nota: $e');
      return null;
    }
  }

  // ==================== DRAFT FAKTUR MASUK (SCREEN 08) ====================

  void setNoFakturInput(String raw) {
    _noFakturInput = raw;
    _noFakturEditedByUser = raw.trim().isNotEmpty;
    _errorMessage = null;
    _notifySafely();
  }

  void selectFakturSupplier(int? idSupplier) {
    _selectedFakturSupplierId = idSupplier;
    _errorMessage = null;
    _notifySafely();
  }

  void selectFakturDate(DateTime date) {
    _selectedFakturDate = toIsoDateString(date);
    _errorMessage = null;
    _notifySafely();
  }

  static const int _maxTransactionQty = 9999999;

  void addOrIncrementFakturBarang(Barang barang, {int delta = 1}) {
    final id = barang.idBarang;
    if (id == null || delta <= 0) return;
    final current = _fakturCart[id] ?? 0;
    if (delta > _maxTransactionQty || current + delta > _maxTransactionQty) {
      _failValidation(
        'Jumlah "${barang.namaBarang}" maksimal $_maxTransactionQty.',
      );
      return;
    }
    _fakturCart[id] = current + delta;
    _errorMessage = null;
    _notifySafely();
  }

  void decrementFakturQty(Barang barang) {
    final id = barang.idBarang;
    if (id == null) return;
    final current = _fakturCart[id] ?? 0;
    if (current <= 1) {
      _fakturCart.remove(id);
    } else {
      _fakturCart[id] = current - 1;
    }
    _errorMessage = null;
    _notifySafely();
  }

  void removeFakturItem(int idBarang) {
    _fakturCart.remove(idBarang);
    _errorMessage = null;
    _notifySafely();
  }

  void setFakturQty(Barang barang, int qty) {
    final id = barang.idBarang;
    if (id == null) return;
    if (qty <= 0) {
      _fakturCart.remove(id);
    } else if (qty > _maxTransactionQty) {
      _failValidation(
        'Jumlah "${barang.namaBarang}" maksimal $_maxTransactionQty.',
      );
      return;
    } else {
      _fakturCart[id] = qty;
    }
    _errorMessage = null;
    _notifySafely();
  }

  /// Menampilkan pesan informasi pada banner transaksi (tidak menutupi CTA bawah).
  void showRestockInfoBanner(String message) {
    final clean = message.trim();
    if (clean.isEmpty) return;
    _errorMessage = null;
    _successMessage = clean;
    _notifySafely();
  }

  /// Menyiapkan item restock otomatis ketika pengguna menekan tombol `Restock`.
  void prefillFakturRestock(
    String barangName, {
    int? barangId,
    int defaultQty = 12,
    bool overrideExisting = false,
    int? supplierId,
    String? supplierRemoteId,
  }) {
    final trimmedName = barangName.trim();
    if (trimmedName.isEmpty && (barangId == null || barangId <= 0)) return;
    if (supplierId != null || (supplierRemoteId ?? '').trim().isNotEmpty) {
      if (_suppliers.isEmpty) {
        _pendingRestockSupplierId = supplierId;
        _pendingRestockSupplierRemoteId = supplierRemoteId?.trim();
      } else {
        final matchedSup = _matchSupplierByMeta(
          supplierId: supplierId,
          supplierRemoteId: supplierRemoteId,
        );
        if (matchedSup?.idSupplier != null) {
          _selectedFakturSupplierId = matchedSup!.idSupplier;
        }
      }
    } else {
      _pendingRestockSupplierId = null;
      _pendingRestockSupplierRemoteId = null;
    }
    if (_barangs.isEmpty) {
      _pendingRestockBarangId = barangId;
      _pendingRestockBarangName = trimmedName;
      _pendingRestockQty = defaultQty;
      _pendingRestockOverrideExisting = overrideExisting;
      return;
    }
    _applyRestockDraft(
      trimmedName,
      barangId: barangId,
      defaultQty: defaultQty,
      overrideExisting: overrideExisting,
    );
    _notifySafely();
  }

  Supplier? _matchSupplierByMeta({
    int? supplierId,
    String? supplierRemoteId,
  }) {
    final trimmedRemote = supplierRemoteId?.trim() ?? '';
    if (trimmedRemote.isNotEmpty) {
      for (final s in _suppliers) {
        if (s.remoteId.trim() == trimmedRemote && s.idSupplier != null) {
          return s;
        }
      }
    }
    if (supplierId != null && supplierId > 0) {
      for (final s in _suppliers) {
        if (s.idSupplier == supplierId) {
          return s;
        }
      }
    }
    return null;
  }

  void _applyRestockDraft(
    String barangName, {
    int? barangId,
    required int defaultQty,
    bool overrideExisting = false,
  }) {
    Barang? match;
    if (barangId != null && barangId > 0) {
      for (final b in _barangs) {
        if (b.idBarang == barangId) {
          match = b;
          break;
        }
      }
    }
    final key = barangName.trim().toLowerCase();
    if (match == null && key.isNotEmpty) {
      for (final b in _barangs) {
        if (b.namaBarang.trim().toLowerCase() == key) {
          match = b;
          break;
        }
      }
      match ??= _barangs.cast<Barang?>().firstWhere(
            (b) => b!.namaBarang.trim().toLowerCase().contains(key),
            orElse: () => null,
          );
    }
    final id = match?.idBarang;
    if (id != null && (overrideExisting || !_fakturCart.containsKey(id))) {
      final safeQty = defaultQty > 0
          ? (defaultQty > _maxTransactionQty ? _maxTransactionQty : defaultQty)
          : 10;
      _fakturCart[id] = safeQty;
    }
  }

  Future<int?> submitFakturMasuk() async {
    if (_isSubmitting) return null;
    final lines = fakturCartLines;
    if (lines.isEmpty) {
      _failValidation('Tambahkan minimal 1 barang untuk menyimpan Faktur.');
      return null;
    }
    final supplier = selectedFakturSupplier;
    if (supplier == null || supplier.idSupplier == null) {
      _failValidation('Pilih supplier terlebih dahulu.');
      return null;
    }
    final petugas = activePetugas;
    if (petugas == null || petugas.idPetugas == null) {
      _failValidation('Data petugas penerima tidak ditemukan.');
      return null;
    }

    _isSubmitting = true;
    _errorMessage = null;
    _successMessage = null;
    _notifySafely();

    try {
      final idFaktur = await _dataSource.createFaktur(
        noFaktur: _noFakturInput,
        tanggalFaktur: _selectedFakturDate,
        supplier: supplier,
        petugas: petugas,
        items: lines
            .map((e) => (barang: e.barang, quantity: e.qty))
            .toList(growable: false),
      );
      if (_disposed) return idFaktur;
      final savedNo = _noFakturInput.trim();
      _fakturCart.clear();
      _noFakturEditedByUser = false;
      _successMessage = 'Faktur $savedNo berhasil disimpan & stok bertambah.';
      _isSubmitting = false;
      _notifySafely();
      unawaited(loadData(silent: true));
      return idFaktur;
    } on MasterDataValidationException catch (e) {
      if (_disposed) return null;
      _isSubmitting = false;
      _failValidation(e.message);
      return null;
    } catch (e) {
      if (_disposed) return null;
      _isSubmitting = false;
      _failValidation('Gagal menyimpan faktur: $e');
      return null;
    }
  }

  // ==================== FILTER RIWAYAT (SCREEN 16 & 18) ====================

  void setNotaHistoryQuery(String query) {
    _notaHistoryQuery = query;
    _notifySafely();
  }

  void setNotaDateFilter(NotaHistoryDateFilter filter) {
    _notaDateFilter = filter;
    _notifySafely();
  }

  void setNotaArchiveFilter(TransactionArchiveFilter filter) {
    _notaArchiveFilter = filter;
    _notifySafely();
  }

  void setFakturHistoryQuery(String query) {
    _fakturHistoryQuery = query;
    _notifySafely();
  }

  void setFakturSupplierFilter(String? supplierRemoteId) {
    _fakturSupplierFilterRemoteId = supplierRemoteId;
    _notifySafely();
  }

  void setFakturArchiveFilter(TransactionArchiveFilter filter) {
    _fakturArchiveFilter = filter;
    _notifySafely();
  }

  // ==================== AUDIT DETAIL & ARSIP SEGREGATION OF DUTIES ====================

  Future<Nota?> reloadNotaById(int idNota) async {
    try {
      return await _dataSource.getNotaById(idNota);
    } catch (_) {
      return null;
    }
  }

  Future<Faktur?> reloadFakturById(int idFaktur) async {
    try {
      return await _dataSource.getFakturById(idFaktur);
    } catch (_) {
      return null;
    }
  }

  Future<bool> requestArchiveNotaRecord({
    required Nota nota,
    required String reason,
  }) async {
    if (_isSubmitting) return false;
    _isSubmitting = true;
    _errorMessage = null;
    _successMessage = null;
    _notifySafely();

    try {
      await _dataSource.requestArchiveNota(
        nota: nota,
        reason: reason,
        actor: _session,
      );
      if (_disposed) return true;
      _successMessage =
          'Pengajuan arsip Nota #${nota.idNota ?? '-'} dikirim ke Owner.';
      _isSubmitting = false;
      await loadData(silent: true);
      _notifySafely();
      return true;
    } on MasterDataValidationException catch (e) {
      if (_disposed) return false;
      _isSubmitting = false;
      _failValidation(e.message);
      return false;
    } catch (e) {
      if (_disposed) return false;
      _isSubmitting = false;
      _failValidation('Gagal mengajukan arsip nota: $e');
      return false;
    }
  }

  Future<bool> approveArchiveNotaRecord({
    required Nota nota,
    String? reasonOverride,
    String? decisionNote,
    bool directArchive = false,
  }) async {
    if (_isSubmitting) return false;
    if (!isOwner) {
      _failValidation(
        'Akses ditolak: hanya Owner yang dapat menyetujui atau mengarsipkan langsung Nota.',
      );
      return false;
    }
    _isSubmitting = true;
    _errorMessage = null;
    _successMessage = null;
    _notifySafely();

    try {
      await _dataSource.approveArchiveNota(
        nota: nota,
        actor: _session,
        reasonOverride: reasonOverride,
        decisionNote: decisionNote,
        directArchive: directArchive,
      );
      if (_disposed) return true;
      _successMessage = directArchive
          ? 'Nota #${nota.idNota ?? '-'} diarsipkan permanen & stok dikembalikan.'
          : 'Pengajuan arsip Nota #${nota.idNota ?? '-'} disetujui & stok dikembalikan.';
      _isSubmitting = false;
      await loadData(silent: true);
      _notifySafely();
      return true;
    } on MasterDataValidationException catch (e) {
      if (_disposed) return false;
      _isSubmitting = false;
      _failValidation(e.message);
      return false;
    } catch (e) {
      if (_disposed) return false;
      _isSubmitting = false;
      _failValidation('Gagal mengarsipkan nota: $e');
      return false;
    }
  }

  Future<bool> rejectArchiveNotaRecord({
    required Nota nota,
    String? decisionNote,
  }) async {
    if (_isSubmitting) return false;
    if (!isOwner) {
      _failValidation(
        'Akses ditolak: hanya Owner yang dapat menolak pengajuan arsip Nota.',
      );
      return false;
    }
    _isSubmitting = true;
    _errorMessage = null;
    _successMessage = null;
    _notifySafely();

    try {
      await _dataSource.rejectArchiveNota(
        nota: nota,
        actor: _session,
        decisionNote: decisionNote,
      );
      if (_disposed) return true;
      _successMessage =
          'Pengajuan arsip Nota #${nota.idNota ?? '-'} ditolak. Transaksi tetap aktif.';
      _isSubmitting = false;
      await loadData(silent: true);
      _notifySafely();
      return true;
    } on MasterDataValidationException catch (e) {
      if (_disposed) return false;
      _isSubmitting = false;
      _failValidation(e.message);
      return false;
    } catch (e) {
      if (_disposed) return false;
      _isSubmitting = false;
      _failValidation('Gagal menolak pengajuan arsip nota: $e');
      return false;
    }
  }

  Future<bool> requestArchiveFakturRecord({
    required Faktur faktur,
    required String reason,
  }) async {
    if (_isSubmitting) return false;
    _isSubmitting = true;
    _errorMessage = null;
    _successMessage = null;
    _notifySafely();

    try {
      await _dataSource.requestArchiveFaktur(
        faktur: faktur,
        reason: reason,
        actor: _session,
      );
      if (_disposed) return true;
      _successMessage =
          'Pengajuan arsip Faktur ${faktur.noFaktur} dikirim ke Owner.';
      _isSubmitting = false;
      await loadData(silent: true);
      _notifySafely();
      return true;
    } on MasterDataValidationException catch (e) {
      if (_disposed) return false;
      _isSubmitting = false;
      _failValidation(e.message);
      return false;
    } catch (e) {
      if (_disposed) return false;
      _isSubmitting = false;
      _failValidation('Gagal mengajukan arsip faktur: $e');
      return false;
    }
  }

  Future<bool> approveArchiveFakturRecord({
    required Faktur faktur,
    String? reasonOverride,
    String? decisionNote,
    bool directArchive = false,
  }) async {
    if (_isSubmitting) return false;
    if (!isOwner) {
      _failValidation(
        'Akses ditolak: hanya Owner yang dapat menyetujui atau mengarsipkan langsung Faktur.',
      );
      return false;
    }
    _isSubmitting = true;
    _errorMessage = null;
    _successMessage = null;
    _notifySafely();

    try {
      await _dataSource.approveArchiveFaktur(
        faktur: faktur,
        actor: _session,
        reasonOverride: reasonOverride,
        decisionNote: decisionNote,
        directArchive: directArchive,
      );
      if (_disposed) return true;
      _successMessage = directArchive
          ? 'Faktur ${faktur.noFaktur} diarsipkan permanen & stok disesuaikan.'
          : 'Pengajuan arsip Faktur ${faktur.noFaktur} disetujui & stok disesuaikan.';
      _isSubmitting = false;
      await loadData(silent: true);
      _notifySafely();
      return true;
    } on MasterDataValidationException catch (e) {
      if (_disposed) return false;
      _isSubmitting = false;
      _failValidation(e.message);
      return false;
    } catch (e) {
      if (_disposed) return false;
      _isSubmitting = false;
      _failValidation('Gagal mengarsipkan faktur: $e');
      return false;
    }
  }

  Future<bool> rejectArchiveFakturRecord({
    required Faktur faktur,
    String? decisionNote,
  }) async {
    if (_isSubmitting) return false;
    if (!isOwner) {
      _failValidation(
        'Akses ditolak: hanya Owner yang dapat menolak pengajuan arsip Faktur.',
      );
      return false;
    }
    _isSubmitting = true;
    _errorMessage = null;
    _successMessage = null;
    _notifySafely();

    try {
      await _dataSource.rejectArchiveFaktur(
        faktur: faktur,
        actor: _session,
        decisionNote: decisionNote,
      );
      if (_disposed) return true;
      _successMessage =
          'Pengajuan arsip Faktur ${faktur.noFaktur} ditolak. Transaksi tetap aktif.';
      _isSubmitting = false;
      await loadData(silent: true);
      _notifySafely();
      return true;
    } on MasterDataValidationException catch (e) {
      if (_disposed) return false;
      _isSubmitting = false;
      _failValidation(e.message);
      return false;
    } catch (e) {
      if (_disposed) return false;
      _isSubmitting = false;
      _failValidation('Gagal menolak pengajuan arsip faktur: $e');
      return false;
    }
  }

  void _failValidation(String message) {
    _errorMessage = message;
    _errorShakePulse++;
    _notifySafely();
  }

  void _notifySafely() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
