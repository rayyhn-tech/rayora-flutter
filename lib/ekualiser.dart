import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import 'umum.dart';

class HalamanEkualiser extends StatelessWidget {
  const HalamanEkualiser({super.key});

  String _hz(double f) =>
      f >= 1000 ? '${(f / 1000).toStringAsFixed(1)} kHz' : '${f.round()} Hz';

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(backgroundColor: gelap, title: const Text('Ekualiser')),
        body: FutureBuilder<AndroidEqualizerParameters>(
          future: pemutar.ekualiser.parameters,
          builder: (context, s) {
            final data = s.data;
            if (data == null) {
              return Center(
                child: s.hasError
                    ? const Text('HP ini tidak mendukung ekualiser')
                    : const CircularProgressIndicator(),
              );
            }
            return ListView(padding: const EdgeInsets.all(16), children: [
              StreamBuilder<bool>(
                stream: pemutar.ekualiser.enabledStream,
                builder: (context, a) => SwitchListTile(
                  title: const Text('Aktifkan ekualiser'),
                  value: a.data ?? false,
                  onChanged: pemutar.nyalakanEq,
                ),
              ),
              Wrap(spacing: 8, children: [
                for (final nama in const ['Normal', 'Bass', 'Vokal', 'Treble'])
                  ActionChip(
                      label: Text(nama),
                      onPressed: () => pemutar.presetEq(nama)),
              ]),
              const SizedBox(height: 16),
              for (final b in data.bands)
                StreamBuilder<double>(
                  stream: b.gainStream,
                  builder: (context, g) {
                    final nilai = (g.data ?? b.gain)
                        .clamp(data.minDecibels, data.maxDecibels)
                        .toDouble();
                    return Row(children: [
                      SizedBox(width: 72, child: Text(_hz(b.centerFrequency))),
                      Expanded(
                        child: Slider(
                          min: data.minDecibels,
                          max: data.maxDecibels,
                          value: nilai,
                          onChanged: b.setGain,
                          onChangeEnd: (_) => pemutar.simpanEq(),
                        ),
                      ),
                      SizedBox(
                          width: 44, child: Text(nilai.toStringAsFixed(1))),
                    ]);
                  },
                ),
            ]);
          },
        ),
      );
}
