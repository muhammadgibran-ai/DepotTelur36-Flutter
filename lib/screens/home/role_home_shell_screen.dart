import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:depot_telur_36/core/theme/app_theme.dart';
import 'package:depot_telur_36/models/activity_log.dart';
import 'package:depot_telur_36/models/auth_session.dart';
import 'package:depot_telur_36/models/barang.dart';
import 'package:depot_telur_36/models/dashboard_models.dart';
import 'package:depot_telur_36/repositories/inventory_repository.dart';
import 'package:depot_telur_36/screens/audit/activity_log_screen.dart';
import 'package:depot_telur_36/screens/auth/welcome_screen.dart';
import 'package:depot_telur_36/screens/laporan/rekap_omzet_screen.dart';
import 'package:depot_telur_36/screens/master/atur_harga_screen.dart';
import 'package:depot_telur_36/screens/master/barang_form_screen.dart';
import 'package:depot_telur_36/screens/master/master_data_tab_view.dart';
import 'package:depot_telur_36/screens/stok/stok_menipis_screen.dart';
import 'package:depot_telur_36/screens/transaksi/faktur_masuk_screen.dart';
import 'package:depot_telur_36/screens/transaksi/kasir_nota_screen.dart';
import 'package:depot_telur_36/screens/transaksi/riwayat_faktur_screen.dart';
import 'package:depot_telur_36/screens/transaksi/riwayat_nota_screen.dart';
import 'package:depot_telur_36/models/restock_monitor_models.dart';
import 'package:depot_telur_36/viewmodels/activity_log_view_model.dart';
import 'package:depot_telur_36/viewmodels/auth_view_model.dart';
import 'package:depot_telur_36/viewmodels/dashboard_view_model.dart';
import 'package:depot_telur_36/viewmodels/master_crud_view_model.dart';
import 'package:depot_telur_36/viewmodels/rekap_omzet_view_model.dart';
import 'package:depot_telur_36/viewmodels/restock_monitor_view_model.dart';
import 'package:depot_telur_36/viewmodels/transaction_crud_view_model.dart';
import 'package:depot_telur_36/widgets/auth_interactive_widgets.dart';
import 'package:depot_telur_36/widgets/barang_thumbnail.dart';
import 'package:depot_telur_36/widgets/dashboard_widgets.dart';
import 'package:depot_telur_36/widgets/ux_motion_widgets.dart';

/// Navigasi terpusat pasca-login menuju Dashboard Beranda RBAC sesuai [session].
void navigateToRoleHome(BuildContext context, AuthSession session) {
  Navigator.of(context).pushAndRemoveUntil(
    buildAuthRoute(RoleHomeShellScreen(initialSession: session)),
    (route) => false,
  );
}

T? _maybeRead<T>(BuildContext context) {
  try {
    return Provider.of<T>(context, listen: false);
  } on ProviderNotFoundException {
    return null;
  }
}

T? _maybeWatch<T>(BuildContext context) {
  try {
    return Provider.of<T>(context);
  } on ProviderNotFoundException {
    return null;
  }
}

/// Shell utama Fungsi 2: Dashboard Beranda RBAC (Owner vs Operator),
/// Navigasi Tab Melayang, Pencarian, Filter Cepat, dan Pusat Notifikasi.
class RoleHomeShellScreen extends StatefulWidget {
  const RoleHomeShellScreen({
    super.key,
    required this.initialSession,
    this.viewModelOverride,
    this.masterViewModelOverride,
    this.transactionViewModelOverride,
    this.rekapViewModelOverride,
    this.restockViewModelOverride,
    this.activityLogViewModelOverride,
  });

  final AuthSession initialSession;
  final DashboardViewModel? viewModelOverride;
  final MasterCrudViewModel? masterViewModelOverride;
  final TransactionCrudViewModel? transactionViewModelOverride;
  final RekapOmzetViewModel? rekapViewModelOverride;
  final RestockMonitorViewModel? restockViewModelOverride;
  final ActivityLogViewModel? activityLogViewModelOverride;

  @override
  State<RoleHomeShellScreen> createState() => _RoleHomeShellScreenState();
}

class _RoleHomeShellScreenState extends State<RoleHomeShellScreen> {
  DashboardViewModel? _ownedViewModel;
  MasterCrudViewModel? _ownedMasterViewModel;
  TransactionCrudViewModel? _ownedTransactionViewModel;
  RekapOmzetViewModel? _ownedRekapViewModel;
  RestockMonitorViewModel? _ownedRestockViewModel;
  ActivityLogViewModel? _ownedActivityLogViewModel;
  DashboardViewModel? _bridgeListenedVm;
  DashboardViewModel? _tabTrackedVm;
  DashboardTabId? _lastTrackedTab;
  int _tabSlideSign = 1;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  DashboardViewModel get _vm => widget.viewModelOverride ?? _ownedViewModel!;
  MasterCrudViewModel get _masterVm =>
      widget.masterViewModelOverride ?? _ownedMasterViewModel!;
  TransactionCrudViewModel get _transactionVm =>
      widget.transactionViewModelOverride ?? _ownedTransactionViewModel!;
  RekapOmzetViewModel get _rekapVm =>
      widget.rekapViewModelOverride ?? _ownedRekapViewModel!;
  RestockMonitorViewModel get _restockVm =>
      widget.restockViewModelOverride ?? _ownedRestockViewModel!;
  ActivityLogViewModel get _activityLogVm =>
      widget.activityLogViewModelOverride ?? _ownedActivityLogViewModel!;

