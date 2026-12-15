import 'package:flutter/material.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/core/constants/app_dimensions.dart';
import 'package:punto_venta_app/core/utils/extensions.dart';

class SummaryRow extends StatelessWidget {
  final Map<String, dynamic> summary;

  const SummaryRow({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    final totalSales = _SummaryMetric(
      title: 'Total Ventas',
      value: (summary['total_sales'] as double).formatToCurrency(),
      color: AppColors.success,
      icon: Icons.payments_outlined,
    );
    final secondary = [
      _SummaryMetric(
        title: 'Tickets',
        value: '${summary['total_orders']}',
        color: AppColors.primary,
        icon: Icons.receipt_long_outlined,
      ),
      _SummaryMetric(
        title: 'Artículos',
        value: '${summary['total_items']}',
        color: AppColors.warning,
        icon: Icons.inventory_2_outlined,
      ),
      _SummaryMetric(
        title: 'IVA Total',
        value: (summary['total_tax'] as double).formatToCurrency(),
        color: AppColors.info,
        icon: Icons.account_balance_outlined,
      ),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.paddingM,
        0,
        AppDimensions.paddingM,
        AppDimensions.paddingS,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < LayoutSpec.compactBreakpoint;

          return DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppDimensions.borderRadiusM),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _HeroMetric(metric: totalSales),
                Divider(height: 1, thickness: 1, color: Colors.grey.shade200),
                if (compact)
                  _CompactSecondaryMetrics(metrics: secondary)
                else
                  _WideSecondaryMetrics(metrics: secondary),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({required this.metric});

  final _SummaryMetric metric;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.paddingM,
        AppDimensions.paddingM,
        AppDimensions.paddingM,
        AppDimensions.paddingS + 2,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: metric.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(metric.icon, color: metric.color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  metric.title,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    metric.value,
                    maxLines: 1,
                    softWrap: false,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: metric.color,
                      height: 1.1,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WideSecondaryMetrics extends StatelessWidget {
  const _WideSecondaryMetrics({required this.metrics});

  final List<_SummaryMetric> metrics;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        children: [
          for (var i = 0; i < metrics.length; i++) ...[
            if (i > 0)
              VerticalDivider(
                width: 1,
                thickness: 1,
                color: Colors.grey.shade200,
              ),
            Expanded(child: _SecondaryMetricTile(metric: metrics[i])),
          ],
        ],
      ),
    );
  }
}

class _CompactSecondaryMetrics extends StatelessWidget {
  const _CompactSecondaryMetrics({required this.metrics});

  final List<_SummaryMetric> metrics;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            children: [
              Expanded(child: _SecondaryMetricTile(metric: metrics[0])),
              VerticalDivider(
                width: 1,
                thickness: 1,
                color: Colors.grey.shade200,
              ),
              Expanded(child: _SecondaryMetricTile(metric: metrics[1])),
            ],
          ),
        ),
        Divider(height: 1, thickness: 1, color: Colors.grey.shade200),
        _SecondaryMetricTile(metric: metrics[2]),
      ],
    );
  }
}

class _SecondaryMetricTile extends StatelessWidget {
  const _SecondaryMetricTile({required this.metric});

  final _SummaryMetric metric;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.paddingM,
        vertical: AppDimensions.paddingS + 2,
      ),
      child: Row(
        children: [
          Icon(metric.icon, size: 18, color: metric.color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  metric.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    metric.value,
                    maxLines: 1,
                    softWrap: false,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: metric.color,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryMetric {
  final String title;
  final String value;
  final Color color;
  final IconData icon;

  const _SummaryMetric({
    required this.title,
    required this.value,
    required this.color,
    required this.icon,
  });
}
