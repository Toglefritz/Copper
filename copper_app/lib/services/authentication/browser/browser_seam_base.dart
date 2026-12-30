/// Browser operations needed for the OAuth popup flow.
///
/// This abstraction isolates the code that depends on browser-only APIs so that the rest of the application compiles
/// and runs on the Dart VM, where tests execute. Production web builds use an implementation backed by `package:web`,
/// and tests supply a fake.
abstract class BrowserSeam {
  /// Opens [url] in a popup window named [name] and returns a handle used to close it.
  ///
  /// Returns `null` if the browser blocked the popup.
  BrowserPopup? openPopup(String url, String name);

  /// Emits the string payload of each window message event.
  ///
  /// Message events whose data is not a string are not emitted.
  Stream<String> get messages;
}

/// A handle to an open popup window.
// ignore: one_member_abstracts, a handle type with a single method is the intended design.
abstract class BrowserPopup {
  /// Closes the popup window.
  void close();
}
