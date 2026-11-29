import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The Hungeri wordmark (assets/icons/hungeri_logo.svg, 648×240), drawn
/// straight on whatever is behind it.
class HungeriLogo extends StatelessWidget {
  final double height;

  const HungeriLogo({super.key, required this.height});

  static const String asset = 'assets/icons/hungeri_logo.svg';

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      asset,
      height: height,
      fit: BoxFit.contain,
      semanticsLabel: 'Hungeri',
    );
  }
}
