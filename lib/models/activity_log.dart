import 'package:depot_telur_36/models/sync_status.dart';

/// Modul operasional yang tercatat dalam jejak audit Log Aktivitas.
enum ActivityModule {
  auth('AUTH', 'Sesi & Akses'),
  nota('NOTA', 'Nota Penjualan'),
  faktur('FAKTUR', 'Faktur Masuk'),
  barang('BARANG', 'Master Barang'),
  harga('HARGA', 'Atur Harga'),
  supplier('SUPPLIER', 'Supplier'),
  pelanggan('PELANGGAN', 'Pelanggan'),
  petugas('PETUGAS', 'Akun Petugas'),
  laporan('LAPORAN', 'Laporan & Audit');

  const ActivityModule(this.value, this.label);

  final String value;
  final String label;

  static ActivityModule fromString(String? raw) {
    final normalized = (raw ?? '').trim().toUpperCase();
    for (final m in ActivityModule.values) {
      if (m.value == normalized) return m;
    }
    return ActivityModule.laporan;
  }
}

/// Jenis aksi operasional yang dicatat otomatis secara append-only.
enum ActivityAction {
  login('LOGIN', 'Masuk Sistem'),
  logout('LOGOUT', 'Keluar Sistem'),
  createNota('CREATE_NOTA', 'Buat Nota'),
  requestArchiveNota('REQUEST_ARCHIVE_NOTA', 'Ajukan Arsip Nota'),
  approveArchiveNota('APPROVE_ARCHIVE_NOTA', 'Setujui Arsip Nota'),
  rejectArchiveNota('REJECT_ARCHIVE_NOTA', 'Tolak Arsip Nota'),
  archiveNota('ARCHIVE_NOTA', 'Arsipkan Nota Langsung'),
  createFaktur('CREATE_FAKTUR', 'Buat Faktur'),
  requestArchiveFaktur('REQUEST_ARCHIVE_FAKTUR', 'Ajukan Arsip Faktur'),
  approveArchiveFaktur('APPROVE_ARCHIVE_FAKTUR', 'Setujui Arsip Faktur'),
  rejectArchiveFaktur('REJECT_ARCHIVE_FAKTUR', 'Tolak Arsip Faktur'),
  archiveFaktur('ARCHIVE_FAKTUR', 'Arsipkan Faktur Langsung'),
  createBarang('CREATE_BARANG', 'Tambah Barang'),
  updateBarang('UPDATE_BARANG', 'Ubah Barang'),
  deleteBarang('DELETE_BARANG', 'Hapus Barang'),
  updateHargaBatch('UPDATE_HARGA_BATCH', 'Ubah Harga Jual'),
  createSupplier('CREATE_SUPPLIER', 'Tambah Supplier'),
  updateSupplier('UPDATE_SUPPLIER', 'Ubah Supplier'),
  deleteSupplier('DELETE_SUPPLIER', 'Hapus Supplier'),
  createCustomer('CREATE_CUSTOMER', 'Tambah Pelanggan'),
  updateCustomer('UPDATE_CUSTOMER', 'Ubah Pelanggan'),
  deleteCustomer('DELETE_CUSTOMER', 'Hapus Pelanggan'),
  createPetugas('CREATE_PETUGAS', 'Daftarkan Petugas'),
  updatePetugas('UPDATE_PETUGAS', 'Ubah Akun Petugas'),
  deletePetugas('DELETE_PETUGAS', 'Hapus Akun Petugas'),
  exportOmzet('EXPORT_OMZET', 'Ekspor Rekap Omzet'),
  exportActivityLog('EXPORT_ACTIVITY_LOG', 'Ekspor Log Aktivitas');

  const ActivityAction(this.value, this.label);

  final String value;
  final String label;

  static ActivityAction fromString(String? raw) {
    final normalized = (raw ?? '').trim().toUpperCase();
    for (final a in ActivityAction.values) {
      if (a.value == normalized) return a;
    }
    return ActivityAction.login;
  }
}

/// Model entri jejak audit operasional sistem (`activity_logs`).
class ActivityLog {
  const ActivityLog({
    this.idLog,
    required this.remoteId,
    required this.actorRemoteId,
    required this.actorName,
    required this.actorRole,
    required this.module,
    required this.action,
    this.entityId,
    required this.entityLabel,
    required this.description,
    required this.createdAt,
    this.syncStatus = SyncStatus.pending,
  });

  final int? idLog;
  final String remoteId;
  final String actorRemoteId;
  final String actorName;
  final UserRole actorRole;
  final ActivityModule module;
  final ActivityAction action;
  final String? entityId;
  final String entityLabel;
  final String description;
  final DateTime createdAt;
  final SyncStatus syncStatus;

