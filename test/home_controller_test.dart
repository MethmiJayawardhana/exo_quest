import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:exo_quest/features/home/controllers/home_controller.dart';
import 'package:exo_quest/features/loading/controllers/loading_controller.dart';
import 'package:exo_quest/data/repositories/exoplanet_repository.dart';
import 'package:exo_quest/data/services/favorites_manager.dart';
import 'package:exo_quest/shared/models/exoplanet_api.dart';

// ─── Fake repository ──────────────────────────────────────────────────────────

class _FakeRepo extends Fake implements ExoplanetRepository {
  final List<List<Exoplanet>> pages;
  int _callCount = 0;

  _FakeRepo(this.pages);

  int get callCount => _callCount;

  @override
  List<Exoplanet> get cachedPlanets => [];

  @override
  Future<PaginatedExoplanetResponse> fetchPage({
    String? afterPlanetName,
    int limit = 50,
  }) async {
    if (_callCount >= pages.length) {
      return PaginatedExoplanetResponse(
          planets: [], hasMore: false, lastPlanetName: null);
    }
    final batch = pages[_callCount++];
    return PaginatedExoplanetResponse(
      planets: batch,
      hasMore: _callCount < pages.length,
      lastPlanetName: batch.isNotEmpty ? batch.last.plName : null,
    );
  }
}

class _ThrowingRepo extends Fake implements ExoplanetRepository {
  @override
  List<Exoplanet> get cachedPlanets => [];

  @override
  Future<PaginatedExoplanetResponse> fetchPage({
    String? afterPlanetName,
    int limit = 50,
  }) async {
    throw Exception('Network failure');
  }
}

// Helper
Exoplanet _p(String name) =>
    Exoplanet(plName: name, hostname: 'Star', discoveryMethod: 'Transit');

// ─────────────────────────────────────────────────────────────────────────────

