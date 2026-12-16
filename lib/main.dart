import 'package:flutter/foundation.dart'
    show LicenseRegistry, LicenseEntryWithLineBreaks;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app/spin_cut_app.dart';
import 'app/workspace_recovery.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await recoverInterruptedWork();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'Inter',
    ], await rootBundle.loadString('assets/fonts/inter/OFL.txt'));
    yield LicenseEntryWithLineBreaks(const [
      'Roboto Mono',
    ], await rootBundle.loadString('assets/fonts/roboto_mono/OFL.txt'));
  });
  runApp(const SpinCutApp());
}
