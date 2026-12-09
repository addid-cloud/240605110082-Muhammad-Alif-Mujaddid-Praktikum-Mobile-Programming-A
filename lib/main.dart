import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'data/destinations.dart';
import 'data/destination_photos.dart';
import 'models/destination.dart';
import 'models/tourism_province.dart';
import 'models/visit.dart';
import 'services/tourism_api.dart';
import 'services/destination_maps.dart';
import 'services/local_auth.dart';
import 'services/local_store.dart';
import 'screens/auth_gate.dart';
import 'screens/account_tab.dart';
import 'screens/destination_comments_section.dart';
import 'services/destination_comments.dart';
import 'services/memories_service.dart';
import 'screens/create_memory_page.dart';
import 'screens/memories_feed_tab.dart';
import 'screens/visit_mission_page.dart';
import 'screens/visit_schedules_page.dart';
import 'services/visits_service.dart';

const _forest = Color(0xFF123D32);
const _leaf = Color(0xFF47745C);
const _cream = Color(0xFFF4F6EF);
const _ink = Color(0xFF202923);
const _muted = Color(0xFF788078);
const _orange = Color(0xFFD88B5A);

void main() {
  runApp(const JelajahApp());
}

class JelajahApp extends StatelessWidget {
  const JelajahApp({super.key, this.tourismApi, this.auth, this.memories});

  final TourismApi? tourismApi;
  final LocalAuth? auth;
  final MemoriesService? memories;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Jelajah Indonesia',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: _cream,
        colorScheme: ColorScheme.fromSeed(seedColor: _forest, surface: _cream),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 18,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: const BorderSide(color: Color(0xFFDCE4D9)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: const BorderSide(color: Color(0xFFDCE4D9)),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: _forest,
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 54),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            textStyle: const TextStyle(
              fontFamily: 'Roboto',
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: _cream,
          foregroundColor: _ink,
          surfaceTintColor: Colors.transparent,
        ),
        textTheme: Theme.of(
          context,
        ).textTheme.apply(bodyColor: _ink, displayColor: _ink),
      ),
      home: AuthGate(
        auth: auth,
        builder: (user, store, logout) => JelajahHomePage(
          key: ValueKey(user?.email ?? 'guest'),
          tourismApi: tourismApi,
          user: user,
          store: store,
          onLogout: logout,
          memories: memories,
        ),
      ),
    );
  }
}

class JelajahHomePage extends StatefulWidget {
  const JelajahHomePage({
    super.key,
    this.tourismApi,
    this.user,
    required this.store,
    required this.onLogout,
    this.memories,
  });

  final TourismApi? tourismApi;
  final LocalUser? user;
  final LocalStore store;
  final Future<void> Function() onLogout;
  final MemoriesService? memories;

  @override
  State<JelajahHomePage> createState() => _JelajahHomePageState();
}

class _JelajahHomePageState extends State<JelajahHomePage> {
  int _selectedTab = 0;
  final Map<String, Destination> _favorites = {};
  late final TourismApi _tourismApi = widget.tourismApi ?? TourismApi();
  bool _loadingFavorites = true;
  bool _savingFavorite = false;
  bool _feedOpened = false;
  late final MemoriesService _memories = widget.memories ?? MemoriesService();
  late final _visits = VisitsService(owner: widget.user?.email ?? 'guest');
  StreamSubscription<List<VisitSchedule>>? _visitSubscription;
  Timer? _visitTimer;
  final _pendingAlerts = <(VisitSchedule, VisitAlert)>[];
  final _shownAlerts = <(int, DateTime)>{};
  late final AppLifecycleListener _visitLifecycle;
  String get _favoritesKey =>
      'jelajah.favorites.v1.${widget.user?.email ?? 'guest'}';

  @override
  void initState() {
    super.initState();
    _restoreFavorites();
    _visitLifecycle = AppLifecycleListener(onResume: _deliverVisitAlerts);
    _listenForVisitAlerts();
  }

