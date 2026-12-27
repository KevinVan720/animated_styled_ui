import 'package:flutter/widgets.dart';
import 'package:stint_core/stint_core.dart';

import 'stint_styled.dart' deferred as study;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // An address such as `?page=tasks&preset=sketch&lang=es` opens it there.
  final launch = StintLaunch.fromUri(Uri.base);
  if (launch.semantics) WidgetsBinding.instance.ensureSemantics();
  await study.loadLibrary();
  runApp(study.StintStyled(launch: launch));
}
