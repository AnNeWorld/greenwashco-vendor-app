
import 'package:flutter/material.dart';
import 'package:greenwashco_vendor/core/constants/app_colors.dart';
import 'package:fl_chart/fl_chart.dart';

class SummaryChart extends StatelessWidget {
  final List<dynamic> data;
  final bool isRevenue;

  const SummaryChart({
    super.key,
    required this.data,
    this.isRevenue = true,
  });

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const SizedBox(
        height: 250,
        child: Center(child: Text('No performance data available', style: TextStyle(color: Colors.grey))),
      );
    }

    // Find max value for scaling
    double maxVal = 0;
    for (var item in data) {
      final val = (item[isRevenue ? 'sales' : 'orders'] ?? 0).toDouble();
      if (val > maxVal) maxVal = val;
    }
    // Round up to nearest nice number
    maxVal = (maxVal / 100).ceil() * 100.0;
    if (maxVal < 100) maxVal = 400;

    return Container(
      height: 280,
      padding: const EdgeInsets.fromLTRB(10, 20, 20, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: LineChart(
        LineChartData(
          minY: 0,
          maxY: maxVal,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: maxVal / 4,
            getDrawingHorizontalLine: (value) => FlLine(
              color: const Color(0xFFF1F5F9),
              strokeWidth: 1,
              dashArray: [5, 5],
            ),
          ),
          titlesData: FlTitlesData(
            show: true,
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                interval: 1,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index >= 0 && index < data.length) {
                    return SideTitleWidget(
                      meta: meta,
                      space: 10,
                      child: Text(
                        data[index]['name'] ?? '',
                        style: const TextStyle(
                          color: Color(0xFF94A3B8),
                          fontWeight: FontWeight.w700,
                          fontSize: 10,
                        ),
                      ),
                    );
                  }
                  return const Text('');
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: maxVal / 4,
                reservedSize: 40,
                getTitlesWidget: (value, meta) {
                  return SideTitleWidget(
                    meta: meta,
                    space: 12,
                    child: Text(
                      value.toInt().toString(),
                      style: const TextStyle(
                        color: Color(0xFF94A3B8),
                        fontWeight: FontWeight.w700,
                        fontSize: 10,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          lineTouchData: LineTouchData(
            enabled: true,
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (spot) => Colors.white,
              tooltipRoundedRadius: 12,
              tooltipPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              getTooltipItems: (touchedSpots) {
                return touchedSpots.map((spot) {
                  final index = spot.x.toInt();
                  final day = data[index]['name'] ?? '';
                  final val = spot.y.toInt();
                  return LineTooltipItem(
                    '$day\n',
                    const TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.bold, fontSize: 11),
                    children: [
                      TextSpan(
                        text: '${isRevenue ? 'sales' : 'orders'} : $val',
                        style: const TextStyle(color: AppColors.primaryMid, fontWeight: FontWeight.w900, fontSize: 13),
                      ),
                    ],
                  );
                }).toList();
              },
            ),
            handleBuiltInTouches: true,
            getTouchedSpotIndicator: (LineChartBarData barData, List<int> spotIndexes) {
              return spotIndexes.map((index) {
                return TouchedSpotIndicatorData(
                  const FlLine(color: AppColors.primaryMid, strokeWidth: 2),
                  FlDotData(
                    show: true,
                    getDotPainter: (spot, percent, barData, index) => FlDotCirclePainter(
                      radius: 6,
                      color: Colors.white,
                      strokeWidth: 3,
                      strokeColor: AppColors.primaryMid,
                    ),
                  ),
                );
              }).toList();
            },
          ),
          lineBarsData: [
            LineChartBarData(
              spots: data.asMap().entries.map((e) {
                final double val = (e.value[isRevenue ? 'sales' : 'orders'] ?? 0).toDouble();
                return FlSpot(e.key.toDouble(), val);
              }).toList(),
              isCurved: true,
              curveSmoothness: 0.35,
              preventCurveOverShooting: true,
              color: AppColors.primaryMid,
              barWidth: 4,
              isStrokeCapRound: true,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  colors: [
                    AppColors.primaryMid.withValues(alpha: 0.2),
                    AppColors.primaryMid.withValues(alpha: 0.0),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
