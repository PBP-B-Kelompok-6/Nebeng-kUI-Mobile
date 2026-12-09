import 'package:material_ui/material_ui.dart';
import 'package:nebengkui_mobile/profile/models/vehicle.dart';
import 'package:nebengkui_mobile/profile/profile_theme.dart';

class VehicleSection extends StatelessWidget {
  const VehicleSection({
    super.key,
    required this.vehicles,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  final List<Vehicle> vehicles;
  final VoidCallback onAdd;
  final ValueChanged<Vehicle> onEdit;
  final ValueChanged<Vehicle> onDelete;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: [
            const Text(
              'Kendaraan Terdaftar',
              style: TextStyle(
                color: ProfileColors.text,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
              ),
            ),
            FilledButton(
              onPressed: onAdd,
              style: FilledButton.styleFrom(
                backgroundColor: ProfileColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: const StadiumBorder(),
                textStyle: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: const Text('+ Tambah Kendaraan'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (vehicles.isEmpty)
          const _EmptyVehicleState()
        else
          LayoutBuilder(
            builder: (context, constraints) {
              const spacing = 16.0;
              final columns = constraints.maxWidth >= 720 ? 2 : 1;
              final itemWidth =
                  (constraints.maxWidth - (spacing * (columns - 1))) / columns;

              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (final vehicle in vehicles)
                    SizedBox(
                      width: itemWidth,
                      child: _VehicleCard(
                        vehicle: vehicle,
                        onEdit: () => onEdit(vehicle),
                        onDelete: () => onDelete(vehicle),
                      ),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }
}

class _EmptyVehicleState extends StatelessWidget {
  const _EmptyVehicleState();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: const _DashedRoundedBorderPainter(
        color: ProfileColors.primaryBorder,
        radius: ProfileSizes.cardBorderRadius,
      ),
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 92),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        decoration: BoxDecoration(
          color: ProfileColors.surface,
          borderRadius: BorderRadius.circular(ProfileSizes.cardBorderRadius),
        ),
        child: const Text(
          'Belum ada kendaraan yang terdaftar.',
          textAlign: TextAlign.center,
          style: TextStyle(color: ProfileColors.textMuted, fontSize: 13.5),
        ),
      ),
    );
  }
}

class _VehicleCard extends StatelessWidget {
  const _VehicleCard({
    required this.vehicle,
    required this.onEdit,
    required this.onDelete,
  });

  final Vehicle vehicle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ProfileColors.surface,
        border: Border.all(color: ProfileColors.border),
        borderRadius: BorderRadius.circular(ProfileSizes.cardBorderRadius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: ProfileColors.primarySoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              vehicle.isCar
                  ? Icons.directions_car_filled_outlined
                  : vehicle.isBicycle
                  ? Icons.pedal_bike_rounded
                  : Icons.two_wheeler_rounded,
              color: ProfileColors.primary,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  vehicle.vehicleTypeDisplay.toUpperCase(),
                  style: const TextStyle(
                    color: ProfileColors.primary,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  vehicle.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: ProfileColors.text,
                    fontSize: 17,
                    height: 1.25,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  vehicle.plateNumber,
                  style: const TextStyle(
                    color: Color(0xFF4B5563),
                    fontFamily: 'monospace',
                    fontSize: 13.5,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  'Kapasitas: ${vehicle.capacityDisplay}',
                  style: const TextStyle(
                    color: ProfileColors.textMuted,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: onEdit,
                      style: _smallButtonStyle(
                        foreground: ProfileColors.primary,
                        side: ProfileColors.primary,
                      ),
                      child: const Text('Edit'),
                    ),
                    FilledButton(
                      onPressed: onDelete,
                      style: _smallButtonStyle(
                        foreground: ProfileColors.danger,
                        background: ProfileColors.dangerSoft,
                      ),
                      child: const Text('Hapus'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  ButtonStyle _smallButtonStyle({
    required Color foreground,
    Color? background,
    Color? side,
  }) {
    return ButtonStyle(
      foregroundColor: WidgetStatePropertyAll<Color>(foreground),
      backgroundColor: WidgetStatePropertyAll<Color>(
        background ?? Colors.transparent,
      ),
      side: WidgetStatePropertyAll<BorderSide>(
        BorderSide(color: side ?? Colors.transparent, width: 1.2),
      ),
      padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
        EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      ),
      minimumSize: const WidgetStatePropertyAll<Size>(Size.zero),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      shape: WidgetStatePropertyAll<OutlinedBorder>(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
      textStyle: const WidgetStatePropertyAll<TextStyle>(
        TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _DashedRoundedBorderPainter extends CustomPainter {
  const _DashedRoundedBorderPainter({
    required this.color,
    required this.radius,
  });

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
      0.75,
      0.75,
      (size.width - 1.5).clamp(0, double.infinity).toDouble(),
      (size.height - 1.5).clamp(0, double.infinity).toDouble(),
    );
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
    final dashed = Path();
    const dashLength = 6.0;
    const gapLength = 4.0;

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + dashLength).clamp(0, metric.length).toDouble();
        dashed.addPath(metric.extractPath(distance, end), Offset.zero);
        distance += dashLength + gapLength;
      }
    }

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(dashed, paint);
  }

  @override
  bool shouldRepaint(_DashedRoundedBorderPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.radius != radius;
  }
}
