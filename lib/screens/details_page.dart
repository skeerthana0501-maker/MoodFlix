import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/movie_model.dart';
import '../service/movie_service.dart';

class DetailsPage extends StatelessWidget {
  final Movie movie;
  final MovieService _service = MovieService();

  DetailsPage({super.key, required this.movie});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 400,
            backgroundColor: Colors.black,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                   Image.network(
                    movie.backdropPath ?? movie.posterPath,
                    fit: BoxFit.cover,
                  ),
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.black],
                      ),
                    ),
                  ),
                  if (movie.trailerKey != null)
                    Center(
                      child: IconButton(
                        icon: const Icon(LucideIcons.playCircle, size: 64, color: Color(0xFFFF6321)),
                        onPressed: () async {
                           final url = Uri.parse('https://www.youtube.com/watch?v=${movie.trailerKey}');
                           if (await canLaunchUrl(url)) await launchUrl(url);
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          movie.title.toUpperCase(),
                          style: GoogleFonts.anton(fontSize: 32, color: Colors.white, letterSpacing: 1.5),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          border: Border.all(color: const Color(0xFFFF6321)),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text("${movie.rating} SCORE", style: const TextStyle(color: Color(0xFFFF6321), fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  
                  // Production Info
                  if (movie.director.isNotEmpty || movie.cast.isNotEmpty) ...[
                    Text('PRODUCTION_DETAILS', style: GoogleFonts.jetbrainsMono(fontSize: 10, color: const Color(0xFFFF6321), letterSpacing: 2)),
                    const SizedBox(height: 12),
                    if (movie.director.isNotEmpty)
                      _detailRow("Director", movie.director),
                    if (movie.producers.isNotEmpty)
                      _detailRow("Producers", movie.producers),
                    if (movie.cast.isNotEmpty)
                      _detailRow("Lead Cast", movie.cast.join(', ')),
                    const SizedBox(height: 24),
                  ],

                  Text('OVERVIEW', style: GoogleFonts.jetbrainsMono(fontSize: 10, color: const Color(0xFFFF6321), letterSpacing: 2)),
                  const SizedBox(height: 12),
                  Text(movie.overview, style: const TextStyle(color: Colors.white70, height: 1.6, fontSize: 14)),
                  const SizedBox(height: 48),
                  
                  Text('CRITICAL_REVIEWS', style: GoogleFonts.jetbrainsMono(fontSize: 10, color: const Color(0xFFFF6321), letterSpacing: 2)),
                  const SizedBox(height: 16),
                  FutureBuilder<List<String>>(
                    future: _service.getMovieReviews(movie.id, movie.title),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const LinearProgressIndicator(color: Color(0xFFFF6321), backgroundColor: Colors.white10);
                      }
                      final reviews = snapshot.data ?? ["No reviews available."];
                      return Column(
                        children: reviews.map((review) => Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.all(16),
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text("\"$review\"", style: const TextStyle(fontStyle: FontStyle.italic, color: Colors.white, fontSize: 13)),
                        )).toList(),
                      );
                    },
                  ),
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: RichText(
        text: TextSpan(
          children: [
             TextSpan(text: "$label: ", style: const TextStyle(color: Colors.white54, fontSize: 13)),
             TextSpan(text: value, style: const TextStyle(color: Colors.white, fontSize: 13)),
          ]
        )
      ),
    );
  }
}
