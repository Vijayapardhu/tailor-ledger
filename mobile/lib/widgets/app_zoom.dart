import 'package:flutter/material.dart';
import '../storage/profile.dart';

/// Reflow the entire navigator, including dialogs and sheets, in logical pixels.
class AppZoom extends StatelessWidget {
  final int percent;
  final Widget child;
  const AppZoom(this.percent, this.child, {super.key});
  static double scale(double width, int percent) =>
      (Profile.validZoom(percent) / 100).clamp(.9, (width / 320).clamp(1, 1.2));
  @override
  Widget build(BuildContext context) {
    final data = MediaQuery.of(context);
    final factor = scale(data.size.width, percent);
    final size = data.size / factor;
    final adjusted = data.copyWith(
      size: size,
      padding: data.padding / factor,
      viewInsets: data.viewInsets / factor,
      viewPadding: data.viewPadding / factor,
      systemGestureInsets: data.systemGestureInsets / factor,
    );
    return FittedBox(
      fit: BoxFit.fill,
      child: SizedBox.fromSize(
        size: size,
        child: MediaQuery(data: adjusted, child: child),
      ),
    );
  }
}
