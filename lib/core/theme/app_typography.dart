import 'package:material_ui/material_ui.dart';

class AppTypography {
  static const myFontFamily = 'PlusJakartaSans';

  static const FontWeight light = FontWeight.w300;
  static const FontWeight regular = FontWeight.w400;
  static const FontWeight medium = FontWeight.w500;
  static const FontWeight semibold = FontWeight.w600;
  static const FontWeight bold = FontWeight.w700;

  static TextStyle getText({
    required double size,
    FontWeight weight = regular,
    Color color = Colors.black,
    FontStyle style = FontStyle.normal,
    double? height,
  }) {
    return TextStyle(
      fontFamily: myFontFamily,
      fontSize: size,
      fontWeight: weight,
      fontStyle: style,
      color: color,
      height: height,
      decoration: TextDecoration.none,
    );
  }

  static TextStyle heading1({Color color = Colors.black}) =>
      getText(size: 24, weight: bold, color: color);

  static TextStyle bodyItalic({Color color = Colors.black}) =>
      getText(size: 14, weight: regular, style: FontStyle.italic, color: color);
}
