import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/time_range.dart';
import '../models/transaction_model.dart';
import '../state/tpay_controller.dart';
import '../utils/currency_formatter.dart';
import '../widgets/category_donut_chart.dart';
import '../widgets/slide_to_confirm.dart';
import '../widgets/spend_trend_chart.dart';
import '../widgets/surface_styles.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.controller,
  });

  final TPayController controller;

  Future<void> _showDeleteDataDialog(BuildContext context) async {
    final stats = await controller.getDataStats();
    if (!context.mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 18),
          child: GlassSurface(
            borderRadius: 28,
            blurSigma: 28,
            tintOpacity: 0.1,
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.error.withValues(alpha: 0.16),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.warning_amber_rounded,
                        color: theme.colorScheme.error,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Delete All Local Data?',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    'This will permanently erase ${stats.transactionCount} '
                    'transaction${stats.transactionCount == 1 ? '' : 's'} and '
                    'reset your ${stats.categoryCount} categories back to defaults '
                    '(Food, Needs, Gift, Misc).\n\n'
                    'This cannot be undone.',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                const SizedBox(height: 20),
                SlideToConfirm(
                  label: 'Slide right to delete all data',
                  confirmedLabel: 'All data erased',
                  onConfirmed: () async {
                    await controller.wipeAllData();
                    if (ctx.mounted) {
                      Navigator.of(ctx).pop();
                    }
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('All local t-pay data has been deleted.'),
                        ),
                      );
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showTransactionActions(
    BuildContext context,
    TransactionModel tx,
  ) async {
    if (tx.id == null) return;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          child: GlassSurface(
            borderRadius: 28,
            blurSigma: 30,
            tintOpacity: 0.16,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  title: Text(
                    '${tx.displayPayee} • ${CurrencyFormatter.format(tx.amount)}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${tx.categoryName} • ${DateFormat('dd MMM, hh:mm a').format(tx.createdAt)}',
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.check_circle_outline_rounded,
                    color: Color(0xFF34D399),
                  ),
                  title: const Text('Mark as Paid'),
                  onTap: () async {
                    Navigator.of(ctx).pop();
                    await controller.markTransactionStatus(
                      tx.id!,
                      PaymentStatus.completed,
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.cancel_outlined,
                    color: Color(0xFFFBBF24),
                  ),
                  title: const Text('Mark as Failed (exclude from total)'),
                  onTap: () async {
                    Navigator.of(ctx).pop();
                    await controller.markTransactionStatus(
                      tx.id!,
                      PaymentStatus.failed,
                    );
                  },
                ),
                ListTile(
                  leading: Icon(
                    Icons.delete_outline_rounded,
                    color: Theme.of(ctx).colorScheme.error,
                  ),
                  title: Text(
                    'Delete this entry',
                    style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                  ),
                  onTap: () async {
                    Navigator.of(ctx).pop();
                    await controller.deleteTransaction(tx.id!);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final breakdowns = controller.categoryBreakdowns;
        final buckets = controller.buildTrendBuckets();
        final topCategory = breakdowns.isNotEmpty ? breakdowns.first : null;

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 108),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header with logo & time window label
                Row(
                  children: [
                    const TPayBrandMark(size: 32),
                    const Spacer(),
                    Text(
                      controller.selectedRange.description,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Time Slicers: 1D, 1W, 1M, All
                SegmentedButton<TimeRange>(
                  showSelectedIcon: false,
                  segments: TimeRange.values
                      .map(
                        (range) => ButtonSegment<TimeRange>(
                          value: range,
                          label: Text(
                            range.shortLabel,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      )
                      .toList(),
                  selected: {controller.selectedRange},
                  onSelectionChanged: (selection) {
                    controller.setTimeRange(selection.first);
                  },
                ),
                const SizedBox(height: 16),

                // Total Paid summary glass bubble card
                GlassSurface(
                  padding: const EdgeInsets.all(22),
                  borderRadius: 28,
                  blurSigma: 24,
                  tintOpacity: 0.08,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Color(0xFF5EC962),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'TOTAL PAID (${controller.selectedRange.shortLabel.toUpperCase()})',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              letterSpacing: 1.2,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        CurrencyFormatter.format(controller.totalPaid),
                        style: theme.textTheme.displaySmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          _SummaryPill(
                            label: 'Payments',
                            value: '${controller.paidCount}',
                          ),
                          const SizedBox(width: 10),
                          _SummaryPill(
                            label: 'Average',
                            value: CurrencyFormatter.format(
                              controller.averagePaid,
                            ),
                          ),
                          if (topCategory != null) ...[
                            const SizedBox(width: 10),
                            Expanded(
                              child: _SummaryPill(
                                label: 'Top',
                                value: topCategory.categoryName,
                                dotColor: Color(topCategory.colorValue),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Spend by Category Donut Chart
                _GlassSectionCard(
                  title: 'By Category',
                  child: CategoryDonutChart(
                    breakdowns: breakdowns,
                    totalAmount: controller.totalPaid,
                  ),
                ),
                const SizedBox(height: 16),

                // Spend Trend Bar Chart
                _GlassSectionCard(
                  title: 'Spend Trend',
                  child: SpendTrendChart(buckets: buckets),
                ),
                const SizedBox(height: 16),

                // Recent Transactions
                _GlassSectionCard(
                  title: 'Transactions (${controller.transactions.length})',
                  child: controller.transactions.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          child: Center(
                            child: Text(
                              'No payments yet. Use the Pay tab to log & pay.',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: controller.transactions.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final tx = controller.transactions[index];
                            final isFailed = tx.status == PaymentStatus.failed;
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              onTap: () => _showTransactionActions(context, tx),
                              leading: CircleAvatar(
                                radius: 18,
                                backgroundColor:
                                    tx.categoryColor.withValues(alpha: 0.16),
                                child: Icon(
                                  Icons.payments_outlined,
                                  color: tx.categoryColor,
                                  size: 18,
                                ),
                              ),
                              title: Text(
                                tx.displayPayee,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  decoration: isFailed
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                              subtitle: Text(
                                '${tx.categoryName}'
                                '${tx.note != null ? ' • ${tx.note}' : ''}'
                                ' • ${DateFormat('dd MMM, HH:mm').format(tx.createdAt)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              trailing: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    CurrencyFormatter.format(tx.amount),
                                    style:
                                        theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      decoration: isFailed
                                          ? TextDecoration.lineThrough
                                          : null,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  _StatusBadge(status: tx.status),
                                ],
                              ),
                            );
                          },
                        ),
                ),
                const SizedBox(height: 18),

                // Danger Zone: Delete All Data
                GlassSurface(
                  padding: const EdgeInsets.all(20),
                  borderRadius: 26,
                  blurSigma: 24,
                  tintOpacity: 0.08,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.error,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Danger Zone',
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Wipe all saved transactions and custom categories from this device.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: NeoSurface(
                          borderRadius: 999,
                          tintOpacity: 0.08,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          onTap: () => _showDeleteDataDialog(context),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.delete_forever_rounded,
                                color: theme.colorScheme.error,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'Delete All Data',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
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

class _GlassSectionCard extends StatelessWidget {
  const _GlassSectionCard({
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GlassSurface(
      padding: const EdgeInsets.all(20),
      borderRadius: 26,
      blurSigma: 24,
      tintOpacity: 0.08,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _SummaryPill extends StatelessWidget {
  const _SummaryPill({
    required this.label,
    required this.value,
    this.dotColor,
  });

  final String label;
  final String value;
  final Color? dotColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return NeoSurface(
      borderRadius: 12,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (dotColor != null) ...[
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
              ],
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final PaymentStatus status;

  @override
  Widget build(BuildContext context) {
    final Color color;
    switch (status) {
      case PaymentStatus.completed:
        color = const Color(0xFF34D399);
      case PaymentStatus.initiated:
        color = const Color(0xFFFBBF24);
      case PaymentStatus.failed:
        color = Theme.of(context).colorScheme.error;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
