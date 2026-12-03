import 'package:flutter/material.dart';
import 'package:punto_venta_app/core/constants/app_dimensions.dart';

class BusinessNameStep extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController controller;
  final bool enabled;
  final VoidCallback onSubmitted;

  const BusinessNameStep({
    super.key,
    required this.formKey,
    required this.controller,
    required this.enabled,
    required this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: TextFormField(
        controller: controller,
        enabled: enabled,
        textInputAction: TextInputAction.done,
        onFieldSubmitted: (_) => onSubmitted(),
        decoration: InputDecoration(
          labelText: 'Razón social',
          prefixIcon: const Icon(Icons.storefront_outlined),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppDimensions.borderRadiusM),
          ),
        ),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return 'Ingresá la razón social';
          }
          return null;
        },
      ),
    );
  }
}
