import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/core/constants/app_dimensions.dart';

/// Mini mapa OSM con marker (mismo patrón que repartos `MapFlutter`).
class PvsAddressMap extends StatelessWidget {
  const PvsAddressMap({
    super.key,
    required this.latitude,
    required this.longitude,
  });

  final double latitude;
  final double longitude;

  @override
  Widget build(BuildContext context) {
    final point = LatLng(latitude, longitude);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppDimensions.borderRadiusM),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.categoryInactive),
          borderRadius: BorderRadius.circular(AppDimensions.borderRadiusM),
        ),
        child: SizedBox(
          height: 200,
          child: FlutterMap(
            key: ValueKey('pvs_map_${latitude}_$longitude'),
            options: MapOptions(
              initialCenter: point,
              initialZoom: 16,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.pinchZoom | InteractiveFlag.drag,
              ),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'punto_venta_app',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    width: 40,
                    height: 40,
                    point: point,
                    child: const Icon(
                      Icons.location_pin,
                      color: Colors.red,
                      size: 40,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
