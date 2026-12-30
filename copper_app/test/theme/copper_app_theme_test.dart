import 'package:copper_app/components/dotted_lines/dotted_outlined_border.dart';
import 'package:copper_app/theme/copper_app_theme.dart';
import 'package:copper_app/theme/insets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CopperAppTheme.lightTheme', () {
    final ThemeData theme = CopperAppTheme.lightTheme;

    test('has light brightness, Material 3 and the expected color scheme', () {
      expect(theme.brightness, Brightness.light);
      expect(theme.useMaterial3, isTrue);
      expect(theme.colorScheme.primary, Colors.grey[200]);
      expect(theme.colorScheme.onPrimary, Colors.grey[900]);
    });

    test('configures app bar, snack bar, and text selection', () {
      expect(theme.appBarTheme.centerTitle, isFalse);
      expect(theme.snackBarTheme.behavior, SnackBarBehavior.floating);
      expect(
        theme.snackBarTheme.shape,
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      );
      expect(theme.textSelectionTheme.cursorColor, Colors.grey[900]);
      expect(theme.textSelectionTheme.selectionColor, Colors.grey[200]);
      expect(theme.textSelectionTheme.selectionHandleColor, Colors.grey[900]);
    });

    test('configures outlined buttons and input decoration', () {
      final OutlinedBorder? shape = theme.outlinedButtonTheme.style?.shape?.resolve(<WidgetState>{});
      expect(shape, isA<DottedOutlinedBorder>());
      expect((shape! as DottedOutlinedBorder).color, Colors.grey[200]);

      final InputDecorationTheme input = theme.inputDecorationTheme;
      expect(input.floatingLabelBehavior, FloatingLabelBehavior.always);
      expect(input.floatingLabelStyle?.color, Colors.grey[900]);
      expect(input.floatingLabelStyle?.fontWeight, FontWeight.bold);
      expect(input.border, InputBorder.none);
      expect(input.enabledBorder, InputBorder.none);
      expect(input.focusedBorder, InputBorder.none);
      expect(input.errorBorder, InputBorder.none);
      expect(input.disabledBorder, InputBorder.none);
    });
  });

  group('CopperAppTheme.darkTheme', () {
    final ThemeData theme = CopperAppTheme.darkTheme;

    test('has dark brightness, Material 3 and the expected color scheme', () {
      expect(theme.brightness, Brightness.dark);
      expect(theme.useMaterial3, isTrue);
      expect(theme.colorScheme.primary, Colors.grey[900]);
      expect(theme.colorScheme.onPrimary, Colors.grey[200]);
    });

    test('configures app bar, snack bar, and text selection', () {
      expect(theme.appBarTheme.centerTitle, isFalse);
      expect(theme.snackBarTheme.behavior, SnackBarBehavior.floating);
      expect(
        theme.snackBarTheme.shape,
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      );
      expect(theme.textSelectionTheme.cursorColor, Colors.grey[200]);
      expect(theme.textSelectionTheme.selectionColor, Colors.grey[900]);
      expect(theme.textSelectionTheme.selectionHandleColor, Colors.grey[200]);
    });

    test('configures outlined buttons, input decoration, and menu', () {
      final OutlinedBorder? shape = theme.outlinedButtonTheme.style?.shape?.resolve(<WidgetState>{});
      expect(shape, isA<DottedOutlinedBorder>());
      expect((shape! as DottedOutlinedBorder).color, Colors.grey[900]);

      final InputDecorationTheme input = theme.inputDecorationTheme;
      expect(input.floatingLabelBehavior, FloatingLabelBehavior.always);
      expect(input.floatingLabelStyle?.color, Colors.grey[200]);
      expect(input.floatingLabelStyle?.fontWeight, FontWeight.bold);
      expect(input.border, InputBorder.none);

      final MenuStyle? menuStyle = theme.menuTheme.style;
      expect(menuStyle?.backgroundColor?.resolve(<WidgetState>{}), Colors.grey[800]);
      expect(
        menuStyle?.shape?.resolve(<WidgetState>{}),
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      );
    });
  });

  test('Insets exposes the spacing scale in ascending order', () {
    expect(Insets.xSmall, 8.0);
    expect(Insets.small, 16.0);
    expect(Insets.medium, 24.0);
    expect(Insets.large, 32.0);
    expect(Insets.xLarge, 64.0);
    expect(Insets.xxLarge, 96.0);
  });
}
