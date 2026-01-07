import 'dart:async';
import 'dart:math';

import 'package:doaniot/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

class VoiceControlPage extends StatefulWidget {
  const VoiceControlPage({super.key});

  @override
  State<VoiceControlPage> createState() => _VoiceControlPageState();
}

class _VoiceControlPageState extends State<VoiceControlPage>
    with SingleTickerProviderStateMixin {
  late stt.SpeechToText _speech;
  bool _isListening = false;
  String _text = "";
  double _soundLevel = 0.0;
  Timer? _levelTimer;

  // Animation controller for the waveform movement
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    _initSpeech();
  }

  @override
  void dispose() {
    _speech.stop();
    _levelTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _initSpeech() async {
    // Request permission first
    var status = await Permission.microphone.request();
    if (status != PermissionStatus.granted) {
      // Handle permission denied
      return;
    }

    bool available = await _speech.initialize(
      onStatus: (val) {
        if (mounted) {
          setState(() {
            if (val == 'listening') {
              _isListening = true;
            } else if (val == 'notListening') {
              _isListening = false;
            }
          });
        }
      },
      onError: (val) {
        if (mounted) {
          setState(() {
            _isListening = false;
            _text = "Error: \${val.errorMsg}";
          });
        }
      },
    );

    if (available) {
      _startListening();
    } else {
      setState(() {
        _text = "Speech recognition not available";
      });
    }
  }

  void _startListening() {
    _speech.listen(
      onResult: (val) => setState(() {
        _text = val.recognizedWords;
      }),
      onSoundLevelChange: (level) {
        setState(() {
          _soundLevel = level;
        });
      },
      // localeId: 'vi_VN', // Uses system default for mixed Language support
      cancelOnError: true,
      listenMode: stt.ListenMode.dictation,
    );
  }

  void _stopListening() {
    _speech.stop();
    setState(() {
      _isListening = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Header with Close Button
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close, size: 28),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _isListening ? "We are listening..." : "Tap to speak",
                    style: const TextStyle(
                      fontSize: 16,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "What do you want to do?",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Transcript
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32.0),
                    child: Text(
                      _text.isEmpty && _isListening ? "..." : _text,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                  ),

                  const Spacer(),

                  // Waveform
                  SizedBox(
                    height: 150,
                    width: double.infinity,
                    child: AnimatedBuilder(
                      animation: _controller,
                      builder: (context, child) {
                        return CustomPaint(
                          painter: WaveformPainter(
                            animationValue: _controller.value,
                            soundLevel: _isListening ? _soundLevel : 0.0,
                          ),
                          size: Size.infinite,
                        );
                      },
                    ),
                  ),

                  const Spacer(),

                  // Bottom Indicator / Mic Button
                  GestureDetector(
                    onTap: _isListening ? _stopListening : _startListening,
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [Color(0xFF3D5AFE), Color(0xFF536DFE)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF3D5AFE).withOpacity(0.5),
                            blurRadius: 20,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      child: Icon(
                        _isListening ? Icons.mic : Icons.mic_none,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                  ),
                  const SizedBox(height: 48),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class WaveformPainter extends CustomPainter {
  final double animationValue;
  final double soundLevel;

  WaveformPainter({required this.animationValue, required this.soundLevel});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.fill
      ..strokeWidth = 2.0;

    // Use sound level to affect amplitude.
    // SpeechToText soundLevel usually ranges -10 to 10 approx? It varies.
    // We'll clamp and normalize it to a multiplier.
    double amplitude = max(10, (soundLevel + 10) * 5);
    if (amplitude > 60) amplitude = 60; // Cap it
    if (soundLevel == 0) amplitude = 10; // Idle wobble

    final centerY = size.height / 2;
    final width = size.width;

    // Layer 1: Blue/Purple
    paint.shader = const LinearGradient(
      colors: [Colors.blue, Colors.purple],
    ).createShader(Rect.fromLTWH(0, 0, width, size.height));

    Path path1 = Path();
    path1.moveTo(0, centerY);
    for (double x = 0; x <= width; x++) {
      // Sine wave formula: y = A * sin(kx - wt)
      double y =
          amplitude * sin((x / width * 2 * pi * 2) - (animationValue * 2 * pi));
      path1.lineTo(x, centerY + y);
    }
    path1.lineTo(width, size.height);
    path1.lineTo(0, size.height);
    path1.close();

    // Draw mirrored version for symmetry look if desired, or just filled area.
    // Let's make it more like the screenshot: center-out waves.
    // Actually, drawing multiple overlapping sine waves looks better.

    _drawWave(canvas, size, paint, amplitude, 1.0, 0.0);

    paint.shader = const LinearGradient(
      colors: [Colors.teal, Colors.greenAccent],
    ).createShader(Rect.fromLTWH(0, 0, width, size.height));
    _drawWave(canvas, size, paint, amplitude * 0.8, 1.5, pi / 4);

    paint.shader = const LinearGradient(
      colors: [Colors.orange, Colors.deepOrange],
    ).createShader(Rect.fromLTWH(0, 0, width, size.height));
    _drawWave(canvas, size, paint, amplitude * 0.6, 2.0, pi / 2);
  }

  void _drawWave(
    Canvas canvas,
    Size size,
    Paint paint,
    double amp,
    double freq,
    double phaseShift,
  ) {
    final centerY = size.height / 2;
    final width = size.width;

    Path path = Path();
    path.moveTo(0, centerY);

    // Bell curve envelope to taper edges
    for (double x = 0; x <= width; x++) {
      double relX = (x - width / 2) / (width / 2); // -1 to 1
      double envelope = exp(-3 * relX * relX); // Gaussian bell

      double y =
          amp *
          envelope *
          sin(
            (x / width * 2 * pi * freq) -
                (animationValue * 2 * pi) +
                phaseShift,
          );
      path.lineTo(x, centerY + y);
    }
    // Mirror to bottom to make it a shape
    for (double x = width; x >= 0; x--) {
      double relX = (x - width / 2) / (width / 2);
      double envelope = exp(-3 * relX * relX);
      double y =
          amp *
          envelope *
          sin(
            (x / width * 2 * pi * freq) -
                (animationValue * 2 * pi) +
                phaseShift,
          );
      path.lineTo(x, centerY - y); // Mirror Y
    }
    path.close();
    canvas.drawPath(path, paint..style = PaintingStyle.fill);
  }

  @override
  bool shouldRepaint(covariant WaveformPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
        oldDelegate.soundLevel != soundLevel;
  }
}
