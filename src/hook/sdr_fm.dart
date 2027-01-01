// Copyright 2027 Ylian Saint-Hilaire - Apache 2.0
import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';
import 'package:native_toolchain_c/native_toolchain_c.dart';

Future<void> buildSdrFm(BuildInput input, BuildOutputBuilder output) async {
  final os = input.config.code.targetOS;
  if (os != OS.windows && os != OS.linux && os != OS.macOS) return;
  await CBuilder.library(
    name: 'ht_sdr_fm',
    assetName: 'sdr_fm',
    sources: ['native/sdr_fm.cpp'],
    language: Language.cpp,
    std: 'c++17',
    flags: os == OS.windows
        ? ['/EHsc', '/O2', '/fp:precise']
        : ['-O3', '-ffp-contract=off', '-fvisibility=hidden'],
  ).run(input: input, output: output);
}
