import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show HapticFeedback;

import '../../auth/domain/auth_user.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../calendar/data/personal_account.dart';
import '../calendar/data/personal_bank.dart';
import '../calendar/data/personal_transaction.dart';
import '../calendar/presentation/pages/personal_account_detail_page.dart';
import '../calendar/presentation/providers/personal_calendar_provider.dart';
import '../calendar/presentation/widgets/personal_account_dialog.dart';
import '../calendar/presentation/widgets/personal_transaction_calendar.dart';
import '../calendar/presentation/widgets/personal_transaction_dialog.dart';
import 'data/personal_dashboard_summary.dart';
import 'presentation/providers/personal_dashboard_provider.dart';
import 'presentation/widgets/expense_category_chart.dart';
import 'presentation/widgets/personal_balance_chart.dart';

class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key, required this.user});

  final AuthUser user;

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  static const int _widgetCount = 3;
  static const double _widgetCarouselHeight = 520;

  int _currentWidgetIndex = 0;

  double? _longPressStartX;
  bool _isCarouselMode = false;

  PersonalBalanceChartMode _chartMode = PersonalBalanceChartMode.comparison;

  String _categoryPeriod = 'all';

  String get _categoryPeriodLabel {
    return switch (_categoryPeriod) {
      'today' => '今日',
      'week' => '今週',
      'month' => '今月',
      'year' => '今年',
      _ => '全期間',
    };
  }

  // ============================================================
  // 長押し開始
  // ============================================================

  void _handleLongPressStart(LongPressStartDetails details) {
    _longPressStartX = details.globalPosition.dx;

    unawaited(HapticFeedback.mediumImpact());

    if (!_isCarouselMode) {
      setState(() {
        _isCarouselMode = true;
      });
    }
  }

  // ============================================================
  // 長押し中の横移動
  // ============================================================

  void _handleLongPressMoveUpdate(LongPressMoveUpdateDetails details) {
    if (!_isCarouselMode || _longPressStartX == null) {
      return;
    }

    final currentX = details.globalPosition.dx;
    final distance = currentX - _longPressStartX!;

    if (distance.abs() < 75) {
      return;
    }

    final direction = distance < 0 ? 1 : -1;
    final nextIndex = (_currentWidgetIndex + direction)
        .clamp(0, _widgetCount - 1)
        .toInt();

    _longPressStartX = currentX;

    if (nextIndex == _currentWidgetIndex) {
      return;
    }

    setState(() {
      _currentWidgetIndex = nextIndex;
    });
  }

  // ============================================================
  // 長押し終了
  // ============================================================

  void _handleLongPressEnd(LongPressEndDetails details) {
    _leaveCarouselMode();
  }

  void _handleLongPressCancel() {
    _leaveCarouselMode();
  }

  void _leaveCarouselMode() {
    _longPressStartX = null;

    if (!_isCarouselMode || !mounted) {
      return;
    }

    setState(() {
      _isCarouselMode = false;
    });
  }

  // ============================================================
  // 固定エリア：個人の家計状況
  // ============================================================

  Widget _buildFixedSummary(PersonalDashboardSummary summary) {
    return _PersonalSummaryPanel(
      currentMonth: summary.currentMonth,
      currentYear: summary.currentYear,
    );
  }

  // ============================================================
  // 固定エリア：カレンダー
  // ============================================================

  Widget _buildFixedCalendar(
    AsyncValue<List<PersonalTransaction>> transactionsAsync,
  ) {
    return transactionsAsync.when(
      data: (transactions) {
        return PersonalTransactionCalendar(
          transactions: transactions,
          compact: true,
          onDateSelected: (date) {
            _openTransactionDialog(selectedDate: date);
          },
          onTransactionTap: (transaction) {
            _openTransactionDialog(
              selectedDate: transaction.date,
              transaction: transaction,
            );
          },
        );
      },
      loading: () {
        return const _DashboardCard(
          title: 'マイ家計簿',
          subtitle: '取引データを読み込んでいます。',
          child: SizedBox(
            height: 180,
            child: Center(child: CircularProgressIndicator()),
          ),
        );
      },
      error: (error, stackTrace) {
        return _DashboardCard(
          title: 'マイ家計簿',
          subtitle: '取引データを取得できませんでした。',
          child: Column(
            children: [
              const Icon(
                Icons.error_outline,
                size: 36,
                color: Color(0xFFE56557),
              ),
              const SizedBox(height: 8),
              const Text('カレンダーを読み込めませんでした。', textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(
                error.toString(),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: Color(0xFF8A94A6)),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () {
                  ref.invalidate(personalTransactionsProvider);
                },
                icon: const Icon(Icons.refresh),
                label: const Text('再読み込み'),
              ),
            ],
          ),
        );
      },
    );
  }

  // ============================================================
  // ウィジェット詳細モーダル
  // ============================================================

  String _widgetDetailTitle(int index) {
    return switch (index) {
      0 => '収支推移の詳細',
      1 => '支出カテゴリの詳細',
      2 => '口座情報の詳細',
      _ => 'ウィジェット詳細',
    };
  }

  String _widgetDetailSubtitle(int index) {
    return switch (index) {
      0 => '毎月の収入・支出・収支を確認できます',
      1 => '支出の内訳とカテゴリごとの割合を確認できます',
      2 => '登録口座とそれぞれの残高を確認できます',
      _ => '家計の情報を確認できます',
    };
  }

  IconData _widgetDetailIcon(int index) {
    return switch (index) {
      0 => Icons.trending_up_rounded,
      1 => Icons.pie_chart_outline_rounded,
      2 => Icons.account_balance_outlined,
      _ => Icons.dashboard_outlined,
    };
  }

  Future<void> _openWidgetDetail(int index) async {
    if (!mounted || _isCarouselMode) return;

    unawaited(HapticFeedback.selectionClick());

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x990F172A),
      builder: (sheetContext) {
        final sheetHeight = MediaQuery.of(sheetContext).size.height * 0.90;

        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              height: sheetHeight,
              decoration: const BoxDecoration(
                color: Color(0xFFF5F7FB),
                borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD5DBE5),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 14, 12, 14),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE7F4F8),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            _widgetDetailIcon(index),
                            color: const Color(0xFF20A8CA),
                            size: 23,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _widgetDetailTitle(index),
                                style: const TextStyle(
                                  color: Color(0xFF1F2937),
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _widgetDetailSubtitle(index),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFF8993A3),
                                  fontSize: 11,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton.filledTonal(
                          tooltip: '閉じる',
                          onPressed: () {
                            Navigator.of(sheetContext).pop();
                          },
                          style: IconButton.styleFrom(
                            backgroundColor: const Color(0xFFE9EEF4),
                            foregroundColor: const Color(0xFF526071),
                          ),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: Color(0xFFE6EAF0)),
                  Expanded(
                    child: Consumer(
                      builder: (context, modalRef, child) {
                        return SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                          child: _buildWidgetDetailContent(
                            index: index,
                            modalRef: modalRef,
                            modalSetState: setModalState,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildWidgetDetailContent({
    required int index,
    required WidgetRef modalRef,
    required StateSetter modalSetState,
  }) {
    switch (index) {
      case 0:
        final summaryAsync = modalRef.watch(personalDashboardSummaryProvider);

        return summaryAsync.when(
          data: (summary) =>
              _buildBalanceDetailContent(summary, modalSetState: modalSetState),
          loading: _buildDetailLoading,
          error: (error, stackTrace) => _buildDetailError(
            '収支データを読み込めませんでした。',
            error,
            onRetry: () {
              modalRef.invalidate(personalDashboardSummaryProvider);
            },
          ),
        );

      case 1:
        final categorySummaryAsync = _categoryPeriod == 'all'
            ? modalRef.watch(personalDashboardSummaryProvider)
            : modalRef.watch(
                personalDashboardSummaryByPeriodProvider(_categoryPeriod),
              );

        return categorySummaryAsync.when(
          data: (summary) => _buildCategoryDetailContent(
            summary,
            modalSetState: modalSetState,
          ),
          loading: _buildDetailLoading,
          error: (error, stackTrace) => _buildDetailError(
            'カテゴリ別の支出を読み込めませんでした。',
            error,
            onRetry: () {
              if (_categoryPeriod == 'all') {
                modalRef.invalidate(personalDashboardSummaryProvider);
              } else {
                modalRef.invalidate(
                  personalDashboardSummaryByPeriodProvider(_categoryPeriod),
                );
              }
            },
          ),
        );

      case 2:
        final accountsAsync = modalRef.watch(personalAccountsProvider);

        return accountsAsync.when(
          data: _buildAccountsDetailContent,
          loading: _buildDetailLoading,
          error: (error, stackTrace) => _buildDetailError(
            '口座情報を読み込めませんでした。',
            error,
            onRetry: () {
              modalRef.invalidate(personalAccountsProvider);
            },
          ),
        );

      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildDetailLoading() {
    return const SizedBox(
      height: 300,
      child: Center(child: CircularProgressIndicator()),
    );
  }

  Widget _buildDetailError(
    String message,
    Object error, {
    required VoidCallback onRetry,
  }) {
    return _DetailPanel(
      child: Column(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Color(0xFFE56557),
            size: 38,
          ),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF374151),
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            error.toString(),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF8993A3), fontSize: 10),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('再読み込み'),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // 詳細：収支推移
  // ============================================================

  Widget _buildBalanceDetailContent(
    PersonalDashboardSummary summary, {
    required StateSetter modalSetState,
  }) {
    final month = summary.currentMonth;
    final year = summary.currentYear;

    final monthBalanceColor = month.balance >= 0
        ? const Color(0xFF169B68)
        : const Color(0xFFE56557);

    final yearBalanceColor = year.balance >= 0
        ? const Color(0xFF169B68)
        : const Color(0xFFE56557);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DetailHeroCard(
          eyebrow: '今月の収支',
          value: _formatYen(month.balance),
          description: month.balance >= 0 ? '収入が支出を上回っています' : '支出が収入を上回っています',
          icon: Icons.account_balance_wallet_outlined,
          accent: monthBalanceColor,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _DetailMetricCard(
                label: '今月の収入',
                value: _formatYen(month.income),
                icon: Icons.south_west_rounded,
                accent: const Color(0xFF169B68),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _DetailMetricCard(
                label: '今月の支出',
                value: _formatYen(month.expense),
                icon: Icons.north_east_rounded,
                accent: const Color(0xFFE56557),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        const _DetailSectionHeading(
          title: '今年の家計',
          subtitle: '今年の収入・支出・収支を確認できます',
        ),
        const SizedBox(height: 10),
        _DetailHeroCard(
          eyebrow: '今年の収支',
          value: _formatYen(year.balance),
          description: year.balance >= 0
              ? '今年は収入が支出を上回っています'
              : '今年は支出が収入を上回っています',
          icon: Icons.calendar_month_outlined,
          accent: yearBalanceColor,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _DetailMetricCard(
                label: '今年の収入',
                value: _formatYen(year.income),
                icon: Icons.south_west_rounded,
                accent: const Color(0xFF169B68),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _DetailMetricCard(
                label: '今年の支出',
                value: _formatYen(year.expense),
                icon: Icons.north_east_rounded,
                accent: const Color(0xFFE56557),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        const _DetailSectionHeading(
          title: '月別の収支推移',
          subtitle: '表示方法を切り替えて変化を確認できます',
        ),
        const SizedBox(height: 10),
        _DetailPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'グラフ表示',
                      style: TextStyle(
                        color: Color(0xFF526071),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  _DetailToggleChip(
                    label: '比較',
                    selected: _chartMode == PersonalBalanceChartMode.comparison,
                    onTap: () {
                      _changeChartMode(
                        PersonalBalanceChartMode.comparison,
                        modalSetState: modalSetState,
                      );
                    },
                  ),
                  const SizedBox(width: 6),
                  _DetailToggleChip(
                    label: '推移',
                    selected: _chartMode == PersonalBalanceChartMode.trend,
                    onTap: () {
                      _changeChartMode(
                        PersonalBalanceChartMode.trend,
                        modalSetState: modalSetState,
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 14),
              PersonalBalanceChart(data: summary.monthly, mode: _chartMode),
            ],
          ),
        ),
      ],
    );
  }

  // ============================================================
  // 詳細：支出カテゴリ
  // ============================================================

  Widget _buildCategoryDetailContent(
    PersonalDashboardSummary summary, {
    required StateSetter modalSetState,
  }) {
    final categories = _buildAllExpenseCategories(summary.categoryExpense);

    final activeCategories = categories
        .where((item) => item.amount > 0)
        .toList();

    final totalExpense = activeCategories.fold<int>(
      0,
      (sum, item) => sum + item.amount,
    );

    final topCategory = activeCategories.isEmpty
        ? null
        : activeCategories.reduce(
            (current, next) => current.amount >= next.amount ? current : next,
          );

    final topPercentage = topCategory == null || totalExpense <= 0
        ? 0
        : (topCategory.amount / totalExpense * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DetailHeroCard(
          eyebrow: '$_categoryPeriodLabelの総支出',
          value: _formatYen(totalExpense),
          description: totalExpense <= 0
              ? 'この期間の支出データはありません'
              : '${categories.length}カテゴリーすべてを表示しています',
          icon: Icons.pie_chart_outline_rounded,
          accent: const Color(0xFF3B82F6),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _DetailMetricCard(
                label: '支出が最も多い項目',
                value: topCategory?.category ?? 'データなし',
                caption: topCategory == null
                    ? '支出データがありません'
                    : '${_formatYen(topCategory.amount)} ・ $topPercentage%',
                icon: Icons.emoji_events_outlined,
                accent: const Color(0xFFF59E0B),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _DetailMetricCard(
                label: '表示カテゴリー',
                value: '${categories.length}件',
                caption: '支出が0円の項目も含む',
                icon: Icons.category_outlined,
                accent: const Color(0xFF8B5CF6),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        const _DetailSectionHeading(
          title: '集計期間',
          subtitle: '確認したい期間を選択してください',
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _DetailPeriodChip(
              label: '全期間',
              selected: _categoryPeriod == 'all',
              onTap: () {
                _changeCategoryPeriod('all', modalSetState: modalSetState);
              },
            ),
            _DetailPeriodChip(
              label: '今年',
              selected: _categoryPeriod == 'year',
              onTap: () {
                _changeCategoryPeriod('year', modalSetState: modalSetState);
              },
            ),
            _DetailPeriodChip(
              label: '今月',
              selected: _categoryPeriod == 'month',
              onTap: () {
                _changeCategoryPeriod('month', modalSetState: modalSetState);
              },
            ),
            _DetailPeriodChip(
              label: '今週',
              selected: _categoryPeriod == 'week',
              onTap: () {
                _changeCategoryPeriod('week', modalSetState: modalSetState);
              },
            ),
            _DetailPeriodChip(
              label: '今日',
              selected: _categoryPeriod == 'today',
              onTap: () {
                _changeCategoryPeriod('today', modalSetState: modalSetState);
              },
            ),
          ],
        ),
        const SizedBox(height: 22),
        const _DetailSectionHeading(
          title: 'カテゴリー別の内訳',
          subtitle: '支出がないカテゴリーも含めてすべて表示します',
        ),
        const SizedBox(height: 10),
        _DetailPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _DetailCategoryDonut(
                categories: categories,
                totalExpense: totalExpense,
              ),
              const SizedBox(height: 8),
              const Divider(color: Color(0xFFEDF0F5), height: 24),
              _AllCategoryBreakdown(
                categories: categories,
                totalExpense: totalExpense,
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ============================================================
  // 詳細：登録口座
  // ============================================================

  Widget _buildAccountsDetailContent(List<PersonalAccount> accounts) {
    final totalBalance = accounts.fold<double>(
      0,
      (sum, account) => sum + account.balance,
    );

    final totalTransactions = accounts.fold<int>(
      0,
      (sum, account) => sum + account.transactionCount,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DetailHeroCard(
          eyebrow: '登録口座の合計残高',
          value: _formatYen(totalBalance.round()),
          description: accounts.isEmpty
              ? '口座はまだ登録されていません'
              : '${accounts.length}口座の残高を合算しています',
          icon: Icons.account_balance_wallet_outlined,
          accent: const Color(0xFF20A8CA),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _DetailMetricCard(
                label: '登録口座',
                value: '${accounts.length}口座',
                icon: Icons.account_balance_outlined,
                accent: const Color(0xFF20A8CA),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _DetailMetricCard(
                label: '取引件数',
                value: '$totalTransactions件',
                icon: Icons.receipt_long_outlined,
                accent: const Color(0xFF8B5CF6),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        const _DetailSectionHeading(
          title: '登録口座一覧',
          subtitle: '口座を選択すると残高や取引履歴を確認できます',
        ),
        const SizedBox(height: 10),
        if (accounts.isEmpty)
          const _DetailPanel(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Column(
                children: [
                  Icon(
                    Icons.account_balance_outlined,
                    size: 42,
                    color: Color(0xFFB8C1CF),
                  ),
                  SizedBox(height: 10),
                  Text(
                    '登録されている口座はありません。',
                    style: TextStyle(color: Color(0xFF8993A3), fontSize: 12),
                  ),
                ],
              ),
            ),
          )
        else
          for (var i = 0; i < accounts.length; i++) ...[
            _PersonalAccountTile(
              account: accounts[i],
              onTap: () => _openAccountDetail(accounts[i].id),
            ),
            if (i != accounts.length - 1) const SizedBox(height: 10),
          ],
      ],
    );
  }

  // ============================================================
  // グラフ表示モード変更
  // ============================================================

  void _changeChartMode(
    PersonalBalanceChartMode mode, {
    StateSetter? modalSetState,
  }) {
    if (_chartMode == mode) return;

    setState(() {
      _chartMode = mode;
    });

    modalSetState?.call(() {});
  }

  // ============================================================
  // ウィジェット切り替えエリア
  // ============================================================

  Widget _buildWidgetCarousel({
    required PersonalDashboardSummary summary,
    required AsyncValue<PersonalDashboardSummary> categorySummaryAsync,
    required AsyncValue<List<PersonalAccount>> accountsAsync,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              const Text(
                'ウィジェット',
                style: TextStyle(
                  color: Color(0xFF1F2937),
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Row(
                  key: ValueKey(_isCarouselMode),
                  children: [
                    Icon(
                      _isCarouselMode
                          ? Icons.swap_horiz
                          : Icons.touch_app_outlined,
                      color: const Color(0xFF8A94A6),
                      size: 15,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      _isCarouselMode ? '左右にスワイプ' : '長押しで切り替え',
                      style: TextStyle(
                        color: Colors.blueGrey.shade400,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: _widgetCarouselHeight,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onLongPressStart: _handleLongPressStart,
            onLongPressMoveUpdate: _handleLongPressMoveUpdate,
            onLongPressEnd: _handleLongPressEnd,
            onLongPressCancel: _handleLongPressCancel,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final viewportWidth = constraints.maxWidth;

                final cardWidth =
                    viewportWidth * (_isCarouselMode ? 0.82 : 1.0);

                final selectedCardHeight =
                    _widgetCarouselHeight * (_isCarouselMode ? 0.90 : 1.0);

                final centerLeft = (viewportWidth - cardWidth) / 2;

                return ClipRect(
                  child: Stack(
                    clipBehavior: Clip.hardEdge,
                    children: List.generate(_widgetCount, (index) {
                      final relativeIndex = index - _currentWidgetIndex;

                      final isCurrent = relativeIndex == 0;
                      final isAdjacent = relativeIndex.abs() == 1;

                      final isVisible =
                          isCurrent || (_isCarouselMode && isAdjacent);

                      final cardHeight = isCurrent
                          ? selectedCardHeight
                          : selectedCardHeight * 0.96;

                      final cardTop = (_widgetCarouselHeight - cardHeight) / 2;

                      final cardLeft = centerLeft + relativeIndex * cardWidth;

                      final opacity = isCurrent
                          ? 1.0
                          : (isVisible ? 0.38 : 0.0);

                      return AnimatedPositioned(
                        key: ValueKey('dashboard-widget-$index'),
                        duration: const Duration(milliseconds: 320),
                        curve: Curves.easeOutCubic,
                        left: cardLeft,
                        top: cardTop,
                        width: cardWidth,
                        height: cardHeight,
                        child: AnimatedScale(
                          scale: _isCarouselMode
                              ? (isCurrent ? 0.96 : 0.92)
                              : 1.0,
                          duration: const Duration(milliseconds: 520),
                          curve: Curves.elasticOut,
                          alignment: Alignment.center,
                          child: AnimatedOpacity(
                            duration: const Duration(milliseconds: 240),
                            curve: Curves.easeOut,
                            opacity: opacity,
                            child: IgnorePointer(
                              ignoring: !isCurrent,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 7,
                                ),
                                child: _buildWidgetPage(
                                  index: index,
                                  summary: summary,
                                  categorySummaryAsync: categorySummaryAsync,
                                  accountsAsync: accountsAsync,
                                  onSwipeUp: () {
                                    _openWidgetDetail(index);
                                  },
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // ウィジェットごとの表示
  // ============================================================

  Widget _buildWidgetPage({
    required int index,
    required PersonalDashboardSummary summary,
    required AsyncValue<PersonalDashboardSummary> categorySummaryAsync,
    required AsyncValue<List<PersonalAccount>> accountsAsync,
    required VoidCallback? onSwipeUp,
  }) {
    switch (index) {
      case 0:
        return _buildBalanceWidget(summary, onSwipeUp: onSwipeUp);

      case 1:
        return _buildCategoryWidget(categorySummaryAsync, onSwipeUp: onSwipeUp);

      case 2:
        return _buildAccountsWidget(accountsAsync, onSwipeUp: onSwipeUp);

      default:
        return const SizedBox.shrink();
    }
  }

  // ============================================================
  // ウィジェット1：収支推移
  // ============================================================

  Widget _buildBalanceWidget(
    PersonalDashboardSummary summary, {
    VoidCallback? onSwipeUp,
    StateSetter? modalSetState,
  }) {
    return _DashboardCard(
      title: '自分の収支推移',
      subtitle: '月ごとの収入・支出・収支',
      scrollableContent: true,
      onSwipeUp: onSwipeUp,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F3F6),
                border: Border.all(color: const Color(0xFFE2E6ED)),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _ChartModeButton(
                    label: '比較',
                    selected: _chartMode == PersonalBalanceChartMode.comparison,
                    onTap: () {
                      _changeChartMode(
                        PersonalBalanceChartMode.comparison,
                        modalSetState: modalSetState,
                      );
                    },
                  ),
                  _ChartModeButton(
                    label: '推移',
                    selected: _chartMode == PersonalBalanceChartMode.trend,
                    onTap: () {
                      _changeChartMode(
                        PersonalBalanceChartMode.trend,
                        modalSetState: modalSetState,
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          PersonalBalanceChart(data: summary.monthly, mode: _chartMode),
        ],
      ),
    );
  }

  // ============================================================
  // ウィジェット2：カテゴリ別支出
  // ============================================================

  Widget _buildCategoryWidget(
    AsyncValue<PersonalDashboardSummary> categorySummaryAsync, {
    VoidCallback? onSwipeUp,
    StateSetter? modalSetState,
  }) {
    return _DashboardCard(
      title: '自分の支出カテゴリ',
      subtitle: '$_categoryPeriodLabelのカテゴリ別支出',
      scrollableContent: true,
      onSwipeUp: onSwipeUp,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _ChartModeButton(
                  label: '全期間',
                  selected: _categoryPeriod == 'all',
                  onTap: () {
                    _changeCategoryPeriod('all', modalSetState: modalSetState);
                  },
                ),
                const SizedBox(width: 3),
                _ChartModeButton(
                  label: '今年',
                  selected: _categoryPeriod == 'year',
                  onTap: () {
                    _changeCategoryPeriod('year', modalSetState: modalSetState);
                  },
                ),
                const SizedBox(width: 3),
                _ChartModeButton(
                  label: '今月',
                  selected: _categoryPeriod == 'month',
                  onTap: () {
                    _changeCategoryPeriod(
                      'month',
                      modalSetState: modalSetState,
                    );
                  },
                ),
                const SizedBox(width: 3),
                _ChartModeButton(
                  label: '今週',
                  selected: _categoryPeriod == 'week',
                  onTap: () {
                    _changeCategoryPeriod('week', modalSetState: modalSetState);
                  },
                ),
                const SizedBox(width: 3),
                _ChartModeButton(
                  label: '今日',
                  selected: _categoryPeriod == 'today',
                  onTap: () {
                    _changeCategoryPeriod(
                      'today',
                      modalSetState: modalSetState,
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          categorySummaryAsync.when(
            data: (categorySummary) {
              return ExpenseCategoryChart(
                data: categorySummary.categoryExpense,
              );
            },
            loading: () {
              return const SizedBox(
                height: 180,
                child: Center(child: CircularProgressIndicator()),
              );
            },
            error: (error, stackTrace) {
              return Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Icon(Icons.error_outline, size: 36),
                    const SizedBox(height: 8),
                    const Text(
                      'カテゴリ別支出を取得できませんでした。',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(error.toString(), textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () {
                        if (_categoryPeriod == 'all') {
                          ref.invalidate(personalDashboardSummaryProvider);
                        } else {
                          ref.invalidate(
                            personalDashboardSummaryByPeriodProvider(
                              _categoryPeriod,
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('再読み込み'),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ============================================================
  // ウィジェット3：登録済み口座
  // ============================================================

  Widget _buildAccountsWidget(
    AsyncValue<List<PersonalAccount>> accountsAsync, {
    VoidCallback? onSwipeUp,
  }) {
    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      child: _PersonalAccountsPanel(
        accountsAsync: accountsAsync,
        onRetry: () {
          ref.invalidate(personalAccountsProvider);
        },
        onAccountTap: _openAccountDetail,
        onSwipeUp: onSwipeUp,
      ),
    );
  }

  // ============================================================
  // メイン画面
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(personalDashboardSummaryProvider);
    final transactionsAsync = ref.watch(personalTransactionsProvider);
    final accountsAsync = ref.watch(personalAccountsProvider);

    final categorySummaryAsync = _categoryPeriod == 'all'
        ? summaryAsync
        : ref.watch(personalDashboardSummaryByPeriodProvider(_categoryPeriod));

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text('家計簿'),
        actions: [
          IconButton(
            tooltip: 'ログアウト',
            onPressed: () async {
              await ref.read(authControllerProvider.notifier).logout();
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: summaryAsync.when(
        data: (summary) {
          return RefreshIndicator(
            onRefresh: _refreshAllData,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildFixedSummary(summary),
                    const SizedBox(height: 12),
                    _buildFixedCalendar(transactionsAsync),
                    const SizedBox(height: 18),
                    _buildWidgetCarousel(
                      summary: summary,
                      categorySummaryAsync: categorySummaryAsync,
                      accountsAsync: accountsAsync,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
        loading: () {
          return const Center(child: CircularProgressIndicator());
        },
        error: (error, stackTrace) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 48),
                  const SizedBox(height: 16),
                  const Text(
                    'ダッシュボードのデータを取得できませんでした。',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(error.toString(), textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () {
                      ref.invalidate(personalDashboardSummaryProvider);
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('再読み込み'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ============================================================
  // 口座詳細画面
  // ============================================================

  Future<void> _openAccountDetail(int accountId) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => PersonalAccountDetailPage(accountId: accountId),
      ),
    );

    if (!mounted) return;

    ref.invalidate(personalAccountsProvider);
  }

  // ============================================================
  // 取引登録・詳細・編集モーダル
  // ============================================================

  Future<void> _openTransactionDialog({
    required DateTime selectedDate,
    PersonalTransaction? transaction,
  }) async {
    final List<PersonalAccount>? accounts = await _loadAccounts();

    if (!mounted || accounts == null) {
      return;
    }

    final repository = ref.read(personalCalendarRepositoryProvider);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return PersonalTransactionDialog(
          selectedDate: selectedDate,
          accounts: accounts,
          transaction: transaction,
          onOpenAccount: _openAccountDialog,
          onSave: (data) async {
            if (transaction == null) {
              await repository.createTransaction(
                transactionType: data.transactionType,
                category: data.category,
                amount: data.amount,
                date: data.date,
                paymentMethod: data.paymentMethod,
                accountId: data.accountId,
              );
            } else {
              await repository.updateTransaction(
                id: transaction.id,
                transactionType: data.transactionType,
                category: data.category,
                amount: data.amount,
                date: data.date,
                paymentMethod: data.paymentMethod,
                accountId: data.accountId,
              );
            }

            _refreshPersonalCalendarData();
          },
          onDelete: () async {
            if (transaction == null) return;

            await repository.deleteTransaction(transaction.id);

            _refreshPersonalCalendarData();
          },
        );
      },
    );
  }

  // ============================================================
  // 口座登録ダイアログ
  // ============================================================

  Future<List<PersonalAccount>?> _openAccountDialog() async {
    List<PersonalBank> banks;

    try {
      banks = await ref.read(personalBanksProvider.future);
    } catch (error) {
      if (!mounted) return null;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('銀行一覧を取得できませんでした。\n$error')));

      return null;
    }

    if (!mounted) return null;

    final repository = ref.read(personalCalendarRepositoryProvider);

    final registered = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return PersonalAccountDialog(
          banks: banks,
          onSave: (data) async {
            await repository.createAccount(
              bankId: data.bankId,
              accountNumber: data.accountNumber,
              balance: data.balance,
            );
          },
        );
      },
    );

    if (!mounted || registered != true) return null;

    ref.invalidate(personalAccountsProvider);

    try {
      final accounts = await ref.read(personalAccountsProvider.future);

      ref.invalidate(personalTransactionsProvider);
      ref.invalidate(personalDashboardSummaryProvider);

      if (_categoryPeriod != 'all') {
        ref.invalidate(
          personalDashboardSummaryByPeriodProvider(_categoryPeriod),
        );
      }

      return accounts;
    } catch (error) {
      if (!mounted) return null;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('登録後の口座一覧を取得できませんでした。\n$error')));

      return null;
    }
  }

  // ============================================================
  // 口座一覧取得
  // ============================================================

  Future<List<PersonalAccount>?> _loadAccounts() async {
    try {
      return await ref.read(personalAccountsProvider.future);
    } catch (error) {
      if (!mounted) return null;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('口座情報を取得できませんでした。\n$error')));

      return null;
    }
  }

  // ============================================================
  // 取引変更後のデータ再取得
  // ============================================================

  void _refreshPersonalCalendarData() {
    ref.invalidate(personalTransactionsProvider);
    ref.invalidate(personalAccountsProvider);
    ref.invalidate(personalDashboardSummaryProvider);

    if (_categoryPeriod != 'all') {
      ref.invalidate(personalDashboardSummaryByPeriodProvider(_categoryPeriod));
    }
  }

  // ============================================================
  // Pull-to-Refresh
  // ============================================================

  Future<void> _refreshAllData() async {
    ref.invalidate(personalDashboardSummaryProvider);
    ref.invalidate(personalTransactionsProvider);
    ref.invalidate(personalAccountsProvider);

    if (_categoryPeriod != 'all') {
      ref.invalidate(personalDashboardSummaryByPeriodProvider(_categoryPeriod));
    }

    await Future.wait([
      ref.read(personalDashboardSummaryProvider.future),
      ref.read(personalTransactionsProvider.future),
      ref.read(personalAccountsProvider.future),
    ]);

    if (_categoryPeriod != 'all') {
      await ref.read(
        personalDashboardSummaryByPeriodProvider(_categoryPeriod).future,
      );
    }
  }

  // ============================================================
  // カテゴリ別支出の期間変更
  // ============================================================

  void _changeCategoryPeriod(String period, {StateSetter? modalSetState}) {
    if (_categoryPeriod == period) return;

    setState(() {
      _categoryPeriod = period;
    });

    modalSetState?.call(() {});
  }
}

// ============================================================
// 個人用家計サマリー：コンパクト表示
// ============================================================

class _PersonalSummaryPanel extends StatelessWidget {
  const _PersonalSummaryPanel({
    required this.currentMonth,
    required this.currentYear,
  });

  final PeriodSummary currentMonth;
  final PeriodSummary currentYear;

  @override
  Widget build(BuildContext context) {
    return _DashboardCard(
      title: '個人の家計状況',
      subtitle: '今月と今年の収支',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _CompactPeriodSummary(title: '今月', summary: currentMonth),
          ),
          const SizedBox(
            height: 78,
            child: VerticalDivider(width: 20, color: Color(0xFFE9EDF5)),
          ),
          Expanded(
            child: _CompactPeriodSummary(title: '今年', summary: currentYear),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// コンパクトな期間別サマリー
// ============================================================

class _CompactPeriodSummary extends StatelessWidget {
  const _CompactPeriodSummary({required this.title, required this.summary});

  final String title;
  final PeriodSummary summary;

  @override
  Widget build(BuildContext context) {
    final isNegative = summary.balance < 0;

    final balanceColor = isNegative
        ? const Color(0xFFE56557)
        : const Color(0xFF1F2937);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Color(0xFF8A94A6),
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            _formatYen(summary.balance),
            style: TextStyle(
              color: balanceColor,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
            ),
          ),
        ),
        const SizedBox(height: 9),
        Row(
          children: [
            Expanded(
              child: _CompactSummaryValue(
                label: '収入',
                value: summary.income,
                color: const Color(0xFF31B985),
              ),
            ),
            const SizedBox(width: 5),
            Expanded(
              child: _CompactSummaryValue(
                label: '支出',
                value: summary.expense,
                color: const Color(0xFFE56557),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ============================================================
// コンパクトな収入・支出
// ============================================================

class _CompactSummaryValue extends StatelessWidget {
  const _CompactSummaryValue({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final num value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Color(0xFF9AA3B1), fontSize: 9),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            _formatYen(value),
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// 登録済み口座一覧
// ============================================================

class _PersonalAccountsPanel extends StatelessWidget {
  const _PersonalAccountsPanel({
    required this.accountsAsync,
    required this.onRetry,
    required this.onAccountTap,
    this.onSwipeUp,
  });

  final AsyncValue<List<PersonalAccount>> accountsAsync;
  final VoidCallback onRetry;
  final ValueChanged<int> onAccountTap;
  final VoidCallback? onSwipeUp;

  @override
  Widget build(BuildContext context) {
    return _DashboardCard(
      title: '登録済み口座',
      subtitle: '銀行口座と現在の残高',
      onSwipeUp: onSwipeUp,
      child: accountsAsync.when(
        data: (accounts) {
          if (accounts.isEmpty) {
            return Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: const Column(
                children: [
                  Icon(
                    Icons.account_balance_outlined,
                    size: 42,
                    color: Color(0xFFB8C1CF),
                  ),
                  SizedBox(height: 10),
                  Text(
                    '登録されている口座はありません。',
                    style: TextStyle(color: Color(0xFF8A94A6), fontSize: 13),
                  ),
                ],
              ),
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  '${accounts.length}口座登録済み',
                  style: const TextStyle(
                    color: Color(0xFF8A94A6),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < accounts.length; i++) ...[
                _PersonalAccountTile(
                  account: accounts[i],
                  onTap: () {
                    onAccountTap(accounts[i].id);
                  },
                ),
                if (i != accounts.length - 1) const SizedBox(height: 10),
              ],
            ],
          );
        },
        loading: () {
          return const SizedBox(
            height: 120,
            child: Center(child: CircularProgressIndicator()),
          );
        },
        error: (error, stackTrace) {
          return Column(
            children: [
              const Icon(
                Icons.error_outline,
                size: 36,
                color: Color(0xFFE56557),
              ),
              const SizedBox(height: 8),
              const Text('口座情報を取得できませんでした。', textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(
                error.toString(),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: Color(0xFF8A94A6)),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('再読み込み'),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ============================================================
// 口座カード
// ============================================================

class _PersonalAccountTile extends StatelessWidget {
  const _PersonalAccountTile({required this.account, required this.onTap});

  final PersonalAccount account;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          border: Border.all(color: const Color(0xFFE9EDF5)),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F5FA),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.account_balance,
                    color: Color(0xFF20A8CA),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        account.bankName,
                        style: const TextStyle(
                          color: Color(0xFF293241),
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '口座番号：${account.accountNumber.isEmpty ? '未設定' : account.accountNumber}',
                        style: const TextStyle(
                          color: Color(0xFF8A94A6),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Color(0xFF9AA3B1)),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(height: 1, color: Color(0xFFE5EAF0)),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Expanded(
                  child: Text(
                    '現在の残高',
                    style: TextStyle(color: Color(0xFF8A94A6), fontSize: 11),
                  ),
                ),
                Text(
                  _formatYen(account.balance),
                  style: const TextStyle(
                    color: Color(0xFF1F2937),
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const Icon(
                  Icons.receipt_long_outlined,
                  size: 14,
                  color: Color(0xFF8A94A6),
                ),
                const SizedBox(width: 5),
                Text(
                  '${account.transactionCount}件の取引',
                  style: const TextStyle(
                    color: Color(0xFF8A94A6),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// 支出カテゴリーの全項目
// ============================================================

const List<String> _defaultExpenseCategoryNames = [
  '食費',
  '交通費',
  '趣味',
  '水道光熱費',
  '家賃',
  '衣類費',
  '医療費',
  '交際費',
  '日用品費',
  '通信費',
  'その他',
];

List<CategoryExpense> _buildAllExpenseCategories(List<CategoryExpense> source) {
  final amountsByCategory = <String, int>{};

  for (final item in source) {
    amountsByCategory.update(
      item.category,
      (current) => current + item.amount,
      ifAbsent: () => item.amount,
    );
  }

  final names = <String>[
    ..._defaultExpenseCategoryNames,
    ...source
        .map((item) => item.category)
        .where((name) => !_defaultExpenseCategoryNames.contains(name))
        .toSet(),
  ];

  return names.map((name) {
    return CategoryExpense(
      category: name,
      amount: amountsByCategory[name] ?? 0,
    );
  }).toList();
}

// ============================================================
// 詳細モーダル用：ドーナツグラフのみ
// ============================================================

class _DetailCategoryDonut extends StatelessWidget {
  const _DetailCategoryDonut({
    required this.categories,
    required this.totalExpense,
  });

  final List<CategoryExpense> categories;
  final int totalExpense;

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty || totalExpense <= 0) {
      return const SizedBox(
        height: 210,
        child: Center(
          child: Text(
            'この期間の支出データはありません',
            style: TextStyle(color: Color(0xFF9AA3B1), fontSize: 11),
          ),
        ),
      );
    }

    final sections = categories.indexed
        .where((entry) => entry.$2.amount > 0)
        .map((entry) {
          final index = entry.$1;
          final item = entry.$2;

          return PieChartSectionData(
            value: item.amount.toDouble(),
            color: ExpenseCategoryChart
                .chartColors[index % ExpenseCategoryChart.chartColors.length],
            radius: 22,
            showTitle: false,
            borderSide: const BorderSide(color: Colors.white, width: 1),
          );
        })
        .toList();

    return SizedBox(
      height: 230,
      child: Center(
        child: SizedBox(
          width: 220,
          height: 220,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sections: sections,
                  centerSpaceRadius: 67,
                  sectionsSpace: 1,
                  startDegreeOffset: -90,
                  borderData: FlBorderData(show: false),
                ),
                duration: const Duration(milliseconds: 300),
              ),
              IgnorePointer(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      '総支出',
                      style: TextStyle(
                        color: Color(0xFF94A3B8),
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 7),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          _formatYen(totalExpense),
                          style: const TextStyle(
                            color: Color(0xFF111827),
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 詳細モーダル用：全カテゴリーの内訳一覧
// ============================================================

class _AllCategoryBreakdown extends StatelessWidget {
  const _AllCategoryBreakdown({
    required this.categories,
    required this.totalExpense,
  });

  final List<CategoryExpense> categories;
  final int totalExpense;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'カテゴリー',
                style: TextStyle(
                  color: Color(0xFF8993A3),
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const Text(
              '金額 / 構成比',
              style: TextStyle(
                color: Color(0xFF8993A3),
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < categories.length; i++) ...[
          _DetailCategoryRow(
            category: categories[i],
            totalExpense: totalExpense,
            color: ExpenseCategoryChart
                .chartColors[i % ExpenseCategoryChart.chartColors.length],
          ),
          if (i != categories.length - 1) const SizedBox(height: 15),
        ],
      ],
    );
  }
}

class _DetailCategoryRow extends StatelessWidget {
  const _DetailCategoryRow({
    required this.category,
    required this.totalExpense,
    required this.color,
  });

  final CategoryExpense category;
  final int totalExpense;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final amount = category.amount > 0 ? category.amount : 0;
    final ratio = totalExpense > 0 ? amount / totalExpense : 0.0;
    final percentage = ratio * 100;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                category.category,
                style: const TextStyle(
                  color: Color(0xFF374151),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              _formatYen(amount),
              style: TextStyle(
                color: amount > 0
                    ? const Color(0xFF263244)
                    : const Color(0xFF9AA3B1),
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 43,
              child: Text(
                '${percentage.toStringAsFixed(percentage % 1 == 0 ? 0 : 1)}%',
                textAlign: TextAlign.right,
                style: const TextStyle(
                  color: Color(0xFF8993A3),
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: ratio.clamp(0.0, 1.0),
            minHeight: 5,
            backgroundColor: const Color(0xFFF0F2F5),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// 詳細モーダル用：大きなサマリーカード
// ============================================================

class _DetailHeroCard extends StatelessWidget {
  const _DetailHeroCard({
    required this.eyebrow,
    required this.value,
    required this.description,
    required this.icon,
    required this.accent,
  });

  final String eyebrow;
  final String value;
  final String description;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: const Color(0xFFE7ECF2)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080F172A),
            blurRadius: 16,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  eyebrow,
                  style: const TextStyle(
                    color: Color(0xFF778397),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accent, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                color: accent,
                fontSize: 30,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.8,
              ),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            description,
            style: const TextStyle(
              color: Color(0xFF8993A3),
              fontSize: 11,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 詳細モーダル用：小型指標カード
// ============================================================

class _DetailMetricCard extends StatelessWidget {
  const _DetailMetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
    this.caption,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accent;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFE7ECF2)),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: accent, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF8993A3),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF263244),
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (caption != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    caption!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF9AA3B1),
                      fontSize: 9,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 詳細モーダル用：セクション見出し
// ============================================================

class _DetailSectionHeading extends StatelessWidget {
  const _DetailSectionHeading({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Color(0xFF263244),
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: const TextStyle(color: Color(0xFF8993A3), fontSize: 10),
        ),
      ],
    );
  }
}

// ============================================================
// 詳細モーダル用：白いコンテンツパネル
// ============================================================

class _DetailPanel extends StatelessWidget {
  const _DetailPanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE7ECF2)),
      ),
      child: child,
    );
  }
}

// ============================================================
// 詳細モーダル用：期間切り替えチップ
// ============================================================

class _DetailPeriodChip extends StatelessWidget {
  const _DetailPeriodChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF20A8CA) : Colors.white,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: selected ? const Color(0xFF20A8CA) : const Color(0xFFE2E8F0),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : const Color(0xFF64748B),
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 詳細モーダル用：グラフ表示切り替え
// ============================================================

class _DetailToggleChip extends StatelessWidget {
  const _DetailToggleChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFE7F4F8) : const Color(0xFFF4F6F9),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: selected ? const Color(0xFFB8E1EC) : const Color(0xFFE9EDF2),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? const Color(0xFF1686A5) : const Color(0xFF7A8798),
            fontSize: 10,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 上スワイプ検出：カードのヘッダー部分だけで判定する
// ============================================================

class _SwipeUpDetector extends StatefulWidget {
  const _SwipeUpDetector({required this.child, required this.onSwipeUp});

  final Widget child;
  final VoidCallback? onSwipeUp;

  @override
  State<_SwipeUpDetector> createState() => _SwipeUpDetectorState();
}

class _SwipeUpDetectorState extends State<_SwipeUpDetector> {
  double _verticalDragDistance = 0;

  void _handleVerticalDragStart(DragStartDetails details) {
    _verticalDragDistance = 0;
  }

  void _handleVerticalDragUpdate(DragUpdateDetails details) {
    _verticalDragDistance += details.delta.dy;
  }

  void _handleVerticalDragEnd(DragEndDetails details) {
    final distance = _verticalDragDistance;
    _verticalDragDistance = 0;

    if (distance <= -55) {
      widget.onSwipeUp?.call();
    }
  }

  void _handleVerticalDragCancel() {
    _verticalDragDistance = 0;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragStart: _handleVerticalDragStart,
      onVerticalDragUpdate: _handleVerticalDragUpdate,
      onVerticalDragEnd: _handleVerticalDragEnd,
      onVerticalDragCancel: _handleVerticalDragCancel,
      child: widget.child,
    );
  }
}

// ============================================================
// 共通ダッシュボードカード
// ============================================================

class _DashboardCard extends StatelessWidget {
  const _DashboardCard({
    required this.title,
    required this.subtitle,
    required this.child,
    this.scrollableContent = false,
    this.onSwipeUp,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final bool scrollableContent;
  final VoidCallback? onSwipeUp;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE9EDF5)),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D141E37),
            blurRadius: 24,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SwipeUpDetector(
            onSwipeUp: onSwipeUp,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(19, 17, 19, 13),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: Color(0xFF1F2937),
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            color: Color(0xFF8A94A6),
                            fontSize: 12,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (onSwipeUp != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F7FA),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.keyboard_arrow_up_rounded,
                            size: 17,
                            color: Color(0xFF20A8CA),
                          ),
                          SizedBox(width: 2),
                          Text(
                            '詳細',
                            style: TextStyle(
                              color: Color(0xFF20A8CA),
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (scrollableContent)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(19, 2, 19, 19),
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: child,
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(19, 2, 19, 19),
              child: child,
            ),
        ],
      ),
    );
  }
}

// ============================================================
// グラフ・期間切り替えボタン
// ============================================================

class _ChartModeButton extends StatelessWidget {
  const _ChartModeButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: selected
              ? const [
                  BoxShadow(
                    color: Color(0x140F172A),
                    blurRadius: 7,
                    offset: Offset(0, 2),
                  ),
                ]
              : [],
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? const Color(0xFF111827) : const Color(0xFF9AA3B1),
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 金額フォーマット
// ============================================================

String _formatYen(num amount) {
  final digits = amount.abs().round().toString();
  final buffer = StringBuffer();

  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) {
      buffer.write(',');
    }

    buffer.write(digits[i]);
  }

  final sign = amount < 0 ? '-' : '';

  return '$sign¥$buffer';
}
