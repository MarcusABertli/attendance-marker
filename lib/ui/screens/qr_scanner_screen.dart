import 'package:material_ui/material_ui.dart';

import '../widgets/qr_scanner_view.dart';

/// Full-screen QR scanning page returning the scanned token/payload string.
class QrScannerScreen extends StatefulWidget {
  final String title;
  final String subtitle;
  final QrScannerViewBuilder? scannerBuilder;

  const QrScannerScreen({
    super.key,
    required this.title,
    this.subtitle = 'Point camera at student VIBRANZA QR ticket',
    this.scannerBuilder,
  });

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  final _manualController = TextEditingController();
  bool _popped = false;

  @override
  void dispose() {
    _manualController.dispose();
    super.dispose();
  }

  void _completeWithToken(String raw) {
    final cleaned = raw.trim();
    if (_popped || cleaned.isEmpty) return;
    _popped = true;
    Navigator.of(context).pop(cleaned);
  }

  Future<void> _showManualEntrySheet() async {
    _manualController.clear();
    final submitted = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Enter QR Token Manually',
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Use only if camera scanning fails on a damaged screen.',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _manualController,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'QR Token / JSON Payload',
                  hintText: 'Paste scanned qr_token',
                ),
                onSubmitted: (val) => Navigator.of(ctx).pop(val),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () =>
                    Navigator.of(ctx).pop(_manualController.text),
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Verify Token'),
              ),
            ],
          ),
        );
      },
    );
    if (submitted != null && submitted.trim().isNotEmpty) {
      _completeWithToken(submitted);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scanner = widget.scannerBuilder != null
        ? widget.scannerBuilder!(context, _completeWithToken)
        : CameraQrScannerView(
            onCodeDetected: _completeWithToken,
            hintText: widget.subtitle,
          );

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          TextButton.icon(
            onPressed: _showManualEntrySheet,
            icon: const Icon(Icons.keyboard_alt_outlined, color: Colors.white),
            label: const Text(
              'Manual',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
      body: scanner,
    );
  }
}
