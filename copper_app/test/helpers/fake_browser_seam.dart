import 'dart:async';

import 'package:copper_app/services/authentication/browser/browser_seam_base.dart';

/// A [BrowserSeam] test double backed by a [StreamController].
///
/// It records every URL passed to [openPopup] and lets tests push window messages with [emitMessage].
class FakeBrowserSeam implements BrowserSeam {
  /// Creates a fake seam. When [blockPopups] is true, [openPopup] returns `null` to simulate a blocked popup.
  FakeBrowserSeam({this.blockPopups = false});

  /// Whether [openPopup] simulates a popup blocker.
  final bool blockPopups;

  final StreamController<String> _controller = StreamController<String>.broadcast();

  /// The URLs passed to [openPopup], in order.
  final List<String> openedUrls = <String>[];

  /// The popup names passed to [openPopup], in order.
  final List<String> openedNames = <String>[];

  /// The popups returned by [openPopup].
  final List<FakeBrowserPopup> popups = <FakeBrowserPopup>[];

  @override
  Stream<String> get messages => _controller.stream;

  @override
  BrowserPopup? openPopup(String url, String name) {
    openedUrls.add(url);
    openedNames.add(name);
    if (blockPopups) {
      return null;
    }
    final FakeBrowserPopup popup = FakeBrowserPopup();
    popups.add(popup);
    return popup;
  }

  /// Delivers [message] to listeners of [messages].
  void emitMessage(String message) => _controller.add(message);

  /// Whether every popup opened so far has been closed (and at least one was opened).
  bool get allPopupsClosed => popups.isNotEmpty && popups.every((FakeBrowserPopup p) => p.closed);

  /// Closes the underlying stream controller.
  Future<void> close() => _controller.close();
}

/// A [BrowserPopup] that records whether it was closed.
class FakeBrowserPopup implements BrowserPopup {
  /// Whether [close] has been called.
  bool closed = false;

  /// The number of times [close] has been called.
  int closeCount = 0;

  @override
  void close() {
    closed = true;
    closeCount++;
  }
}
