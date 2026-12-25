import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../theme/theme.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final _camera = MobileScannerController(formats: const [BarcodeFormat.ean13]);
  bool _found = false;

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    final isbn = capture.barcodes.firstOrNull?.rawValue;
    if (_found || isbn == null) return;
    _found = true;
    context.pushReplacement('/search?q=$isbn');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Scan a barcode')),
    body: Column(
      children: [
        Expanded(
          child: MobileScanner(
            controller: _camera,
            onDetect: _onDetect,
            errorBuilder: (context, error) => const Center(
              child: Padding(
                padding: EdgeInsets.all(Space.xl),
                child: Text(
                  'The camera is not available. Allow camera access in '
                  'Android settings, or search by ISBN.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.all(Space.l),
          child: Text(
            'Point the camera at the ISBN barcode on the back cover.',
            textAlign: TextAlign.center,
          ),
        ),
      ],
    ),
  );
}
