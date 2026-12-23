// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'dart:io';

import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';
import 'package:native_toolchain_c/native_toolchain_c.dart';

/// Builds `ht_data2g_fm`: the vendored Data2G core with the FM profile's
/// tables (native/third_party/data2g, see its UPSTREAM.md), zlib, and our C
/// ABI shim (native/data2g_fm_ffi.cpp).
///
/// This mirrors Data2G's own CMake: every `core/**/*.cpp` (the vendoring
/// script already left out the device backends and the HF tables the FM
/// profile replaces), `profiles/fm/generated/*.cpp`, and `profiles/fm` ahead
/// of `core` on the include path so its `generated/*.hpp` win. Data2G's
/// parity depends on no fast-math and no FP contraction, so those flags match
/// upstream's.
Future<void> buildData2g(BuildInput input, BuildOutputBuilder output) async {
  final os = input.config.code.targetOS;
  final arch = input.config.code.targetArchitecture;
  const root = 'native/third_party/data2g';

  List<String> cppUnder(String dir) {
    final base = Directory.fromUri(input.packageRoot.resolve('$dir/'));
    final files =
        base
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.cpp'))
            .map(
              (f) => f.uri.path.substring(
                input.packageRoot.resolve('$dir/').path.length,
              ),
            )
            .map((rel) => '$dir/$rel')
            .toList()
          ..sort();
    return files;
  }

  const zlib = [
    'adler32.c',
    'compress.c',
    'crc32.c',
    'deflate.c',
    'infback.c',
    'inffast.c',
    'inflate.c',
    'inftrees.c',
    'trees.c',
    'uncompr.c',
    'zutil.c',
  ];
  final sources = _uniqueObjectNames(input, [
    'native/data2g_fm_ffi.cpp',
    ...cppUnder('$root/core'),
    ...cppUnder('$root/profiles/fm/generated'),
    for (final f in zlib) '$root/third_party/zlib/$f',
  ]);

  await CBuilder.library(
    name: 'ht_data2g_fm',
    assetName: 'data2g_fm',
    sources: sources,
    includes: [
      '$root/profiles/fm',
      '$root/core',
      '$root/third_party/pocketfft',
      '$root/third_party/zlib',
      'native',
    ],
    forcedIncludes: ['native/data2g_version.h'],
    defines: {
      // No Z_PREFIX: it renames zlib's API with macros, which would also
      // rename Data2G's own arq::inflate in files that include zlib.h. zlib
      // stays private anyway (non-exported on Windows, hidden visibility on
      // ELF/Mach-O).
      if (os == OS.windows) ...{
        '_CRT_SECURE_NO_WARNINGS': null,
        'NOMINMAX': null,
        '_USE_MATH_DEFINES': null,
      },
    },
    language: Language.cpp,
    std: 'c++20',
    flags: [
      if (os == OS.android) '-Wl,--no-undefined',
      // Each function and table in its own section, so the linker drops the
      // ones the FM build never references (on Windows /OPT:REF, the default
      // for release links): about 2 MB of the library, no speed cost.
      if (os == OS.windows) ...[
        '/EHsc',
        '/O2',
        '/Gy',
        '/Gw',
        '/fp:precise',
        '/bigobj',
        '/MP',
        '/utf-8',
        '/W0',
      ] else ...[
        '-O2',
        '-fno-fast-math',
        '-ffp-contract=off',
        '-fvisibility=hidden',
        '-ffunction-sections',
        '-fdata-sections',
        if (os == OS.macOS || os == OS.iOS)
          '-Wl,-dead_strip'
        else
          '-Wl,--gc-sections',
        '-w',
        if (os == OS.linux) '-pthread',
      ],
    ],
    libraries: [
      if (os == OS.android) 'm',
      // 32-bit ARM: 64-bit atomics are libatomic calls (Data2G's CMake checks the same).
      if (os == OS.android && arch == Architecture.arm) 'atomic',
    ],
    cppLinkStdLib: os == OS.android ? 'c++_static' : null,
  ).run(input: input, output: output);
  output.dependencies.addAll([
    input.packageRoot.resolve('native/data2g_fm_ffi.h'),
    input.packageRoot.resolve('native/data2g_version.h'),
    for (final f
        in Directory.fromUri(
          input.packageRoot.resolve('$root/'),
        ).listSync(recursive: true).whereType<File>())
      f.uri,
  ]);
}

/// Data2G has several sources sharing a basename (`cpm/cpm.cpp` and the
/// profile's `generated/cpm.cpp`, two `dsp.cpp`, ...). CBuilder compiles all
/// sources in one compiler invocation, and MSVC then writes every object as
/// `<basename>.obj` into one directory, so later ones silently replace
/// earlier ones. Each colliding source is compiled through a uniquely named
/// one-line wrapper in the build's output directory instead; the vendored
/// tree stays untouched.
List<String> _uniqueObjectNames(BuildInput input, List<String> sources) {
  String base(String p) {
    final name = p.substring(p.lastIndexOf('/') + 1);
    return name.substring(0, name.lastIndexOf('.'));
  }
  final counts = <String, int>{};
  for (final s in sources) {
    counts.update(base(s), (n) => n + 1, ifAbsent: () => 1);
  }
  final dir = Directory.fromUri(input.outputDirectory.resolve('d2g_units/'))
    ..createSync(recursive: true);
  return [
    for (final s in sources)
      if (counts[base(s)] == 1)
        s
      else
        () {
          final file = File.fromUri(
            dir.uri.resolve(s.replaceAll(RegExp(r'[^A-Za-z0-9.]'), '_')),
          );
          final target = File.fromUri(
            input.packageRoot.resolve(s),
          ).absolute.path.replaceAll('\\', '/');
          final text = '#include "$target"\n';
          if (!file.existsSync() || file.readAsStringSync() != text) {
            file.writeAsStringSync(text);
          }
          return file.path;
        }(),
  ];
}
