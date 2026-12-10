import 'package:flutter/material.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/core/constants/app_dimensions.dart';

/// Pie de marca compartido (pantalla extra + LCD PTA).
class CustomerDisplayBrandFooter extends StatelessWidget {
  const CustomerDisplayBrandFooter({
    super.key,
    this.compact = false,
    this.lightOnDark = false,
  });

  /// Espaciado / tipografía chica para 320×240.
  final bool compact;

  /// Texto claro sobre fondo oscuro (LCD).
  final bool lightOnDark;

  static const String url = 'www.keuken.com.ar';

  @override
  Widget build(BuildContext context) {
    final color = lightOnDark ? Colors.white70 : AppColors.textSecondary;
    final fontSize = compact ? 14.0 : 16.0;
    final bottom = compact ? 6.0 : AppDimensions.paddingS;

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Text(
        url,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}
