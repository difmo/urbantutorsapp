import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens [address] in the browser, or inside the app if the phone has no
/// browser that accepts it.
Future<void> openWebsite(String address) async {
  final url = Uri.parse(address);
  for (final mode in [
    LaunchMode.externalApplication,
    LaunchMode.inAppBrowserView,
    LaunchMode.inAppWebView,
  ]) {
    try {
      if (await launchUrl(url, mode: mode)) return;
    } catch (_) {
      // Try the next way.
    }
  }
  Get.snackbar('Could not open the page', 'Please visit $address');
}
