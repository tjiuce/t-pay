import 'dart:io';

import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

enum UpiAppTarget {
  gpay('gpay', 'Google Pay'),
  chooser('chooser', 'Any UPI App');

  const UpiAppTarget(this.id, this.label);
  final String id;
  final String label;
}

class UpiQrPayload {
  const UpiQrPayload({
    required this.vpa,
    this.payeeName,
    this.amount,
    this.note,
    this.merchantCode,
  });

  final String vpa;
  final String? payeeName;
  final double? amount;
  final String? note;
  final String? merchantCode;
}

class UpiLaunchResult {
  const UpiLaunchResult({
    required this.launched,
    this.message,
  });

  final bool launched;
  final String? message;
}

class UpiService {
  static const String gpayAndroidPackage =
      'com.google.android.apps.nbu.paisa.user';
  static const double maxSinglePayment = 1000000;

  static final RegExp _vpaPattern = RegExp(
    r'^[a-zA-Z0-9._-]{2,256}@[a-zA-Z0-9.-]{2,64}$',
  );
  static final RegExp _controlChars = RegExp(r'[\x00-\x1F\x7F]');
  static final RegExp _merchantCodePattern = RegExp(r'^[0-9]{4}$');

  /// Strips ASCII control characters and truncates strings to [maxLength].
  static String? sanitizeText(String? input, {int maxLength = 80}) {
    if (input == null) return null;
    final cleaned = input.replaceAll(_controlChars, '').trim();
    if (cleaned.isEmpty) return null;
    return cleaned.length <= maxLength
        ? cleaned
        : cleaned.substring(0, maxLength);
  }

  static bool isValidAmount(double? amount) {
    return amount != null &&
        amount.isFinite &&
        amount > 0 &&
        amount <= maxSinglePayment;
  }

  /// Parses a scanned UPI QR string (e.g. `upi://pay?pa=...&pn=...&am=...`).
  /// Rejects non-UPI schemes, malformed VPAs, and invalid numeric amounts.
  static UpiQrPayload? parseQrPayload(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed.length > 2048) return null;

    Uri? uri;
    try {
      uri = Uri.parse(trimmed);
    } catch (_) {
      return null;
    }

    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'upi' && scheme != 'tez') {
      if (isValidVpa(trimmed)) {
        return UpiQrPayload(vpa: trimmed);
      }
      return null;
    }

    final params = <String, String>{};
    uri.queryParameters.forEach((key, value) {
      params[key.toLowerCase()] = value;
    });

    final vpa = params['pa']?.trim() ?? '';
    if (!isValidVpa(vpa)) return null;

    final rawAmount = params['am']?.trim();
    final parsedAmount = rawAmount != null ? double.tryParse(rawAmount) : null;
    final safeAmount =
        (parsedAmount != null && isValidAmount(parsedAmount))
            ? parsedAmount
            : null;

    final rawMc = params['mc']?.trim();
    final safeMc =
        (rawMc != null && _merchantCodePattern.hasMatch(rawMc)) ? rawMc : null;

    return UpiQrPayload(
      vpa: vpa,
      payeeName: sanitizeText(params['pn'], maxLength: 60),
      amount: safeAmount,
      note: sanitizeText(params['tn'], maxLength: 50),
      merchantCode: safeMc,
    );
  }

  static bool isValidVpa(String value) {
    final v = value.trim();
    if (v.isEmpty || v.contains(' ')) return false;
    return _vpaPattern.hasMatch(v);
  }

  /// Builds a standard NPCI `upi://pay` URI with sanitized parameters and
  /// amount pre-filled. Intentionally omits stale merchant `sign` parameters
  /// whenever an amount is supplied by the user.
  static Uri buildPaymentUri({
    required String payeeVpa,
    String? payeeName,
    required double amount,
    String? note,
    String? merchantCode,
    String scheme = 'upi',
  }) {
    if (!isValidVpa(payeeVpa)) {
      throw ArgumentError('Invalid UPI ID format.');
    }
    if (!isValidAmount(amount)) {
      throw ArgumentError('Invalid payment amount.');
    }

    final cleanVpa = payeeVpa.trim();
    final cleanName =
        sanitizeText(payeeName, maxLength: 60) ?? cleanVpa.split('@').first;
    final cleanNote = sanitizeText(note, maxLength: 50);
    final cleanMc = (merchantCode != null &&
            _merchantCodePattern.hasMatch(merchantCode.trim()))
        ? merchantCode.trim()
        : null;

    final queryParams = <String, String>{
      'pa': cleanVpa,
      'pn': cleanName,
      'am': amount.toStringAsFixed(2),
      'cu': 'INR',
      'tn': ?cleanNote,
      'mc': ?cleanMc,
    };

    return Uri(
      scheme: scheme,
      host: scheme == 'tez' ? 'upi' : 'pay',
      path: scheme == 'tez' ? '/pay' : '',
      queryParameters: queryParams,
    );
  }

  /// Launches the selected UPI app with the payment URI pre-filled.
  Future<UpiLaunchResult> launchPayment({
    required String payeeVpa,
    String? payeeName,
    required double amount,
    String? note,
    String? merchantCode,
    UpiAppTarget target = UpiAppTarget.gpay,
  }) async {
    final upiUri = buildPaymentUri(
      payeeVpa: payeeVpa,
      payeeName: payeeName,
      amount: amount,
      note: note,
      merchantCode: merchantCode,
    );

    if (kIsWeb) {
      final launched = await launchUrl(
        upiUri,
        mode: LaunchMode.externalApplication,
      );
      return UpiLaunchResult(
        launched: launched,
        message: launched
            ? null
            : 'Could not open a UPI app from this browser.',
      );
    }

    if (Platform.isAndroid) {
      if (target == UpiAppTarget.gpay) {
        try {
          final intent = AndroidIntent(
            action: 'action_view',
            data: upiUri.toString(),
            package: gpayAndroidPackage,
          );
          await intent.launch();
          return const UpiLaunchResult(launched: true);
        } catch (_) {
          // Fall back to system UPI chooser.
        }
      }

      try {
        final launched = await launchUrl(
          upiUri,
          mode: LaunchMode.externalApplication,
        );
        if (launched) {
          return const UpiLaunchResult(launched: true);
        }
      } catch (_) {}

      return const UpiLaunchResult(
        launched: false,
        message:
            'No UPI app found on this device. Expense was still saved in t-pay.',
      );
    }

    if (Platform.isIOS) {
      if (target == UpiAppTarget.gpay) {
        final tezUri = buildPaymentUri(
          payeeVpa: payeeVpa,
          payeeName: payeeName,
          amount: amount,
          note: note,
          merchantCode: merchantCode,
          scheme: 'tez',
        );
        if (await canLaunchUrl(tezUri)) {
          final launched = await launchUrl(
            tezUri,
            mode: LaunchMode.externalApplication,
          );
          if (launched) return const UpiLaunchResult(launched: true);
        }
      }

      if (await canLaunchUrl(upiUri)) {
        final launched = await launchUrl(
          upiUri,
          mode: LaunchMode.externalApplication,
        );
        if (launched) return const UpiLaunchResult(launched: true);
      }

      return const UpiLaunchResult(
        launched: false,
        message:
            'No UPI app available on this device. Expense was still saved in t-pay.',
      );
    }

    return const UpiLaunchResult(
      launched: false,
      message:
          'Saved locally! UPI apps launch automatically on Android & iOS.',
    );
  }
}
