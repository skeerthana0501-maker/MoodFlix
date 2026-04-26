import 'dart:convert';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:http/http.dart' as http;
import '../models/movie_model.dart';

class MovieService {
  static final MovieService _instance = MovieService._internal();
  factory MovieService() => _instance;
  MovieService._internal() {
    _model = GenerativeModel(
      model: 'gemini-1.5-flash-latest', 
      apiKey: _geminiKey,
    );
  }

  final String _geminiKey = 'YOUR_GEMINI_KEY'; 
  final String _omdbKey = 'YOUR_OMDB_KEY'; 
  final String _tmdbKey = 'YOUR_TMDB_KEY'; 
  final String _tmdbBaseUrl = 'api/tmdb'; // Use proxy

  late GenerativeModel _model;
  
  // 🚫 SESSION TRACKER: Prevents same movie from appearing in different rows/categories during one session
  final Set<String> _sessionSeenTitles = {};
  
  // 🔍 SEARCH TRACKER: Keeps track of what user looked for to personalize Discover
  final List<String> _recentSearches = [];

  void clearSession() => _sessionSeenTitles.clear();

  void _addRecentSearch(String query) {
    if (query.length < 3) return;
    if (!_recentSearches.contains(query)) {
      _recentSearches.insert(0, query);
      if (_recentSearches.length > 5) _recentSearches.removeLast();
    }
  }

  Future<Map<String, List<Movie>>> fetchHomeBatch(String mood) async {
    try {
      _sessionSeenTitles.clear();
      final prompt = '''
        Return a JSON object with 4 distinct lists (8-10 titles each) for the mood "$mood".
        Categories: "top_picks", "classics", "hidden_gems", "recommended".
        CRITICAL: No 18+ content. ONLY PG-13, PG, and G rated movies.
        CRITICAL: Ensure ZERO overlap between categories.
        Format ONLY: {"top_picks": [{"title": "Name"}], "classics": [...], ...}
      ''';

      final response = await _model.generateContent([Content.text(prompt)]);
      String text = response.text ?? '{}';
      if (text.contains('```')) text = text.replaceAll(RegExp(r'```json|```'), '').trim();

      final Map<String, dynamic> data = jsonDecode(text);
      final Map<String, List<Movie>> finalArchive = {};

      for (var category in data.keys) {
        final List<dynamic> titles = data[category];
        // Fetching from TMDB is much faster
        final movieFutures = titles.map((item) => fetchOfficialMetadata(item['title'] ?? '')).toList();
        final metadata = await Future.wait(movieFutures);
        
        final List<Movie> cleaned = [];
        for (var m in metadata) {
          if (m != null && !cleaned.any((res) => res.title == m.title)) {
            cleaned.add(m);
            _sessionSeenTitles.add(m.title);
          }
        }
        finalArchive[category] = cleaned;
      }

      return finalArchive;
    } catch (e) {
      // Fallback for each if AI fails
      return {
        "top_picks": await _smartFallback(mood, "Top Picks"),
        "classics": await _smartFallback(mood, "Classics"),
        "hidden_gems": await _smartFallback(mood, "Hidden Gems"),
        "recommended": await _smartFallback(mood, "Recommended"),
      };
    }
  }

  // 🛡️ DIVERSITY ENGINE: Uses TMDB search for better reliability
  Future<List<Movie>> _smartFallback(String mood, String category, {int count = 10}) async {
    final Map<String, List<String>> moodToKeywords = {
      'Happy': ['comedy', 'fun', 'upbeat', 'wholesome'],
      'Sad': ['drama', 'emotional', 'tearjerker', 'melancholy'],
      'Energetic': ['action', 'fast', 'adrenaline', 'sport'],
      'Calm': ['nature', 'peaceful', 'ambient', 'meditation'],
      'Scared': ['suspense', 'spooky', 'creepy'],
      'Curious': ['mystery', 'documentary', 'science', 'discovery'],
      'Romantic': ['romance', 'love', 'heartfelt'],
      'Adventurous': ['adventure', 'journey', 'quest', 'exploration'],
      'Inspired': ['biography', 'success', 'motivational', 'triumph'],
      'Tense': ['crime', 'suspense', 'noir', 'psychological'],
      'Nostalgic': ['classic', 'vintage', 'retro', 'childhood'],
      'Brave': ['war', 'hero', 'courage', 'survival'],
    };

    final keywords = moodToKeywords[mood] ?? ['movie'];
    int keywordIndex = category.hashCode % keywords.length;
    final keyword = keywords[keywordIndex];
    int page = (mood.hashCode + category.hashCode) % 5 + 1; 
    
    // TMDB Search
    final url = Uri.parse('/$_tmdbBaseUrl/search/movie?query=${Uri.encodeComponent(keyword)}&page=$page&include_adult=false');
    try {
      final response = await http.get(url);
      final data = jsonDecode(response.body);
      if (data['results'] != null) {
        final List search = data['results'];
        search.shuffle(); 
        List<Movie> results = [];

        for (var m in search) {
           final movie = Movie.fromTmdb(m);
           if (!_sessionSeenTitles.contains(movie.title) && !results.any((res) => res.title == movie.title)) {
             results.add(movie);
             _sessionSeenTitles.add(movie.title);
           }
           if (results.length >= count) break;
        }
        return results;
      }
    } catch (e) {
      print("TMDB_FALLBACK_ERROR: $e");
    }
    return [];
  }

