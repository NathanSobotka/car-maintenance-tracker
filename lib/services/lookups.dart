import 'package:url_launcher/url_launcher.dart';

import 'epa_service.dart';
import 'nhtsa_service.dart';
import 'recall_service.dart';

/// Everything that talks to the internet, in one place so tests can swap it
/// for fakes.
class Lookups {
  Lookups({
    required this.nhtsa,
    required this.epa,
    required this.recalls,
    Future<bool> Function(Uri url)? openUrl,
  }) : openUrl = openUrl ?? _openInBrowser;

  final NhtsaService nhtsa;
  final EpaService epa;
  final RecallService recalls;

  /// Opens a web page in the browser.
  final Future<bool> Function(Uri url) openUrl;

  static Future<bool> _openInBrowser(Uri url) =>
      launchUrl(url, mode: LaunchMode.externalApplication);
}
