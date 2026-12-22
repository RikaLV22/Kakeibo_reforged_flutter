import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/personal_dashboard_summary.dart';

class ExpenseCategoryChart extends StatelessWidget {
  const ExpenseCategoryChart({super.key, required this.data});

  final List<CategoryExpense> data;

  // Nuxt版と同じカラーパレット
  static const List<Color> chartColors = [
    Color(0xFF3B82F6),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFFEF4444),
    Color(0xFF8B5CF6),
    Color(0xFFEC4899),
    Color(0xFF06B6D4),
    Color(0xFF84CC16),
    Color(0xFFF97316),
    Color(0xFF6366F1),
  ];

  @override
  Widget build(BuildContext context) {
    final validData = data.where((item) => item.amount > 0).toList();

    final total = validData.fold<int>(0, (sum, item) => sum + item.amount);

    if (validData.isEmpty || total <= 0) {
      return const SizedBox(
        height: 180,
        child: Center(
          child: Text(
            'データがありません',
            style: TextStyle(color: Color(0xFF9AA3B1), fontSize: 11),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 560;

        final chart = _CategoryDonutChart(data: validData, totalExpense: total);

        final categoryList = _CategoryList(
          data: validData,
          totalExpense: total,
        );

        if (isWide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(flex: 11, child: chart),
              const SizedBox(width: 10),
              Expanded(flex: 9, child: categoryList),
            ],
          );
        }

        // スマートフォンでは縦方向に配置
        return Column(
          children: [
            Center(child: chart),
            const SizedBox(height: 8),
            categoryList,
          ],
        );
      },
    );
  }
}

// ============================================================
// ドーナツグラフ
// ============================================================

class _CategoryDonutChart extends StatelessWidget {
  const _CategoryDonutChart({required this.data, required this.totalExpense});

  final List<CategoryExpense> data;
  final int totalExpense;

  @override
  Widget build(BuildContext context) {
    final sections = data.indexed.map((entry) {
      final index = entry.$1;
      final item = entry.$2;

      return PieChartSectionData(
        value: item.amount.toDouble(),
        color: ExpenseCategoryChart
            .chartColors[index % ExpenseCategoryChart.chartColors.length],

        // ドーナツの厚さ
        radius: 18,

        showTitle: false,
        borderSide: const BorderSide(color: Colors.white, width: 1),
      );
    }).toList();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 240),
        child: AspectRatio(
          aspectRatio: 1,
          child: Stack(
            fit: StackFit.expand,
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sections: sections,

                  // 中央の空間
                  centerSpaceRadius: 78,

                  // セクション間の間隔
                  sectionsSpace: 1,

                  startDegreeOffset: -90,
                  borderData: FlBorderData(show: false),
                ),
                duration: const Duration(milliseconds: 300),
              ),

              // 中央の総支出表示
              IgnorePointer(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      '総支出',
                      style: TextStyle(
                        color: Color(0xFF94A3B8),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          _formatYen(totalExpense),
                          style: const TextStyle(
                            color: Color(0xFF111827),
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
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
// カテゴリ一覧
// ============================================================

class _CategoryList extends StatelessWidget {
  const _CategoryList({required this.data, required this.totalExpense});

  final List<CategoryExpense> data;
  final int totalExpense;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < data.length; i++) ...[
          _CategoryItem(
            category: data[i],
            color: ExpenseCategoryChart
                .chartColors[i % ExpenseCategoryChart.chartColors.length],
            totalExpense: totalExpense,
          ),
          if (i < data.length - 1) const SizedBox(height: 7),
        ],
      ],
    );
  }
}

// ============================================================
// カテゴリ項目
// ============================================================

class _CategoryItem extends StatelessWidget {
  const _CategoryItem({
    required this.category,
    required this.color,
    required this.totalExpense,
  });

  final CategoryExpense category;
  final Color color;
  final int totalExpense;

  @override
  Widget build(BuildContext context) {
    final percentage = totalExpense <= 0
        ? 0
        : (category.amount / totalExpense * 100).round();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFBFC),
        border: Border.all(color: const Color(0xFFEDF0F5)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          // カテゴリカラー
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),

          const SizedBox(width: 9),

          // カテゴリ名と割合
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category.category,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF374151),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$percentage%',
                  style: const TextStyle(
                    color: Color(0xFF9AA3B1),
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // 金額
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                _formatYen(category.amount),
                style: const TextStyle(
                  color: Color(0xFF111827),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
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
