import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:google_fonts/google_fonts.dart';

import 'package:harmony/app/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Fonts ship in assets/google_fonts so release builds work offline
  // without INTERNET permission.
  GoogleFonts.config.allowRuntimeFetching = false;

  LicenseRegistry.addLicense(() async* {
    final manrope = await rootBundle.loadString(
      'assets/google_fonts/OFL-Manrope.txt',
    );
    yield LicenseEntryWithLineBreaks(<String>[
      'google_fonts',
      'Manrope',
    ], manrope);
    final fraunces = await rootBundle.loadString(
      'assets/google_fonts/OFL-Fraunces.txt',
    );
    yield LicenseEntryWithLineBreaks(<String>[
      'google_fonts',
      'Fraunces',
    ], fraunces);
  });

  runApp(const HarmonyApp());
}
