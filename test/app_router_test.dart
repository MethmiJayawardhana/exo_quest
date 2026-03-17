import 'package:flutter_test/flutter_test.dart';
import 'package:exo_quest/core/router/app_router.dart';

void main() {
  test('AppRouter route names and map entries exist', () {
    final routes = AppRouter.routes;

    expect(routes.containsKey(AppRouter.auth), isTrue);
    expect(routes.containsKey(AppRouter.home), isTrue);
    expect(routes.containsKey(AppRouter.favourites), isTrue);
    expect(routes.containsKey(AppRouter.about), isTrue);
    expect(routes.containsKey(AppRouter.search), isTrue);
    expect(routes.containsKey(AppRouter.signup), isTrue);
    expect(routes.containsKey(AppRouter.login), isTrue);
  });
}
