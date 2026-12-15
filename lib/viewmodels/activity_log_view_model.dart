import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import 'package:depot_telur_36/models/activity_log.dart';
import 'package:depot_telur_36/models/auth_session.dart';
import 'package:depot_telur_36/models/dashboard_models.dart';
import 'package:depot_telur_36/models/sync_status.dart';
import 'package:depot_telur_36/repositories/inventory_repository.dart';

/// Filter kategori modul pada layar `Log Aktivitas` khusus Owner.
enum ActivityLogModuleFilter {
  semua('Semua'),
  transaksi('Nota & Faktur'),
  stokHarga('Barang & Harga'),
  mitraAkun('Mitra & Akun'),
  sesiLaporan('Sesi & Laporan');

  const ActivityLogModuleFilter(this.label);

  final String label;

  bool matches(ActivityModule module) {
    return switch (this) {
      ActivityLogModuleFilter.semua => true,
      ActivityLogModuleFilter.transaksi =>
        module == ActivityModule.nota || module == ActivityModule.faktur,
      ActivityLogModuleFilter.stokHarga =>
        module == ActivityModule.barang || module == ActivityModule.harga,
      ActivityLogModuleFilter.mitraAkun =>
        module == ActivityModule.supplier ||
            module == ActivityModule.pelanggan ||
            module == ActivityModule.petugas,
      ActivityLogModuleFilter.sesiLaporan =>
        module == ActivityModule.auth || module == ActivityModule.laporan,
    };
  }
}

/// Filter peran pelaku pada layar `Log Aktivitas`.
enum ActivityLogRoleFilter {
  semua('Semua Peran'),
  owner('Owner'),
  petugas('Petugas');

  const ActivityLogRoleFilter(this.label);

  final String label;

  bool matches(UserRole role) {
    return switch (this) {
      ActivityLogRoleFilter.semua => true,
      ActivityLogRoleFilter.owner => role == UserRole.owner,
      ActivityLogRoleFilter.petugas => role == UserRole.petugas,
    };
  }
}

/// Abstraksi sumber data Log Aktivitas agar ViewModel dapat diuji terisolasi.
abstract class ActivityLogDataSource {
  Stream<void> get onDataChanged;
  Future<List<ActivityLog>> getAllActivityLogs({int? limit});
  Future<void> recordCsvExport({
    required AuthSession actor,
    required String fileName,
    required int rowCount,
  });
}

class RepositoryActivityLogDataSource implements ActivityLogDataSource {
  RepositoryActivityLogDataSource(this._repository);

  final InventoryRepository _repository;

  @override
  Stream<void> get onDataChanged => _repository.onDataChanged;

  @override
  Future<List<ActivityLog>> getAllActivityLogs({int? limit}) =>
      _repository.getAllActivityLogs(limit: limit);

  @override
  Future<void> recordCsvExport({
    required AuthSession actor,
    required String fileName,
    required int rowCount,
  }) {
    return _repository.recordActivity(
      module: ActivityModule.laporan,
      action: ActivityAction.exportActivityLog,
      entityLabel: fileName,
      description:
          'Mengekspor $rowCount catatan Log Aktivitas ke format CSV ($fileName).',
      actor: actor,
    );
  }
}

class EmptyActivityLogDataSource implements ActivityLogDataSource {
  const EmptyActivityLogDataSource();

  @override
  Stream<void> get onDataChanged => const Stream<void>.empty();

  @override
  Future<List<ActivityLog>> getAllActivityLogs({int? limit}) async => const [];

  @override
  Future<void> recordCsvExport({
    required AuthSession actor,
    required String fileName,
    required int rowCount,
  }) async {}
}

/// Hasil ekspor CSV Log Aktivitas audit sistem.
class ActivityLogExportResult {
  const ActivityLogExportResult({
    required this.fileName,
    required this.filePath,
    required this.csvContent,
    required this.exportedCount,
  });

  final String fileName;
  final String filePath;
  final String csvContent;
  final int exportedCount;
}

/// ViewModel `Log Aktivitas` khusus peran Owner (RBAC).
class ActivityLogViewModel extends ChangeNotifier {
  ActivityLogViewModel({
    required AuthSession session,
    required ActivityLogDataSource dataSource,
    Directory? exportDirectory,
    DateTime Function()? nowProvider,
  }) : this._(
         session: session,
         dataSource: dataSource,
         exportDirectory: exportDirectory,
         now: nowProvider ?? DateTime.now,
       );

