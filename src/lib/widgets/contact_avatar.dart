import 'dart:convert';

import 'package:flutter/material.dart';

/// Shared contact avatar rendering used by the Contacts dialog and the APRS
/// messaging conversation list.
///
/// Display precedence: a custom base64 image, then a chosen logo, then an
/// automatic service image/icon, then callsign initials on a coloured circle.

/// Built-in avatar logos, keyed by a stable name persisted in [StationInfo].
/// The order here is the order shown in the logo picker.
const Map<String, IconData> kContactLogos = {
  // Service icons (mirror the automatic APRS service avatars).
  'mail': Icons.mail,
  'weather': Icons.wb_cloudy,
  'sms': Icons.sms,
  'email': Icons.alternate_email,
  'group': Icons.groups,
  'announce': Icons.campaign,
  'search': Icons.person_search,
  'repeat': Icons.repeat,
  // Generic icons.
  'person': Icons.person,
  'radio': Icons.radio,
  'star': Icons.star,
  'home': Icons.home,
  'satellite': Icons.satellite_alt,
  'location': Icons.location_on,
  'work': Icons.work,
  'favorite': Icons.favorite,
  'flag': Icons.flag,
  'shield': Icons.shield,
};

/// Well-known APRS service / bot callsigns (SSID-stripped) mapped to a logo
/// name, used to pick an automatic avatar when the contact has no custom one.
const Map<String, String> _botLogos = {
  'WLNK': 'mail',
  'WXBOT': 'weather',
  'WXSVR': 'weather',
  'SMSGTE': 'sms',
  'SMS': 'sms',
  'EMAIL': 'email',
  'ANSRVR': 'group',
  'CQSRVR': 'announce',
  'WHO-IS': 'search',
  'FIND': 'location',
  'REPEAT': 'repeat',
};

/// Strips a trailing "-NN" SSID from a callsign.
String contactCallsignBase(String callsign) {
  final dash = callsign.indexOf('-');
  return dash >= 0 ? callsign.substring(0, dash) : callsign;
}

/// Up to three characters for the placeholder avatar. Email addresses show the
/// first three letters (e.g. "john@x.com" -> "JOH"); number-free station names
/// show the first three letters, ignoring SSIDs (e.g. "JOKE-0" -> "JOK").
/// Callsigns with numbers show the last three letters (e.g. "KK7VZT" -> "VZT");
/// phone numbers (no letters) show the
/// first three digits so SMS contacts render consistently everywhere.
String contactInitials(String callsign) {
  if (callsign.contains('@')) {
    final letters = callsign.toUpperCase().replaceAll(RegExp(r'[^A-Z]'), '');
    if (letters.isEmpty) return '?';
    return letters.length <= 3 ? letters : letters.substring(0, 3);
  }
  final base = contactCallsignBase(callsign).toUpperCase();
  final letters = base.replaceAll(RegExp(r'[^A-Z]'), '');
  if (letters.isEmpty) {
    final digits = callsign.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return '?';
    return digits.length <= 3 ? digits : digits.substring(0, 3);
  }
  if (letters.length <= 3) return letters;
  return RegExp(r'[0-9]').hasMatch(base)
      ? letters.substring(letters.length - 3)
      : letters.substring(0, 3);
}

/// Up to two characters for an avatar derived from a display name: the first
/// letters of the first two words ("Alice Smith" -> "AS"), or the first two
/// characters of a single word ("Bob" -> "BO"). Used for contacts whose ID is
/// not a callsign (e.g. MeshCore public keys).
String nameInitials(String name) {
  final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  if (words.isEmpty) return '?';
  if (words.length >= 2) {
    return (words.first.characters.first + words.elementAt(1).characters.first)
        .toUpperCase();
  }
  return words.first.characters.take(2).toString().toUpperCase();
}

/// Deterministic avatar colour derived from the callsign.
Color contactColorForCallsign(String callsign) {
  var hash = 0;
  for (final code in callsign.toUpperCase().codeUnits) {
    hash = (hash * 31 + code) & 0x7fffffff;
  }
  return HSLColor.fromAHSL(1.0, (hash % 360).toDouble(), 0.55, 0.45).toColor();
}

/// The automatic logo name for a known APRS service callsign, or null.
String? autoContactLogo(String callsign) {
  final upper = callsign.toUpperCase();
  return _botLogos[upper] ?? _botLogos[contactCallsignBase(upper)];
}

/// The bundled default image for a known APRS service, or null.
String? autoContactImage(String callsign) {
  final peer = callsign.trim().toUpperCase();
  return peer == 'OTA' || peer == 'OTA-0' ? 'assets/images/aprs_ota.png' : null;
}

/// The effective icon for a contact: an explicitly chosen [avatarIcon] logo,
/// otherwise an automatic service logo derived from the callsign, or null.
IconData? contactLogoIcon(String callsign, String? avatarIcon) {
  final name = (avatarIcon != null && kContactLogos.containsKey(avatarIcon))
      ? avatarIcon
      : autoContactLogo(callsign);
  return name == null ? null : kContactLogos[name];
}

/// A round contact avatar with custom image/logo and service defaults.
class ContactAvatar extends StatelessWidget {
  final String callsign;
  final String? avatarIcon;
  final String? avatarImage;
  final double radius;

  /// Overrides the placeholder text derived from [callsign].
  final String? initials;

  const ContactAvatar({
    super.key,
    required this.callsign,
    this.avatarIcon,
    this.avatarImage,
    this.radius = 22,
    this.initials,
  });

  @override
  Widget build(BuildContext context) {
    final image = avatarImage;
    if (image != null && image.isNotEmpty) {
      try {
        final bytes = base64Decode(image);
        return CircleAvatar(
          radius: radius,
          backgroundImage: MemoryImage(bytes),
        );
      } catch (_) {
        // Fall through to icon/initials on a malformed image.
      }
    }
    final defaultImage = autoContactImage(callsign);
    if (defaultImage != null && !kContactLogos.containsKey(avatarIcon)) {
      return CircleAvatar(
        radius: radius,
        backgroundImage: AssetImage(defaultImage),
      );
    }
    final icon = contactLogoIcon(callsign, avatarIcon);
    return CircleAvatar(
      radius: radius,
      backgroundColor: contactColorForCallsign(callsign),
      child: icon != null
          ? Icon(icon, color: Colors.white, size: radius)
          : Text(
              initials ?? contactInitials(callsign),
              style: TextStyle(
                color: Colors.white,
                fontSize: radius * 0.6,
                fontWeight: FontWeight.w600,
              ),
            ),
    );
  }
}

/// Short relative time such as "5m", "3h" or "5d".
String conversationRelativeTimeShort(DateTime time) {
  final diff = DateTime.now().difference(time);
  if (diff.inSeconds < 60) return 'now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m';
  if (diff.inHours < 24) return '${diff.inHours}h';
  if (diff.inDays < 365) return '${diff.inDays}d';
  return '${diff.inDays ~/ 365}y';
}

/// Fills the top-right corner with a triangle whose points are the top-right
/// corner, a point down the right edge, and a point left along the top edge.
class ContactCornerTrianglePainter extends CustomPainter {
  final Color color;
  ContactCornerTrianglePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(size.width, 0) // top-right corner
      ..lineTo(size.width, size.height) // down the right edge
      ..lineTo(0, 0) // left along the top edge
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(ContactCornerTrianglePainter old) => old.color != color;
}
