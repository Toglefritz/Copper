import 'package:copper_app/services/authentication/browser/browser_seam_base.dart';

/// Creates the [BrowserSeam] for non-web platforms.
BrowserSeam createBrowserSeam() => StubBrowserSeam();

/// A [BrowserSeam] for platforms without a browser window, such as the Dart VM.
class StubBrowserSeam implements BrowserSeam {
  /// Always throws, because popups are not available outside the web.
  @override
  BrowserPopup? openPopup(String url, String name) {
    throw UnsupportedError('Browser popups are not supported on this platform.');
  }

  /// Always throws, because window messages are not available outside the web.
  @override
  Stream<String> get messages {
    throw UnsupportedError('Browser messages are not supported on this platform.');
  }
}
