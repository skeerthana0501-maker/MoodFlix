import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/movie_model.dart';
import '../service/movie_service.dart';

class MovieDetailScreen extends StatelessWidget {
  final Movie movie;
  final MovieService _service = MovieService();

  MovieDetailScreen({super.key, required this.movie});

  Future<void> _launchTrailer() async {
    if (movie.trailerKey != null) {
      final url = Uri.parse('https://www.youtube.com/watch?v=${movie.trailerKey}');
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: CustomScrollOverflow(movie: movie, service: _service, onPlayTrailer: _launchTrailer),
    );
  }
}

class CustomScrollOverflow extends StatelessWidget {
  final Movie movie;
  final MovieService service;
  final VoidCallback onPlayTrailer;

  const CustomScrollOverflow({
    super.key, 
    required this.movie, 
    required this.service,
    required this.onPlayTrailer,
  });

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 450,
          backgroundColor: Colors.black,
          leading: IconButton(
            icon: const Icon(LucideIcons.chevronLeft, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          flexibleSpace: FlexibleSpaceBar(
            background: Stack(
              fit: StackFit.expand,
              children: [
                ShaderMask(
                  shaderCallback: (rect) {
                    return const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Colors.black],
                    ).createShader(Rect.fromLTRB(0, 0, rect.width, rect.height));
                  },
                  blendMode: BlendMode.dstIn,
                  child: Image.network(
                    movie.backdropPath ?? movie.posterPath,
                    fit: BoxFit.cover,
                  ),
                ),
                if (movie.trailerKey != null)
                  Center(
                    child: GestureDetector(
                      onTap: onPlayTrailer,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF6321).withOpacity(0.8),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(LucideIcons.play, color: Colors.white, size: 32),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        movie.title.toUpperCase(), 
                        style: GoogleFonts.anton(fontSize: 32, color: Colors.white, letterSpacing: 1.5)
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
                const SizedBox(height: 8),
                Text(
                  movie.releaseDate,
                  style: const TextStyle(color: Colors.white38, fontSize: 12),
                ),
                const SizedBox(height: 16),
                
                // CAST & CREW
                if (movie.director.isNotEmpty || movie.cast.isNotEmpty) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('PRODUCTION_DETAILS', style: GoogleFonts.jetbrainsMono(fontSize: 10, color: const Color(0xFFFF6321), letterSpacing: 2)),
                      TextButton.icon(
                        onPressed: () async {
                          final url = Uri.parse('https://www.themoviedb.org/movie/${movie.id}');
                          if (await canLaunchUrl(url)) await launchUrl(url, mode: LaunchMode.externalApplication);
                        },
                        icon: const Icon(LucideIcons.externalLink, size: 12, color: Colors.white38),
                        label: const Text("VIEW ON TMDB", style: TextStyle(color: Colors.white38, fontSize: 8, letterSpacing: 1)),
                      ),
                    ],
                  ),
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
                Text(
                  movie.overview, 
                  style: const TextStyle(color: Colors.white70, height: 1.6, fontSize: 14)
                ),
                const SizedBox(height: 48),
                Text('CRITICAL_REVIEWS', style: GoogleFonts.jetbrainsMono(fontSize: 10, color: const Color(0xFFFF6321), letterSpacing: 2)),
                const SizedBox(height: 16),
                FutureBuilder<List<String>>(
                  future: service.getMovieReviews(movie.id, movie.title),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const LinearProgressIndicator(color: Color(0xFFFF6321), backgroundColor: Colors.white10);
                    }
                    final reviews = snapshot.data ?? ["No reviews available for this archive."];
                    return Column(
                      children: reviews.map((r) => Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(LucideIcons.star, size: 12, color: Color(0xFFFF6321)),
                                  SizedBox(width: 8),
                                  Text("VERIFIED_ALUMNUS", style: TextStyle(fontSize: 9, color: Colors.white38, letterSpacing: 1)),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text("\"$r\"", style: const TextStyle(fontSize: 13, color: Colors.white, fontStyle: FontStyle.italic)),
                            ],
                          ),
                        ),
                      )).toList(),
                    );
                  },
                ),
                const SizedBox(height: 100),
              ],
            ),
          ),
        )
      ],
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
