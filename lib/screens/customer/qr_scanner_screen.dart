
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../services/queue_service.dart';
import '../../theme/app_theme.dart';
import 'customer_shell.dart';

class QRScannerScreen extends StatefulWidget {
  const QRScannerScreen({super.key});

  @override
  State<QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<QRScannerScreen> {
  final MobileScannerController _controller =
  MobileScannerController();

  bool _scanned = false;

  Future<void> _processQR(String rawValue) async {
    if (_scanned) return;

    _scanned = true;
    await _controller.stop();

    String businessCode = rawValue.trim();

    if (businessCode.startsWith('QLESS:BUSINESS:')) {
      businessCode = businessCode.replaceFirst(
        'QLESS:BUSINESS:',
        '',
      ).trim();
    }

    if (businessCode.isEmpty) {
      await _resumeScanner(
        'The QR code does not contain a valid business code.',
      );
      return;
    }

    try {
      await QueueService.joinQueue(businessCode);

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => const CustomerShell(initialIndex: 1),
        ),
            (route) => false,
      );
    } catch (e) {
      await _resumeScanner(
        e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> _resumeScanner(String message) async {
    if (!mounted) return;

    setState(() {
      _scanned = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red.shade700,
      ),
    );

    await _controller.start();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Scan Business QR'),
        actions: [
          IconButton(
            onPressed: () => _controller.toggleTorch(),
            icon: const Icon(Icons.flashlight_on_outlined),
          ),
          IconButton(
            onPressed: () => _controller.switchCamera(),
            icon: const Icon(Icons.cameraswitch_outlined),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: (capture) {
              if (capture.barcodes.isEmpty) return;

              final value = capture.barcodes.first.rawValue;

              if (value != null) {
                _processQR(value);
              }
            },
          ),
          Center(
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                border: Border.all(
                  color: AppTheme.primary,
                  width: 4,
                ),
                borderRadius: BorderRadius.circular(22),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(24),
              color: Colors.black54,
              child: const Text(
                'Position the business QR code inside the frame',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                ),
              ),
            ),
          ),
          if (_scanned)
            Container(
              color: Colors.black54,
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
        ],
      ),
    );
  }
}