  ActivityLogViewModel._({
    required this._session,
    required this._dataSource,
    required this._exportDirectory,
    required this._now,
  }) {
    _subscription = _dataSource.onDataChanged.listen(
      (_) => unawaited(loadData(silent: true)),
      onError: (_) {},
    );
  }

  factory ActivityLogViewModel.fromRepository({
    required AuthSession session,
    required InventoryRepository repository,
    Directory? exportDirectory,
    DateTime Function()? nowProvider,
  }) {
    return ActivityLogViewModel(
      session: session,
      dataSource: RepositoryActivityLogDataSource(repository),
      exportDirectory: exportDirectory,
      nowProvider: nowProvider,
    );
  }

  static const String ownerOnlyMessage =
      'Akses ditolak: seluruh Log Aktivitas hanya dapat dilihat oleh Owner.';

  static final RegExp _controlCharsRegex = RegExp(
    r'[\x00-\x1F\x7F\u200B-\u200F\u202A-\u202E\u2060\uFEFF]',
  );
  static final RegExp _pureSignedNumberRegex = RegExp(r'^-?\d+(\.\d+)?$');

  final ActivityLogDataSource _dataSource;
  final Directory? _exportDirectory;
  final DateTime Function() _now;

  AuthSession _session;
  StreamSubscription<void>? _subscription;
  int _loadEpoch = 0;
  bool _disposed = false;

  bool _isLoading = false;
  bool _isExporting = false;
  String? _errorMessage;
  String? _feedbackMessage;
  List<ActivityLog> _logs = const [];

  String _searchQuery = '';
  ActivityLogModuleFilter _moduleFilter = ActivityLogModuleFilter.semua;
  ActivityLogRoleFilter _roleFilter = ActivityLogRoleFilter.semua;

  AuthSession get session => _session;
  bool get isAuthorized => _session.isOwner;
  bool get isLoading => _isLoading;
  bool get isExporting => _isExporting;
  String? get errorMessage => _errorMessage;
  String? get feedbackMessage => _feedbackMessage;
  String get searchQuery => _searchQuery;
  ActivityLogModuleFilter get moduleFilter => _moduleFilter;
  ActivityLogRoleFilter get roleFilter => _roleFilter;

  List<ActivityLog> get allLogs => isAuthorized ? _logs : const [];

  ActivityLog? get latestLog =>
      isAuthorized && _logs.isNotEmpty ? _logs.first : null;

  List<ActivityLog> get filteredLogs {
    if (!isAuthorized) return const [];
    final q = sanitizeSearchQuery(_searchQuery).toLowerCase();
    return _logs.where((log) {
      if (!_moduleFilter.matches(log.module)) return false;
      if (!_roleFilter.matches(log.actorRole)) return false;
      if (q.isEmpty) return true;
      final dateFormatted = formatHariTanggalJam(log.createdAt).toLowerCase();
      return log.actorName.toLowerCase().contains(q) ||
          log.actorRole.label.toLowerCase().contains(q) ||
          log.module.label.toLowerCase().contains(q) ||
          log.action.label.toLowerCase().contains(q) ||
          log.entityLabel.toLowerCase().contains(q) ||
          log.description.toLowerCase().contains(q) ||
          dateFormatted.contains(q);
    }).toList(growable: false);
  }

  void updateSession(AuthSession nextSession) {
    if (_session == nextSession) return;
    final wasOwner = _session.isOwner;
    _session = nextSession;
    if (!nextSession.isOwner) {
      _loadEpoch++;
      _logs = const [];
      _errorMessage = ownerOnlyMessage;
      _feedbackMessage = null;
      _notifySafely();
      return;
    }
    if (!wasOwner && nextSession.isOwner) {
      _errorMessage = null;
      unawaited(loadData());
      return;
    }
    _notifySafely();
  }

  Future<void> loadData({bool silent = false}) async {
    if (!isAuthorized) {
      _loadEpoch++;
      _logs = const [];
      _isLoading = false;
      _errorMessage = ownerOnlyMessage;
      _notifySafely();
      return;
    }

    final epoch = ++_loadEpoch;
    if (!silent) {
      _isLoading = true;
      _notifySafely();
    }
    try {
      final fetched = await _dataSource.getAllActivityLogs(limit: 500);
      if (_disposed || epoch != _loadEpoch || !isAuthorized) return;
      _logs = List<ActivityLog>.unmodifiable(fetched);
      _errorMessage = null;
    } catch (e) {
      if (_disposed || epoch != _loadEpoch) return;
      _errorMessage = 'Gagal memuat Log Aktivitas: $e';
    } finally {
      if (!_disposed && epoch == _loadEpoch) {
        _isLoading = false;
        _notifySafely();
      }
    }
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    _notifySafely();
  }