  ActivityLog copyWith({
    int? idLog,
    String? remoteId,
    String? actorRemoteId,
    String? actorName,
    UserRole? actorRole,
    ActivityModule? module,
    ActivityAction? action,
    String? entityId,
    String? entityLabel,
    String? description,
    DateTime? createdAt,
    SyncStatus? syncStatus,
  }) {
    return ActivityLog(
      idLog: idLog ?? this.idLog,
      remoteId: remoteId ?? this.remoteId,
      actorRemoteId: actorRemoteId ?? this.actorRemoteId,
      actorName: actorName ?? this.actorName,
      actorRole: actorRole ?? this.actorRole,
      module: module ?? this.module,
      action: action ?? this.action,
      entityId: entityId ?? this.entityId,
      entityLabel: entityLabel ?? this.entityLabel,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (idLog != null) 'id_log': idLog,
      'remote_id': remoteId,
      'actor_remote_id': actorRemoteId,
      'actor_name': actorName,
      'actor_role': actorRole.value,
      'module': module.value,
      'action': action.value,
      'entity_id': entityId,
      'entity_label': entityLabel,
      'description': description,
      'created_at': createdAt.toIso8601String(),
      'sync_status': syncStatus.value,
    };
  }

  factory ActivityLog.fromMap(Map<String, dynamic> map) {
    return ActivityLog(
      idLog: (map['id_log'] as num?)?.toInt(),
      remoteId: (map['remote_id'] as String?) ?? '',
      actorRemoteId: (map['actor_remote_id'] as String?) ?? '',
      actorName: (map['actor_name'] as String?) ?? 'Pengguna',
      actorRole: UserRole.fromString(map['actor_role'] as String?),
      module: ActivityModule.fromString(map['module'] as String?),
      action: ActivityAction.fromString(map['action'] as String?),
      entityId: map['entity_id'] as String?,
      entityLabel: (map['entity_label'] as String?) ?? '',
      description: (map['description'] as String?) ?? '',
      createdAt:
          DateTime.tryParse((map['created_at'] as String?) ?? '') ??
          DateTime.now(),
      syncStatus: SyncStatus.fromString(map['sync_status'] as String?),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'remote_id': remoteId,
      'actor_remote_id': actorRemoteId,
      'actor_name': actorName,
      'actor_role': actorRole.value,
      'module': module.value,
      'action': action.value,
      'entity_id': entityId,
      'entity_label': entityLabel,
      'description': description,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory ActivityLog.fromFirestore(
    Map<String, dynamic> data,
    String documentId,
  ) {
    return ActivityLog(
      remoteId: (data['remote_id'] as String?) ?? documentId,
      actorRemoteId: (data['actor_remote_id'] as String?) ?? '',
      actorName: (data['actor_name'] as String?) ?? 'Pengguna',
      actorRole: UserRole.fromString(data['actor_role'] as String?),
      module: ActivityModule.fromString(data['module'] as String?),
      action: ActivityAction.fromString(data['action'] as String?),
      entityId: data['entity_id'] as String?,
      entityLabel: (data['entity_label'] as String?) ?? '',
      description: (data['description'] as String?) ?? '',
      createdAt:
          DateTime.tryParse((data['created_at'] as String?) ?? '') ??
          DateTime.now(),
      syncStatus: SyncStatus.synced,
    );
  }
}

const List<String> _indonesianWeekdays = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

const List<String> _indonesianMonthsShort = [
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

String _twoDigits(int value) => value.toString().padLeft(2, '0');

/// Memformat tanggal lokal menjadi `Senin, 15 Des 2026`.
String formatHariTanggal(DateTime dt) {
  final local = dt.toLocal();
  final dayName = _indonesianWeekdays[(local.weekday - 1).clamp(0, 6)];
  final monthName = _indonesianMonthsShort[(local.month - 1).clamp(0, 11)];
  return '$dayName, ${local.day} $monthName ${local.year}';
}

/// Memformat waktu lokal menjadi `09:42`.
String formatJamMenit(DateTime dt) {
  final local = dt.toLocal();
  return '${_twoDigits(local.hour)}:${_twoDigits(local.minute)}';
}

/// Memformat hari, tanggal, dan jam menjadi `Senin, 15 Des 2026 · 09:42`.
String formatHariTanggalJam(DateTime dt) {
  return '${formatHariTanggal(dt)} · ${formatJamMenit(dt)}';
}

/// Memformat hari, tanggal, dan jam sampai detik menjadi `Senin, 15 Des 2026 · 09:42:18`.
String formatHariTanggalJamDetik(DateTime dt) {
  final local = dt.toLocal();
  return '${formatHariTanggal(local)} · '
      '${_twoDigits(local.hour)}:${_twoDigits(local.minute)}:${_twoDigits(local.second)}';
}