  @override
  void initState() {
    super.initState();
    _searchFocusNode.addListener(_onSearchFocusChanged);
    final repo = _maybeRead<InventoryRepository>(context);
    repo?.setActiveSession(widget.initialSession);
    if (widget.viewModelOverride == null) {
      _ownedViewModel = repo != null
          ? DashboardViewModel.fromRepository(
              session: widget.initialSession,
              repository: repo,
            )
          : DashboardViewModel(
              session: widget.initialSession,
              dataSource: const EmptyDashboardDataSource(),
            );
      unawaited(_ownedViewModel!.loadDashboardData());
    } else if (_searchController.text != widget.viewModelOverride!.searchQuery) {
      _searchController.text = widget.viewModelOverride!.searchQuery;
    }

    if (widget.masterViewModelOverride == null) {
      if (repo != null) {
        _ownedMasterViewModel = MasterCrudViewModel.fromRepository(
          session: widget.initialSession,
          repository: repo,
        );
        unawaited(_ownedMasterViewModel!.loadData());
      } else {
        _ownedMasterViewModel = MasterCrudViewModel(
          session: widget.initialSession,
          dataSource: ReadOnlyDashboardBridgeDataSource(_vm),
        );
        _bridgeListenedVm = _vm..addListener(_onBridgeDashboardChanged);
        unawaited(_ownedMasterViewModel!.loadData(silent: true));
      }
    }

    if (widget.transactionViewModelOverride == null) {
      if (repo != null) {
        _ownedTransactionViewModel = TransactionCrudViewModel.fromRepository(
          session: widget.initialSession,
          repository: repo,
        );
        unawaited(_ownedTransactionViewModel!.loadData());
      } else {
        _ownedTransactionViewModel = TransactionCrudViewModel(
          session: widget.initialSession,
          dataSource: ReadOnlyTransactionBridgeDataSource(_vm),
        );
        _bridgeListenedVm ??= _vm..addListener(_onBridgeDashboardChanged);
        unawaited(_ownedTransactionViewModel!.loadData(silent: true));
      }
    }
    if (widget.rekapViewModelOverride == null) {
      if (repo != null) {
        _ownedRekapViewModel = RekapOmzetViewModel.fromRepository(
          session: widget.initialSession,
          repository: repo,
        );
        unawaited(_ownedRekapViewModel!.loadData());
      } else {
        _ownedRekapViewModel = RekapOmzetViewModel(
          session: widget.initialSession,
          dataSource: ReadOnlyTransactionBridgeDataSource(_vm),
        );
        _bridgeListenedVm ??= _vm..addListener(_onBridgeDashboardChanged);
        unawaited(_ownedRekapViewModel!.loadData(silent: true));
      }
    }
    if (widget.restockViewModelOverride == null) {
      if (repo != null) {
        _ownedRestockViewModel = RestockMonitorViewModel.fromRepository(
          session: widget.initialSession,
          repository: repo,
        );
        unawaited(_ownedRestockViewModel!.loadData());
      } else {
        _ownedRestockViewModel = RestockMonitorViewModel(
          session: widget.initialSession,
          dataSource: ReadOnlyTransactionBridgeDataSource(_vm),
        );
        _bridgeListenedVm ??= _vm..addListener(_onBridgeDashboardChanged);
        unawaited(_ownedRestockViewModel!.loadData(silent: true));
      }
    }
    if (widget.activityLogViewModelOverride == null) {
      if (repo != null) {
        _ownedActivityLogViewModel = ActivityLogViewModel.fromRepository(
          session: widget.initialSession,
          repository: repo,
        );
        if (widget.initialSession.isOwner) {
          unawaited(_ownedActivityLogViewModel!.loadData());
        }
      } else {
        _ownedActivityLogViewModel = ActivityLogViewModel(
          session: widget.initialSession,
          dataSource: const EmptyActivityLogDataSource(),
        );
      }
    }
    _attachTabTracker(_vm);
  }

  void _attachTabTracker(DashboardViewModel targetVm) {
    if (_tabTrackedVm == targetVm) return;
    _tabTrackedVm?.removeListener(_onTrackedTabChanged);
    _tabTrackedVm = targetVm;
    _lastTrackedTab = targetVm.activeTab;
    targetVm.addListener(_onTrackedTabChanged);
  }

  void _onTrackedTabChanged() {
    final vm = _tabTrackedVm;
    if (vm == null) return;
    final current = vm.activeTab;
    if (_lastTrackedTab != null && _lastTrackedTab != current) {
      final oldIdx = vm.tabs.indexWhere((t) => t.id == _lastTrackedTab);
      final newIdx = vm.tabs.indexWhere((t) => t.id == current);
      if (oldIdx != -1 && newIdx != -1) {
        _tabSlideSign = newIdx >= oldIdx ? 1 : -1;
      }
    }
    _lastTrackedTab = current;
  }

  void _onBridgeDashboardChanged() {
    final masterVm = _ownedMasterViewModel;
    if (masterVm != null && mounted) {
      unawaited(masterVm.loadData(silent: true));
    }
    final txVm = _ownedTransactionViewModel;
    if (txVm != null && mounted) {
      unawaited(txVm.loadData(silent: true));
    }
    final rekapVm = _ownedRekapViewModel;
    if (rekapVm != null && mounted) {
      unawaited(rekapVm.loadData(silent: true));
    }
    final restockVm = _ownedRestockViewModel;
    if (restockVm != null && mounted) {
      unawaited(restockVm.loadData(silent: true));
    }
  }

