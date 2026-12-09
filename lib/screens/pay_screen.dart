import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../services/upi_service.dart';
import '../state/tpay_controller.dart';
import '../utils/currency_formatter.dart';
import '../widgets/add_category_sheet.dart';
import '../widgets/category_chip_grid.dart';
import '../widgets/qr_scanner_screen.dart';
import '../widgets/surface_styles.dart';

class PayScreen extends StatefulWidget {
  const PayScreen({
    super.key,
    required this.controller,
  });

  final TPayController controller;

  @override
  State<PayScreen> createState() => _PayScreenState();
}

class _PayScreenState extends State<PayScreen> {
  final _amountController = TextEditingController();
  final _vpaController = TextEditingController();
  final _payeeNameController = TextEditingController();
  final _noteController = TextEditingController();

  bool _isEditCategories = false;
  bool _isSubmitting = false;
  String? _scannedMerchantCode;

  @override
  void dispose() {
    _amountController.dispose();
    _vpaController.dispose();
    _payeeNameController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _scanQr() async {
    final result = await Navigator.of(context).push<UpiQrPayload>(
      MaterialPageRoute(builder: (_) => const QrScannerScreen()),
    );
    if (result == null || !mounted) return;

    setState(() {
      _vpaController.text = result.vpa;
      _payeeNameController.text = result.payeeName ?? '';
      if (result.amount != null && result.amount! > 0) {
        _amountController.text =
            result.amount! == result.amount!.truncateToDouble()
                ? result.amount!.toStringAsFixed(0)
                : result.amount!.toStringAsFixed(2);
      }
      if (result.note != null && _noteController.text.trim().isEmpty) {
        _noteController.text = result.note!;
      }
      _scannedMerchantCode = result.merchantCode;
    });
  }

  Future<void> _handleAddCategory() async {
    final input = await showAddCategorySheet(context);
    if (input == null || !mounted) return;

    try {
      await widget.controller.addCategory(
        name: input.name,
        iconKey: input.iconKey,
        colorValue: input.colorValue,
      );
    } on StateError catch (e) {
      if (!mounted) return;
      _showSnack(e.message);
    }
  }

  Future<void> _handleDeleteCategory(CategoryModel cat) async {
    if (cat.id == null) return;
    if (widget.controller.categories.length <= 1) {
      _showSnack('Keep at least one category.');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete category?'),
        content: Text(
          'Remove "${cat.name}" from quick categories? Past transactions will still keep their "${cat.name}" label in graphs.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await widget.controller.deleteCategory(cat.id!);
    }
  }

  Future<void> _handlePay() async {
    final rawAmount = _amountController.text.trim();
    final amount = double.tryParse(rawAmount);
    if (!UpiService.isValidAmount(amount)) {
      _showSnack('Enter a valid amount between ₹1 and ₹10,00,000.');
      return;
    }

    final category = widget.controller.selectedCategory;
    if (category == null) {
      _showSnack('Add or select a category first.');
      return;
    }

    final vpa = _vpaController.text.trim();
    if (vpa.isNotEmpty && !UpiService.isValidVpa(vpa)) {
      _showSnack(
        'Enter a valid UPI ID (example: shop@okicici) or scan a QR code.',
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final result = await widget.controller.recordAndPay(
        amount: amount!,
        category: category,
        payeeVpa: vpa,
        payeeName: _payeeNameController.text,
        note: _noteController.text,
        merchantCode: _scannedMerchantCode,
      );

      if (!mounted) return;

      _amountController.clear();
      _noteController.clear();
      _scannedMerchantCode = null;

      if (!result.launchResult.launched &&
          result.launchResult.message != null) {
        _showSnack(result.launchResult.message!);
      } else {
        _showPostPayStatusSheet(result.transaction);
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _showPostPayStatusSheet(TransactionModel tx) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 6),
        content: Text(
          'Saved ${CurrencyFormatter.format(tx.amount)} in ${tx.categoryName}. Payment done?',
        ),
        action: SnackBarAction(
          label: 'Mark Paid',
          onPressed: () {
            if (tx.id != null) {
              widget.controller
                  .markTransactionStatus(tx.id!, PaymentStatus.completed);
            }
          },
        ),
      ),
    );
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _addQuickAmount(int delta) {
    final current = double.tryParse(_amountController.text.trim()) ?? 0;
    final next = (current + delta).clamp(0, UpiService.maxSinglePayment);
    _amountController.text = next == next.truncateToDouble()
        ? next.toStringAsFixed(0)
        : next.toStringAsFixed(2);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = widget.controller;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 108),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Brand logo + UPI App Selector
                Row(
                  children: [
                    const TPayBrandMark(size: 34, showSubtitle: true),
                    const Spacer(),
                    SegmentedButton<UpiAppTarget>(
                      showSelectedIcon: false,
                      style: const ButtonStyle(
                        visualDensity: VisualDensity.compact,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      segments: const [
                        ButtonSegment(
                          value: UpiAppTarget.gpay,
                          label: Text('GPay'),
                        ),
                        ButtonSegment(
                          value: UpiAppTarget.chooser,
                          label: Text('Any UPI'),
                        ),
                      ],
                      selected: {controller.preferredApp},
                      onSelectionChanged: (selection) {
                        controller.setPreferredApp(selection.first);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Frosted Glass Amount Input Card
                GlassSurface(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                  borderRadius: 24,
                  child: Column(
                    children: [
                      Text(
                        'ENTER AMOUNT',
                        style: theme.textTheme.labelSmall?.copyWith(
                          letterSpacing: 1.4,
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '₹',
                            style: theme.textTheme.displaySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 4),
                          IntrinsicWidth(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minWidth: 90),
                              child: TextField(
                                controller: _amountController,
                                autofocus: true,
                                textAlign: TextAlign.center,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(
                                    RegExp(r'^\d{0,7}(\.\d{0,2})?'),
                                  ),
                                ],
                                style: theme.textTheme.displayMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                                decoration: InputDecoration(
                                  filled: false,
                                  hintText: '0',
                                  hintStyle:
                                      theme.textTheme.displayMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: theme.colorScheme.onSurfaceVariant
                                        .withValues(alpha: 0.35),
                                  ),
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  isDense: true,
                                ),
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [50, 100, 200, 500].map((amt) {
                          return NeoSurface(
                            borderRadius: 12,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            onTap: () => _addQuickAmount(amt),
                            child: Text(
                              '+₹$amt',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Category Section
                Row(
                  children: [
                    Text(
                      'Category',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () {
                        setState(() => _isEditCategories = !_isEditCategories);
                      },
                      icon: Icon(
                        _isEditCategories
                            ? Icons.check_rounded
                            : Icons.edit_outlined,
                        size: 16,
                      ),
                      label: Text(_isEditCategories ? 'Done' : 'Manage'),
                      style: TextButton.styleFrom(
                        foregroundColor: theme.colorScheme.onSurfaceVariant,
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                CategoryChipGrid(
                  categories: controller.categories,
                  selectedCategoryId: controller.selectedCategoryId,
                  isEditMode: _isEditCategories,
                  onSelect: (cat) {
                    if (cat.id != null) controller.selectCategory(cat.id!);
                  },
                  onAddPressed: _handleAddCategory,
                  onDeleteCategory: _handleDeleteCategory,
                ),
                const SizedBox(height: 20),

                // Frosted Glass Payee & QR Card
                GlassSurface(
                  padding: const EdgeInsets.all(16),
                  borderRadius: 22,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Pay To',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          NeoSurface(
                            borderRadius: 12,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            onTap: _scanQr,
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.qr_code_scanner_rounded,
                                  size: 16,
                                  color: Colors.white,
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'Scan QR',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _vpaController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          labelText: 'UPI ID (e.g. shop@okicici)',
                          hintText: 'Scan shop QR or type UPI ID',
                          prefixIcon:
                              const Icon(Icons.alternate_email_rounded),
                          suffixIcon: _vpaController.text.isNotEmpty
                              ? IconButton(
                                  onPressed: () {
                                    setState(() {
                                      _vpaController.clear();
                                      _payeeNameController.clear();
                                      _scannedMerchantCode = null;
                                    });
                                  },
                                  icon: const Icon(Icons.clear_rounded),
                                )
                              : null,
                          isDense: true,
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                      if (_payeeNameController.text.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFF10B981).withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.verified_user_outlined,
                                size: 14,
                                color: Color(0xFF34D399),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Payee: ${_payeeNameController.text}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: const Color(0xFF34D399),
                                    fontWeight: FontWeight.w600,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (controller.recentPayees.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 36,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: controller.recentPayees.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 8),
                            itemBuilder: (context, index) {
                              final payee = controller.recentPayees[index];
                              final isCurrent =
                                  _vpaController.text.trim().toLowerCase() ==
                                      payee.vpa.toLowerCase();
                              return NeoSurface(
                                selected: isCurrent,
                                borderRadius: 10,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                onTap: () {
                                  setState(() {
                                    _vpaController.text = payee.vpa;
                                    _payeeNameController.text =
                                        payee.name ?? '';
                                    _scannedMerchantCode = null;
                                  });
                                },
                                child: Text(
                                  payee.displayLabel,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: isCurrent
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: isCurrent
                                        ? theme.colorScheme.onPrimary
                                        : theme.colorScheme.onSurface,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      TextField(
                        controller: _noteController,
                        textCapitalization: TextCapitalization.sentences,
                        maxLength: 50,
                        decoration: const InputDecoration(
                          labelText: 'Note (optional)',
                          hintText: 'e.g. Lunch, Groceries',
                          prefixIcon: Icon(Icons.notes_rounded),
                          isDense: true,
                          counterText: '',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Tactile Neumorphic Primary CTA
                NeoSurface(
                  selected: true,
                  borderRadius: 18,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  onTap: _isSubmitting ? null : _handlePay,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_isSubmitting)
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Color(0xFF050507),
                          ),
                        )
                      else
                        const Icon(
                          Icons.arrow_forward_rounded,
                          color: Color(0xFF050507),
                        ),
                      const SizedBox(width: 8),
                      Text(
                        _payButtonLabel(),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF050507),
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

  String _payButtonLabel() {
    final amount = double.tryParse(_amountController.text.trim());
    final targetLabel =
        widget.controller.preferredApp == UpiAppTarget.gpay ? 'GPay' : 'UPI';
    if (amount != null && amount > 0) {
      return 'Save & Pay ${CurrencyFormatter.format(amount)} via $targetLabel';
    }
    return 'Save & Pay via $targetLabel';
  }
}
