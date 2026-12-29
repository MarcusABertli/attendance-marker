import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Signature allowing widget tests to inject a stub scanner view without
/// initializing a physical Android camera.
typedef QrScannerViewBuilder = Widget Function(
  BuildContext context,
  void Function(String rawValue) onCodeDetected,
);

/// Live camera QR scanner view using `mobile_scanner`.
class CameraQrScannerView extends StatefulWidget {
  final void Function(String rawValue) onCodeDetected;
  final String hintText;

  const CameraQrScannerView({
    super.key,
    required this.onCodeDetected,
    this.hintText = 'Align the VIBRANZA pass QR code inside the frame',
  });

  @override
  State<CameraQrScannerView> createState() => _CameraQrScannerViewState();
}

class _CameraQrScannerViewState extends State<CameraQrScannerView> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: const [BarcodeFormat.qrCode],
  );
  bool _handled = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleDetection(BarcodeCapture capture) {
    if (_handled) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue?.trim();
      if (raw != null && raw.isNotEmpty) {
        _handled = true;
        widget.onCodeDetected(raw);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        MobileScanner(
          controller: _controller,
          onDetect: _handleDetection,
          errorBuilder: (context, error, _) {
            return Container(
              color: Colors.black,
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.videocam_off_rounded,
                    color: Colors.redAccent,
                    size: 56,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    error.errorDetails?.message ??
                        'Camera unavailable or permission denied.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Grant camera permission in Android Settings or enter the QR token manually below.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            );
          },
        ),
        IgnorePointer(
          child: Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Theme.of(context).colorScheme.primary,
                  width: 3,
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: 16,
          right: 16,
          child: ValueListenableBuilder<MobileScannerState>(
            valueListenable: _controller,
            builder: (context, state, _) {
              final torchOn = state.torchState == TorchState.on;
              return FloatingActionButton.small(
                heroTag: 'torch_btn',
                onPressed: state.torchState == TorchState.unavailable
                    ? null
                    : () => _controller.toggleTorch(),
                backgroundColor: Colors.black54,
                foregroundColor: torchOn
                    ? Theme.of(context).colorScheme.primary
                    : Colors.white,
                child: Icon(torchOn ? Icons.flash_on : Icons.flash_off),
              );
            },
          ),
        ),
        Positioned(
          left: 20,
          right: 20,
          bottom: 24,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              widget.hintText,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
