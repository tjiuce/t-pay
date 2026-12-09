import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../services/upi_service.dart';

bool get supportsMobileQrTools =>
    !kIsWeb && (Platform.isAndroid || Platform.isIOS || Platform.isMacOS);

// Decodes a UPI QR code from a gallery image file on Android, iOS, or macOS.
Future<UpiQrPayload?> decodeQrFromImagePath(String imagePath) async {
  if (!supportsMobileQrTools) return null;
  final controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
  );
  try {
    final capture = await controller.analyzeImage(
      imagePath,
      formats: const [BarcodeFormat.qrCode],
    );
    if (capture == null) return null;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw == null) continue;
      final parsed = UpiService.parseQrPayload(raw);
      if (parsed != null) return parsed;
    }
    return null;
  } finally {
    await controller.dispose();
  }
}

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  MobileScannerController? _scannerController;
  final TextEditingController _manualQrController = TextEditingController();
  bool _handled = false;
  bool _torchOn = false;

  bool get _supportsCameraScanner =>
      kIsWeb || Platform.isAndroid || Platform.isIOS || Platform.isMacOS;

  @override
  void initState() {
    super.initState();
    if (_supportsCameraScanner) {
      _scannerController = MobileScannerController(
        detectionSpeed: DetectionSpeed.noDuplicates,
        formats: const [BarcodeFormat.qrCode],
      );
    }
  }

  @override
  void dispose() {
    _scannerController?.dispose();
    _manualQrController.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;

    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw == null) continue;
      final parsed = UpiService.parseQrPayload(raw);
      if (parsed != null) {
        _handled = true;
        Navigator.of(context).pop(parsed);
        return;
      }
    }
  }

  Future<void> _pickFromGallery() async {
    if (!supportsMobileQrTools) return;
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery);
    if (file == null || !mounted) return;

    final parsed = await decodeQrFromImagePath(file.path);
    if (!mounted) return;
    if (parsed == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No valid UPI QR found in that image.'),
        ),
      );
      return;
    }
    _handled = true;
    Navigator.of(context).pop(parsed);
  }

  void _submitManualPayload(String raw) {
    final parsed = UpiService.parseQrPayload(raw);
    if (parsed == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invalid UPI QR string. Expected upi://pay?pa=...'),
        ),
      );
      return;
    }
    Navigator.of(context).pop(parsed);
  }

  @override
  Widget build(BuildContext context) {
    if (!_supportsCameraScanner) {
      return Scaffold(
        appBar: AppBar(title: const Text('QR Reader')),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Camera and image QR decoding run on Android and iOS. '
                'On desktop, paste a UPI QR payload or load a sample below:',
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _manualQrController,
                decoration: const InputDecoration(
                  labelText: 'UPI QR string',
                  hintText: 'upi://pay?pa=chai@okicici&pn=Chai%20Point',
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF050507),
                ),
                onPressed: () =>
                    _submitManualPayload(_manualQrController.text),
                child: const Text(
                  'Use QR String',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => _submitManualPayload(
                  'upi://pay?pa=chaipoint@okicici&pn=Chai%20Point&mc=5499',
                ),
                child: const Text('Use Sample Merchant QR'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Scan UPI QR'),
        actions: [
          IconButton(
            tooltip: 'Upload QR from gallery',
            onPressed: _pickFromGallery,
            icon: const Icon(Icons.photo_library_outlined),
          ),
          IconButton(
            tooltip: 'Toggle flash',
            onPressed: () async {
              await _scannerController?.toggleTorch();
              if (mounted) {
                setState(() => _torchOn = !_torchOn);
              }
            },
            icon: Icon(
              _torchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
            ),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _scannerController!,
            onDetect: _onDetect,
          ),
          Center(
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFF5EC962),
                  width: 2.5,
                ),
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 36,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                  ),
                  onPressed: _pickFromGallery,
                  icon: const Icon(Icons.upload_rounded),
                  label: const Text('Upload QR Image'),
                ),
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF27272A)),
                  ),
                  child: const Text(
                    'Point at any UPI QR code or upload a screenshot',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white),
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
