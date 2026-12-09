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
    this.mode,
    this.orgId,
    this.purpose,
  });

  final String vpa;
  final String? payeeName;
  final double? amount;
  final String? note;
  final String? merchantCode;
  final String? mode;
  final String? orgId;
  final String? purpose;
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

  // Parses scanned or uploaded UPI QR payloads and rejects invalid schemes/VPAs.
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
      mode: sanitizeText(params['mode'], maxLength: 8),
      orgId: sanitizeText(params['orgid'], maxLength: 16),
      purpose: sanitizeText(params['purpose'], maxLength: 16),
    );
  }

  static bool isValidVpa(String value) {
    final v = value.trim();
    if (v.isEmpty || v.contains(' ')) return false;
    return _vpaPattern.hasMatch(v);
  }

  // Builds a upi://pay string directly without percent-encoding '@' in `pa`
  // or turning spaces into '+', which causes some UPI apps to truncate or reject IDs.
  static String buildPaymentUriString({
    required String payeeVpa,
    String? payeeName,
    double? amount,
    String? note,
    String? merchantCode,
    String? mode,
    String? orgId,
    String? purpose,
    String scheme = 'upi',
    bool includeAmount = true,
  }) {
    if (!isValidVpa(payeeVpa)) {
      throw ArgumentError('Invalid UPI ID format.');
    }
    if (includeAmount && !isValidAmount(amount)) {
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

    final parts = <String>[
      'pa=$cleanVpa',
      'pn=${Uri.encodeComponent(cleanName)}',
      if (includeAmount && amount != null) 'am=${_formatAmountParam(amount)}',
      'cu=INR',
      if (cleanNote != null) 'tn=${Uri.encodeComponent(cleanNote)}',
      if (cleanMc != null) 'mc=$cleanMc',
      if (mode != null && mode.isNotEmpty) 'mode=${Uri.encodeComponent(mode)}',
      if (orgId != null && orgId.isNotEmpty)
        'orgid=${Uri.encodeComponent(orgId)}',
      if (purpose != null && purpose.isNotEmpty)
        'purpose=${Uri.encodeComponent(purpose)}',
    ];

    final prefix = scheme == 'tez' ? 'tez://upi/pay' : '$scheme://pay';
    return '$prefix?${parts.join('&')}';
  }

  static Uri buildPaymentUri({
    required String payeeVpa,
    String? payeeName,
    double? amount,
    String? note,
    String? merchantCode,
    String? mode,
    String? orgId,
    String? purpose,
    String scheme = 'upi',
    bool includeAmount = true,
  }) {
    return Uri.parse(
      buildPaymentUriString(
        payeeVpa: payeeVpa,
        payeeName: payeeName,
        amount: amount,
        note: note,
        merchantCode: merchantCode,
        mode: mode,
        orgId: orgId,
        purpose: purpose,
        scheme: scheme,
        includeAmount: includeAmount,
      ),
    );
  }

  static String _formatAmountParam(double amount) {
    final fixed = amount.toStringAsFixed(2);
    return fixed.endsWith('.00') ? fixed.substring(0, fixed.length - 3) : fixed;
  }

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
    final upiString = buildPaymentUriString(
      payeeVpa: payeeVpa,
      payeeName: payeeName,
      amount: amount,
      note: note,
      merchantCode: merchantCode,
      mode: mode,
      orgId: orgId,
      purpose: purpose,
      includeAmount: includeAmount,
    );
    final upiUri = Uri.parse(upiString);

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
            data: upiString,
            package: gpayAndroidPackage,
          );
          await intent.launch();
          return const UpiLaunchResult(launched: true);
        } catch (_) {
          // Fall back to the system UPI chooser if GPay is unavailable.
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
            'No UPI app found on this phone. Expense was saved locally.',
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
          mode: mode,
          orgId: orgId,
          purpose: purpose,
          scheme: 'tez',
          includeAmount: includeAmount,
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
            'No UPI app found on this phone. Expense was saved locally.',
      );
    }

    return const UpiLaunchResult(
      launched: false,
      message:
          'Saved locally. UPI apps launch automatically on Android and iOS.',
    );
  }
}
