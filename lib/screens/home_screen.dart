import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';

import '../service/movie_service.dart';
import '../service/library_provider.dart';
import '../models/movie_model.dart';
import '../widgets/movie_row.dart';
import '../widgets/movie_card.dart';
import 'search_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final MovieService _service = MovieService();
  int _bottomIndex = 0;
  String _activeMood = 'Happy';
  late Future<Map<String, List<Movie>>> _homeData;

  @override
  void initState() {
    super.initState();
    _homeData = _service.fetchHomeBatch(_activeMood);
  }

  final List<String> _moods = [
    'Happy', 'Sad', 'Energetic', 'Calm', 'Scared', 'Curious', 
    'Romantic', 'Adventurous', 'Inspired', 'Tense', 'Nostalgic', 'Brave'
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050505),
      body: _buildCurrentPage(),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildCurrentPage() {
    switch (_bottomIndex) {
      case 1: return _buildDiscoverPage();
      case 2: return _buildLibraryPage();
      case 3: return _buildProfilePage();
      default: return _buildMovieHome();
    }
  }

  // --- 1. HOME ---
  Widget _buildMovieHome() {
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverAppBar(
          backgroundColor: Colors.black,
          floating: true,
          pinned: true,
          elevation: 0,
          title: Text('MOODFLIX', style: GoogleFonts.anton(color: const Color(0xFFFF6321), letterSpacing: 2, fontSize: 24)),
          actions: [
            IconButton(
              icon: const Icon(LucideIcons.search, size: 20, color: Colors.white70),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SearchScreen())),
            ),
            const SizedBox(width: 8),
          ],
        ),
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 32, 24, 0),
                child: Text('SELECT YOUR', style: GoogleFonts.jetbrainsMono(fontSize: 10, color: Colors.white24, letterSpacing: 2)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 0),
                child: Text('EMOTIONAL ARCHIVE', style: GoogleFonts.playfairDisplay(fontSize: 32, color: Colors.white, fontWeight: FontWeight.bold, fontStyle: FontStyle.italic)),
              ),
              Container(
                height: 40,
                margin: const EdgeInsets.symmetric(vertical: 24),
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  itemCount: _moods.length,
                  itemBuilder: (context, i) => Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ChoiceChip(
                      label: Text(_moods[i].toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                      selected: _activeMood == _moods[i],
                      onSelected: (s) {
                        setState(() {
                          _activeMood = _moods[i];
                          _homeData = _service.fetchHomeBatch(_activeMood);
                        });
                      },
                      selectedColor: const Color(0xFFFF6321),
                      backgroundColor: Colors.white.withOpacity(0.05),
                      showCheckmark: false,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4), side: BorderSide.none),
                      labelStyle: TextStyle(color: _activeMood == _moods[i] ? Colors.black : Colors.white60),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        FutureBuilder<Map<String, List<Movie>>>(
          future: _homeData,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator(color: Color(0xFFFF6321))),
              );
            }
            if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
              return SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(LucideIcons.wifiOff, color: Colors.white10),
                      const SizedBox(height: 8),
                      Text("ARCHIVE_OFFLINE", style: GoogleFonts.jetbrainsMono(color: Colors.white10, fontSize: 10)),
                    ],
                  )
                ),
              );
            }
            final data = snapshot.data!;
            return SliverList(
              delegate: SliverChildListDelegate([
                MovieRow(title: "Top Picks For You", movies: data['top_picks'] ?? []),
                MovieRow(title: "Instant Classics", movies: data['classics'] ?? []),
                MovieRow(title: "Hidden Gems", movies: data['hidden_gems'] ?? []),
                MovieRow(title: "Critically Recommended", movies: data['recommended'] ?? []),
                const SizedBox(height: 100),
              ]),
            );
          },
        )
      ],
    );
  }

  // --- 2. DISCOVER ---
  Widget _buildDiscoverPage() {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.black, 
        elevation: 0,
        title: Text("GLOBAL_DISCOVER", style: GoogleFonts.jetbrainsMono(fontSize: 12, color: Colors.white54, letterSpacing: 2))
      ),
      body: FutureBuilder<List<Movie>>(
        future: _service.fetchTrending(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFFFF6321)));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("NO ARCHIVES FOUND"));
          }
          return GridView.builder(
            padding: const EdgeInsets.all(24),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, 
              childAspectRatio: 0.65, 
              crossAxisSpacing: 16, 
              mainAxisSpacing: 24
            ),
            itemCount: snapshot.data!.length,
            itemBuilder: (context, i) => MovieCard(movie: snapshot.data![i]),
          );
        },
      ),
    );
  }

  // --- 3. LIBRARY ---
  Widget _buildLibraryPage() {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.black, 
        elevation: 0,
        title: Text("PERSONAL_ARCHIVE", style: GoogleFonts.jetbrainsMono(fontSize: 12, color: Colors.white54, letterSpacing: 2))
      ),
      body: Consumer<LibraryProvider>(
        builder: (context, library, child) {
          if (library.favorites.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(LucideIcons.library, size: 48, color: Colors.white10),
                  const SizedBox(height: 16),
                  Text("YOUR ARCHIVE IS EMPTY", style: GoogleFonts.jetbrainsMono(color: Colors.white10, fontSize: 10)),
                ],
              )
            );
          }
          return GridView.builder(
            padding: const EdgeInsets.all(24),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, 
              childAspectRatio: 0.65, 
              crossAxisSpacing: 16, 
              mainAxisSpacing: 24
            ),
            itemCount: library.favorites.length,
            itemBuilder: (context, i) => MovieCard(movie: library.favorites[i]),
          );
        },
      ),
    );
  }

  // --- 4. PROFILE ---
  Widget _buildProfilePage() {
    final user = FirebaseAuth.instance.currentUser;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 60),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFFF6321), width: 2),
            ),
            child: CircleAvatar(
              radius: 60, 
              backgroundColor: Colors.white.withOpacity(0.05), 
              child: const Icon(LucideIcons.user, color: Color(0xFFFF6321), size: 50)
            ),
          ),
          const SizedBox(height: 32),
          Text(user?.email?.split('@')[0].toUpperCase() ?? "GUEST_ARCHIVIST", style: GoogleFonts.anton(fontSize: 28, letterSpacing: 1.5, color: Colors.white)),
          const SizedBox(height: 8),
          Text("CINEMA LEVEL: SENIOR ALUMNUS", style: GoogleFonts.jetbrainsMono(color: const Color(0xFFFF6321), fontSize: 10, letterSpacing: 2)),
          const SizedBox(height: 48),
          _buildProfileStat("ARCHIVED_RECORDS", Provider.of<LibraryProvider>(context).favorites.length.toString()),
          _buildProfileStat("ACCOUNT_STATUS", "AUTHENTICATED"),
          _buildProfileStat("CURRENT_MODE", "PROFESSOR_VIEW_ACTIVE"),
          const SizedBox(height: 60),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => FirebaseAuth.instance.signOut(),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white.withOpacity(0.05),
                padding: const EdgeInsets.symmetric(vertical: 16),
                side: const BorderSide(color: Colors.white10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
              ),
              child: Text("TERMINATE_SESSION", style: GoogleFonts.jetbrainsMono(color: Colors.redAccent, fontSize: 10, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileStat(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        children: [
          Text(label, style: GoogleFonts.jetbrainsMono(fontSize: 9, color: Colors.white24, letterSpacing: 2)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontSize: 14, color: Colors.white, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Container(height: 1, width: 40, color: Colors.white10),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: Colors.white10))),
      child: BottomNavigationBar(
        currentIndex: _bottomIndex,
        onTap: (i) => setState(() => _bottomIndex = i),
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.black,
        selectedItemColor: const Color(0xFFFF6321),
        unselectedItemColor: Colors.white24,
        selectedLabelStyle: const TextStyle(fontSize: 8, fontWeight: FontWeight.bold),
        unselectedLabelStyle: const TextStyle(fontSize: 8),
        items: const [
          BottomNavigationBarItem(icon: Padding(padding: EdgeInsets.only(bottom: 4), child: Icon(LucideIcons.home, size: 20)), label: 'HOME'),
          BottomNavigationBarItem(icon: Padding(padding: EdgeInsets.only(bottom: 4), child: Icon(LucideIcons.compass, size: 20)), label: 'DISCOVER'),
          BottomNavigationBarItem(icon: Padding(padding: EdgeInsets.only(bottom: 4), child: Icon(LucideIcons.library, size: 20)), label: 'ARCHIVE'),
          BottomNavigationBarItem(icon: Padding(padding: EdgeInsets.only(bottom: 4), child: Icon(LucideIcons.user, size: 20)), label: 'IDENTITY'),
        ],
      ),
    );
  }
}