  void _listenForVisitAlerts() {
    _visitSubscription ??= _visits.watchSchedules().listen(
      (visits) {
        final previous = {
          for (final (_, alert) in _pendingAlerts) (alert.id, alert.time),
        };
        final now = DateTime.now();
        _pendingAlerts.clear();
        for (final visit in visits.where((visit) => !visit.deviceReminders)) {
          for (final alert in visit.alerts) {
            final key = (alert.id, alert.time);
            if (!_shownAlerts.contains(key) &&
                (alert.time.isAfter(now) || previous.contains(key))) {
              _pendingAlerts.add((visit, alert));
            }
          }
        }
        _pendingAlerts.sort(
          (first, second) => first.$2.time.compareTo(second.$2.time),
        );
        _deliverVisitAlerts();
      },
      onError: (Object _) {},
      onDone: () => _visitSubscription = null,
      cancelOnError: false,
    );
  }

  void _deliverVisitAlerts() {
    _visitTimer?.cancel();
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (!mounted ||
        (lifecycle != null && lifecycle != AppLifecycleState.resumed)) {
      return;
    }
    final now = DateTime.now();
    while (_pendingAlerts.isNotEmpty) {
      final (visit, alert) = _pendingAlerts.first;
      if (alert.time.isAfter(now)) {
        final wait = alert.time.difference(now);
        const day = Duration(days: 1);
        _visitTimer = Timer(wait > day ? day : wait, _deliverVisitAlerts);
        return;
      }
      _pendingAlerts.removeAt(0);
      _shownAlerts.add((alert.id, alert.time));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${alert.title}\n${alert.message}'),
          action: SnackBarAction(
            label: alert.opensMission ? 'Buka misi' : 'Lihat jadwal',
            onPressed: () {
              if (!mounted) return;
              if (alert.opensMission) {
                _openVisitMission(visit.destination);
              } else {
                _openVisitSchedules();
              }
            },
          ),
        ),
      );
    }
  }

  void _openVisitSchedules() {
    _listenForVisitAlerts();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VisitSchedulesPage(
          service: _visits,
          onChooseDestination: () => setState(() => _selectedTab = 1),
          onOpenDestination: _openDestination,
        ),
      ),
    );
  }

  void _addVisitSchedule(Destination destination) {
    _listenForVisitAlerts();
    editVisitSchedule(context, service: _visits, destination: destination);
  }

  void _openVisitMission(Destination destination) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            VisitMissionPage(destination: destination, service: _visits),
      ),
    );
  }

  Future<void> _restoreFavorites() async {
    try {
      final stored = await widget.store.read(_favoritesKey);
      if (!mounted) return;
      if (stored != null) {
        final list = (jsonDecode(stored) as List).map(
          (item) =>
              Destination.fromJson(Map<String, Object?>.from(item as Map)),
        );
        _favorites.addEntries(list.map((item) => MapEntry(item.id, item)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Koleksi tersimpan belum dapat dimuat.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingFavorites = false);
    }
  }

  @override
  void dispose() {
    _visitTimer?.cancel();
    _visitLifecycle.dispose();
    unawaited(_visitSubscription?.cancel());
    unawaited(_visits.close());
    if (widget.tourismApi == null) _tourismApi.close();
    if (widget.memories == null) unawaited(_memories.close());
    super.dispose();
  }

  Future<void> _createMemory({
    Destination? destination,
    bool fromDetail = false,
  }) async {
    final user = widget.user;
    if (user == null) {
      if (fromDetail) Navigator.of(context).popUntil((route) => route.isFirst);
      await widget.onLogout();
      return;
    }
    final posted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => CreateMemoryPage(
          user: user,
          service: _memories,
          destination: destination,
          suggestions: {
            for (final item in [...destinations, ..._favorites.values])
              item.id: item,
          }.values.toList(),
        ),
      ),
    );
    if (posted == true && mounted) {
      if (fromDetail) Navigator.of(context).popUntil((route) => route.isFirst);
      setState(() {
        _feedOpened = true;
        _selectedTab = 2;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kenanganmu sudah dibagikan ke feed.')),
      );
    }
  }

  Future<void> _toggleFavorite(Destination destination) async {
    if (_savingFavorite) return;
    _savingFavorite = true;
    final previous = Map<String, Destination>.from(_favorites);
    setState(() {
      if (_favorites.containsKey(destination.id)) {
        _favorites.remove(destination.id);
      } else {
        _favorites[destination.id] = destination;
      }
    });
    try {
      await widget.store.write(
        _favoritesKey,
        jsonEncode(_favorites.values.map((item) => item.toJson()).toList()),
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _favorites.clear();
          _favorites.addAll(previous);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Koleksi gagal disimpan. Silakan coba lagi.'),
          ),
        );
      }
    } finally {
      _savingFavorite = false;
    }
  }

  void _openDestination(Destination destination) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => DestinationDetailPage(
          destination: destination,
          isFavorite: _favorites.containsKey(destination.id),
          tourismApi: _tourismApi,
          onFavoriteTap: _toggleFavorite,
          favoriteStatus: () => _favorites.containsKey(destination.id),
          user: widget.user,
          comments: DestinationComments(widget.store),
          onCreateMemory: (place) =>
              _createMemory(destination: place, fromDetail: true),
          onAddVisit: _addVisitSchedule,
          onOpenMission: _openVisitMission,
          onLogin: () {
            Navigator.of(context).popUntil((route) => route.isFirst);
            widget.onLogout();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingFavorites) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final pages = [
      HomeTab(
        userName: widget.user?.name,
        favorites: _favorites,
        onExploreTap: () => setState(() => _selectedTab = 1),
        onSchedulesTap: _openVisitSchedules,
        onDestinationTap: _openDestination,
        onFavoriteTap: _toggleFavorite,
      ),
      ExploreTab(
        favorites: _favorites,
        tourismApi: _tourismApi,
        onDestinationTap: _openDestination,
        onFavoriteTap: _toggleFavorite,
      ),
      if (_feedOpened)
        MemoriesFeedTab(
          service: _memories,
          user: widget.user,
          onCreate: () => _createMemory(),
          onLogin: () => widget.onLogout(),
        )
      else
        const SizedBox.shrink(),
      SavedTab(
        favorites: _favorites,
        onDestinationTap: _openDestination,
        onFavoriteTap: _toggleFavorite,
        onExploreTap: () => setState(() => _selectedTab = 1),
      ),
      AccountTab(
        user: widget.user,
        savedCount: _favorites.length,
        onLogout: () async {
          if (_savingFavorite) return;
          await widget.onLogout();
        },
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: _selectedTab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (index) => setState(() {
          _selectedTab = index;
          if (index == 2) _feedOpened = true;
        }),
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFD9EDAA),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore_rounded),
            label: 'Jelajah',
          ),
          NavigationDestination(
            icon: Icon(Icons.photo_library_outlined),
            selectedIcon: Icon(Icons.photo_library_rounded),
            label: 'Feed',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_border_rounded),
            selectedIcon: Icon(Icons.bookmark_rounded),
            label: 'Disimpan',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Akun',
          ),
        ],
      ),
    );
  }
}