  void _onSearchFocusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(covariant RoleHomeShellScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_ownedViewModel != null &&
        oldWidget.initialSession != widget.initialSession) {
      _ownedViewModel!.updateSession(widget.initialSession);
    }
    if (_ownedMasterViewModel != null &&
        oldWidget.initialSession != widget.initialSession) {
      _ownedMasterViewModel!.updateSession(widget.initialSession);
    }
    if (_ownedTransactionViewModel != null &&
        oldWidget.initialSession != widget.initialSession) {
      _ownedTransactionViewModel!.updateSession(widget.initialSession);
    }
    if (_ownedRekapViewModel != null &&
        oldWidget.initialSession != widget.initialSession) {
      _ownedRekapViewModel!.updateSession(widget.initialSession);
    }
    if (_ownedRestockViewModel != null &&
        oldWidget.initialSession != widget.initialSession) {
      _ownedRestockViewModel!.updateSession(widget.initialSession);
    }
    if (_ownedActivityLogViewModel != null &&
        oldWidget.initialSession != widget.initialSession) {
      _ownedActivityLogViewModel!.updateSession(widget.initialSession);
    }
    if (oldWidget.initialSession != widget.initialSession) {
      _maybeRead<InventoryRepository>(context)
          ?.setActiveSession(widget.initialSession);
    }
    if (widget.viewModelOverride != null &&
        widget.viewModelOverride != oldWidget.viewModelOverride) {
      if (_searchController.text != widget.viewModelOverride!.searchQuery) {
        _searchController.text = widget.viewModelOverride!.searchQuery;
      }
      if (_bridgeListenedVm != null) {
        _bridgeListenedVm!.removeListener(_onBridgeDashboardChanged);
        if (_ownedMasterViewModel != null) {
          _ownedMasterViewModel!.dispose();
          _ownedMasterViewModel = MasterCrudViewModel(
            session: widget.initialSession,
            dataSource: ReadOnlyDashboardBridgeDataSource(
              widget.viewModelOverride!,
            ),
          );
          unawaited(_ownedMasterViewModel!.loadData(silent: true));
        }
        if (_ownedTransactionViewModel != null) {
          _ownedTransactionViewModel!.dispose();
          _ownedTransactionViewModel = TransactionCrudViewModel(
            session: widget.initialSession,
            dataSource: ReadOnlyTransactionBridgeDataSource(
              widget.viewModelOverride!,
            ),
          );
          unawaited(_ownedTransactionViewModel!.loadData(silent: true));
        }
        if (_ownedRekapViewModel != null) {
          _ownedRekapViewModel!.dispose();
          _ownedRekapViewModel = RekapOmzetViewModel(
            session: widget.initialSession,
            dataSource: ReadOnlyTransactionBridgeDataSource(
              widget.viewModelOverride!,
            ),
          );
          unawaited(_ownedRekapViewModel!.loadData(silent: true));
        }
        if (_ownedRestockViewModel != null) {
          _ownedRestockViewModel!.dispose();
          _ownedRestockViewModel = RestockMonitorViewModel(
            session: widget.initialSession,
            dataSource: ReadOnlyTransactionBridgeDataSource(
              widget.viewModelOverride!,
            ),
          );
          unawaited(_ownedRestockViewModel!.loadData(silent: true));
        }
        _bridgeListenedVm = widget.viewModelOverride!
          ..addListener(_onBridgeDashboardChanged);
      }
      _attachTabTracker(widget.viewModelOverride!);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final authSession = _maybeWatch<AuthViewModel>(context)?.session;
    if (authSession != null) {
      _maybeRead<InventoryRepository>(context)?.setActiveSession(authSession);
      _ownedViewModel?.updateSession(authSession);
      _ownedMasterViewModel?.updateSession(authSession);
      _ownedTransactionViewModel?.updateSession(authSession);
      _ownedRekapViewModel?.updateSession(authSession);
      _ownedRestockViewModel?.updateSession(authSession);
      _ownedActivityLogViewModel?.updateSession(authSession);
    }
  }

  @override
  void dispose() {
    _tabTrackedVm?.removeListener(_onTrackedTabChanged);
    _bridgeListenedVm?.removeListener(_onBridgeDashboardChanged);
    _searchFocusNode.removeListener(_onSearchFocusChanged);
    _searchFocusNode.dispose();
    _searchController.dispose();
    _ownedActivityLogViewModel?.dispose();
    _ownedRestockViewModel?.dispose();
    _ownedRekapViewModel?.dispose();
    _ownedTransactionViewModel?.dispose();
    _ownedMasterViewModel?.dispose();
    _ownedViewModel?.dispose();
    super.dispose();
  }

