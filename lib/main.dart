import 'package:material_ui/material_ui.dart';
import 'screens/home_world_screen.dart';
import 'services/game_sprites.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final appState = AppState();
  await appState.load();
  GameSprites.instance.load();
  runApp(MathIslandApp(appState: appState));
}

class MathIslandApp extends StatelessWidget {
  const MathIslandApp({super.key, required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pulau Matematika Ajaib',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.buildTheme(),
      home: HomeWorldScreen(appState: appState),
    );
  }
}
