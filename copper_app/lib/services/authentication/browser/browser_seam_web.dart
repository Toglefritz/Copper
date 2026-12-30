import 'package:copper_app/services/authentication/browser/browser_seam_base.dart';
import 'package:web/web.dart' as web;

// The event data is checked at runtime against a JS interop value, which the analyzer flags.
// ignore_for_file: invalid_runtime_check_with_js_interop_types

/// Creates the [BrowserSeam] for web platforms.
BrowserSeam createBrowserSeam() => WebBrowserSeam();

/// A [BrowserSeam] backed by `package:web`.
class WebBrowserSeam implements BrowserSeam {
  /// Opens [url] in a new browser window using `window.open`.
  @override
  BrowserPopup? openPopup(String url, String name) {
    final web.Window? popup = web.window.open(url, name);

    return popup == null ? null : WebBrowserPopup(popup);
  }

  /// Emits the string data of each `message` event received by the main window.
  @override
  Stream<String> get messages => web.window.onMessage
      .where((web.MessageEvent event) => event.data != null && event.data is String)
      .map((web.MessageEvent event) => event.data! as String);
}

/// A [BrowserPopup] wrapping a `package:web` window.
class WebBrowserPopup implements BrowserPopup {
  /// Creates a handle for [_window].
  WebBrowserPopup(this._window);

  /// The wrapped browser window.
  final web.Window _window;

  /// Closes the wrapped window.
  @override
  void close() => _window.close();
}
