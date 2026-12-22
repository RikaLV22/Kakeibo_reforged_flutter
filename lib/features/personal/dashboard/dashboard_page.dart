import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../auth/domain/auth_user.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../calendar/data/personal_account.dart';
import '../calendar/data/personal_transaction.dart';
import '../calendar/presentation/providers/personal_calendar_provider.dart';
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
  // 収支グラフの表示モード
  PersonalBalanceChartMode _chartMode = PersonalBalanceChartMode.comparison;

  // カテゴリ別支出の集計期間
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

  @override
  Widget build(BuildContext context) {
    // 基本のダッシュボード集計データ
    final summaryAsync = ref.watch(personalDashboardSummaryProvider);

    // カレンダーの取引データ
    final transactionsAsync = ref.watch(personalTransactionsProvider);

    // 選択中の期間に応じたカテゴリ別集計データ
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
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                // ユーザー挨拶
                Text(
                  'こんにちは、${widget.user.username}さん',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: const Color(0xFF1F2937),
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 20),

                // ====================================================
                // マイ家計簿カレンダー
                // ====================================================
                transactionsAsync.when(
                  data: (transactions) {
                    return PersonalTransactionCalendar(
                      transactions: transactions,

                      // 日付選択時は新規登録モーダル
                      onDateSelected: (date) {
                        _openTransactionDialog(selectedDate: date);
                      },

                      // 取引選択時は詳細モーダル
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
                        height: 220,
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
                          const Text(
                            'カレンダーを読み込めませんでした。',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            error.toString(),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF8A94A6),
                            ),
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
                ),

                const SizedBox(height: 16),

                // ====================================================
                // 個人の家計状況
                // ====================================================
                _PersonalSummaryPanel(
                  currentMonth: summary.currentMonth,
                  currentYear: summary.currentYear,
                ),

                const SizedBox(height: 16),

                // ====================================================
                // 月別収支グラフ
                // ====================================================
                _DashboardCard(
                  title: '自分の収支推移',
                  subtitle: '月ごとの収入・支出・収支',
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
                                selected:
                                    _chartMode ==
                                    PersonalBalanceChartMode.comparison,
                                onTap: () {
                                  setState(() {
                                    _chartMode =
                                        PersonalBalanceChartMode.comparison;
                                  });
                                },
                              ),
                              _ChartModeButton(
                                label: '推移',
                                selected:
                                    _chartMode ==
                                    PersonalBalanceChartMode.trend,
                                onTap: () {
                                  setState(() {
                                    _chartMode = PersonalBalanceChartMode.trend;
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      PersonalBalanceChart(
                        data: summary.monthly,
                        mode: _chartMode,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // ====================================================
                // カテゴリ別支出グラフ
                // ====================================================
                _DashboardCard(
                  title: '自分の支出カテゴリ',
                  subtitle: '$_categoryPeriodLabelのカテゴリ別支出',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            _ChartModeButton(
                              label: '全期間',
                              selected: _categoryPeriod == 'all',
                              onTap: () {
                                _changeCategoryPeriod('all');
                              },
                            ),
                            const SizedBox(width: 3),
                            _ChartModeButton(
                              label: '今年',
                              selected: _categoryPeriod == 'year',
                              onTap: () {
                                _changeCategoryPeriod('year');
                              },
                            ),
                            const SizedBox(width: 3),
                            _ChartModeButton(
                              label: '今月',
                              selected: _categoryPeriod == 'month',
                              onTap: () {
                                _changeCategoryPeriod('month');
                              },
                            ),
                            const SizedBox(width: 3),
                            _ChartModeButton(
                              label: '今週',
                              selected: _categoryPeriod == 'week',
                              onTap: () {
                                _changeCategoryPeriod('week');
                              },
                            ),
                            const SizedBox(width: 3),
                            _ChartModeButton(
                              label: '今日',
                              selected: _categoryPeriod == 'today',
                              onTap: () {
                                _changeCategoryPeriod('today');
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
                                Text(
                                  error.toString(),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 8),
                                TextButton.icon(
                                  onPressed: () {
                                    if (_categoryPeriod == 'all') {
                                      ref.invalidate(
                                        personalDashboardSummaryProvider,
                                      );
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
                ),
              ],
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
  // 取引登録・詳細・編集モーダル
  // ============================================================

  Future<void> _openTransactionDialog({
    required DateTime selectedDate,
    PersonalTransaction? transaction,
  }) async {
    // 口座一覧を取得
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

          // 新規登録・更新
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

          // 削除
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
    // 取引一覧
    ref.invalidate(personalTransactionsProvider);

    // 口座一覧
    ref.invalidate(personalAccountsProvider);

    // 基本サマリー
    ref.invalidate(personalDashboardSummaryProvider);

    // 選択中の期間別集計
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

  // カテゴリ別支出の期間を変更
  void _changeCategoryPeriod(String period) {
    if (_categoryPeriod == period) {
      return;
    }

    setState(() {
      _categoryPeriod = period;
    });
  }
}

// ============================================================
// 個人用家計サマリー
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
      subtitle: '自分の収支を確認できます',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth > 560;

          if (isWide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _SummarySection(
                    title: '今月の家計',
                    subtitle: 'Current Month',
                    icon: '今',
                    summary: currentMonth,
                    isPersonalIcon: true,
                  ),
                ),
                const SizedBox(
                  width: 20,
                  child: Center(
                    child: VerticalDivider(width: 1, color: Color(0xFFEDF0F5)),
                  ),
                ),
                Expanded(
                  child: _SummarySection(
                    title: '今年の家計',
                    subtitle: 'Current Year',
                    icon: '年',
                    summary: currentYear,
                    isPersonalIcon: false,
                  ),
                ),
              ],
            );
          }

          return Column(
            children: [
              _SummarySection(
                title: '今月の家計',
                subtitle: 'Current Month',
                icon: '今',
                summary: currentMonth,
                isPersonalIcon: true,
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 18),
                child: Divider(height: 1, color: Color(0xFFEDF0F5)),
              ),
              _SummarySection(
                title: '今年の家計',
                subtitle: 'Current Year',
                icon: '年',
                summary: currentYear,
                isPersonalIcon: false,
              ),
            ],
          );
        },
      ),
    );
  }
}

// ============================================================
// サマリーセクション
// ============================================================

class _SummarySection extends StatelessWidget {
  const _SummarySection({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.summary,
    required this.isPersonalIcon,
  });

  final String title;
  final String subtitle;
  final String icon;
  final PeriodSummary summary;
  final bool isPersonalIcon;

  bool get isNegative => summary.balance < 0;

  bool get isLowBalance => summary.balance >= 0 && summary.balance <= 10000;

  @override
  Widget build(BuildContext context) {
    final backgroundColor = isNegative
        ? const Color(0xFFFAF5FF)
        : isLowBalance
        ? const Color(0xFFFFF5F5)
        : Colors.white;

    final borderColor = isNegative
        ? const Color(0xFFDDD6FE)
        : isLowBalance
        ? const Color(0xFFFECACA)
        : Colors.transparent;

    final balanceColor = isNegative
        ? const Color(0xFF7E22CE)
        : isLowBalance
        ? const Color(0xFFB91C1C)
        : const Color(0xFF111827);

    final iconBackground = isNegative
        ? const Color(0xFFEDE9FE)
        : isLowBalance
        ? const Color(0xFFFEE2E2)
        : isPersonalIcon
        ? const Color(0xFFF8FAFC)
        : const Color(0xFFF1F5F9);

    final iconColor = isNegative
        ? const Color(0xFF7E22CE)
        : isLowBalance
        ? const Color(0xFFDC2626)
        : isPersonalIcon
        ? const Color(0xFF64748B)
        : const Color(0xFF475569);

    final statsBackground = isNegative
        ? const Color(0xFFFDFAFF)
        : isLowBalance
        ? const Color(0xFFFFFAFA)
        : const Color(0xFFF8FAFC);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border.all(color: borderColor),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  icon,
                  style: TextStyle(
                    color: iconColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Color(0xFF293241),
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: Color(0xFF9AA3B1),
                      fontSize: 9,
                      letterSpacing: 0.4,
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 14),

          Text(
            _formatYen(summary.balance),
            style: TextStyle(
              color: balanceColor,
              fontSize: 25,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.7,
            ),
          ),

          const SizedBox(height: 13),

          Row(
            children: [
              Expanded(
                child: _SummaryStat(
                  label: '総収入',
                  value: '+${_formatYen(summary.income)}',
                  color: const Color(0xFF15803D),
                  backgroundColor: statsBackground,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _SummaryStat(
                  label: '総支出',
                  value: '-${_formatYen(summary.expense)}',
                  color: const Color(0xFFDC2626),
                  backgroundColor: statsBackground,
                ),
              ),
            ],
          ),

          if (isNegative || isLowBalance) ...[
            const SizedBox(height: 10),
            Text(
              isNegative ? '収入より支出の方が多い状態です' : '支出を抑えてください',
              style: TextStyle(
                color: isNegative
                    ? const Color(0xFF7E22CE)
                    : const Color(0xFFDC2626),
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// 収入・支出の小型カード
// ============================================================

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({
    required this.label,
    required this.value,
    required this.color,
    required this.backgroundColor,
  });

  final String label;
  final String value;
  final Color color;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: Color(0xFF9AA3B1), fontSize: 10),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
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
  });

  final String title;
  final String subtitle;
  final Widget child;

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
          Padding(
            padding: const EdgeInsets.fromLTRB(19, 17, 19, 13),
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

String _formatYen(int amount) {
  final digits = amount.abs().toString();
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
