// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0

/// Maps retired modem settings to current ones: the old AFSK1200 variant
/// becomes AFSK1200, and the removed DART modem becomes None.
String normalizeModemSetting(String mode) => switch (mode.toUpperCase()) {
  'AFSK1200DART' => 'AFSK1200',
  'DART' => 'None',
  _ => mode,
};