  void setModuleFilter(ActivityLogModuleFilter filter) {
    if (_moduleFilter == filter) return;
    _moduleFilter = filter;
    _notifySafely();
  }

  void setRoleFilter(ActivityLogRoleFilter filter) {
    if (_roleFilter == filter) return;
    _roleFilter = filter;
    _notifySafely();
  }

  void clearMessages() {
    if (_errorMessage == null && _feedbackMessage == null) return;
    _errorMessage = null;
    _feedbackMessage = null;
    _notifySafely();
  }

  String buildCsvContent({List<ActivityLog>? rows}) {
    if (!isAuthorized) return '';
    final list = rows ?? filteredLogs;
    final buffer = StringBuffer();

    void writeRow(List<Object?> cells) {
      buffer.writeln(cells.map(_escapeCsvCell).join(','));
    }

    writeRow(['LOG AKTIVITAS AUDIT SISTEM DEPOTELUR36']);
    writeRow(['Dicetak Oleh', _session.displayName]);
    writeRow(['Waktu Ekspor', formatHariTanggalJamDetik(_now())]);
    writeRow(['Total Catatan', list.length]);
    buffer.writeln();
    writeRow([
      'Hari & Tanggal',
      'Jam',
      'Pelaku',
      'Peran',
      'Modul',
      'Aktivitas',
      'Entitas',
      'Keterangan',
      'Status Sync',
    ]);
    for (final log in list) {
      writeRow([
        formatHariTanggal(log.createdAt),
        formatJamMenit(log.createdAt),
        log.actorName,
        log.actorRole.label,
        log.module.label,
        log.action.label,
        log.entityLabel,
        log.description,
        log.syncStatus.value,
      ]);
    }
    return buffer.toString();
  }

  Future<ActivityLogExportResult?> exportCsvToFile({
    Directory? targetDirectory,
  }) async {
    if (!isAuthorized) {
      _errorMessage = ownerOnlyMessage;
      _notifySafely();
      return null;
    }
    if (_isExporting) return null;

    _isExporting = true;
    _errorMessage = null;
    _feedbackMessage = null;
    _notifySafely();

    try {
      final rows = filteredLogs;
      final csv = buildCsvContent(rows: rows);
      final dir = targetDirectory ??
          _exportDirectory ??
          Directory(p.join(Directory.systemTemp.path, 'depottelur36_exports'));
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      final now = _now();
      final stamp =
          '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_'
          '${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';
      final fileName = 'log_aktivitas_depottelur36_$stamp.csv';
      final file = File(p.join(dir.path, fileName));
      await file.writeAsString(csv, flush: true);

      try {
        await _dataSource.recordCsvExport(
          actor: _session,
          fileName: fileName,
          rowCount: rows.length,
        );
      } catch (_) {}

      if (_disposed) return null;
      _feedbackMessage =
          'Ekspor CSV berhasil: $fileName (${rows.length} catatan).';
      unawaited(loadData(silent: true));
      return ActivityLogExportResult(
        fileName: fileName,
        filePath: file.path,
        csvContent: csv,
        exportedCount: rows.length,
      );
    } catch (e) {
      if (_disposed) return null;
      _errorMessage = 'Gagal mengekspor Log Aktivitas: $e';
      return null;
    } finally {
      if (!_disposed) {
        _isExporting = false;
        _notifySafely();
      }
    }
  }

  static String _escapeCsvCell(Object? raw) {
    var text = (raw ?? '')
        .toString()
        .replaceAll(_controlCharsRegex, ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (text.isNotEmpty &&
        !_pureSignedNumberRegex.hasMatch(text) &&
        (text.startsWith('=') ||
            text.startsWith('+') ||
            text.startsWith('-') ||
            text.startsWith('@'))) {
      text = "'$text";
    }
    final needsQuote =
        text.contains(',') || text.contains('"') || text.contains('\n');
    if (!needsQuote) return text;
    return '"${text.replaceAll('"', '""')}"';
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
