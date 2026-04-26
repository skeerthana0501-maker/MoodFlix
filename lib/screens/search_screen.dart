import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:google_fonts/google_fonts.dart';
import '../service/movie_service.dart';
import '../models/movie_model.dart';
import '../widgets/movie_card.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  _SearchScreenState createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final MovieService _service = MovieService();
  final TextEditingController _controller = TextEditingController();
  List<Movie> _results = [];
  bool _isLoading = false;

  void _search(String val) async {
    if (val.isEmpty) return;
    setState(() => _isLoading = true);
    final results = await _service.searchMovies(val);
    setState(() {
      _results = results;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: TextField(
          controller: _controller,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'SEARCH THE ARCHIVE...',
            hintStyle: TextStyle(color: Colors.white24, fontSize: 12),
            border: InputBorder.none,
          ),
          onSubmitted: _search,
        ),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.search, size: 20),
            onPressed: () => _search(_controller.text),
          ),
        ],
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Color(0xFFFF6321)))
        : _results.isEmpty 
          ? Center(child: Text("NO RECORDS FOUND.", style: GoogleFonts.jetbrainsMono(color: Colors.white10)))
          : GridView.builder(
              padding: const EdgeInsets.all(24),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2, 
                childAspectRatio: 0.68, 
                crossAxisSpacing: 16, 
                mainAxisSpacing: 24
              ),
              itemCount: _results.length,
              itemBuilder: (context, i) => MovieCard(movie: _results[i]),
            ),
    );
  }
}