void main() {
  // ── HomeController ────────────────────────────────────────────────────────
  group('HomeController — initial state', () {
    test('planets is empty, isLoading false, hasMore true before any fetch',
        () {
      final ctrl = HomeController(
        repo: _FakeRepo([]),
        favMgr: FavoritesManager(),
      );
      expect(ctrl.planets, isEmpty);
      expect(ctrl.isLoading, isFalse);
      expect(ctrl.hasMore, isTrue);
      expect(ctrl.error, isNull);
    });
  });

  group('HomeController — loadInitial', () {
    test('populates planets on success', () async {
      final batch = [_p('Alpha b'), _p('Beta b')];
      final ctrl = HomeController(
        repo: _FakeRepo([batch]),
        favMgr: FavoritesManager(),
      );

      await ctrl.loadInitial();

      expect(ctrl.planets, hasLength(2));
      expect(ctrl.planets.first.plName, 'Alpha b');
      expect(ctrl.isLoading, isFalse);
      expect(ctrl.error, isNull);
    });

    test('sets hasMore=false when fewer results than page size returned',
        () async {
      // Only 2 planets returned (less than default 50) → hasMore = false.
      final ctrl = HomeController(
        repo: _FakeRepo([
          [_p('A b'), _p('B b')]
        ]),
        favMgr: FavoritesManager(),
      );

      await ctrl.loadInitial();

      expect(ctrl.hasMore, isFalse);
    });

    test('sets error string when repository throws', () async {
      final ctrl = HomeController(
        repo: _ThrowingRepo(),
        favMgr: FavoritesManager(),
      );

      await ctrl.loadInitial();

      expect(ctrl.error, isNotNull);
      expect(ctrl.error, contains('Network failure'));
      expect(ctrl.planets, isEmpty);
      expect(ctrl.isLoading, isFalse);
    });

    test('resets planets and error on second call to loadInitial', () async {
      final ctrl = HomeController(
        repo: _FakeRepo([
          [_p('Old b')], // first loadInitial
          [_p('New b')], // second loadInitial
        ]),
        favMgr: FavoritesManager(),
      );

      await ctrl.loadInitial();
      expect(ctrl.planets.first.plName, 'Old b');

      await ctrl.loadInitial();
      expect(ctrl.planets, hasLength(1));
      expect(ctrl.planets.first.plName, 'New b');
    });
  });

  group('HomeController — loadMore', () {
    test('appends next page to existing planets', () async {
      final ctrl = HomeController(
        repo: _FakeRepo([
          List.generate(50, (i) => _p('P$i b')), // page 1 (hasMore = true)
          [_p('Last b')], // page 2
        ]),
        favMgr: FavoritesManager(),
      );

      await ctrl.loadInitial();
      expect(ctrl.planets, hasLength(50));

      await ctrl.loadMore();
      expect(ctrl.planets, hasLength(51));
      expect(ctrl.planets.last.plName, 'Last b');
    });

    test('does nothing when hasMore is false', () async {
      final ctrl = HomeController(
        repo: _FakeRepo([
          [_p('Only b')]
        ]),
        favMgr: FavoritesManager(),
      );

      await ctrl.loadInitial();
      expect(ctrl.hasMore, isFalse);

      await ctrl.loadMore(); // should be a no-op
      expect(ctrl.planets, hasLength(1));
    });

    test('does nothing when already loading more', () async {
      // We use a completer to hold the second fetchPage call open so we can
      // verify isLoadingMore is true and a second loadMore is ignored.
      final completer = Completer<PaginatedExoplanetResponse>();
      int fetchCount = 0;

      final repo = _FakeRepoWithCompleter(
        firstPage: List.generate(50, (i) => _p('Q$i b')),
        completer: completer,
        fetchCountRef: () => fetchCount,
        incrementCount: () => fetchCount++,
      );

      final ctrl = HomeController(repo: repo, favMgr: FavoritesManager());
      await ctrl.loadInitial();

      // Start loadMore but don't await — it will hang on the completer.
      final first = ctrl.loadMore();

      // At this point isLoadingMore should be true.
      expect(ctrl.isLoadingMore, isTrue);

      // A concurrent loadMore should be a no-op.
      await ctrl.loadMore();

      // Complete the first pending call.
      completer.complete(PaginatedExoplanetResponse(
          planets: [_p('Extra b')], hasMore: false, lastPlanetName: 'Extra b'));
      await first;

      // Only one extra page was loaded.
      expect(ctrl.planets, hasLength(51));
    });
  });

  group('HomeController — favMgr accessor', () {
    test('returns the injected FavoritesManager', () {
      final mgr = FavoritesManager();
      final ctrl = HomeController(
        repo: _FakeRepo([]),
        favMgr: mgr,
      );
      expect(ctrl.favMgr, same(mgr));
    });
  });

  // ── LoadingController ─────────────────────────────────────────────────────
  group('LoadingController', () {
    test('progressValue starts at 0.0', () {
      final ctrl = LoadingController();
      expect(ctrl.progressValue, 0.0);
    });

    test('onTick is called and progress increments', () async {
      final ctrl = LoadingController();
      int tickCount = 0;

      ctrl.start(
        onTick: () => tickCount++,
        onComplete: () {},
      );

      // Wait long enough for a few ticks (30 ms each).
      await Future.delayed(const Duration(milliseconds: 150));
      ctrl.dispose();

      expect(tickCount, greaterThan(0));
      expect(ctrl.progressValue, greaterThan(0.0));
    });

    test('onComplete fires and progress reaches 1.0', () async {
      final ctrl = LoadingController();
      bool completed = false;

      ctrl.start(
        onTick: () {},
        onComplete: () => completed = true,
      );

      // 100 ticks × 30 ms = ~3 s. Wait slightly more.
      await Future.delayed(const Duration(milliseconds: 3500));
      ctrl.dispose();

      expect(completed, isTrue);
      expect(ctrl.progressValue, greaterThanOrEqualTo(1.0));
    }, timeout: const Timeout(Duration(seconds: 5)));

    test('dispose cancels the timer and does not throw', () {
      final ctrl = LoadingController();
      ctrl.start(onTick: () {}, onComplete: () {});
      expect(() => ctrl.dispose(), returnsNormally);
    });

    test('dispose can be called multiple times without error', () {
      final ctrl = LoadingController();
      ctrl.dispose(); // never started
      ctrl.dispose();
    });
  });
}

// ─── Helper fake that uses a Completer for the loadMore test ─────────────────

class _FakeRepoWithCompleter extends Fake implements ExoplanetRepository {
  final List<Exoplanet> firstPage;
  final Completer<PaginatedExoplanetResponse> completer;
  final int Function() fetchCountRef;
  final void Function() incrementCount;

  _FakeRepoWithCompleter({
    required this.firstPage,
    required this.completer,
    required this.fetchCountRef,
    required this.incrementCount,
  });

  @override
  List<Exoplanet> get cachedPlanets => [];

  @override
  Future<PaginatedExoplanetResponse> fetchPage({
    String? afterPlanetName,
    int limit = 50,
  }) {
    incrementCount();
    if (fetchCountRef() == 1) {
      // First call returns synchronously.
      return Future.value(PaginatedExoplanetResponse(
        planets: firstPage,
        hasMore: true,
        lastPlanetName: firstPage.last.plName,
      ));
    }
    // Second call hangs until the completer resolves.
    return completer.future;
  }
}
