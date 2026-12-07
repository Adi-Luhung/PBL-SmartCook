import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/services/bookmark_service.dart';
import '../../core/services/cook_doc_service.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../auth/auth_page.dart';
import '../explore/eksplorasi_page.dart';
import '../home/beranda_page.dart';
import '../input_bahan/input_bahan_page.dart';
import '../profile/profile_page.dart';
import '../recommendation/recommendation_page.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  bool _showRecommendationInInput = false;
  String _exploreSearchKeyword = '';
  int _exploreSearchRequestId = 0;
  StreamSubscription<AuthState>? _authSub;

  @override
  void reassemble() {
    super.reassemble();
    BookmarkService.instance.loadFromServer();
    CookDocService.instance.loadFromServer();
  }

  @override
  void initState() {
    super.initState();
    BookmarkService.instance.loadFromServer();
    CookDocService.instance.loadFromServer();
    try {
      _authSub = Supabase.instance.client.auth.onAuthStateChange.listen((data) {
        if (data.event == AuthChangeEvent.signedIn ||
            data.event == AuthChangeEvent.initialSession) {
          if (data.session != null) {
            BookmarkService.instance.loadFromServer();
            CookDocService.instance.loadFromServer();
          }
          if (mounted && data.event == AuthChangeEvent.signedIn) {
            setState(() {});
          }
        } else if (data.event == AuthChangeEvent.signedOut) {
          BookmarkService.instance.clearServerBacked();
          if (mounted) {
            setState(() {
              _showRecommendationInInput = false;
            });
          }
        }
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  void _goTo(int index) {
    if (index == 2) {
      final session = Supabase.instance.client.auth.currentSession;
      if (session == null) {
        Navigator.of(context)
            .push(
              MaterialPageRoute(
                builder: (_) => const AuthPage(initialIsLogin: true),
              ),
            )
            .then((_) {
          if (mounted && Supabase.instance.client.auth.currentSession != null) {
            setState(() {
              _index = 2;
            });
          }
        });
        return;
      }
    }

    setState(() {
      if (_index == 2 && index == 2 && _showRecommendationInInput) {
        _showRecommendationInInput = false;
      }
      _index = index;
    });
  }

  void _openInputBahanForm() {
    final session = Supabase.instance.client.auth.currentSession;
    if (session == null) {
      Navigator.of(context)
          .push(
            MaterialPageRoute(
              builder: (_) => const AuthPage(initialIsLogin: true),
            ),
          )
          .then((_) {
        if (mounted && Supabase.instance.client.auth.currentSession != null) {
          setState(() {
            _showRecommendationInInput = false;
            _index = 2;
          });
        }
      });
      return;
    }

    setState(() {
      _showRecommendationInInput = false;
      _index = 2;
    });
  }

  void _openExploreWithSearch(String searchKeyword) {
    setState(() {
      _exploreSearchKeyword = searchKeyword;
      _exploreSearchRequestId++;
      _index = 1;
    });
  }

  void _onSearchWithIngredients(List<String> ingredients) {
    setState(() {
      _showRecommendationInInput = true;
      _index = 2;
    });
  }

  void _onBackToInputBahan() {
    setState(() {
      _showRecommendationInInput = false;
      _index = 2;
    });
  }

  Widget _buildInputTabContent() {
    final session = Supabase.instance.client.auth.currentSession;
    if (session == null) {
      return const AuthPage(initialIsLogin: true);
    }

    if (_showRecommendationInInput) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          _onBackToInputBahan();
        },
        child: RecommendationPage(
          onAddIngredients: _onBackToInputBahan,
          onProfileTap: () => _goTo(3),
          onHomeTap: () => _goTo(0),
        ),
      );
    }

    return InputBahanPage(
      onSearchRecipes: () {
        setState(() {
          _showRecommendationInInput = true;
          _index = 2;
        });
      },
      onSearchRecipesWithIngredients: _onSearchWithIngredients,
      onProfileTap: () => _goTo(3),
      onHomeTap: () => _goTo(0),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      BerandaPage(
        onNavigate: (index) {
          if (index == 2) {
            _openInputBahanForm();
          } else {
            _goTo(index);
          }
        },
        onSearchRecipes: _openExploreWithSearch,
      ),
      EksplorasiPage(
        onProfileTap: () => _goTo(3),
        onHomeTap: () => _goTo(0),
        searchKeyword: _exploreSearchKeyword,
        searchRequestId: _exploreSearchRequestId,
      ),
      _buildInputTabContent(),
      const ProfilePage(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FC),
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: AppBottomNav(currentIndex: _index, onTap: _goTo),
    );
  }
}
