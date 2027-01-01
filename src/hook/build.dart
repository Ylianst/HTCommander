// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';
import 'package:native_toolchain_c/native_toolchain_c.dart';
import 'vardefm.dart';
import 'data2g.dart';
import 'gsm.dart';
import 'telemetry.dart';
import 'cw.dart';
import 'satellite.dart';
import 'reed_solomon.dart';
import 'sdr_fm.dart';
import 'sdr_usb.dart';

Future<void> main(List<String> args) async {
  await build(args, (input, output) async {
    if (!input.config.buildCodeAssets) return;
    final os = input.config.code.targetOS;
    if (os != OS.windows &&
        os != OS.linux &&
        os != OS.macOS &&
        os != OS.android) {
      return;
    }
    await CBuilder.library(
      name: 'ht_radio_audio',
      assetName: 'radio_audio_codec',
      sources: ['native/radio_audio_codec.cpp'],
      includes: ['native'],
      language: Language.cpp,
      std: 'c++17',
      flags: [
        if (os == OS.windows) '/EHsc',
        if (os == OS.android) '-Wl,--no-undefined',
      ],
      libraries: [if (os == OS.android) 'm'],
      cppLinkStdLib: os == OS.android ? 'c++_static' : null,
    ).run(input: input, output: output);
    output.dependencies.addAll([
      input.packageRoot.resolve('native/radio_audio_codec.h'),
      input.packageRoot.resolve('native/radio_audio_codec_tables.h'),
    ]);
    await CBuilder.library(
      name: 'ht_xara_dsp',
      assetName: 'xara_dsp',
      sources: ['native/xara_dsp.cpp', 'native/spectrogram.cpp'],
      includes: ['native'],
      language: Language.cpp,
      std: 'c++17',
      flags: [
        if (os == OS.android) '-Wl,--no-undefined',
        if (os == OS.windows) ...[
          '/EHsc',
          '/O2',
          '/fp:strict',
        ] else ...[
          '-O3',
          '-ffp-contract=off',
        ],
      ],
      libraries: [if (os == OS.android) 'm'],
      cppLinkStdLib: os == OS.android ? 'c++_static' : null,
    ).run(input: input, output: output);
    output.dependencies.add(input.packageRoot.resolve('native/xara_dsp.h'));
    output.dependencies.add(input.packageRoot.resolve('native/spectrogram.h'));
    await CBuilder.library(
      name: 'ht_packet_modem',
      assetName: 'packet_modem',
      sources: ['native/packet_modem.cpp'],
      includes: ['native'],
      language: Language.cpp,
      std: 'c++17',
      flags: [
        if (os == OS.android) '-Wl,--no-undefined',
        if (os == OS.windows) ...[
          '/EHsc',
          '/O2',
          '/fp:precise',
        ] else ...[
          '-O3',
          '-ffp-contract=off',
        ],
      ],
      libraries: [if (os == OS.android) 'm'],
      cppLinkStdLib: os == OS.android ? 'c++_static' : null,
    ).run(input: input, output: output);
    output.dependencies.add(input.packageRoot.resolve('native/packet_modem.h'));
    await CBuilder.library(
      name: 'ht_sstv_dsp',
      assetName: 'sstv_dsp',
      sources: [
        'native/sstv_dsp.cpp',
        'native/sstv_encoder.cpp',
        'native/sstv_scanline.cpp',
      ],
      includes: ['native'],
      language: Language.cpp,
      std: 'c++17',
      flags: [
        if (os == OS.android) '-Wl,--no-undefined',
        if (os == OS.windows) ...[
          '/EHsc',
          '/O2',
          '/fp:strict',
        ] else ...[
          '-O3',
          '-ffp-contract=off',
        ],
      ],
      libraries: [if (os == OS.android) 'm'],
      cppLinkStdLib: os == OS.android ? 'c++_static' : null,
    ).run(input: input, output: output);
    output.dependencies.add(input.packageRoot.resolve('native/sstv_dsp.h'));
    output.dependencies.add(
      input.packageRoot.resolve('native/sstv_scanline.h'),
    );
    await buildVardeFm(input, output);
    await buildData2g(input, output);
    await buildGsm(input, output);
    await buildTelemetry(input, output);
    await buildCw(input, output);
    await buildSatellite(input, output);
    await buildReedSolomon(input, output);
    await buildSdrUsb(input, output);
    await buildSdrFm(input, output);
  });
}
