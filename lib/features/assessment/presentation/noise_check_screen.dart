import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/core/audio/ambient_noise_service.dart';

import '../../pta/domain/test_mode.dart';
import '../../pta/presentation/unified_audiometry_screen.dart';

class NoiseCheckScreen extends StatefulWidget {
  final TestMode mode;
  const NoiseCheckScreen({super.key, required this.mode});
  @override
  State<NoiseCheckScreen> createState() => _NoiseCheckScreenState();
}

class _NoiseCheckScreenState extends State<NoiseCheckScreen> {
  final AmbientNoiseService _ns = AmbientNoiseService();
  double _db = 0.0, _prog = 0.0;
  String _msg = "Analyzing...";
  Timer? _t;
  bool _fin = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() async {
    bool p = await _ns.startListening(
      (d) {
        if (mounted && !_fin) setState(() => _db = d);
      },
      (e) {
        if (mounted) setState(() => _msg = "Error: $e");
      },
    );
    if (p) {
      _t = Timer.periodic(const Duration(milliseconds: 100), (t) {
        if (_fin) return;
        setState(() {
          if (_db <= AmbientNoiseService.maxAcceptableNoiseDb) {
            _prog += 0.02;
            _msg = "Quiet. Hold still...";
          } else {
            _prog = 0;
            _msg = "TOO LOUD!";
          }
          if (_prog >= 1.0) {
            _fin = true;
            _t?.cancel();
            _ns.stopListening();
            _msg = "Perfect! Starting...";
            Future.delayed(
              const Duration(milliseconds: 800),
              () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (c) => UnifiedAudiometryScreen(mode: widget.mode),
                ),
              ),
            );
          }
        });
      });
    } else {
      setState(() => _msg = "Mic required.");
    }
  }

  @override
  void dispose() {
    _t?.cancel();
    _ns.stopListening();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    bool loud = _db > AmbientNoiseService.maxAcceptableNoiseDb;
    return Scaffold(
      backgroundColor: loud ? Colors.red.shade50 : Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.mic, size: 80, color: Colors.blue),
            const SizedBox(height: 30),
            Text(
              "${_db.toStringAsFixed(1)} dB",
              style: TextStyle(
                fontSize: 54,
                fontWeight: FontWeight.bold,
                color: loud ? Colors.red : Colors.blue,
              ),
            ),
            Text(
              _msg,
              style: TextStyle(
                fontSize: 18,
                color: loud ? Colors.red : Colors.green.shade700,
              ),
            ),
            const SizedBox(height: 30),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 50),
              child: LinearProgressIndicator(
                value: _prog,
                minHeight: 20,
                color: loud ? Colors.red : Colors.green,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
