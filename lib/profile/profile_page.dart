import 'package:material_ui/material_ui.dart';
import 'package:nebengkui_mobile/widgets/left_drawer.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil dan Rewards'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      drawer: const LeftDrawer(),
      body: Center(
        //TODO
        child: const Text('Tes'),
      ),
    );
  }
}
