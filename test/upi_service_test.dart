import 'package:flutter_test/flutter_test.dart';
import 'package:t_pay/services/upi_service.dart';

void main() {
  group('UpiService', () {
    test('parses standard UPI QR payload including merchant metadata', () {
      const qr =
          'upi://pay?pa=chai@okicici&pn=Chai%20Point&mc=5499&mode=02&orgid=159002&am=120.50&cu=INR&tn=Evening%20Tea';
      final parsed = UpiService.parseQrPayload(qr);

      expect(parsed, isNotNull);
      expect(parsed!.vpa, 'chai@okicici');
      expect(parsed.payeeName, 'Chai Point');
      expect(parsed.amount, 120.50);
      expect(parsed.note, 'Evening Tea');
      expect(parsed.merchantCode, '5499');
      expect(parsed.mode, '02');
      expect(parsed.orgId, '159002');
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

    test('keeps raw @ in pa and uses %20 for spaces', () {
      final uriString = UpiService.buildPaymentUriString(
        payeeVpa: 'shop@okaxis',
        payeeName: 'Corner Store',
        amount: 55,
        note: 'Evening Tea',
      );

      expect(uriString, contains('pa=shop@okaxis'));
      expect(uriString, isNot(contains('%40')));
      expect(uriString, contains('pn=Corner%20Store'));
      expect(uriString, contains('tn=Evening%20Tea'));
      expect(uriString, contains('am=55'));
      expect(uriString, contains('cu=INR'));
    });

    test('omits am when includeAmount is false', () {
      final uriString = UpiService.buildPaymentUriString(
        payeeVpa: 'friend@okicici',
        amount: 55,
        includeAmount: false,
      );

      expect(uriString, contains('pa=friend@okicici'));
      expect(uriString, isNot(contains('am=')));
    });
  });
}
