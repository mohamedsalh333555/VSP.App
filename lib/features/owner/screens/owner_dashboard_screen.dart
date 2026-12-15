import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/ui/tokens/vsp_tokens.dart';
import '../../../core/ui/tokens/vsp_type_size.dart';
import '../../../core/ui/vsp_ui.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/stadium_provider.dart';
import '../../../core/providers/booking_provider.dart';
import '../../../data/models.dart';
import '../../../core/repositories/tournament_repository.dart';
import '../../../core/services/logger_service.dart';
import 'owner_bookings_screen.dart';
import 'owner_ledger_screen.dart';
import 'add_stadium_wizard.dart';

import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../models/dashboard_analytics.dart';
import '../../../models/dashboard_filter.dart';
export '../../../core/utils/owner_financial_calculator.dart';
import '../../../core/utils/owner_financial_calculator.dart';
import '../../../core/repositories/owner_repository.dart';
import '../widgets/ledger/owner_payout_dialog.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../widgets/dashboard/owner_pro_insights_view.dart';
import '../widgets/dashboard/owner_operational_finance_card.dart';
import '../widgets/dashboard/owner_today_pitch_schedule_card.dart';
import '../widgets/dashboard/owner_dashboard_header.dart';
import '../widgets/dashboard/owner_pro_segmented_tabs.dart';

/// لوحة تحكم المالك المتجاوبة مع باقات الاشتراك (Basic vs Pro)
class OwnerDashboardScreen extends StatefulWidget {
  final Function(int)? onNavigateTab;
  final bool isHomeVisible;
  const OwnerDashboardScreen({
    super.key,
    this.onNavigateTab,
    this.isHomeVisible = true,
  });

