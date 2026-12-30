import 'package:copper_app/services/authentication/browser/browser_seam.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('createBrowserSeam returns a seam on the VM', () {
    expect(createBrowserSeam(), isA<BrowserSeam>());
  });

  test('stub openPopup throws UnsupportedError', () {
    expect(() => StubBrowserSeam().openPopup('https://x', 'n'), throwsUnsupportedError);
  });

  test('stub messages throws UnsupportedError', () {
    expect(() => StubBrowserSeam().messages, throwsUnsupportedError);
  });
}
