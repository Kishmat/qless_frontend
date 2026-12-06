
import 'package:flutter/material.dart';

import '../../services/business_profile_service.dart';
import '../../theme/app_theme.dart';

import 'dart:io';
import 'dart:ui' as ui;

import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

class BusinessProfileScreen extends StatefulWidget {
  const BusinessProfileScreen({super.key});

  @override
  State<BusinessProfileScreen> createState() =>
      _BusinessProfileScreenState();
}

class _BusinessProfileScreenState
    extends State<BusinessProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _categoryController = TextEditingController();
  final _addressController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _phoneController = TextEditingController();
  final _openingHoursController = TextEditingController();
  final _serviceTimeController = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;
  bool _isDownloadingQr = false;

  String _businessCode = '';
  String _approvalStatus = '';
  String _queueStatus = '';



  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  String get _qrData {
    return 'QLESS:BUSINESS:$_businessCode';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    _addressController.dispose();
    _descriptionController.dispose();
    _phoneController.dispose();
    _openingHoursController.dispose();
    _serviceTimeController.dispose();
    super.dispose();
  }


  Future<void> _downloadQrCode() async {
    if (_businessCode.isEmpty) {
      _showMessage(
        'Business QR code is not available.',
        isError: true,
      );
      return;
    }

    setState(() {
      _isDownloadingQr = true;
    });

    try {
      const double width = 1200;
      const double height = 1500;

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);

      final fullRect = const Rect.fromLTWH(
        0, 0, width, height,
      );

      // Background gradient
      final backgroundPaint = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFE4F2F0),
            Color(0xFFF4F7F8),
            Color(0xFFDCEFEB),
          ],
        ).createShader(fullRect);

      canvas.drawRect(fullRect, backgroundPaint);

      // Main white card
      final cardRect = RRect.fromRectAndRadius(
        const Rect.fromLTWH(60, 60, 1080, 1380),
        const Radius.circular(55),
      );

      canvas.drawShadow(
        Path()..addRRect(cardRect),
        Colors.black.withValues(alpha: 0.15),
        25,
        true,
      );

      canvas.drawRRect(
        cardRect,
        Paint()..color = Colors.white,
      );

      // Small decorative circles
      final decorationPaint = Paint()
        ..color = const Color(0xFF087E78)
            .withValues(alpha: 0.12);

      canvas.drawCircle(
        const Offset(160, 170),
        45,
        decorationPaint,
      );

      canvas.drawCircle(
        const Offset(1040, 170),
        45,
        decorationPaint,
      );

      canvas.drawCircle(
        const Offset(150, 1250),
        25,
        decorationPaint,
      );

      canvas.drawCircle(
        const Offset(1050, 1250),
        25,
        decorationPaint,
      );

      // Helper for centered text
      void drawText(
          String text, {
            required double y,
            required double fontSize,
            required Color color,
            FontWeight weight = FontWeight.normal,
            double maxWidth = 1000,
          }) {
        final textPainter = TextPainter(
          text: TextSpan(
            text: text,
            style: TextStyle(
              fontSize: fontSize,
              color: color,
              fontWeight: weight,
              letterSpacing: 1,
            ),
          ),
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.center,
        );

        textPainter.layout(maxWidth: maxWidth);

        textPainter.paint(
          canvas,
          Offset(
            (width - textPainter.width) / 2,
            y,
          ),
        );
      }

      // Q-Less branding
      drawText(
        'Q-Less',
        y: 145,
        fontSize: 100,
        color: const Color(0xFF087E78),
        weight: FontWeight.bold,
      );

      drawText(
        'YOUR QUEUE, MADE SIMPLE.',
        y: 265,
        fontSize: 27,
        color: const Color(0xFF607A7A),
        weight: FontWeight.w600,
      );

      // Decorative divider
      final dividerPaint = Paint()
        ..color = const Color(0xFF087E78)
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(
        const Offset(460, 325),
        const Offset(740, 325),
        dividerPaint,
      );

      // QR white frame
      final qrFrame = RRect.fromRectAndRadius(
        const Rect.fromLTWH(210, 365, 780, 780),
        const Radius.circular(40),
      );

      canvas.drawRRect(
        qrFrame,
        Paint()..color = const Color(0xFFF8FBFA),
      );

      canvas.drawRRect(
        qrFrame,
        Paint()
          ..color = const Color(0xFFDCEAE7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );

      // Generate the actual business QR code
      final qrPainter = QrPainter(
        data: _qrData,
        version: QrVersions.auto,
        gapless: true,
        color: const Color(0xFF000000),
        emptyColor: const Color(0xFFFFFFFF),
      );

      canvas.save();

      canvas.translate(270, 425);

      qrPainter.paint(
        canvas,
        const Size(660, 660),
      );

      canvas.restore();

      // Scan instructions
      drawText(
        'SCAN TO JOIN THE QUEUE',
        y: 1175,
        fontSize: 38,
        color: const Color(0xFF173B3B),
        weight: FontWeight.bold,
      );

      drawText(
        'Skip the waiting line. Join digitally.',
        y: 1235,
        fontSize: 25,
        color: const Color(0xFF607A7A),
      );

      // Business code background
      final codeRect = RRect.fromRectAndRadius(
        const Rect.fromLTWH(180, 1300, 840, 100),
        const Radius.circular(22),
      );

      canvas.drawRRect(
        codeRect,
        Paint()..color = const Color(0xFFEAF4F2),
      );

      drawText(
        'BUSINESS CODE: $_businessCode',
        y: 1330,
        fontSize: 26,
        color: const Color(0xFF087E78),
        weight: FontWeight.bold,
        maxWidth: 800,
      );

      // Footer
      drawText(
        'Powered by Q-Less',
        y: 1410,
        fontSize: 19,
        color: const Color(0xFF78908D),
        weight: FontWeight.w500,
      );

      // Convert canvas into PNG
      final picture = recorder.endRecording();

      final image = await picture.toImage(
        width.toInt(),
        height.toInt(),
      );

      final byteData = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );

      if (byteData == null) {
        throw Exception('Unable to generate QR image.');
      }

      final pngBytes = byteData.buffer.asUint8List(
        byteData.offsetInBytes,
        byteData.lengthInBytes,
      );

      // Save temporary image
      final directory = await getTemporaryDirectory();

      final safeCode = _businessCode.replaceAll(
        RegExp(r'[^A-Za-z0-9_-]'),
        '_',
      );

      final file = File(
        '${directory.path}/qless_$safeCode.png',
      );

      await file.writeAsBytes(
        pngBytes,
        flush: true,
      );

      // Save image to gallery
      if (!await Gal.hasAccess()) {
        await Gal.requestAccess();
      }

      await Gal.putImage(file.path);

      if (!mounted) return;

      _showMessage(
        'Your Q-Less business QR poster was saved to your gallery!',
      );

    } catch (e) {
      if (!mounted) return;

      _showMessage(
        'Failed to download QR poster: $e',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isDownloadingQr = false;
        });
      }
    }
  }


  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final profile =
      await BusinessProfileService.getMyProfile();

      if (!mounted) return;

      _nameController.text =
          profile['name']?.toString() ?? '';

      _categoryController.text =
          profile['category']?.toString() ?? '';

      _addressController.text =
          profile['address']?.toString() ?? '';

      _descriptionController.text =
          profile['description']?.toString() ?? '';

      _phoneController.text =
          profile['phone']?.toString() ?? '';

      _openingHoursController.text =
          profile['opening_hours']?.toString() ?? '';

      _serviceTimeController.text =
          profile['average_service_time']?.toString() ?? '';

      _businessCode =
          profile['business_code']?.toString() ?? '';

      _approvalStatus =
          profile['approval_status']?.toString() ?? '';

      _queueStatus =
          profile['queue_status']?.toString() ?? '';

    } catch (e) {
      if (!mounted) return;
      _showMessage(e.toString(), isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      await BusinessProfileService.updateMyProfile(
        profile: {
          'name': _nameController.text.trim(),
          'category': _categoryController.text.trim(),
          'address': _addressController.text.trim(),
          'description': _descriptionController.text.trim(),
          'phone': _phoneController.text.trim(),
          'opening_hours': _openingHoursController.text.trim(),
          'average_service_time':
          int.parse(_serviceTimeController.text.trim()),
        },
      );

      if (!mounted) return;

      _showMessage('Business profile updated successfully.');

      await _loadProfile();

    } catch (e) {
      if (!mounted) return;
      _showMessage(e.toString(), isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
        isError ? AppTheme.error : AppTheme.primary,
      ),
    );
  }

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    String? hint,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
          ),
        ),
      ],
    );
  }

  Widget _buildStatus(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 14,
          ),
        ),
        Text(
          value.isEmpty ? 'Not available' : value,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text(
          'Business Profile',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            onPressed: _isLoading ? null : _loadProfile,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh profile',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
        child: CircularProgressIndicator(
          color: AppTheme.primary,
        ),
      )
          : RefreshIndicator(
        onRefresh: _loadProfile,
        color: AppTheme.primary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Business heading
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppTheme.border,
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        height: 65,
                        width: 65,
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withValues(
                            alpha: 0.10,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.store_rounded,
                          size: 32,
                          color: AppTheme.primary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _nameController.text.isEmpty
                            ? 'Business Profile'
                            : _nameController.text,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        _businessCode,
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Business status
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppTheme.border,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Business Status',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildStatus(
                        'Approval Status',
                        _approvalStatus,
                      ),
                      const Divider(height: 24),
                      _buildStatus(
                        'Queue Status',
                        _queueStatus,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),


// BUSINESS QR CODE SECTION

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppTheme.border,
                    ),
                  ),
                  child: Column(
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.qr_code_2_rounded,
                            color: AppTheme.primary,
                            size: 24,
                          ),
                          SizedBox(width: 10),
                          Text(
                            'Your Business QR Code',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      if (_businessCode.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppTheme.border,
                            ),
                          ),
                          child: QrImageView(
                            data: _qrData,
                            version: QrVersions.auto,
                            size: 220,
                            backgroundColor: Colors.white,
                            errorCorrectionLevel: QrErrorCorrectLevel.H,
                          ),
                        )
                      else
                        const Padding(
                          padding: EdgeInsets.all(30),
                          child: Text(
                            'Business QR code is unavailable.',
                            style: TextStyle(
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ),

                      const SizedBox(height: 16),

                      Text(
                        'Business Code: $_businessCode',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textSecondary,
                        ),
                      ),

                      const SizedBox(height: 8),

                      const Text(
                        'Customers can scan this QR code to join your queue.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                        ),
                      ),

                      const SizedBox(height: 20),

                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _businessCode.isEmpty || _isDownloadingQr
                              ? null
                              : _downloadQrCode,
                          icon: _isDownloadingQr
                              ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                              : const Icon(Icons.download_rounded),
                          label: Text(
                            _isDownloadingQr
                                ? 'Downloading...'
                                : 'Download QR Code',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),


                const Text(
                  'Business Information',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),

                const SizedBox(height: 16),

                _buildField(
                  label: 'Business Name',
                  controller: _nameController,
                  hint: 'Enter business name',
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Business name is required';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                _buildField(
                  label: 'Category',
                  controller: _categoryController,
                  hint: 'Enter business category',
                ),

                const SizedBox(height: 16),

                _buildField(
                  label: 'Address',
                  controller: _addressController,
                  hint: 'Enter business address',
                ),

                const SizedBox(height: 16),

                _buildField(
                  label: 'Phone Number',
                  controller: _phoneController,
                  hint: 'Enter phone number',
                  keyboardType: TextInputType.phone,
                ),

                const SizedBox(height: 16),

                _buildField(
                  label: 'Description',
                  controller: _descriptionController,
                  hint: 'Describe your business',
                  maxLines: 4,
                ),

                const SizedBox(height: 16),

                _buildField(
                  label: 'Opening Hours',
                  controller: _openingHoursController,
                  hint: 'Example: 9 AM - 5 PM',
                ),

                const SizedBox(height: 16),

                _buildField(
                  label: 'Average Service Time (minutes)',
                  controller: _serviceTimeController,
                  hint: 'Enter average service time',
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    final number =
                    int.tryParse(value?.trim() ?? '');

                    if (number == null || number <= 0) {
                      return 'Enter a valid time greater than zero';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 28),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _isSaving ? null : _saveProfile,
                    icon: _isSaving
                        ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : const Icon(Icons.save_outlined),
                    label: Text(
                      _isSaving
                          ? 'Saving...'
                          : 'Save Changes',
                    ),
                  ),
                ),

                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
