// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0
import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';
import 'package:native_toolchain_c/native_toolchain_c.dart';

/// Builds the RTL-SDR USB bridge: native/sdr_usb.c plus a vendored libusb
/// (LGPL-2.1, see native/third_party/libusb/README.md). Desktop only.
Future<void> buildSdrUsb(BuildInput input, BuildOutputBuilder output) async {
  final os = input.config.code.targetOS;
  if (os != OS.windows && os != OS.linux && os != OS.macOS) return;
  const root = 'native/third_party/libusb';
  final config = switch (os) {
    OS.windows => '$root/config/windows',
    OS.macOS => '$root/config/macos',
    _ => '$root/config/linux',
  };
  final backend = switch (os) {
    OS.windows => [
      'events_windows.c',
      'threads_windows.c',
      'windows_common.c',
      'windows_usbdk.c',
      'windows_winusb.c',
    ],
    OS.macOS => ['events_posix.c', 'threads_posix.c', 'darwin_usb.c'],
    _ => [
      'events_posix.c',
      'threads_posix.c',
      'linux_usbfs.c',
      'linux_netlink.c',
    ],
  };
  await CBuilder.library(
    name: 'ht_sdr_usb',
    assetName: 'sdr_usb',
    sources: [
      'native/sdr_usb.c',
      for (final name in [
        'core',
        'descriptor',
        'hotplug',
        'io',
        'strerror',
        'sync',
      ])
        '$root/libusb/$name.c',
      for (final name in backend) '$root/libusb/os/$name',
    ],
    includes: [config, '$root/libusb', 'native'],
    language: Language.c,
    std: os == OS.windows ? null : 'gnu11',
    flags: os == OS.windows
        ? ['/O2']
        : ['-O2', '-fvisibility=hidden', '-pthread'],
    frameworks: os == OS.macOS
        ? const ['IOKit', 'CoreFoundation', 'Security']
        : const [],
    libraries: [if (os == OS.macOS) 'objc', if (os == OS.linux) 'pthread'],
  ).run(input: input, output: output);
  output.dependencies.addAll([
    input.packageRoot.resolve('native/sdr_usb.h'),
    input.packageRoot.resolve('$config/config.h'),
    for (final name in ['libusb', 'libusbi', 'version', 'version_nano'])
      input.packageRoot.resolve('$root/libusb/$name.h'),
    for (final name in [
      if (os == OS.windows) ...[
        'events_windows',
        'threads_windows',
        'windows_common',
        'windows_hotplug',
        'windows_usbdk',
        'windows_winusb',
      ] else ...[
        'events_posix',
        'threads_posix',
      ],
      if (os == OS.macOS) 'darwin_usb',
      if (os == OS.linux) 'linux_usbfs',
    ])
      input.packageRoot.resolve('$root/libusb/os/$name.h'),
  ]);
}
