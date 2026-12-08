import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens things outside the app — web pages, Google Maps, the phone dialer —
/// showing a short snackbar instead of failing silently when nothing can
/// handle the link.
class ExternalLinks {
  ExternalLinks._();

  static const privacyPolicyUrl = 'https://natal-iq.web.app/privacy-policy.html';
  static const deleteAccountUrl = 'https://natal-iq.web.app/delete-account.html';

  static Future<void> open(BuildContext context, String url) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication).catchError((_) => false);
    if (!ok) messenger?.showSnackBar(const SnackBar(content: Text("Couldn't open that link.")));
  }

  /// Google Maps search (opens the Maps app when installed, else the
  /// browser). "near me" queries use the phone's location inside Maps, so
  /// Natal IQ never needs location permission itself.
  static Future<void> mapsSearch(BuildContext context, String query) =>
      open(context, 'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(query)}');

  static Future<void> call(BuildContext context, String phone) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final cleaned = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    final ok = await launchUrl(Uri(scheme: 'tel', path: cleaned)).catchError((_) => false);
    if (!ok) messenger?.showSnackBar(const SnackBar(content: Text("Couldn't open the dialer.")));
  }
}
