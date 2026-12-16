import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/repositories/owner_repository.dart';
import '../../../core/ui/tokens/vsp_tokens.dart';
import '../../../core/ui/tokens/vsp_type_size.dart';
import '../../../core/ui/vsp_ui.dart';
import '../../../core/utils/vsp_feedback.dart';
import '../../../shared/widgets/vsp_back_button.dart';
import '../widgets/ledger/owner_ledger_balance_cards.dart';
import '../widgets/ledger/owner_ledger_transaction_item.dart';
import '../widgets/ledger/owner_payout_dialog.dart';
import '../widgets/ledger/owner_payout_status.dart';

/// شاشة السجل المالي والتسويات للمالك (Monochrome + Emerald Clean Ledger)
class OwnerLedgerScreen extends StatefulWidget {
  final bool payoutOnly;

  const OwnerLedgerScreen({super.key, this.payoutOnly = false});

  @override
  State<OwnerLedgerScreen> createState() => _OwnerLedgerScreenState();
}

class _OwnerLedgerScreenState extends State<OwnerLedgerScreen> {
  Stream<List<Map<String, dynamic>>>? _transactionsStream;
  Stream<List<Map<String, dynamic>>>? _payoutStream;
  int _payoutRevision = 0;
  bool _payoutDialogOpen = false;
  Map<String, dynamic>? _summary;
  String? _loadedOwnerUid;
  bool _loadedPayoutOnly = false;

  OwnerRepository get _repository =>
      context.read<OwnerRepository?>() ?? OwnerRepository();

  bool _isSessionLoading(AuthProvider auth) {
    return auth.isInitializing ||
        (auth.isAuthenticated &&
            auth.userModel == null &&
            !auth.hasDataFetchError &&
            !auth.isGhostUser);
  }

  bool _isAuthorizedOwner(AuthProvider auth) {
    final uid = auth.currentUser?.id ?? auth.userModel?.uid;
    return auth.isAuthenticated &&
        !auth.isInitializing &&
        auth.userModel != null &&
        auth.isOwner &&
        uid != null &&
        uid.isNotEmpty;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.watch<AuthProvider>();
    if (!_isAuthorizedOwner(auth)) {
      if (_transactionsStream != null ||
          _payoutStream != null ||
          _summary != null ||
          _loadedOwnerUid != null) {
        _transactionsStream = null;
        _payoutStream = null;
        _payoutDialogOpen = false;
        _summary = null;
        _loadedOwnerUid = null;
      }
      return;
    }

    final uid = auth.currentUser?.id ?? auth.userModel?.uid;
    if (uid == null || uid.isEmpty) return;

    if (_loadedOwnerUid != uid ||
        _loadedPayoutOnly != widget.payoutOnly ||
        _payoutStream == null) {
      _loadedOwnerUid = uid;
      _payoutDialogOpen = false;
      _loadedPayoutOnly = widget.payoutOnly;
      _summary = null;
      _payoutStream = _repository.getPayoutSettlementsStream();
      _payoutRevision++;
      _transactionsStream = widget.payoutOnly ? null : _repository.getTransactionsStream();
      if (!widget.payoutOnly) _loadSummary(uid);
    }
  }

  Future<void> _loadSummary(String expectedUid) async {
    final res = await _repository.getOwnerFinancialSummary(expectedUid);
    if (!mounted || _loadedOwnerUid != expectedUid) return;
    setState(() {
      _summary = res;
    });
  }

  Future<void> _refreshLedger() async {
    final uid = _loadedOwnerUid;
    if (uid == null || !_isAuthorizedOwner(context.read<AuthProvider>())) return;
    setState(() {
      _payoutStream = _repository.getPayoutSettlementsStream();
      _payoutRevision++;
      if (!widget.payoutOnly) _transactionsStream = _repository.getTransactionsStream();
    });
    if (!widget.payoutOnly) await _loadSummary(uid);
  }

  Future<void> _showPayoutRequest(double balance, bool isAr) async {
    final uid = _loadedOwnerUid;
    if (_payoutDialogOpen || uid == null) return;
    setState(() => _payoutDialogOpen = true);
    try {
      await OwnerPayoutDialog.show(context, balance, isAr);
    } finally {
      if (mounted && _loadedOwnerUid == uid) {
        setState(() => _payoutDialogOpen = false);
        await _refreshLedger();
      }
    }
  }

  List<OwnerPayoutStatus> _payouts(List<Map<String, dynamic>> rows) =>
      rows.map(OwnerPayoutStatus.fromRow).whereType<OwnerPayoutStatus>().toList();