  Future<void> _handleSignOut() async {
    _maybeRead<InventoryRepository>(context)?.setActiveSession(null);
    final auth = _maybeRead<AuthViewModel>(context);
    if (auth != null) {
      await auth.signOut();
    }
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      buildAuthRoute(const WelcomeScreen()),
      (route) => false,
    );
  }

  Future<void> _openActivityLogScreen() async {
    if (!_vm.isOwner) return;
    unawaited(_activityLogVm.loadData(silent: true));
    await Navigator.of(context).push<void>(
      buildAuthRoute<void>(
        ActivityLogScreen(viewModel: _activityLogVm),
      ),
    );
  }

  Future<void> _openPendingArchiveQueue() async {
    if (!_vm.isOwner) return;
    if (_transactionVm.pendingArchiveNotaCount > 0) {
      _transactionVm.setNotaArchiveFilter(
        TransactionArchiveFilter.menungguPersetujuan,
      );
      _handleSelectTab(DashboardTabId.nota);
      return;
    }
    _transactionVm.setFakturArchiveFilter(
      TransactionArchiveFilter.menungguPersetujuan,
    );
    await Navigator.of(context).push<void>(
      buildAuthRoute<void>(
        RiwayatFakturScreen(
          viewModel: _transactionVm,
          onTransactionChanged: _vm.loadDashboardData,
        ),
      ),
    );
  }

  void _handleSearchChanged(String raw) {
    _vm.setSearchQuery(raw);
  }

  void _handleResetSearchAndFilter() {
    _searchController.clear();
    _vm.resetSearchAndFilter();
  }

  void _handleSelectTab(DashboardTabId tabId) {
    final allowed = _vm.selectTab(tabId);
    if (!allowed && mounted && _vm.accessDeniedMessage != null) {
      _showFeedbackSnack(_vm.accessDeniedMessage!);
    }
  }

  void _handleRestockRequested(String itemName, int stock, String unit) {
    _transactionVm.prefillFakturRestock(itemName);
    if (!_vm.isOwner) {
      _transactionVm.showRestockInfoBanner(
        'Siap restock $itemName (sisa $stock $unit) melalui modul Faktur masuk.',
      );
      _vm.selectTab(DashboardTabId.faktur);
      return;
    }
    Navigator.of(context).push<void>(
      buildAuthRoute<void>(
        FakturMasukScreen(
          viewModel: _transactionVm,
          onTransactionSaved: _vm.loadDashboardData,
        ),
      ),
    );
  }

  Future<void> _openRestockMonitorScreen() async {
    unawaited(_restockVm.loadData(silent: true));
    await Navigator.of(context).push<void>(
      buildAuthRoute<void>(
        StokMenipisScreen(
          viewModel: _restockVm,
          onRefreshRequested: () async {
            await Future.wait([
              _vm.loadDashboardData(),
              _restockVm.loadData(silent: true),
            ]);
          },
          onStartRestockFaktur: _handleStartRestockFromMonitor,
          onOpenEmptyFaktur: _handleOpenEmptyFakturFromMonitor,
        ),
      ),
    );
  }

  void _handleStartRestockFromMonitor(RestockMonitorItem item) {
    final preparedQty = _restockVm.prepareRestockDraft(
      item,
      transactionVm: _transactionVm,
    );
    if (preparedQty == null) return;
    Navigator.of(context).pop();
    if (!_vm.isOwner) {
      _transactionVm.showRestockInfoBanner(
        'Siap restock ${item.barang.namaBarang} (+$preparedQty ${item.barang.satuan}) ke Faktur masuk.',
      );
      _vm.selectTab(DashboardTabId.faktur);
      return;
    }
    Navigator.of(context).push<void>(
      buildAuthRoute<void>(
        FakturMasukScreen(
          viewModel: _transactionVm,
          onTransactionSaved: _vm.loadDashboardData,
        ),
      ),
    );
  }

  void _handleOpenEmptyFakturFromMonitor() {
    Navigator.of(context).pop();
    if (!_vm.isOwner) {
      _vm.selectTab(DashboardTabId.faktur);
      return;
    }
    Navigator.of(context).push<void>(
      buildAuthRoute<void>(
        FakturMasukScreen(
          viewModel: _transactionVm,
          onTransactionSaved: _vm.loadDashboardData,
        ),
      ),
    );
  }

  Future<void> _handleActivateShortcut(DashboardShortcutSpec shortcut) async {
    final authorized = _vm.activateShortcut(shortcut.id);
    if (authorized == null) {
      if (_vm.accessDeniedMessage != null) {
        _showFeedbackSnack(_vm.accessDeniedMessage!);
      }
      return;
    }

    switch (authorized.id) {
      case DashboardShortcutId.aturHarga:
        await Navigator.of(
          context,
        ).push<bool>(buildAuthRoute<bool>(AturHargaScreen(viewModel: _masterVm)));
        return;
      case DashboardShortcutId.dataSupplier:
      case DashboardShortcutId.supplier:
        _masterVm.selectCategory(MasterCategory.supplier);
        _handleSelectTab(
          authorized.targetTab ??
              (_vm.isOwner ? DashboardTabId.master : DashboardTabId.stok),
        );
        return;
      case DashboardShortcutId.pelanggan:
        _masterVm.selectCategory(MasterCategory.pelanggan);
        _handleSelectTab(
          authorized.targetTab ??
              (_vm.isOwner ? DashboardTabId.master : DashboardTabId.stok),
        );
        return;
      case DashboardShortcutId.akunPetugas:
        _masterVm.selectCategory(MasterCategory.petugas);
        _handleSelectTab(DashboardTabId.master);
        return;
      case DashboardShortcutId.riwayatFaktur:
        await Navigator.of(context).push<void>(
          buildAuthRoute<void>(
            RiwayatFakturScreen(
              viewModel: _transactionVm,
              onCreateFaktur: _vm.isOwner
                  ? null
                  : () {
                      Navigator.of(context).pop();
                      _handleSelectTab(DashboardTabId.faktur);
                    },
              onTransactionChanged: _vm.loadDashboardData,
            ),
          ),
        );
        return;
      case DashboardShortcutId.riwayatNota:
        await Navigator.of(context).push<void>(
          buildAuthRoute<void>(
            RiwayatNotaScreen(
              viewModel: _transactionVm,
              onCreateNota: _vm.isOwner
                  ? null
                  : () {
                      Navigator.of(context).pop();
                      _handleSelectTab(DashboardTabId.kasir);
                    },
              onTransactionChanged: _vm.loadDashboardData,
            ),
          ),
        );
        return;
    }
  }

  void _openNotificationSheet() {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return AnimatedBuilder(
          animation: _vm,
          builder: (context, _) {
            return NotificationCenterSheet(
              notifications: _vm.notifications,
              unreadCount: _vm.unreadCount,
              syncState: _vm.syncState,
              isManualSyncing: _vm.isManualSyncing,
              syncErrorMessage: _vm.syncErrorMessage,
              onMarkRead: _vm.markNotificationRead,
              onMarkAllRead: _vm.markAllNotificationsRead,
              onTriggerSync: () => unawaited(_vm.triggerManualSync()),
              onRestockItem: (notif) {
                Navigator.of(sheetContext).pop();
                _handleRestockRequested(
                  notif.barangNama ?? 'Barang',
                  notif.currentStock ?? 0,
                  notif.satuan ?? 'Unit',
                );
              },
              onOpenRestockMonitor: () {
                Navigator.of(sheetContext).pop();
                unawaited(_openRestockMonitorScreen());
              },
            );
          },
        );
      },
    );
  }

  void _showFeedbackSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.ink,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final authVm = _maybeWatch<AuthViewModel>(context);
    final isSubmittingSignOut = authVm?.isSubmitting ?? false;

    return AnimatedBuilder(
      animation: _vm,
      builder: (context, _) {
        final session = _vm.session;
        final disableAnimations = MediaQuery.disableAnimationsOf(context);
        final filterAnimationDuration = disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 220);

        return PopScope(
          canPop:
              _vm.activeTab == DashboardTabId.beranda && !isSubmittingSignOut,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop || isSubmittingSignOut) return;
            _vm.selectTab(DashboardTabId.beranda);
          },
          child: Scaffold(
            backgroundColor: AppColors.surfaceWarm,
            extendBody: true,
            body: AnimatedSwitcher(
              duration: disableAnimations
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              switchInCurve: AppTokens.arrivalCurve,
              switchOutCurve: Curves.easeIn,
              transitionBuilder: (child, animation) {
                if (disableAnimations) {
                  return FadeTransition(opacity: animation, child: child);
                }
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: Offset(0.03 * _tabSlideSign, 0),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                );
              },
              child: switch (_vm.activeTab) {
                DashboardTabId.master || DashboardTabId.stok =>
                  MasterDataTabView(
                    key: ValueKey('master_tab_${_vm.activeTab.name}'),
                    viewModel: _masterVm,
                    onRefreshRequested: _vm.loadDashboardData,
                  ),
                DashboardTabId.kasir => KasirNotaView(
                    key: const ValueKey('tx_tab_kasir'),
                    viewModel: _transactionVm,
                    embedded: true,
                    onTransactionSaved: _vm.loadDashboardData,
                  ),
                DashboardTabId.faktur => FakturMasukView(
                    key: const ValueKey('tx_tab_faktur'),
                    viewModel: _transactionVm,
                    embedded: true,
                    onTransactionSaved: _vm.loadDashboardData,
                  ),
                DashboardTabId.nota => RiwayatNotaView(
                    key: const ValueKey('tx_tab_nota'),
                    viewModel: _transactionVm,
                    embedded: true,
                    onTransactionChanged: _vm.loadDashboardData,
                  ),
                DashboardTabId.omzet => RekapOmzetView(
                    key: const ValueKey('rekap_tab_omzet'),
                    viewModel: _rekapVm,
                    embedded: true,
                    onBackPressed: () =>
                        _handleSelectTab(DashboardTabId.beranda),
                    onRefreshRequested: _vm.loadDashboardData,
                  ),
                DashboardTabId.beranda => Column(
                    key: const ValueKey('dashboard_main_shell'),
                    children: [
                      _DashboardHeader(
                        session: session,
                        searchController: _searchController,
                        searchFocusNode: _searchFocusNode,
                        searchQuery: _vm.searchQuery,
                        unreadCount: _vm.unreadCount,
                        unreadBadgeText: _vm.unreadBadgeText,
                        hasActiveFilter:
                            _vm.activeFilter != DashboardQuickFilter.semua ||
                            _vm.isFilterBarExpanded,
                        isSigningOut: isSubmittingSignOut,
                        onSearchChanged: _handleSearchChanged,
                        onClearSearch: () {
                          HapticFeedback.selectionClick();
                          _searchController.clear();
                          _vm.clearSearch();
                        },
                        onToggleFilter: _vm.toggleFilterBar,
                        onOpenNotifications: _openNotificationSheet,
                        onSignOut: isSubmittingSignOut ? null : _handleSignOut,
                      ),
                      AnimatedSize(
                        duration: filterAnimationDuration,
                        curve: AppTokens.arrivalCurve,
                        clipBehavior: Clip.hardEdge,
                        child:
                            (_vm.isFilterBarExpanded ||
                                _vm.activeFilter != DashboardQuickFilter.semua)
                            ? Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: QuickFilterChipBar(
                                  activeFilter: _vm.activeFilter,
                                  onSelected: _vm.setQuickFilter,
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                      Expanded(
                        child: RefreshIndicator(
                          color: AppColors.ink,
                          backgroundColor: AppColors.surface,
                          onRefresh: _vm.loadDashboardData,
                          child: AnimatedSwitcher(
                            duration: disableAnimations
                                ? Duration.zero
                                : const Duration(milliseconds: 200),
                            switchInCurve: AppTokens.arrivalCurve,
                            switchOutCurve: Curves.easeIn,
                            transitionBuilder: (child, animation) {
                              if (disableAnimations) {
                                return FadeTransition(
                                  opacity: animation,
                                  child: child,
                                );
                              }
                              return FadeTransition(
                                opacity: animation,
                                child: SlideTransition(
                                  position: Tween<Offset>(
                                    begin: Offset(0.03 * _tabSlideSign, 0),
                                    end: Offset.zero,
                                  ).animate(animation),
                                  child: child,
                                ),
                              );
                            },
                            child: _buildTabScrollView(context, session),
                          ),
                        ),
                      ),
                    ],
                  ),
              },
            ),
            bottomNavigationBar: FloatingTabBar(
              tabs: _vm.tabs,
              activeTab: _vm.activeTab,
              onSelectTab: _handleSelectTab,
            ),
          ),
        );
      },
    );
  }

  Widget _buildTabScrollView(BuildContext context, AuthSession session) {
    final tabChildren = switch (_vm.activeTab) {
      DashboardTabId.beranda => _buildBerandaContent(context, session),
      DashboardTabId.omzet ||
      DashboardTabId.nota ||
      DashboardTabId.master ||
      DashboardTabId.kasir ||
      DashboardTabId.faktur ||
      DashboardTabId.stok => const <Widget>[],
    };

    return ListView(
      key: ValueKey(_vm.activeTab),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 112),
      children: tabChildren,
    );
  }

  List<Widget> _buildBerandaContent(BuildContext context, AuthSession session) {
    final compactWidth = MediaQuery.sizeOf(context).width < 360;
    final greetingName = session.displayName.trim().isEmpty
        ? (session.isOwner ? 'Owner' : 'Petugas')
        : session.displayName.trim();
    final lowItems = _vm.previewLowStockItems;
    final normalItems = _vm.previewNormalStockItems;

    return [
      // Banner Sambutan Dark Ink sesuai mockup `.pen`
      Container(
        padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
        decoration: BoxDecoration(
          color: AppColors.textPrimary,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF262626),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      session.isOwner ? 'Owner' : 'Operator',
                      style: AppTypography.body(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.yolk,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Halo, $greetingName',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.heading(
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    session.isOwner
                        ? 'Selamat datang kembali di panel pengawasan DepotTelur36.'
                        : 'Selamat bertugas. Mulai catat transaksi kasir dan stok masuk.',
                    style: AppTypography.body(
                      fontSize: 12,
                      color: const Color(0xFFD1D5DB),
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            RoleBannerIllustration(
              isOwner: session.isOwner,
              size: compactWidth ? 82 : 104,
            ),
          ],
        ),
      ),
      const SizedBox(height: 18),
      // Shortcut Grid Beranda
      Row(
        children: [
          Expanded(
            child: Text(
              session.isOwner ? 'Fungsi Manajerial' : 'Fungsi Operasional',
              style: AppTypography.heading(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              session.isOwner ? 'Khusus Owner' : 'Kasir & Gudang',
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.body(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: session.isOwner
                    ? AppColors.warning
                    : AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < _vm.shortcuts.length; i++) ...[
            Expanded(
              child: DashboardMenuTile(
                spec: _vm.shortcuts[i],
                onTap: () => _handleActivateShortcut(_vm.shortcuts[i]),
              ),
            ),
            if (i < _vm.shortcuts.length - 1) const SizedBox(width: 6),
          ],
        ],
      ),
      if (session.isOwner) ...[
        const SizedBox(height: 14),
        ListenableBuilder(
          listenable: Listenable.merge([_transactionVm, _activityLogVm]),
          builder: (context, _) {
            final pendingCount = _transactionVm.totalPendingArchiveCount;
            final latestLog = _activityLogVm.latestLog;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (pendingCount > 0) ...[
                  Material(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      key: const ValueKey('owner_pending_archive_banner'),
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        unawaited(_openPendingArchiveQueue());
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: const Color(0xFFF59E0B),
                            width: 1.2,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF3C7),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.approval_rounded,
                                size: 19,
                                color: Color(0xFFB45309),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '$pendingCount Pengajuan Arsip Menunggu ACC',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.heading(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF92400E),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Tinjau pengajuan arsip Nota/Faktur dari petugas.',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.body(
                                      fontSize: 11.5,
                                      color: const Color(0xFF92400E),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: Color(0xFF92400E),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                Material(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    key: const ValueKey('owner_open_activity_log_btn'),
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      unawaited(_openActivityLogScreen());
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: AppColors.yolkSoft,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: const Icon(
                              Icons.history_rounded,
                              size: 20,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Log Aktivitas Sistem',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.heading(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  latestLog != null
                                      ? '${latestLog.actorName} · ${latestLog.action.label} · ${formatHariTanggalJam(latestLog.createdAt)}'
                                      : 'Pantau pelaku, aksi operasional, hari, dan jam',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.body(
                                    fontSize: 11.5,
                                    color: AppColors.textSecondary,
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ],
      const SizedBox(height: 18),
      // Section Perlu Perhatian / Ketersediaan Gudang
      Row(
        children: [
          Expanded(
            child: Text(
              session.isOwner ? 'Perlu Perhatian' : 'Ketersediaan Gudang',
              style: AppTypography.heading(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          Semantics(
            button: true,
            label: 'Lihat semua stok barang',
            child: TactilePressScale(
              pressedScale: 0.94,
              child: TextButton(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  _masterVm.selectCategory(MasterCategory.barang);
                  _handleSelectTab(
                    session.isOwner
                        ? DashboardTabId.master
                        : DashboardTabId.stok,
                  );
                },
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  foregroundColor: AppColors.ink,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: Text(
                  'Lihat Semua',
                  style: AppTypography.body(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      if (_vm.hasActiveSearchOrFilter) ...[
        _ActiveFilterSummaryRow(
          resultCount: _vm.filteredBarang.length,
          activeFilter: _vm.activeFilter,
          query: _vm.searchQuery,
          onReset: _handleResetSearchAndFilter,
        ),
        const SizedBox(height: 10),
      ],
      if (_vm.errorMessage != null) ...[
        _ErrorRetryCard(
          message: _vm.errorMessage!,
          onRetry: _vm.loadDashboardData,
        ),
        const SizedBox(height: 10),
      ],
      if (_vm.isLoading && _vm.allBarang.isEmpty)
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Center(
            child: Text(
              'Memuat data stok lokal...',
              style: AppTypography.body(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        )
      else if (_vm.filteredBarang.isEmpty) ...[
        _EmptyFilterCard(
          hasQueryOrFilter: _vm.hasActiveSearchOrFilter,
          onReset: _handleResetSearchAndFilter,
        ),
      ] else ...[
        if (lowItems.isNotEmpty) ...[
          LowStockAlertTable(
            items: lowItems,
            onRowTap: (_) => _openRestockMonitorScreen(),
            onRestock: (item) => _handleRestockRequested(
              item.namaBarang,
              item.stokBarang,
              item.satuan,
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (normalItems.isNotEmpty)
          HomeStockListCard(
            items: normalItems,
            onItemTap: (barang) => _showBarangQuickSheet(barang),
          ),
      ],
      if (_vm.searchQuery.isNotEmpty && _vm.secondaryMatchCount > 0) ...[
        const SizedBox(height: 12),
        _SecondarySearchMatchesCard(vm: _vm),
      ],
    ];
  }

  void _showBarangQuickSheet(Barang barang) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    BarangThumbnail(barang: barang, size: 52, radius: 14),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            barang.namaBarang,
                            style: AppTypography.heading(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${formatRupiah(barang.hargaSatuan)} / ${barang.satuan}',
                            style: AppTypography.body(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tutup detail barang',
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'Sisa Stok: ${barang.stokBarang} ${barang.satuan} · Status Sync: ${barang.syncStatus.value}',
                  style: AppTypography.body(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                TactilePressScale(
                  pressedScale: 0.97,
                  child: SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton.icon(
                      onPressed: () async {
                        HapticFeedback.lightImpact();
                        Navigator.of(sheetContext).pop();
                        if (!mounted) return;
                        await Navigator.of(context).push<bool>(
                          buildAuthRoute<bool>(
                            BarangFormScreen(
                              viewModel: _masterVm,
                              initialBarang: barang,
                            ),
                          ),
                        );
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.ink,
                        foregroundColor: AppColors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(
                        Icons.edit_rounded,
                        size: 18,
                        color: AppColors.yolk,
                      ),
                      label: const Text('Edit Data Barang'),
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
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({
    required this.session,
    required this.searchController,
    required this.searchFocusNode,
    required this.searchQuery,
    required this.unreadCount,
    required this.unreadBadgeText,
    required this.hasActiveFilter,
    required this.isSigningOut,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onToggleFilter,
    required this.onOpenNotifications,
    required this.onSignOut,
  });

  final AuthSession session;
  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final String searchQuery;
  final int unreadCount;
  final String unreadBadgeText;
  final bool hasActiveFilter;
  final bool isSigningOut;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final VoidCallback onToggleFilter;
  final VoidCallback onOpenNotifications;
  final VoidCallback? onSignOut;

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.yolk,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      session.isOwner
                          ? 'DepotTelur36 Owner'
                          : 'DepotTelur36 Kasir',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.heading(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Semantics(
                    button: true,
                    label: unreadCount > 0
                        ? 'Buka notifikasi, $unreadCount belum dibaca'
                        : 'Buka notifikasi, tidak ada peringatan baru',
                    child: Tooltip(
                      message: 'Notifikasi & Sinkronisasi',
                      child: TactilePressScale(
                        pressedScale: 0.92,
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: onOpenNotifications,
                            customBorder: const CircleBorder(),
                            child: SizedBox(
                              width: 48,
                              height: 48,
                              child: Stack(
                                clipBehavior: Clip.none,
                                alignment: Alignment.center,
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: const BoxDecoration(
                                      color: AppColors.surface,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.notifications_rounded,
                                      size: 20,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                  Positioned(
                                    top: 2,
                                    right: 2,
                                    child: AnimatedBadgePop(
                                      visible: unreadCount > 0,
                                      badgeKey: ValueKey(
                                        'header_unread_$unreadBadgeText',
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 5,
                                          vertical: 1.5,
                                        ),
                                        constraints: const BoxConstraints(
                                          minWidth: 18,
                                          minHeight: 18,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.danger,
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                          border: Border.all(
                                            color: AppColors.surface,
                                            width: 1.5,
                                          ),
                                        ),
                                        child: Center(
                                          child: Text(
                                            unreadBadgeText,
                                            style: const TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              color: Colors.white,
                                              height: 1.1,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TactilePillButton(
                    label: 'Sign Out',
                    loadingLabel: 'Keluar...',
                    height: 48,
                    fontSize: 12.5,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    backgroundColor: AppColors.ink,
                    foregroundColor: Colors.white,
                    isLoading: isSigningOut,
                    onPressed: onSignOut,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: AnimatedContainer(
                      duration: disableAnimations
                          ? Duration.zero
                          : const Duration(milliseconds: 160),
                      curve: AppTokens.arrivalCurve,
                      constraints: const BoxConstraints(minHeight: 48),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: searchFocusNode.hasFocus
                              ? AppColors.ink
                              : Colors.transparent,
                          width: 1.5,
                        ),
                        boxShadow: searchFocusNode.hasFocus
                            ? const [
                                BoxShadow(
                                  color: Color(0x14121212),
                                  blurRadius: 8,
                                  offset: Offset(0, 2),
                                ),
                              ]
                            : const [],
                      ),
                      child: TextField(
                        controller: searchController,
                        focusNode: searchFocusNode,
                        onChanged: onSearchChanged,
                        maxLength: kMaxSearchQueryLength,
                        textInputAction: TextInputAction.search,
                        style: AppTypography.body(
                          fontSize: 13.5,
                          color: AppColors.textPrimary,
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          counterText: '',
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 13,
                          ),
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            size: 20,
                            color: AppColors.textSecondary,
                          ),
                          hintText: session.isOwner
                              ? 'Cari laporan, stok, atau supplier...'
                              : 'Cari barang telur atau sembako...',
                          hintStyle: AppTypography.body(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                          suffixIcon: AnimatedSwitcher(
                            duration: disableAnimations
                                ? Duration.zero
                                : const Duration(milliseconds: 160),
                            transitionBuilder: (child, anim) => FadeTransition(
                              opacity: anim,
                              child: ScaleTransition(scale: anim, child: child),
                            ),
                            child: searchQuery.isEmpty
                                ? const SizedBox.shrink(
                                    key: ValueKey('search_empty'),
                                  )
                                : IconButton(
                                    key: const ValueKey('search_clear'),
                                    tooltip: 'Hapus pencarian',
                                    onPressed: onClearSearch,
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Semantics(
                    button: true,
                    label: 'Filter cepat stok dan kategori',
                    child: Tooltip(
                      message: 'Filter cepat',
                      child: TactilePressScale(
                        pressedScale: 0.92,
                        child: Material(
                          color: AppColors.ink,
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              onToggleFilter();
                            },
                            borderRadius: BorderRadius.circular(14),
                            child: SizedBox(
                              width: 48,
                              height: 48,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  AnimatedRotation(
                                    turns: (hasActiveFilter && !disableAnimations)
                                        ? -0.05
                                        : 0.0,
                                    duration: disableAnimations
                                        ? Duration.zero
                                        : AppTokens.stateDuration,
                                    curve: Curves.easeOutCubic,
                                    child: const Icon(
                                      Icons.filter_alt_rounded,
                                      size: 20,
                                      color: Color(0xFFFFB511),
                                    ),
                                  ),
                                  Positioned(
                                    top: 8,
                                    right: 8,
                                    child: AnimatedBadgePop(
                                      visible: hasActiveFilter,
                                      badgeKey: const ValueKey('filter_dot'),
                                      child: Container(
                                        width: 8,
                                        height: 8,
                                        decoration: const BoxDecoration(
                                          color: AppColors.yolk,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActiveFilterSummaryRow extends StatelessWidget {
  const _ActiveFilterSummaryRow({
    required this.resultCount,
    required this.activeFilter,
    required this.query,
    required this.onReset,
  });

  final int resultCount;
  final DashboardQuickFilter activeFilter;
  final String query;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final filterDesc = activeFilter != DashboardQuickFilter.semua
        ? ' · ${activeFilter.label}'
        : '';
    final queryDesc = query.isNotEmpty ? ' · "$query"' : '';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.yolkSoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Menampilkan $resultCount barang$filterDesc$queryDesc',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.body(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ),
          TextButton(
            onPressed: onReset,
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              foregroundColor: AppColors.ink,
            ),
            child: const Text(
              'Reset',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyFilterCard extends StatelessWidget {
  const _EmptyFilterCard({
    required this.hasQueryOrFilter,
    required this.onReset,
  });

  final bool hasQueryOrFilter;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.search_off_rounded,
            size: 32,
            color: AppColors.textSecondary,
          ),
          const SizedBox(height: 8),
          Text(
            hasQueryOrFilter
                ? 'Tidak ada barang yang cocok'
                : 'Belum ada data barang tersimpan',
            textAlign: TextAlign.center,
            style: AppTypography.heading(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            hasQueryOrFilter
                ? 'Ubah kata kunci pencarian atau pilih filter lain.'
                : 'Tambahkan barang pada modul master untuk memantau stok.',
            textAlign: TextAlign.center,
            style: AppTypography.body(
              fontSize: 12.5,
              color: AppColors.textSecondary,
            ),
          ),
          if (hasQueryOrFilter) ...[
            const SizedBox(height: 10),
            TextButton(
              onPressed: onReset,
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                foregroundColor: AppColors.ink,
              ),
              child: const Text(
                'Reset Filter & Pencarian',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SecondarySearchMatchesCard extends StatelessWidget {
  const _SecondarySearchMatchesCard({required this.vm});

  final DashboardViewModel vm;

  @override
  Widget build(BuildContext context) {
    final lines = <String>[
      if (vm.filteredSuppliers.isNotEmpty)
        'Supplier: ${vm.filteredSuppliers.map((s) => s.namaSupplier).take(3).join(', ')}',
      if (vm.filteredCustomers.isNotEmpty)
        'Pelanggan: ${vm.filteredCustomers.map((c) => c.namaCustomer).take(3).join(', ')}',
      if (vm.filteredFakturs.isNotEmpty)
        'Faktur cocok: ${vm.filteredFakturs.length} dokumen',
      if (vm.isOwner && vm.filteredNotas.isNotEmpty)
        'Nota cocok: ${vm.filteredNotas.length} transaksi',
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Kecocokan Data Lain (${vm.secondaryMatchCount})',
            style: AppTypography.heading(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          for (final line in lines) ...[
            Text(
              line,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.body(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 2),
          ],
        ],
      ),
    );
  }
}

class _ErrorRetryCard extends StatelessWidget {
  const _ErrorRetryCard({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.dangerBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              message,
              style: AppTypography.body(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.danger,
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              foregroundColor: AppColors.danger,
            ),
            child: const Text(
              'Muat Ulang',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}
