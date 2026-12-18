// Copyright 2026 Ylian Saint-Hilaire - Apache 2.0

/// Maps the retired AFSK1200 variant to the current setting. The separate
/// DART modem is unaffected.
String normalizeModemSetting(String mode) =>
    mode.toUpperCase() == 'AFSK1200DART' ? 'AFSK1200' : mode;