  Widget _payoutHistory(bool isAr) => StreamBuilder<List<Map<String, dynamic>>>(
    key: ValueKey(('payouts', _loadedOwnerUid, _payoutRevision)),
    stream: _payoutStream,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(
          child: TextButton(
            onPressed: _refreshLedger,
            child: Text(isAr ? 'تعذّر تحميل الطلبات. حاول تاني.' : 'Could not load requests. Try again.'),
          ),
        );
      }
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Center(child: CircularProgressIndicator());
      }
      final payouts = _payouts(snapshot.data ?? const []);
      if (payouts.isEmpty) {
        return VSPStateView(
          state: VSPUiState.empty,
          icon: Iconsax.receipt_2_1_copy,
          title: isAr ? 'مفيش طلبات سحب لسه' : 'No withdrawal requests yet',
        );
      }
      return ListView.separated(
        padding: const EdgeInsets.all(VSPSpacing.md),
        itemCount: payouts.length,
        separatorBuilder: (context, index) => const SizedBox(height: VSPSpacing.sm),
        itemBuilder: (context, index) => OwnerPayoutStatusTile(
          item: payouts[index], isAr: isAr,
        ),
      );
    },
  );

  Future<void> _exportLedgerCsv(BuildContext context, bool isAr) async {
    if (_loadedOwnerUid == null) return;
    HapticFeedback.lightImpact();
    try {
      final transactions = await _repository.getTransactionsList();
      if (transactions.isEmpty) {
        if (context.mounted) {
          VSPFeedback.showInfo(
            context,
            isAr ? 'لا توجد معاملات لتصديرها.' : 'No transactions to export.',
          );
        }
        return;
      }

      final StringBuffer csv = StringBuffer();
      // Add UTF-8 BOM so Excel opens Arabic correctly without garbled characters
      csv.write('\uFEFF');
      csv.writeln(isAr
          ? 'التاريخ,رقم المعاملة,النوع,المبلغ (ج.م),طريقة الدفع'
          : 'Date,Transaction_ID,Type,Amount_EGP,Payment_Method');

      for (final tx in transactions) {
        final dateStr = tx['created_at'] != null
            ? DateFormat('yyyy-MM-dd HH:mm').format(DateTime.parse(tx['created_at'].toString()))
            : '';
        final id = tx['id']?.toString() ?? '';
        final rawType = tx['type']?.toString() ?? 'cash';
        final type = isAr
            ? (rawType == 'payment'
                ? 'سداد حجز'
                : rawType == 'deposit'
                    ? 'عربون'
                    : rawType == 'refund'
                        ? 'استرداد'
                        : rawType == 'payout'
                            ? 'سحب أرباح'
                            : rawType)
            : rawType;
        final amount = tx['amount'] ?? 0;
        final rawMethod = tx['payment_method'] ?? rawType;
        final method = isAr
            ? (rawMethod == 'cash'
                ? 'نقدي'
                : rawMethod == 'wallet'
                    ? 'محفظة إلكترونية'
                    : rawMethod == 'card'
                        ? 'بطاقة بنكية'
                        : rawMethod)
            : rawMethod;

        csv.writeln('"$dateStr","$id","$type","$amount","$method"');
      }

      final tempDir = await getTemporaryDirectory();
      final dateStamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
      final filePath = '${tempDir.path}/vsp_ledger_$dateStamp.csv';
      final file = File(filePath);
      await file.writeAsString(csv.toString(), encoding: utf8);

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(filePath, mimeType: 'text/csv')],
          subject: isAr ? "كشف الحساب المالي للمنشأة" : "Facility Financial Ledger",
        ),
      );
    } catch (e) {
      if (context.mounted) {
        VSPFeedback.showError(context, isAr ? 'خطأ في تصدير السجل: $e' : 'Error exporting ledger: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final auth = context.watch<AuthProvider>();

    if (_isSessionLoading(auth)) {
      return VSPScaffold(
        backgroundColor: VSPColors.background,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: const VSPBackButton(),
        ),
        body: VSPStateView(
          state: VSPUiState.loading,
          title: isAr ? 'جاري التحقق من الصلاحيات' : 'Verifying permissions',
          message: isAr
              ? 'يتم تحميل بيانات الحساب من الخادم.'
              : 'Loading account details from the server.',
        ),
      );
    }

    if (!_isAuthorizedOwner(auth)) {
      return VSPScaffold(
        backgroundColor: VSPColors.background,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: const VSPBackButton(),
        ),
        body: VSPStateView(
          state: VSPUiState.error,
          title: isAr ? 'غير مصرح بالوصول' : 'Access Denied',
          message: isAr
              ? 'هذه الصفحة مخصصة لمالكي الملاعب فقط.'
              : 'This section is restricted to stadium owners.',
        ),
      );
    }

    return VSPScaffold(
      backgroundColor: VSPColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: const VSPBackButton(),
        actions: [
          IconButton(
            icon: const Icon(Iconsax.refresh_copy, color: VSPColors.textSecondary),
            tooltip: isAr ? 'تحديث السجل' : 'Refresh Ledger',
            onPressed: _loadedOwnerUid == null ? null : _refreshLedger,
          ),
          if (!widget.payoutOnly) IconButton(
            icon: const Icon(Iconsax.export_3_copy, color: VSPColors.textSecondary),
            tooltip: isAr ? 'تصدير كشف الحساب' : 'Export Ledger',
            onPressed: () => _exportLedgerCsv(context, isAr),
          ),
        ],
        toolbarHeight: MediaQuery.textScalerOf(context).scale(1) > 1.3 ? 76 : null,
        title: Text(
          widget.payoutOnly
              ? (isAr ? 'سجل السحوبات' : 'Withdrawal History')
              : (isAr ? 'السجل المالي والتسويات' : 'Financial Ledger'),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white, fontSize: VspTypeSize.heading, fontWeight: FontWeight.w800),
        ),
        centerTitle: true,
      ),
      body: widget.payoutOnly ? _payoutHistory(isAr) :
          StreamBuilder<List<Map<String, dynamic>>>(
        key: ValueKey(('payout-context', _loadedOwnerUid, _payoutRevision)),
        stream: _payoutStream,
        builder: (context, payoutSnapshot) {
          final verifiedPayouts = payoutSnapshot.hasData && !payoutSnapshot.hasError;
          final rawPayouts = payoutSnapshot.data ?? const [];
          final payoutRows = verifiedPayouts
              ? _payouts(rawPayouts) : <OwnerPayoutStatus>[];
          final openPayout = payoutRows.where((item) => item.isOpen).firstOrNull;
          final requestStateKnown = verifiedPayouts &&
              payoutRows.length == rawPayouts.length &&
              !payoutRows.any((item) => item.state == OwnerPayoutState.unknown);

          final summaryReady = _summary?['success'] == true;
          final availableDigital = (_summary?['available_balance'] as num?)?.toDouble();
          final totalPitchCash = (_summary?['cash_revenue'] as num?)?.toDouble();
          return StreamBuilder<List<Map<String, dynamic>>>(
            key: ValueKey(('ledger', _loadedOwnerUid, _payoutRevision)),
            stream: _transactionsStream,
            builder: (context, ledgerSnapshot) {
              final entries = ledgerSnapshot.data ?? const [];
              return CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: summaryReady && availableDigital != null
                        ? OwnerDigitalBalanceCard(
                            digitalBalance: availableDigital,
                            isAr: isAr,
                            canRequestPayout: requestStateKnown && !_payoutDialogOpen,
                            onTrackPayout: openPayout == null
                                ? null : () => openPayout.showDetails(context, isAr),
                            payoutReadHint: requestStateKnown || _payoutDialogOpen
                                ? null
                                : (isAr
                                    ? 'مش قادرين نأكد حالة طلبات السحب دلوقتي.'
                                    : 'Withdrawal request status is not confirmed yet.'),
                            onRequestPayout: () => _showPayoutRequest(availableDigital, isAr),
                            completedBookingsCount: (_summary?['completed_bookings_count'] as num?)?.toInt(),
                            totalWithdrawn: (_summary?['total_withdrawn'] as num?)?.toDouble(),
                            upcomingOnlineRevenue: (_summary?['upcoming_online_revenue'] as num?)?.toDouble(),
                          )
                        : Padding(
                            padding: const EdgeInsets.all(VSPSpacing.md),
                            child: openPayout != null
                                ? OwnerPayoutStatusTile(item: openPayout, isAr: isAr)
                                : Text(isAr ? 'الرصيد مش متاح دلوقتي.' : 'Balance is not available right now.'),
                          ),
                  ),
                  if (summaryReady && totalPitchCash != null && totalPitchCash > 0)
                    SliverToBoxAdapter(
                      child: OwnerPitchCashCard(pitchCash: totalPitchCash, isAr: isAr),
                    ),
                  if (ledgerSnapshot.connectionState == ConnectionState.waiting)
                    const SliverToBoxAdapter(child: Center(child: CircularProgressIndicator()))
                  else if (ledgerSnapshot.hasError)
                    SliverToBoxAdapter(
                      child: Center(
                        child: TextButton(
                          onPressed: _refreshLedger,
                          child: Text(isAr ? 'تعذّر تحميل السجل. حاول تاني.' : 'Could not load the ledger. Try again.'),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(16, 4, 16, MediaQuery.paddingOf(context).bottom + 20),
                      sliver: SliverList.separated(
                        itemCount: entries.length,
                        separatorBuilder: (context, index) => const SizedBox(height: VSPSpacing.sm),
                        itemBuilder: (context, index) => OwnerLedgerTransactionItem(
                          transaction: entries[index], isAr: isAr,
                        ),
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
