import 'package:flutter_test/flutter_test.dart';
import 'package:t_pay/services/upi_service.dart';

void main() {
  group('UpiService', () {
    test('parses standard UPI QR payload', () {
      const qr =
          'upi://pay?pa=chai@okicici&pn=Chai%20Point&mc=5499&am=120.50&cu=INR&tn=Evening%20Tea';
      final parsed = UpiService.parseQrPayload(qr);

      expect(parsed, isNotNull);
      expect(parsed!.vpa, 'chai@okicici');
      expect(parsed.payeeName, 'Chai Point');
      expect(parsed.amount, 120.50);
      expect(parsed.note, 'Evening Tea');
      expect(parsed.merchantCode, '5499');
    });

    test('parses bare UPI VPA string', () {
      final parsed = UpiService.parseQrPayload('alex@ybl');
      expect(parsed, isNotNull);
      expect(parsed!.vpa, 'alex@ybl');
      expect(parsed.payeeName, isNull);
    });

    test('rejects invalid QR strings and malformed VPAs', () {
      expect(UpiService.parseQrPayload('https://example.com'), isNull);
      expect(UpiService.parseQrPayload('not-a-vpa'), isNull);
      expect(UpiService.parseQrPayload('upi://pay?pn=NoVpa'), isNull);
      final negativeAmt = UpiService.parseQrPayload('upi://pay?pa=ab@ok&am=-50');
      expect(negativeAmt, isNotNull);
      expect(negativeAmt!.amount, isNull);
      expect(UpiService.isValidVpa('bad vpa@okicici'), isFalse);
      expect(UpiService.isValidVpa('x@y'), isFalse);
    });

    test('sanitizes control characters and validates payment amounts', () {
      expect(UpiService.sanitizeText('  Coffee\n\r\t '), 'Coffee');
      expect(UpiService.sanitizeText('   '), isNull);
      expect(UpiService.isValidAmount(100), isTrue);
      expect(UpiService.isValidAmount(0), isFalse);
      expect(UpiService.isValidAmount(-10), isFalse);
      expect(UpiService.isValidAmount(double.nan), isFalse);
      expect(UpiService.isValidAmount(2000000), isFalse);
    });

    test('builds valid upi://pay URI with amount formatted to 2 decimals', () {
      final uri = UpiService.buildPaymentUri(
        payeeVpa: 'shop@okaxis',
        payeeName: 'Corner Store',
        amount: 250,
        note: 'Food',
      );

      expect(uri.scheme, 'upi');
      expect(uri.host, 'pay');
      expect(uri.queryParameters['pa'], 'shop@okaxis');
      expect(uri.queryParameters['pn'], 'Corner Store');
      expect(uri.queryParameters['am'], '250.00');
      expect(uri.queryParameters['cu'], 'INR');
      expect(uri.queryParameters['tn'], 'Food');
    });
  });
}
