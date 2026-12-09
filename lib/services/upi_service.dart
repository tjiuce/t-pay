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

  /// Parses a scanned UPI QR string (e.g. `upi://pay?pa=...&pn=...&am=...`).
  /// Returns `null` if the string is not a valid UPI payment payload.
  static UpiQrPayload? parseQrPayload(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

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

    final rawName = params['pn']?.trim();
    final rawAmount = params['am']?.trim();
    final rawNote = params['tn']?.trim();
    final rawMc = params['mc']?.trim();

    return UpiQrPayload(
      vpa: vpa,
      payeeName: (rawName == null || rawName.isEmpty) ? null : rawName,
      amount: rawAmount != null ? double.tryParse(rawAmount) : null,
      note: (rawNote == null || rawNote.isEmpty) ? null : rawNote,
      merchantCode: (rawMc == null || rawMc.isEmpty) ? null : rawMc,
    );
  }

  static bool isValidVpa(String value) {
    final v = value.trim();
    if (v.isEmpty || v.contains(' ')) return false;
    final parts = v.split('@');
    return parts.length == 2 && parts[0].isNotEmpty && parts[1].isNotEmpty;
  }

  /// Builds a standard NPCI `upi://pay` URI with amount pre-filled.
  static Uri buildPaymentUri({
    required String payeeVpa,
    String? payeeName,
    required double amount,
    String? note,
    String? merchantCode,
    String scheme = 'upi',
  }) {
    final cleanVpa = payeeVpa.trim();
    final cleanName = (payeeName != null && payeeName.trim().isNotEmpty)
        ? payeeName.trim()
        : cleanVpa.split('@').first;
    final formattedAmount = amount.toStringAsFixed(2);

    final queryParams = <String, String>{
      'pa': cleanVpa,
      'pn': cleanName,
      'am': formattedAmount,
      'cu': 'INR',
      if (note != null && note.trim().isNotEmpty) 'tn': note.trim(),
      if (merchantCode != null && merchantCode.trim().isNotEmpty)
        'mc': merchantCode.trim(),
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
          'UPI app launch is supported on Android & iOS. Expense was saved locally.',
    );
  }
}
