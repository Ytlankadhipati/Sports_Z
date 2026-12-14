import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'home_repository.dart';
import 'models/home_data.dart';

class HomeController extends AsyncNotifier<HomeData> {
  @override
  Future<HomeData> build() => ref.read(homeRepositoryProvider).fetch();

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(homeRepositoryProvider).fetch(),
    );
  }
}

final homeProvider = AsyncNotifierProvider<HomeController, HomeData>(
  HomeController.new,
);
