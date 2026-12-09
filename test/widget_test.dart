import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:t_pay/data/app_database.dart';
import 'package:t_pay/main.dart';
import 'package:t_pay/services/upi_service.dart';
import 'package:t_pay/state/tpay_controller.dart';
import 'package:t_pay/widgets/slide_to_confirm.dart';

class _FakeUpiService extends UpiService {
  UpiAppTarget? lastTarget;
  double? lastAmount;
  String? lastVpa;
  bool? lastIncludeAmount;

  @override
  Future<UpiLaunchResult> launchPayment({
    required String payeeVpa,
    String? payeeName,
    required double amount,
    String? note,
    String? merchantCode,
    String? mode,
    String? orgId,
    String? purpose,
    UpiAppTarget target = UpiAppTarget.gpay,
    bool includeAmount = true,
  }) async {
    lastTarget = target;
    lastAmount = amount;
    lastVpa = payeeVpa;
    lastIncludeAmount = includeAmount;
    return const UpiLaunchResult(launched: true);
  }
}

void main() {
  sqfliteFfiInit();

  Future<({TPayController controller, _FakeUpiService upi, AppDatabase db})>
      createTestHarness() async {
    final db = AppDatabase(
      databaseFactoryOverride: databaseFactoryFfiNoIsolate,
      customDbPath: inMemoryDatabasePath,
    );
    final upi = _FakeUpiService();
    final controller = TPayController(database: db, upiService: upi);
    await controller.initialize();
    return (controller: controller, upi: upi, db: db);
  }

  testWidgets('Pay flow saves transaction, launches UPI, and updates Dashboard',
      (WidgetTester tester) async {
    final harness = await createTestHarness();
    addTearDown(harness.db.close);

    await tester.pumpWidget(TPayApp(controller: harness.controller));
    await tester.pumpAndSettle();

    expect(find.text('Scan QR'), findsOneWidget);
    expect(find.text('Upload QR'), findsOneWidget);
    expect(find.text('Food'), findsOneWidget);
    expect(find.text('Needs'), findsOneWidget);
    expect(find.text('Gift'), findsOneWidget);
    expect(find.text('Misc'), findsOneWidget);
    expect(find.text('Add'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '250');
    await tester.enterText(
      find.widgetWithText(TextField, 'UPI ID (e.g. shop@okicici)'),
      'cafe@okicici',
    );
    await tester.pump();

    await tester.ensureVisible(find.text('Needs'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Needs'));
    await tester.pump();

    final payButton = find.textContaining('Save & Pay');
    await tester.ensureVisible(payButton);
    await tester.tap(payButton);
    await tester.pumpAndSettle();

    expect(harness.upi.lastAmount, 250);
    expect(harness.upi.lastVpa, 'cafe@okicici');
    expect(harness.upi.lastTarget, UpiAppTarget.gpay);
    expect(harness.upi.lastIncludeAmount, isTrue);

    await tester.tap(find.text('Dashboard'));
    await tester.pumpAndSettle();

    expect(find.text('1D'), findsOneWidget);
    expect(find.text('1W'), findsOneWidget);
    expect(find.text('1M'), findsOneWidget);
    expect(find.text('All'), findsOneWidget);
    expect(find.text('₹250'), findsAtLeastNWidgets(1));
    expect(find.text('Needs'), findsAtLeastNWidgets(2));
  });

  testWidgets('SlideToConfirm requires full slide and ignores short drags',
      (WidgetTester tester) async {
    var confirmed = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 300,
              child: SlideToConfirm(
                label: 'Slide right to delete all data',
                onConfirmed: () => confirmed = true,
              ),
            ),
          ),
        ),
      ),
    );

    final thumb = find.byIcon(Icons.keyboard_double_arrow_right_rounded);

    await tester.drag(thumb, const Offset(80, 0));
    await tester.pumpAndSettle();
    expect(confirmed, isFalse);

    await tester.drag(thumb, const Offset(280, 0));
    await tester.pumpAndSettle();
    expect(confirmed, isTrue);
  });
}
