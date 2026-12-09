import 'package:nebengkui_mobile/profile/models/user_profile.dart';
import 'package:nebengkui_mobile/profile/models/vehicle.dart';

/// Data satu halaman profil: profil pengguna dan kendaraan miliknya.
class ProfileBundle {
  const ProfileBundle({required this.profile, required this.vehicles});

  final UserProfile profile;
  final List<Vehicle> vehicles;

  ProfileBundle copyWith({UserProfile? profile, List<Vehicle>? vehicles}) {
    return ProfileBundle(
      profile: profile ?? this.profile,
      vehicles: vehicles ?? this.vehicles,
    );
  }
}
