import 'package:flutter/widgets.dart';

import 'home_screen.dart';

const homeRoutePath = '/home';

final Map<String, WidgetBuilder> homeRoutes = {
  homeRoutePath: (_) => const AthleteHomeScreen(),
};
