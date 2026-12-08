import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/models/technician_model.dart';
import '../../core/services/database_seeder.dart';
import '../../core/services/profile_store.dart';
import '../../core/theme/app_colors.dart';
import 'page_scaffold.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  List<TechnicianModel> _favoriteTechnicians = [];
  List<TechnicianModel> _allTechnicians = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
    ProfileStore.instance.addListener(_onStoreChanged);
  }

  @override
  void dispose() {
    ProfileStore.instance.removeListener(_onStoreChanged);
    super.dispose();
  }

  void _onStoreChanged() {
    // Refresh favorites list when heart toggles.
    _loadFavoritesOnly();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final favsFuture = ProfileStore.instance.loadFavoriteTechnicians();
      final allFuture = DatabaseSeeder.instance.getTechnicians(
        onlyAvailable: false,
      );
      final results = await Future.wait([favsFuture, allFuture]);
      if (!mounted) return;
      setState(() {
        _favoriteTechnicians = results[0];
        _allTechnicians = results[1];
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _loadFavoritesOnly() async {
    try {
      final favs = await ProfileStore.instance.loadFavoriteTechnicians();
      if (!mounted) return;
      setState(() => _favoriteTechnicians = favs);
    } catch (_) {
      // Ignore transient errors; UI still shows current cache.
    }
  }

  Widget _techTile(TechnicianModel t) {
    final fav = ProfileStore.instance.isFavorite(t.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kBorder.withValues(alpha: 0.7)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: const Color(0xFFDCE9FF),
            backgroundImage: (t.photoUrl != null && t.photoUrl!.isNotEmpty)
                ? NetworkImage(t.photoUrl!)
                : null,
            child: (t.photoUrl == null || t.photoUrl!.isEmpty)
                ? Text(
                    t.name.isNotEmpty ? t.name[0] : '?',
                    style: GoogleFonts.manrope(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: kBlue,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.name,
                  style: GoogleFonts.manrope(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: kNavy,
                  ),
                ),
                Row(
                  children: [
                    Text(
                      '${t.specialty} · ',
                      style: GoogleFonts.manrope(fontSize: 14, color: kGrey),
                    ),
                    const Icon(Icons.star, size: 16, color: Color(0xFFF5B301)),
                    Text(
                      ' ${t.rating.toStringAsFixed(1)}',
                      style: GoogleFonts.manrope(fontSize: 14, color: kGrey),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () {
              ProfileStore.instance.toggleFavorite(t.id);
              // Immediate UI feedback; listener will refresh list shortly.
              setState(() {});
            },
            icon: Icon(
              fav ? Icons.favorite : Icons.favorite_border,
              color: fav ? const Color(0xFFE5484D) : kGrey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      text,
      style: GoogleFonts.manrope(
        fontSize: 14,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.1,
        color: kGrey,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: 'Favorites',
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Failed to load technicians',
                      style: GoogleFonts.manrope(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: kNavy,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.manrope(fontSize: 13, color: kGrey),
                    ),
                    const SizedBox(height: 16),
                    TextButton(onPressed: _load, child: const Text('Retry')),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _label('MY FAVORITES'),
                if (_favoriteTechnicians.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      'No favorites yet. Tap the heart on a technician below.',
                      style: GoogleFonts.manrope(fontSize: 15, color: kGrey),
                    ),
                  )
                else
                  for (final t in _favoriteTechnicians) _techTile(t),
                const SizedBox(height: 14),
                _label('TECHNICIANS'),
                if (_allTechnicians.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      'No technicians available right now.',
                      style: GoogleFonts.manrope(fontSize: 15, color: kGrey),
                    ),
                  )
                else
                  for (final t in _allTechnicians) _techTile(t),
              ],
            ),
    );
  }
}