  @override
  State<OwnerDashboardScreen> createState() => _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends State<OwnerDashboardScreen>
    with SingleTickerProviderStateMixin {
  int _selectedDashboardTab = 0; // 0 = التشغيل اليومي, 1 = التحليلات (Insights)
  String _selectedStadiumFilter = 'all';
  String _selectedTimePeriod = 'today';
  StreamSubscription? _champSubscription;
  List<Championship> _ownerChampionships = [];
  final Map<String, DateTime> _approvalNoticeSeenUntil = {};

  String? _lastMetricsKey;
  OwnerFinancialMetrics? _cachedMetrics;

  OwnerFinancialMetrics _getOrCalculateMetrics(List<Booking> allBookings) {
    final key = _generateMetricsCacheKey(allBookings);
    if (_cachedMetrics != null && _lastMetricsKey == key) {
      return _cachedMetrics!;
    }
    _lastMetricsKey = key;
    _cachedMetrics = OwnerFinancialCalculator.calculate(
      allBookings: allBookings,
      ownerChampionships: _ownerChampionships,
      timePeriod: _selectedTimePeriod,
      stadiumFilter: _selectedStadiumFilter,
    );
    return _cachedMetrics!;
  }

  String _generateMetricsCacheKey(List<Booking> bookings) {
    final buffer = StringBuffer(
      '$_selectedTimePeriod:$_selectedStadiumFilter:',
    );
    for (final b in bookings.take(50)) {
      buffer.write(
        '${b.id}:'
        '${b.effectivePaymentState}:'
        '${b.totalPrice}:'
        '${b.depositPaid}|',
      );
    }
    return buffer.toString().hashCode.toString();
  }

  Map<String, dynamic>? _financialSummary;
  OwnerRepository get _ownerRepository =>
      context.read<OwnerRepository?>() ?? OwnerRepository();
  TournamentRepository get _tournamentRepository =>
      context.read<TournamentRepository?>() ?? TournamentRepository();

  Future<void> _fetchFinancialSummary(String uid) async {
    try {
      final summary = await _ownerRepository.getOwnerFinancialSummary(uid);
      if (mounted) {
        setState(() {
          _financialSummary = summary;
        });
      }
    } catch (e) {
      VSPLogger.w('Failed to load owner financial summary for dashboard: $e');
    }
  }

  Future<void> _fetchOwnerChampionships(String uid) async {
    try {
      final champs = await _tournamentRepository.getChampionships(
        isOwner: true,
        ownerId: uid,
      );
      if (mounted) {
        setState(() {
          _ownerChampionships = champs;
        });
        _claimApprovedChampionshipHomeNotices(champs);
      }
    } catch (e) {
      VSPLogger.w('Failed to refresh owner championships for dashboard: $e');
    }
  }

  Future<void> _claimApprovedChampionshipHomeNotices(
    List<Championship> champs,
  ) async {
    final repo = _tournamentRepository;
    final now = DateTime.now().toUtc();
    for (final championship in champs) {
      if (!championship.isApproved) continue;
      try {
        final response = await repo.claimOwnerChampionshipApprovalHomeNotice(
          championship.id,
        );
        if (response['success'] == true && response['seen_until'] != null) {
          final seenUntil = DateTime.tryParse(
            response['seen_until'].toString(),
          );
          if (seenUntil != null && seenUntil.isAfter(now) && mounted) {
            setState(() {
              _approvalNoticeSeenUntil[championship.id] = seenUntil;
            });
          }
        }
      } catch (e) {
        VSPLogger.w('Failed to claim championship approval Home notice: $e');
      }
    }
  }

  DashboardFilter _currentFilter = DashboardFilter.today();
  DashboardAnalytics? _dashboardAnalytics;
  DashboardAnalytics? _dailyAnalytics;
  DashboardAnalytics? _previousAnalytics;
  List<OwnerTrendPoint> _trend = const [];
  int _analyticsRequest = 0;
  int _dailyRequest = 0;

  Future<DashboardAnalytics> _readAnalytics(String uid, DashboardFilter filter) async {
    final client = context.read<SupabaseClient?>() ?? Supabase.instance.client;
    final response = await client.rpc(
      'get_owner_dashboard_analytics',
      params: {
        'p_owner_id': uid,
        'p_start_date': filter.startIsoUtc,
        'p_end_date': filter.endIsoUtc,
        'p_court_id': filter.courtId,
      },
    );
    return DashboardAnalytics.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<void> _loadDailyAnalytics(String uid) async {
    final request = ++_dailyRequest;
    try {
      final result = await _readAnalytics(uid, DashboardFilter.today());
      if (mounted && request == _dailyRequest) {
        setState(() => _dailyAnalytics = result);
      }
    } catch (e) {
      VSPLogger.w('Failed to load daily owner analytics: $e');
      if (mounted && request == _dailyRequest) {
        setState(() => _dailyAnalytics = null);
      }
    }
  }
  bool _isLoadingAnalytics = false;
  String? _analyticsError;

  Future<void> _loadDashboardAnalytics({
    String? ownerId,
    DashboardFilter? filter,
  }) async {
    final uid =
        ownerId ??
        Provider.of<AuthProvider>(context, listen: false).currentUser?.id;
    if (uid == null) return;
    final activeFilter = filter ?? _currentFilter;
    final request = ++_analyticsRequest;
    if (!mounted) return;
    setState(() {
      _isLoadingAnalytics = true;
      _analyticsError = null;
      _dashboardAnalytics = null;
      _previousAnalytics = null;
      _trend = const [];
    });
    try {
      final analytics = await _readAnalytics(uid, activeFilter);
      if (!mounted || request != _analyticsRequest) return;
      setState(() {
        _dashboardAnalytics = analytics;
        _currentFilter = activeFilter;
        _isLoadingAnalytics = false;
      });
      try {
        final previous = await _readAnalytics(uid, activeFilter.previousPeriod());
        if (mounted && request == _analyticsRequest) {
          setState(() => _previousAnalytics = previous);
        }
      } catch (e) {
        VSPLogger.w('Owner comparison unavailable: $e');
      }
      if (!mounted || request != _analyticsRequest) return;
      final slices = activeFilter.trendSlices();
      if (slices.isNotEmpty) {
        try {
          final points = await Future.wait(slices.map((slice) async {
            final data = await _readAnalytics(uid, slice);
            return OwnerTrendPoint(filter: slice, bookings: data.bookings.totalCount);
          }));
          if (mounted && request == _analyticsRequest) {
            setState(() => _trend = points);
          }
        } catch (e) {
          VSPLogger.w('Owner trend unavailable: $e');
        }
      }
    } catch (e) {
      VSPLogger.w('Failed to load dashboard analytics: $e');
      if (mounted && request == _analyticsRequest) {
        setState(() {
          _isLoadingAnalytics = false;
          _analyticsError = 'analytics_unavailable';
        });
      }
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final uid = auth.currentUser?.id;
      if (uid != null) {
        _fetchFinancialSummary(uid);
        _loadDashboardAnalytics(ownerId: uid);
        _loadDailyAnalytics(uid);
        _fetchOwnerChampionships(uid);
        Provider.of<BookingProvider>(
          context,
          listen: false,
        ).loadOwnerBookings(uid);
        Provider.of<StadiumProvider>(
          context,
          listen: false,
        ).listenToOwnerStadiums(uid);
        _champSubscription = _tournamentRepository
            .getChampionshipsStream(isOwner: true, ownerId: uid)
            .listen(
              (champs) {
                if (!mounted) return;
                setState(() {
                  _ownerChampionships = champs;
                });
              },
              onError: (e) {
                VSPLogger.w(
                  'Owner championships subscription notice (handled): $e',
                );
              },
            );
      }
    });
  }

  Future<void> onHomeBecameVisible() async {
    final uid = Provider.of<AuthProvider>(
      context,
      listen: false,
    ).currentUser?.id;
    if (uid == null) return;
    await Future.wait([_fetchOwnerChampionships(uid), _fetchFinancialSummary(uid), _loadDailyAnalytics(uid)]);
  }

  @override
  void didUpdateWidget(covariant OwnerDashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isHomeVisible && widget.isHomeVisible) {
      onHomeBecameVisible();
    }
  }

