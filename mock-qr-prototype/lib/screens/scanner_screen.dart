// =====================================================================
// ScannerScreen  -  a FAKE camera view.
//
// Shows a dark "camera" area, a square frame and a moving green line.
// After ~2.5 seconds it "reads" a QR code (really: random fake data),
// parses the text, and opens the item card.
//
// In the real app this whole screen becomes the camera preview from a
// package such as mobile_scanner, and onDetect gives us the QR text.
// =====================================================================

import 'dart:async';

import 'package:flutter/material.dart';

import '../data/mock_repository.dart';
import '../models/property_item.dart';
import 'item_detail_screen.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

// "SingleTickerProviderStateMixin" gives us a ticker for ONE animation.
class _ScannerScreenState extends State<ScannerScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _line; // moves the scan line up and down
  Timer? _fakeDetectTimer;
  bool _detected = false;

  @override
  void initState() {
    super.initState();
    _line = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true); // loop forever, back and forth

    // Pretend the camera finds a QR code after 2.5 seconds.
    _fakeDetectTimer = Timer(const Duration(milliseconds: 2500), _onDetect);
  }

  Future<void> _onDetect() async {
    // 1. "Camera" gives us the raw QR text.
    final qrText = MockRepository.instance.simulateCameraRead();
    // 2. Parse it into an item (same as the real app will do).
    final item = PropertyItem.fromQrText(qrText);

    setState(() => _detected = true); // flash the frame green
    _line.stop();
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return; // user may have pressed back meanwhile

    // 3. Replace the scanner with the item card (so "back" goes home).
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ItemDetailScreen(item: item, rawQrText: qrText),
      ),
    );
  }

  @override
  void dispose() {
    // Always clean up timers and controllers to avoid memory leaks.
    _fakeDetectTimer?.cancel();
    _line.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const frameSize = 260.0;
    final frameColor = _detected ? Colors.greenAccent : Colors.white;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Scan QR code'),
        actions: [
          // Decoration only: a real scanner would toggle the flashlight.
          IconButton(onPressed: () {}, icon: const Icon(Icons.flash_off)),
        ],
      ),
      body: Stack(
        alignment: Alignment.center,
        children: [
          // ---- Fake "camera image": a dark gradient ----
          Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                colors: [Color(0xFF3A3A3A), Color(0xFF0D0D0D)],
                radius: 1.0,
              ),
            ),
          ),

          // ---- The scan frame with corner brackets ----
          SizedBox(
            width: frameSize,
            height: frameSize,
            child: Stack(
              children: [
                CustomPaint(
                  size: const Size(frameSize, frameSize),
                  painter: _CornerPainter(frameColor),
                ),
                // A faint QR icon inside, so it looks like a code is there.
                Center(
                  child: Icon(Icons.qr_code_2,
                      size: 150, color: Colors.white.withValues(alpha: 0.15)),
                ),
                // The moving line. AnimatedBuilder redraws on every tick.
                if (!_detected)
                  AnimatedBuilder(
                    animation: _line,
                    builder: (_, _) => Positioned(
                      top: 12 + _line.value * (frameSize - 24),
                      left: 16,
                      right: 16,
                      child: Container(
                        height: 3,
                        decoration: BoxDecoration(
                          color: Colors.greenAccent,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.greenAccent.withValues(alpha: 0.7),
                              blurRadius: 12,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (_detected)
                  const Center(
                    child: Icon(Icons.check_circle,
                        color: Colors.greenAccent, size: 72),
                  ),
              ],
            ),
          ),

          // ---- Hint text under the frame ----
          Positioned(
            bottom: 80,
            child: Text(
              _detected
                  ? 'QR code detected!'
                  : 'Point the camera at the QR sticker...',
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}

/// Draws only the 4 corners of a square (like most scanner apps).
class _CornerPainter extends CustomPainter {
  final Color color;
  _CornerPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    const len = 36.0; // length of each corner arm
    final p = Paint()
      ..color = color
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final w = size.width, h = size.height;

    // top-left, top-right, bottom-left, bottom-right
    canvas.drawLine(const Offset(0, 0), const Offset(len, 0), p);
    canvas.drawLine(const Offset(0, 0), const Offset(0, len), p);
    canvas.drawLine(Offset(w, 0), Offset(w - len, 0), p);
    canvas.drawLine(Offset(w, 0), Offset(w, len), p);
    canvas.drawLine(Offset(0, h), Offset(len, h), p);
    canvas.drawLine(Offset(0, h), Offset(0, h - len), p);
    canvas.drawLine(Offset(w, h), Offset(w - len, h), p);
    canvas.drawLine(Offset(w, h), Offset(w, h - len), p);
  }

  @override
  bool shouldRepaint(_CornerPainter old) => old.color != color;
}
