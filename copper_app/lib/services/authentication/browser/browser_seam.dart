/// Entry point for the browser seam.
///
/// Exports the abstract `BrowserSeam` and `BrowserPopup` types along with `createBrowserSeam`, which returns the
/// `package:web` implementation when compiled for the web and a stub that throws `UnsupportedError` elsewhere.
library;

export 'browser_seam_base.dart';
export 'browser_seam_stub.dart' if (dart.library.js_interop) 'browser_seam_web.dart';