class HomeTab extends StatelessWidget {
  const HomeTab({
    this.userName,
    required this.favorites,
    required this.onExploreTap,
    this.onSchedulesTap,
    required this.onDestinationTap,
    required this.onFavoriteTap,
    super.key,
  });

  final Map<String, Destination> favorites;
  final String? userName;
  final VoidCallback onExploreTap;
  final VoidCallback? onSchedulesTap;
  final ValueChanged<Destination> onDestinationTap;
  final ValueChanged<Destination> onFavoriteTap;

  @override
  Widget build(BuildContext context) {
    final featured = destinations.first;
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: CustomScrollView(
            key: const PageStorageKey('home-scroll'),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
                sliver: SliverList.list(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: _forest,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: const Icon(
                            Icons.explore_rounded,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'jelajah.',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.6,
                          ),
                        ),
                        const Spacer(),
                        if (onSchedulesTap != null)
                          TextButton.icon(
                            onPressed: onSchedulesTap,
                            icon: const Icon(
                              Icons.calendar_month_outlined,
                              color: _forest,
                            ),
                            label: const Text('Jadwal'),
                          ),
                        CircleAvatar(
                          radius: 21,
                          backgroundColor: const Color(0xFFE8EDE5),
                          child: IconButton(
                            tooltip: 'Jelajahi destinasi',
                            onPressed: onExploreTap,
                            icon: const Icon(
                              Icons.search_rounded,
                              color: _forest,
                              size: 21,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    if (userName != null) ...[
                      Text(
                        'Halo, ${userName!.split(' ').first}',
                        style: const TextStyle(
                          color: _leaf,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    const Text(
                      'Waktunya menjelajah,',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Temukan sudut indah\nIndonesia.',
                      style: TextStyle(
                        fontSize: 35,
                        height: 1.15,
                        letterSpacing: -1.2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Dari pesisir tenang hingga puncak yang menantang.\nPetualangan berikutnya dimulai di sini.',
                      style: TextStyle(
                        color: _muted,
                        height: 1.6,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: onExploreTap,
                        child: const Padding(
                          padding: EdgeInsets.all(18),
                          child: Row(
                            children: [
                              Icon(Icons.search_rounded, color: _leaf),
                              SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Ingin pergi ke mana?',
                                  style: TextStyle(color: _muted),
                                ),
                              ),
                              Icon(Icons.tune_rounded, color: _forest),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    _FeaturedBanner(
                      destination: featured,
                      onTap: () => onDestinationTap(featured),
                    ),
                    const SizedBox(height: 27),
                    _SectionHeading(
                      title: 'Destinasi pilihan',
                      actionLabel: 'Lihat semua',
                      onActionTap: onExploreTap,
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 282,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: destinations.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(width: 14),
                        itemBuilder: (context, index) {
                          final destination = destinations[index];
                          return SizedBox(
                            width: 238,
                            child: _DestinationCard(
                              destination: destination,
                              isFavorite: favorites.containsKey(destination.id),
                              onTap: () => onDestinationTap(destination),
                              onFavoriteTap: () => onFavoriteTap(destination),
                              horizontal: false,
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 26),
                    _SectionHeading(
                      title: 'Cari suasana',
                      actionLabel: 'Jelajahi',
                      onActionTap: onExploreTap,
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 9,
                      runSpacing: 9,
                      children: const [
                        _CategoryPill(label: '🏖️  Bahari'),
                        _CategoryPill(label: '⛰️  Pegunungan'),
                        _CategoryPill(label: '🏛️  Budaya'),
                        _CategoryPill(label: '🌿  Alam'),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ExploreTab extends StatefulWidget {
  const ExploreTab({
    required this.favorites,
    required this.tourismApi,
    required this.onDestinationTap,
    required this.onFavoriteTap,
    super.key,
  });

  final Map<String, Destination> favorites;
  final TourismApi tourismApi;
  final ValueChanged<Destination> onDestinationTap;
  final ValueChanged<Destination> onFavoriteTap;

  @override
  State<ExploreTab> createState() => _ExploreTabState();
}

class _ExploreTabState extends State<ExploreTab> {
  final _searchController = TextEditingController();
  List<TourismProvince> _provinces = [];
  List<Destination> _apiDestinations = [];
  TourismProvince? _selectedProvince;
  bool _isLoading = true;
  String? _errorMessage;
  String _selectedCategory = 'Semua';

  @override
  void initState() {
    super.initState();
    _loadProvinces();
  }

  Future<void> _loadProvinces() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final provinces = await widget.tourismApi.fetchProvinces();
      if (!mounted) return;
      if (provinces.isEmpty) {
        throw const TourismApiException('API belum menyediakan data provinsi.');
      }
      final province = provinces.firstWhere(
        (item) => item.name.toLowerCase() == 'bali',
        orElse: () => provinces.first,
      );
      setState(() {
        _provinces = provinces;
        _selectedProvince = province;
      });
      await _loadDestinations(province);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat provinsi: $error';
      });
    }
  }

  Future<void> _loadDestinations(TourismProvince province) async {
    setState(() {
      _selectedProvince = province;
      _isLoading = true;
      _errorMessage = null;
      _apiDestinations = [];
      _selectedCategory = 'Semua';
    });
    try {
      final loaded = await widget.tourismApi.fetchDestinations(province);
      if (!mounted || _selectedProvince?.id != province.id) return;
      setState(() {
        _apiDestinations = loaded;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted || _selectedProvince?.id != province.id) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat wisata ${province.name}: $error';
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final categories = [
      'Semua',
      ..._apiDestinations.map((destination) => destination.category).toSet(),
    ];
    final filtered = _apiDestinations.where((destination) {
      final matchesCategory =
          _selectedCategory == 'Semua' ||
          destination.category == _selectedCategory;
      final matchesQuery =
          query.isEmpty ||
          destination.name.toLowerCase().contains(query) ||
          (destination.address?.toLowerCase().contains(query) ?? false) ||
          destination.region.toLowerCase().contains(query);
      return matchesCategory && matchesQuery;
    }).toList();

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Jelajahi',
                  style: TextStyle(
                    fontSize: 29,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Temukan tempat untuk cerita berikutnya.',
                  style: TextStyle(color: _muted, fontSize: 14),
                ),
                const SizedBox(height: 15),
                DropdownButtonFormField<TourismProvince>(
                  initialValue: _selectedProvince,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Pilih provinsi',
                    prefixIcon: const Icon(Icons.map_outlined),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  items: _provinces
                      .map(
                        (province) => DropdownMenuItem(
                          value: province,
                          child: Text(province.name),
                        ),
                      )
                      .toList(),
                  onChanged: _isLoading
                      ? null
                      : (province) {
                          if (province != null) _loadDestinations(province);
                        },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() {}),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Cari destinasi atau daerah',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Hapus pencarian',
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 15),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 11),
                SizedBox(
                  height: 39,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: categories.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final category = categories[index];
                      final selected = category == _selectedCategory;
                      return ChoiceChip(
                        label: Text(category),
                        selected: selected,
                        showCheckmark: false,
                        selectedColor: _forest,
                        backgroundColor: Colors.white,
                        labelStyle: TextStyle(
                          color: selected ? Colors.white : _ink,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                        side: BorderSide.none,
                        onSelected: (value) {
                          setState(() => _selectedCategory = category);
                        },
                      );
                    },
                  ),
                ),
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : _errorMessage != null
                      ? _ApiErrorState(
                          message: _errorMessage!,
                          onRetry: _selectedProvince == null
                              ? _loadProvinces
                              : () => _loadDestinations(_selectedProvince!),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 12),
                            Text(
                              '${filtered.length} destinasi ditemukan',
                              style: const TextStyle(
                                color: _muted,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Expanded(
                              child: filtered.isEmpty
                                  ? const _EmptyState(
                                      icon: Icons.travel_explore_rounded,
                                      title: 'Belum ada destinasi',
                                      message:
                                          'Coba kata kunci atau kategori yang berbeda.',
                                    )
                                  : ListView.separated(
                                      padding: const EdgeInsets.only(
                                        bottom: 14,
                                      ),
                                      itemCount: filtered.length,
                                      separatorBuilder: (context, index) =>
                                          const SizedBox(height: 12),
                                      itemBuilder: (context, index) {
                                        final destination = filtered[index];
                                        return SizedBox(
                                          height: 126,
                                          child: _DestinationCard(
                                            destination: destination,
                                            isFavorite: widget.favorites
                                                .containsKey(destination.id),
                                            onTap: () => widget
                                                .onDestinationTap(destination),
                                            onFavoriteTap: () => widget
                                                .onFavoriteTap(destination),
                                            horizontal: true,
                                          ),
                                        );
                                      },
                                    ),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SavedTab extends StatelessWidget {
  const SavedTab({
    required this.favorites,
    required this.onDestinationTap,
    required this.onFavoriteTap,
    required this.onExploreTap,
    super.key,
  });

  final Map<String, Destination> favorites;
  final ValueChanged<Destination> onDestinationTap;
  final ValueChanged<Destination> onFavoriteTap;
  final VoidCallback onExploreTap;

  @override
  Widget build(BuildContext context) {
    final saved = favorites.values.toList();
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Disimpan',
                  style: TextStyle(
                    fontSize: 29,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Kumpulan tempat yang ingin kamu kunjungi.',
                  style: TextStyle(color: _muted, fontSize: 14),
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: saved.isEmpty
                      ? _EmptyState(
                          icon: Icons.bookmark_border_rounded,
                          title: 'Belum ada yang disimpan',
                          message:
                              'Tekan ikon bookmark pada destinasi untuk '
                              'menambahkannya ke koleksi.',
                          actionLabel: 'Jelajahi destinasi',
                          onActionTap: onExploreTap,
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.only(bottom: 14),
                          itemCount: saved.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final destination = saved[index];
                            return SizedBox(
                              height: 126,
                              child: _DestinationCard(
                                destination: destination,
                                isFavorite: true,
                                onTap: () => onDestinationTap(destination),
                                onFavoriteTap: () => onFavoriteTap(destination),
                                horizontal: true,
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DestinationDetailPage extends StatefulWidget {
  const DestinationDetailPage({
    required this.destination,
    required this.isFavorite,
    required this.tourismApi,
    required this.onFavoriteTap,
    required this.favoriteStatus,
    required this.user,
    required this.comments,
    required this.onLogin,
    required this.onCreateMemory,
    this.onAddVisit,
    this.onOpenMission,
    super.key,
  });

  final Destination destination;
  final bool isFavorite;
  final TourismApi tourismApi;
  final Future<void> Function(Destination) onFavoriteTap;
  final bool Function() favoriteStatus;
  final LocalUser? user;
  final DestinationComments comments;
  final VoidCallback onLogin;
  final ValueChanged<Destination> onCreateMemory;
  final ValueChanged<Destination>? onAddVisit;
  final ValueChanged<Destination>? onOpenMission;

  @override
  State<DestinationDetailPage> createState() => _DestinationDetailPageState();
}

class _DestinationDetailPageState extends State<DestinationDetailPage> {
  late bool _isFavorite = widget.isFavorite;
  late Destination _destination = widget.destination;
  bool _isLoadingDetails = false;
  String? _detailError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    if (_destination.placeId != null && _destination.provinceId != null) {
      _loadDetails();
    }
  }

  Future<void> _loadDetails() async {
    final provinceId = _destination.provinceId;
    if (provinceId == null) return;
    setState(() {
      _isLoadingDetails = true;
      _detailError = null;
    });
    try {
      final detail = await widget.tourismApi.fetchDestinationDetail(
        TourismProvince(id: provinceId, name: _destination.region),
        _destination,
      );
      if (!mounted) return;
      setState(() {
        _destination = detail;
        _isLoadingDetails = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoadingDetails = false;
        _detailError = 'Detail belum berhasil diperbarui: $error';
      });
    }
  }

  Future<void> _toggleFavorite() async {
    if (_saving) return;
    setState(() => _saving = true);
    await widget.onFavoriteTap(_destination);
    if (mounted) {
      setState(() {
        _isFavorite = widget.favoriteStatus();
        _saving = false;
      });
    }
  }

  Future<void> _openMap({bool directions = false}) async {
    try {
      final uri = directions
          ? DestinationMaps.directions(_destination)
          : DestinationMaps.location(_destination);
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened) throw StateError('Map unavailable');
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Google Maps belum dapat dibuka. Coba lagi.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final destination = _destination;
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 315,
            pinned: true,
            backgroundColor: _forest,
            foregroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            actions: [
              IconButton(
                tooltip: _isFavorite
                    ? 'Hapus dari koleksi'
                    : 'Simpan ke koleksi',
                onPressed: _saving ? null : _toggleFavorite,
                icon: Icon(
                  _isFavorite
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                ),
              ),
              const SizedBox(width: 8),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: _DestinationArtwork(
                destination: destination,
                emojiSize: 92,
                showLabel: true,
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 32),
            sliver: SliverList.list(
              children: [
                Row(
                  children: [
                    _CategoryPill(label: destination.category),
                    const Spacer(),
                    const Icon(Icons.star_rounded, color: _orange, size: 19),
                    const SizedBox(width: 4),
                    Text(
                      destination.rating > 0
                          ? destination.rating.toStringAsFixed(1)
                          : 'Belum ada rating',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                const SizedBox(height: 13),
                Text(
                  destination.name,
                  style: const TextStyle(
                    fontSize: 30,
                    height: 1.15,
                    letterSpacing: -0.8,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      color: _leaf,
                      size: 18,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      destination.region,
                      style: const TextStyle(color: _muted, fontSize: 14),
                    ),
                  ],
                ),
                if (destination.address != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.place_outlined, color: _leaf, size: 18),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          destination.address!,
                          style: const TextStyle(
                            color: _muted,
                            fontSize: 13,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 23),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5EDDE),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: const Color(0xFFD3DFC9)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.map_rounded, color: _forest),
                          SizedBox(width: 10),
                          Text(
                            'Lokasi & rute',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        destination.address ??
                            '${destination.name}, ${destination.region}',
                        style: const TextStyle(height: 1.5),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Lihat lokasi atau pilih titik awal perjalanan di Google Maps.',
                        style: TextStyle(
                          fontSize: 12,
                          color: _leaf,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          FilledButton.icon(
                            onPressed: () => _openMap(),
                            icon: const Icon(Icons.location_on_outlined),
                            label: const Text('Buka Maps'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _openMap(directions: true),
                            icon: const Icon(Icons.directions_rounded),
                            label: const Text('Petunjuk arah'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (widget.onAddVisit != null &&
                    widget.onOpenMission != null) ...[
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => widget.onAddVisit!(destination),
                        icon: const Icon(Icons.event_available_outlined),
                        label: const Text('Tambah jadwal'),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: () => widget.onOpenMission!(destination),
                        icon: const Icon(Icons.emoji_events_outlined),
                        label: const Text('Misi wisata'),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 24),
                const Text(
                  'Tentang tempat ini',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                if (_isLoadingDetails) ...[
                  const SizedBox(height: 10),
                  const LinearProgressIndicator(),
                ],
                if (_detailError != null) ...[
                  const SizedBox(height: 10),
                  _InlineApiError(
                    message: _detailError!,
                    onRetry: _loadDetails,
                  ),
                ],
                const SizedBox(height: 9),
                Text(
                  destination.description,
                  style: const TextStyle(
                    color: Color(0xFF59635B),
                    fontSize: 15,
                    height: 1.65,
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Yang bisa kamu nikmati',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: destination.tags
                      .map((tag) => _CategoryPill(label: tag))
                      .toList(),
                ),
                const SizedBox(height: 22),
                Container(
                  padding: const EdgeInsets.all(17),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.schedule_rounded, color: _leaf),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Durasi rekomendasi',
                              style: TextStyle(color: _muted, fontSize: 12),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              destination.duration,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 36,
                        color: const Color(0xFFE8EAE5),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Estimasi biaya',
                              style: TextStyle(color: _muted, fontSize: 12),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              destination.price,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  destination.placeId == null
                      ? 'Informasi biaya merupakan data ilustrasi untuk '
                            'keperluan demo dan dapat berubah.'
                      : 'Harga tiket dan jam kunjungan dapat berubah. '
                            'Periksa informasi resmi sebelum berangkat.',
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
                if (destinationPhotos[destination.id] case final photo?) ...[
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: () async {
                      try {
                        final opened = await launchUrl(
                          Uri.parse(photo.source),
                          mode: LaunchMode.externalApplication,
                        );
                        if (!opened) throw StateError('Source unavailable');
                      } catch (_) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Sumber foto belum dapat dibuka.'),
                            ),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.photo_outlined, size: 16),
                    label: Text(
                      'Foto: ${photo.credit}\nDipotong untuk tampilan • Sumber & lisensi',
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
                ],
                DestinationCommentsSection(
                  destinationId: widget.destination.id,
                  comments: widget.comments,
                  user: widget.user,
                  onLogin: widget.onLogin,
                ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: () => widget.onCreateMemory(_destination),
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: const Text('Bagikan kenangan di sini'),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(22, 10, 22, 12),
        child: FilledButton.icon(
          onPressed: _saving ? null : _toggleFavorite,
          style: FilledButton.styleFrom(
            backgroundColor: _forest,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
          icon: Icon(
            _isFavorite ? Icons.bookmark_rounded : Icons.bookmark_add_outlined,
          ),
          label: Text(
            _isFavorite ? 'Tersimpan di koleksi' : 'Simpan ke koleksi',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}

class _FeaturedBanner extends StatelessWidget {
  const _FeaturedBanner({required this.destination, required this.onTap});

  final Destination destination;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(23),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 240,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _DestinationArtwork(
                destination: destination,
                emojiSize: 100,
                showLabel: false,
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.02),
                      Colors.black.withValues(alpha: 0.67),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 18,
                right: 18,
                bottom: 17,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'INSPIRASI PERJALANAN',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                letterSpacing: 1,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            destination.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                            ),
                          ),
                          Text(
                            destination.region,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 42,
                      height: 42,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.arrow_outward_rounded,
                        color: _forest,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DestinationCard extends StatelessWidget {
  const _DestinationCard({
    required this.destination,
    required this.isFavorite,
    required this.onTap,
    required this.onFavoriteTap,
    required this.horizontal,
  });

  final Destination destination;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onFavoriteTap;
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      color: Colors.white,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(19)),
      child: InkWell(
        onTap: onTap,
        child: horizontal
            ? Row(
                children: [
                  SizedBox(
                    width: 116,
                    height: double.infinity,
                    child: _DestinationArtwork(
                      destination: destination,
                      emojiSize: 43,
                      showLabel: false,
                    ),
                  ),
                  Expanded(child: _cardContent(context, compact: true)),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: SizedBox(
                      width: double.infinity,
                      child: _DestinationArtwork(
                        destination: destination,
                        emojiSize: 57,
                        showLabel: false,
                      ),
                    ),
                  ),
                  _cardContent(context, compact: false),
                ],
              ),
      ),
    );
  }

  Widget _cardContent(BuildContext context, {required bool compact}) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        compact ? 12 : 13,
        compact ? 8 : 10,
        compact ? 7 : 10,
        compact ? 8 : 12,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  destination.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 14 : 15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              Icon(Icons.star_rounded, size: 15, color: _orange),
              const SizedBox(width: 2),
              Text(
                destination.rating > 0
                    ? destination.rating.toStringAsFixed(1)
                    : '—',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.location_on_outlined, size: 14, color: _muted),
              const SizedBox(width: 2),
              Expanded(
                child: Text(
                  destination.region,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _muted, fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              _CategoryPill(label: destination.category),
              const Spacer(),
              InkWell(
                key: Key('favorite-${destination.id}'),
                onTap: onFavoriteTap,
                customBorder: const CircleBorder(),
                child: Padding(
                  padding: const EdgeInsets.all(5),
                  child: Icon(
                    isFavorite
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color: isFavorite ? _forest : _muted,
                    size: 19,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DestinationArtwork extends StatelessWidget {
  const _DestinationArtwork({
    required this.destination,
    required this.emojiSize,
    required this.showLabel,
  });

  final Destination destination;
  final double emojiSize;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final color = Color(destination.colorValue);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color.withValues(alpha: 0.72), color],
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: -36,
            right: -23,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
          Positioned(
            bottom: -55,
            left: -28,
            child: Container(
              width: 155,
              height: 155,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.black.withValues(alpha: 0.08),
              ),
            ),
          ),
          if (destinationPhotos[destination.id] case final photo?)
            Positioned.fill(
              child: Image.asset(
                photo.asset,
                fit: BoxFit.cover,
                errorBuilder: (_, error, stackTrace) => Center(
                  child: Text(
                    destination.emoji,
                    style: TextStyle(fontSize: emojiSize),
                  ),
                ),
              ),
            )
          else if (destination.imageUrl == null)
            Text(destination.emoji, style: TextStyle(fontSize: emojiSize))
          else
            Positioned.fill(
              child: Image.network(
                destination.imageUrl!,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return Center(
                    child: Text(
                      destination.emoji,
                      style: TextStyle(fontSize: emojiSize),
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) => Center(
                  child: Text(
                    destination.emoji,
                    style: TextStyle(fontSize: emojiSize),
                  ),
                ),
              ),
            ),
          if (showLabel)
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.35),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          if (showLabel)
            Positioned(
              top: 72,
              left: 22,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  destination.category.toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    required this.actionLabel,
    required this.onActionTap,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onActionTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
        ),
        TextButton(
          onPressed: onActionTap,
          style: TextButton.styleFrom(
            foregroundColor: _leaf,
            padding: const EdgeInsets.symmetric(horizontal: 8),
          ),
          child: Text(
            actionLabel,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
          ),
        ),
      ],
    );
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF0E9),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: _forest,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onActionTap,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onActionTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: const BoxDecoration(
                color: Color(0xFFEAF0E9),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: _forest, size: 31),
            ),
            const SizedBox(height: 17),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 7),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, height: 1.5, fontSize: 13),
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: 17),
              FilledButton(
                onPressed: onActionTap,
                style: FilledButton.styleFrom(
                  backgroundColor: _forest,
                  foregroundColor: Colors.white,
                ),
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ApiErrorState extends StatelessWidget {
  const _ApiErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, color: _muted, size: 42),
            const SizedBox(height: 12),
            const Text(
              'Data wisata tidak dapat dimuat',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 12, height: 1.4),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba lagi'),
              style: FilledButton.styleFrom(
                backgroundColor: _forest,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InlineApiError extends StatelessWidget {
  const _InlineApiError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1E7),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, color: _orange, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: _ink, fontSize: 12, height: 1.4),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Ulangi')),
        ],
      ),
    );
  }
}