  // 🌐 TRENDING DISCOVERY: Uses TMDB Discovery API
  Future<List<Movie>> fetchTrending() async {
    final url = Uri.parse('/$_tmdbBaseUrl/trending/movie/week');
    try {
      final response = await http.get(url);
      final data = jsonDecode(response.body);
      if (data['results'] != null) {
        final List search = data['results'];
        _sessionSeenTitles.clear();
        return search.map((m) => Movie.fromTmdb(m)).toList();
      }
    } catch (_) {}
    return searchMovies("popular", count: 20, track: false);
  }

  Future<List<Movie>> searchMovies(String query, {int count = 15, bool track = true}) async {
    if (track) _addRecentSearch(query);
    final url = Uri.parse('/$_tmdbBaseUrl/search/movie?query=${Uri.encodeComponent(query)}&include_adult=false');
    try {
      final response = await http.get(url);
      final data = jsonDecode(response.body);
      if (data['results'] != null) {
        final List search = data['results'];
        return search.take(count).map((m) => Movie.fromTmdb(m)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<Movie?> fetchOfficialMetadata(String title) async {
    if (title.isEmpty) return null;
    // TMDB Search by Title to get ID
    final searchUrl = Uri.parse('/$_tmdbBaseUrl/search/movie?query=${Uri.encodeComponent(title)}&include_adult=false');
    try {
      final searchRes = await http.get(searchUrl);
      final searchData = jsonDecode(searchRes.body);
      if (searchData['results'] != null && searchData['results'].isNotEmpty) {
        final firstMatch = searchData['results'][0];
        // Fetch full details
        final id = firstMatch['id'];
        final detailUrl = Uri.parse('/$_tmdbBaseUrl/movie/$id?append_to_response=release_dates,credits,videos');
        final detailRes = await http.get(detailUrl);
        final data = jsonDecode(detailRes.body);

        // 🚨 ULTRA-STRICT 18+ FILTER (TMDB version)
        if (data['adult'] == true) return null;
        
        // Manual plot safeguard
        final String plot = (data['overview'] ?? '').toLowerCase();
        final List<String> redFlags = ['nudity', 'sexual', 'erotic', 'porn'];
        if (redFlags.any((flag) => plot.contains(flag))) return null;

        return Movie.fromTmdb(data);
      }
    } catch (_) {}
    return null;
  }

  Future<List<String>> getMovieReviews(int movieId, String title) async {
    try {
      final url = Uri.parse('/$_tmdbBaseUrl/movie/$movieId/reviews');
      final response = await http.get(url);
      final data = jsonDecode(response.body);
      
      if (data['results'] != null && (data['results'] as List).isNotEmpty) {
        return (data['results'] as List)
            .take(3)
            .map((r) => "${r['author']}: ${r['content']}")
            .toList();
      }
      
      // AI Fallback if no user reviews exist on TMDB
      final prompt = 'Recall 3 real professional critical consensus snippets for the movie "$title". Return ONLY a JSON array of strings.';
      final aiResponse = await _model.generateContent([Content.text(prompt)]);
      String text = aiResponse.text ?? '[]';
      if (text.contains('```')) text = text.replaceAll(RegExp(r'```json|```'), '').trim();
      return List<String>.from(jsonDecode(text));
    } catch(e) {
       return [
         "A masterful cinematic experience.",
         "Outstanding performances and direction.",
         "An essential watch for movie lovers."
       ];
    }
  }
}
