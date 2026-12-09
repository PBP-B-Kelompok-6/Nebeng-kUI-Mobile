import 'package:material_ui/material_ui.dart';
class ReservasiAvatar extends StatelessWidget {
  const ReservasiAvatar({
    super.key,
    required this.username,
    this.imageUrl,
    this.radius = 20,
    this.backgroundColor = const Color(0xFF5400E8),
    this.foregroundColor = Colors.white,
  });

  final String username;
  final String? imageUrl;
  final double radius;
  final Color backgroundColor;
  final Color foregroundColor;

  String get _initial {
    final trimmed = username.trim();
    if (trimmed.isEmpty) return '?';
    return trimmed[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final url = imageUrl?.trim();
    final size = radius * 2;

    if (url != null && url.isNotEmpty) {
      return ClipOval(
        child: Image.network(
          url,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _buildInitialCircle(size),
        ),
      );
    }

    return _buildInitialCircle(size);
  }

  Widget _buildInitialCircle(double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: backgroundColor, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Text(
        _initial,
        style: TextStyle(
          color: foregroundColor,
          fontWeight: FontWeight.bold,
          fontSize: radius * 0.85,
        ),
      ),
    );
  }
}
