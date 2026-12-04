import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:punto_venta_app/features/app_update/presentation/cubit/play_flexible_update_cubit.dart';

/// Banner inferior para completar un update flexible ya descargado.
class PlayFlexibleUpdateBanner extends StatelessWidget {
  const PlayFlexibleUpdateBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PlayFlexibleUpdateCubit, bool>(
      builder: (context, flexibleUpdateDownloaded) {
        if (!flexibleUpdateDownloaded) return const SizedBox.shrink();
        return Positioned(
          bottom: 40,
          left: 24,
          right: 24,
          child: Material(
            elevation: 8,
            borderRadius: BorderRadius.circular(12),
            color: Colors.green,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
              child: Row(
                children: [
                  const Icon(Icons.system_update_alt, color: Colors.white),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Text(
                      'Actualización descargada. Pulsa para instalar.',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      await InAppUpdate.completeFlexibleUpdate();
                      if (!context.mounted) return;
                      context
                          .read<PlayFlexibleUpdateCubit>()
                          .markFlexibleInstalled();
                    },
                    child: const Text(
                      'INSTALAR',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