  @override
  void dispose() {
    _champSubscription?.cancel();
    super.dispose();
  }

  void _showProUpgradeSheet(BuildContext context) {
    // Subscription system removed — no-op
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    const bool isProOwner = true;

    final bookingProvider = Provider.of<BookingProvider>(context);
    final stadiumProvider = Provider.of<StadiumProvider>(context);
    final allBookings = bookingProvider.userBookings;
    final stadiums = stadiumProvider.stadiums;

    final metrics = _getOrCalculateMetrics(allBookings);

    final double availableBalance = (_financialSummary?['success'] == true)
        ? ((_financialSummary?['available_balance'] as num?)?.toDouble() ?? 0.0)
        : 0.0;

    return VSPScaffold(
      backgroundColor: VSPColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: VSPColors.accent,
          backgroundColor: VSPColors.surface,
          onRefresh: () async {
            final uid = auth.currentUser?.id;
            if (uid == null) return;
            if (context.mounted) {
              Provider.of<StadiumProvider>(
                context,
                listen: false,
              ).listenToOwnerStadiums(uid);
            }
            await Future.wait([
              _fetchFinancialSummary(uid),
              _loadDailyAnalytics(uid),
              _loadDashboardAnalytics(ownerId: uid, filter: _currentFilter),
              _fetchOwnerChampionships(uid),
              if (context.mounted)
                Provider.of<BookingProvider>(
                  context,
                  listen: false,
                ).loadOwnerBookings(uid, forceRefresh: true),
              auth.refreshProfile(),
            ]);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_selectedDashboardTab == 1 && _isLoadingAnalytics) ...[
                  const LinearProgressIndicator(
                    minHeight: 2,
                    backgroundColor: Colors.transparent,
                    valueColor: AlwaysStoppedAnimation<Color>(VSPColors.accent),
                  ),
                  const SizedBox(height: VSPSpacing.sm),
                ],
                if (_selectedDashboardTab == 1 && _analyticsError != null) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: VSPColors.error.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(VSPRadius.sm),
                      border: Border.all(
                        color: VSPColors.error.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.info_outline,
                          size: 14,
                          color: VSPColors.error,
                        ),
                        const SizedBox(width: VSPSpacing.sm),
                        Expanded(
                          child: Text(
                            isArabic ? 'تعذر تحميل التحليلات' : 'Unable to load analytics',
                            style: const TextStyle(
                              color: VSPColors.error,
                              fontSize: VspTypeSize.label,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Header الأساسي للمالك: الصورة + الاسم + الإشعارات + VSP Copilot.
                OwnerDashboardHeader(
                  auth: auth,
                  isProOwner: isProOwner,
                  isArabic: isArabic,
                  onUpgrade: () => _showProUpgradeSheet(context),
                ),
                const SizedBox(height: VspSpace.inset),

                OwnerProSegmentedTabs(
                  selectedIndex: _selectedDashboardTab,
                  isArabic: isArabic,
                  onTabSelected: (index) =>
                      setState(() => _selectedDashboardTab = index),
                ),
                const SizedBox(height: VSPSpacing.md),

                // ── TAB 0: التشغيل اليومي الموحد (مفتوح للباقتين لإدارة الملاعب) ──
                if (_selectedDashboardTab == 0) ...[
                  OwnerOperationalFinanceCard(
                    collectedCash: _dailyAnalytics?.revenue.cashCollected ?? 0,
                    collectedOnline:
                        _dailyAnalytics?.revenue.onlineCollected ?? 0,
                    cashDue: _dailyAnalytics?.revenue.cashUncollected ?? 0,
                    onlinePending: _dailyAnalytics?.revenue.onlinePending ?? 0,
                    onlineHeld: _dailyAnalytics?.revenue.onlineUnavailable ?? 0,
                    availableBalance: availableBalance,
                    balanceKnown: _financialSummary?['success'] == true,
                    dailyKnown: _dailyAnalytics != null,
                    upcomingValue:
                        _dailyAnalytics?.revenue.upcomingConfirmedValue ?? 0,
                    isProOwner: isProOwner,
                    onUpgrade: () => _showProUpgradeSheet(context),
                    onOpenLedger: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const OwnerLedgerScreen(),
                        ),
                      );
                    },
                    onRequestPayout: () {
                      OwnerPayoutDialog.show(
                        context,
                        availableBalance,
                        isArabic,
                      );
                    },
                    onOpenPayoutHistory: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              const OwnerLedgerScreen(payoutOnly: true),
                        ),
                      );
                    },
                    isArabic: isArabic,
                  ),
                  const SizedBox(height: VSPSpacing.lg),
                  if (_dailyAnalytics != null)
                    OwnerDailySummary(analytics: _dailyAnalytics!, isArabic: isArabic),
                  const SizedBox(height: VSPSpacing.lg),
                  // ب. كارت جدول مواعيد اليوم بالنقط الملونة أو دعوة لإضافة الملعب الأول
                  if (stadiums.isEmpty)
                    _buildNoStadiumsPrompt(context, isArabic)
                  else
                    OwnerTodayPitchScheduleCard(
                      allBookings: allBookings,
                      stadiums: stadiums,
                      selectedStadiumFilter: 'all',
                      isArabic: isArabic,
                      onNavigateToBookings: () {
                        if (widget.onNavigateTab != null) {
                          widget.onNavigateTab!(3);
                        } else {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const OwnerBookingsScreen(),
                            ),
                          );
                        }
                      },
                    ),

                  // ج. تنبيه البطولة: انتظار الاعتماد ثم إشعار اعتماد لمدة 24 ساعة من أول زيارة Home.
                  Builder(
                    builder: (context) {
                      final nowUtc = DateTime.now().toUtc();
                      final pending =
                          _ownerChampionships
                              .where(
                                (c) =>
                                    !c.isApproved &&
                                    c.creationFeePaid &&
                                    c.status.toLowerCase() != 'cancelled' &&
                                    c.status.toLowerCase() != 'completed',
                              )
                              .toList()
                            ..sort(
                              (a, b) => b.startDate.compareTo(a.startDate),
                            );

                      final approvedVisible =
                          _ownerChampionships.where((c) {
                            final until = _approvalNoticeSeenUntil[c.id];
                            return c.isApproved &&
                                c.status.toLowerCase() != 'cancelled' &&
                                c.status.toLowerCase() != 'completed' &&
                                until != null &&
                                until.isAfter(nowUtc);
                          }).toList()..sort(
                            (a, b) => b.startDate.compareTo(a.startDate),
                          );

                      final Championship? championship = pending.isNotEmpty
                          ? pending.first
                          : (approvedVisible.isNotEmpty
                                ? approvedVisible.first
                                : null);
                      if (championship == null) return const SizedBox.shrink();

                      final isPending = !championship.isApproved;
                      final title = isPending
                          ? (isArabic
                                ? 'في انتظار اعتماد البطولة'
                                : 'Tournament awaiting approval')
                          : (isArabic
                                ? 'تم اعتماد البطولة'
                                : 'Tournament approved');
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(VSPSpacing.lg),
                        decoration: BoxDecoration(
                          color: VSPColors.surface,
                          borderRadius: BorderRadius.circular(VSPRadius.card),
                          border: Border.all(
                            color: VSPColors.divider,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  isPending
                                      ? Icons.hourglass_top_rounded
                                      : Icons.verified_rounded,
                                  color: isPending
                                      ? VSPColors.textSecondary
                                      : VSPColors.info,
                                  size: 20,
                                ),
                                const SizedBox(width: VSPSpacing.sm),
                                Expanded(
                                  child: Text(
                                    title,
                                    style: const TextStyle(
                                      color: VSPColors.textPrimary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: VspTypeSize.subtitle,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: VSPSpacing.md),
                            Text(
                              championship.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: VSPColors.textPrimary,
                                fontWeight: FontWeight.w800,
                                fontSize: VspTypeSize.body,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: VSPSpacing.lg),

                  const SizedBox(height: VspSpace.inset),

                  SizedBox(
                    height: VSPScrollPadding.bottom(
                      context,
                      hasFloatingNavBar: true,
                    ),
                  ),
                ]
                // ── TAB 1: التحليلات والقرارات (Insights) ──
                else ...[
                  OwnerProInsightsView(
                    allBookings: allBookings,
                    metrics: metrics,
                    stadiums: stadiums,
                    selectedTimePeriod: _selectedTimePeriod,
                    selectedStadiumFilter: _selectedStadiumFilter,
                    analytics: _dashboardAnalytics,
                    previousAnalytics: _previousAnalytics,
                    trend: _trend,
                    isLoading: _isLoadingAnalytics,
                    dashboardFilter: _currentFilter,
                    onCustomRangeSelected: (start, end) {
                      final filter = DashboardFilter.custom(start, end)
                          .copyWith(
                            courtId: _selectedStadiumFilter != 'all'
                                ? _selectedStadiumFilter
                                : null,
                          );
                      setState(() {
                        _selectedTimePeriod = 'custom';
                        _currentFilter = filter;
                        _cachedMetrics = null;
                      });
                      _loadDashboardAnalytics(filter: filter);
                    },
                    onTimePeriodChanged: (period) {
                      DashboardFilter filter;
                      if (period == 'yesterday') {
                        filter = DashboardFilter.yesterday();
                      } else if (period == 'week' || period == 'thisWeek') {
                        filter = DashboardFilter.thisWeek();
                      } else if (period == 'month' || period == 'thisMonth') {
                        filter = DashboardFilter.thisMonth();
                      } else if (period == 'year' || period == 'thisYear') {
                        filter = DashboardFilter.thisYear();
                      } else {
                        filter = DashboardFilter.today();
                      }
                      filter = filter.copyWith(
                        courtId: _selectedStadiumFilter != 'all'
                            ? _selectedStadiumFilter
                            : null,
                      );
                      setState(() {
                        _selectedTimePeriod = period;
                        _currentFilter = filter;
                        _cachedMetrics = null;
                      });
                      _loadDashboardAnalytics(filter: filter);
                    },
                    onStadiumFilterChanged: (id) {
                      setState(() {
                        _selectedStadiumFilter = id;
                        _cachedMetrics = null;
                        _currentFilter = _currentFilter.copyWith(
                          courtId: id != 'all' ? id : null,
                        );
                      });
                      _loadDashboardAnalytics(filter: _currentFilter);
                    },
                    onNavigateTab: widget.onNavigateTab,
                    isArabic: isArabic,
                  ),
                  SizedBox(
                    height: VSPScrollPadding.bottom(
                      context,
                      hasFloatingNavBar: true,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNoStadiumsPrompt(BuildContext context, bool isArabic) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(VSPSpacing.xl),
      decoration: BoxDecoration(
        color: VSPColors.surface,
        borderRadius: BorderRadius.circular(VSPRadius.card),
        border: Border.all(color: VSPColors.accent.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(VSPSpacing.md),
            decoration: BoxDecoration(
              color: VSPColors.accent.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Iconsax.building_3_copy,
              size: 32,
              color: VSPColors.accent,
            ),
          ),
          const SizedBox(height: VSPSpacing.md),
          Text(
            isArabic ? 'ابدأ بتسجيل ملعبك الأول' : 'Add Your First Stadium',
            style: const TextStyle(
              color: VSPColors.textPrimary,
              fontSize: VspTypeSize.title,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: VSPSpacing.lg),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                HapticFeedback.lightImpact();
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddStadiumWizard()),
                );
              },
              icon: const Icon(Icons.add, size: 18),
              label: Text(
                isArabic ? 'إضافة ملعب' : 'Add stadium',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: VspTypeSize.body,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: VSPColors.accent,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(VSPRadius.input),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
