import 'dart:math';

import 'package:flutter/material.dart';

import 'tampilan.dart';
import 'umum.dart';

/// Animasi saat aplikasi dibuka, bisa dipilih di Pengaturan > Tampilan.
class Pembuka extends StatefulWidget {
  const Pembuka({super.key, required this.child});

  final Widget child;

  @override
  State<Pembuka> createState() => _PembukaState();
}

class _PembukaState extends State<Pembuka> {
  bool _selesai = false;

  Widget _gambar(double t) {
    final logo = Image.asset('assets/logo.png', height: 120);
    switch (animasiMasuk.value) {
      case 1:
        return Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < 5; i++)
            Container(
              width: 16,
              height: 30 + 90 * sin(t * pi * 3 + i * .7).abs(),
              margin: const EdgeInsets.symmetric(horizontal: 5),
              decoration: BoxDecoration(
                  color: lime, borderRadius: BorderRadius.circular(8)),
            ),
        ]);
      case 2:
        return Transform.rotate(angle: t * pi * 2, child: logo);
      default:
        final s = Curves.easeOutBack.transform(t);
        return Opacity(
          opacity: t,
          child: Transform.scale(scale: .6 + .4 * s, child: logo),
        );
    }
  }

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
                    onEnd: () => setState(() => _selesai = true),
                    builder: (context, t, _) => Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(height: 130, child: Center(child: _gambar(t))),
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
      );
}
