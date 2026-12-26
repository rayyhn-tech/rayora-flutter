import 'package:flutter/material.dart';

import 'umum.dart';

/// Animasi logo saat aplikasi dibuka.
class Pembuka extends StatefulWidget {
  const Pembuka({super.key, required this.child});

  final Widget child;

  @override
  State<Pembuka> createState() => _PembukaState();
}

class _PembukaState extends State<Pembuka> {
  bool _selesai = false;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 500),
        child: _selesai
            ? widget.child
            : Scaffold(
                body: Center(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 1800),
                    curve: Curves.easeOutBack,
                    onEnd: () => setState(() => _selesai = true),
                    builder: (context, t, _) => Opacity(
                      opacity: t.clamp(0.0, 1.0),
                      child: Transform.scale(
                        scale: .6 + .4 * t,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Image.asset('assets/logo.png', height: 120),
                            const SizedBox(height: 12),
                            const Text('Rayora',
                                style: TextStyle(
                                    color: lime,
                                    fontSize: 28,
                                    fontWeight: FontWeight.w900)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
      );
}
