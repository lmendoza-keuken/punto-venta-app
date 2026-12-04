import 'package:flutter/material.dart';

class PvsRegistrationLogo extends StatelessWidget {
  final double height;

  const PvsRegistrationLogo({
    super.key,
    this.height = 96,
  });

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/pvs_logo.png',
      height: height,
      fit: BoxFit.contain,
    );
  }
}
