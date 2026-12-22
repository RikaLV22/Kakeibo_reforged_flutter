import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/personal_dashboard_summary.dart';

enum PersonalBalanceChartMode { comparison, trend }

class PersonalBalanceChart extends StatelessWidget {
  const PersonalBalanceChart({
    super.key,
    required this.data,
    required this.mode,
  });

  final List<MonthlySummary> data;
  final PersonalBalanceChartMode mode;

  static const Color incomeColor = Color(0xFF22C55E);
  static const Color expenseColor = Color(0xFFEF4444);
  static const Color balanceColor = Color(0xFF3B82F6);

  static const Color labelColor = Color(0xFF9AA3B1);
  static const Color gridColor = Color(0xFFEDF0F5);

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const SizedBox(
        height: 300,
        child: Center(child: Text('収支データがありません。')),
      );
    }

    final bounds = _calculateAxisBounds();

    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 14),
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              spacing: 16,
              children: const [
                _ChartLegendItem(color: incomeColor, label: '収入'),
                _ChartLegendItem(color: expenseColor, label: '支出'),
                _ChartLegendItem(color: balanceColor, label: '収支'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 300,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: mode == PersonalBalanceChartMode.comparison
                  ? BarChart(
                      key: const ValueKey('comparison'),
                      _buildBarChartData(bounds),
                    )
                  : LineChart(
                      key: const ValueKey('trend'),
                      _buildLineChartData(bounds),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  // 比較モード：3系列の棒グラフ
  BarChartData _buildBarChartData(_ChartAxisBounds bounds) {
    final groups = data.map((item) {
      return BarChartGroupData(
        x: item.month,
        barsSpace: 3,
        barRods: [
          _barRod(item.income.toDouble(), incomeColor),
          _barRod(-item.expense.abs().toDouble(), expenseColor),
          _barRod(item.balance.toDouble(), balanceColor),
        ],
      );
    }).toList();

    return BarChartData(
      alignment: BarChartAlignment.spaceAround,
      barGroups: groups,
      minY: bounds.minY,
      maxY: bounds.maxY,
      titlesData: _buildTitles(bounds),
      gridData: _buildGrid(bounds.interval),
      borderData: FlBorderData(show: false),
      barTouchData: BarTouchData(enabled: true),
    );
  }

  BarChartRodData _barRod(double value, Color color) {
    return BarChartRodData(
      toY: value,
      color: color,
      width: 7,
      borderRadius: BorderRadius.circular(4),
    );
  }

  // 推移モード：3系列の折れ線グラフ
  LineChartData _buildLineChartData(_ChartAxisBounds bounds) {
    return LineChartData(
      minX: 1,
      maxX: 12,
      minY: bounds.minY,
      maxY: bounds.maxY,
      lineBarsData: [
        _lineSeries(
          color: incomeColor,
          values: data.map((item) => item.income.toDouble()).toList(),
        ),
        _lineSeries(
          color: expenseColor,
          values: data.map((item) => -item.expense.abs().toDouble()).toList(),
        ),
        _lineSeries(
          color: balanceColor,
          values: data.map((item) => item.balance.toDouble()).toList(),
        ),
      ],
      titlesData: _buildTitles(bounds),
      gridData: _buildGrid(bounds.interval),
      borderData: FlBorderData(show: false),
      lineTouchData: LineTouchData(enabled: true),
    );
  }

  LineChartBarData _lineSeries({
    required Color color,
    required List<double> values,
  }) {
    return LineChartBarData(
      spots: [
        for (var i = 0; i < data.length; i++)
          FlSpot(data[i].month.toDouble(), values[i]),
      ],
      isCurved: true,
      color: color,
      barWidth: 3,
      isStrokeCapRound: true,
      dotData: FlDotData(show: false),
    );
  }

  // 軸の表示設定
  FlTitlesData _buildTitles(_ChartAxisBounds bounds) {
    return FlTitlesData(
      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      leftTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 60,
          interval: bounds.interval,
          getTitlesWidget: (value, meta) {
            return SideTitleWidget(
              meta: meta,
              space: 6,
              child: Text(
                '¥${_formatNumber(value.round())}',
                style: const TextStyle(color: labelColor, fontSize: 10),
              ),
            );
          },
        ),
      ),
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          interval: 1,
          reservedSize: 30,
          getTitlesWidget: (value, meta) {
            final month = value.round();

            if (month < 1 || month > 12 || (value - month).abs() > 0.01) {
              return const SizedBox.shrink();
            }

            return SideTitleWidget(
              meta: meta,
              space: 6,
              child: Text(
                '$month月',
                style: const TextStyle(color: labelColor, fontSize: 11),
              ),
            );
          },
        ),
      ),
    );
  }

  // 破線のグリッド
  FlGridData _buildGrid(double interval) {
    return FlGridData(
      show: true,
      drawVerticalLine: false,
      horizontalInterval: interval,
      getDrawingHorizontalLine: (value) {
        return FlLine(color: gridColor, strokeWidth: 1, dashArray: [4, 4]);
      },
    );
  }

  // 収支に応じてY軸の範囲と目盛りを計算
  _ChartAxisBounds _calculateAxisBounds() {
    var lowest = 0.0;
    var highest = 0.0;

    for (final item in data) {
      final values = [
        item.income.toDouble(),
        -item.expense.abs().toDouble(),
        item.balance.toDouble(),
      ];

      for (final value in values) {
        lowest = math.min(lowest, value);
        highest = math.max(highest, value);
      }
    }

    if (lowest == 0 && highest == 0) {
      return const _ChartAxisBounds(minY: 0, maxY: 10000, interval: 2500);
    }

    final range = highest - lowest;
    final padding = range * 0.08;

    final paddedMin = lowest < 0 ? lowest - padding : 0.0;
    final paddedMax = highest > 0 ? highest + padding : 0.0;

    final rawInterval = (paddedMax - paddedMin) / 4;

    final exponent = (math.log(rawInterval) / math.ln10).floor();

    final magnitude = math.pow(10, exponent).toDouble();
    final normalized = rawInterval / magnitude;

    final factor = normalized <= 1
        ? 1
        : normalized <= 2
        ? 2
        : normalized <= 5
        ? 5
        : 10;

    final interval = factor * magnitude;

    final minY = (paddedMin / interval).floor() * interval;

    var maxY = (paddedMax / interval).ceil() * interval;

    if (maxY <= minY) {
      maxY = minY + interval;
    }

    return _ChartAxisBounds(minY: minY, maxY: maxY, interval: interval);
  }
}

class _ChartAxisBounds {
  const _ChartAxisBounds({
    required this.minY,
    required this.maxY,
    required this.interval,
  });

  final double minY;
  final double maxY;
  final double interval;
}

class _ChartLegendItem extends StatelessWidget {
  const _ChartLegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(color: Color(0xFF64748B), fontSize: 11),
        ),
      ],
    );
  }
}

String _formatNumber(int value) {
  final digits = value.abs().toString();
  final buffer = StringBuffer();

  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) {
      buffer.write(',');
    }

    buffer.write(digits[i]);
  }

  return value < 0 ? '-$buffer' : buffer.toString();
}
