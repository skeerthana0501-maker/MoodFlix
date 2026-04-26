import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../models/movie_model.dart';
import '../service/library_provider.dart';
import '../screens/movie_detail_screen.dart';

class MovieCard extends StatelessWidget {
  final Movie movie;
  const MovieCard({super.key, required this.movie});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context, 
        MaterialPageRoute(builder: (_) => MovieDetailScreen(movie: movie))
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    movie.posterPath,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: Colors.white10,
                      child: const Icon(LucideIcons.film, color: Colors.white24),
                    ),
                  ),
                ),
                // HEART ICON
                Positioned(
                  top: 4, right: 4,
                  child: Consumer<LibraryProvider>(
                    builder: (context, library, child) {
                      final isFav = library.isFavorite(movie);
                      return IconButton(
                        icon: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.5),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isFav ? LucideIcons.heart : LucideIcons.heart,
                            fill: isFav ? 1.0 : 0.0, // Some icon fonts support fill
                            size: 16,
                            color: isFav ? const Color(0xFFFF6321) : Colors.white70,
                          ),
                        ),
                        onPressed: () {
                          library.toggleFavorite(movie);
                          // Simple feedback
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(isFav ? "REMOVED FROM ARCHIVE" : "ADDED TO ARCHIVE", style: const TextStyle(fontSize: 10)),
                              duration: const Duration(seconds: 1),
                              backgroundColor: Colors.black87,
                            )
                          );
                        },
                      );
                    },
                  ),
                ),
                // RATING BADGE
                Positioned(
                  bottom: 8, left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.7),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      "${movie.rating}",
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.orange),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            movie.title.toUpperCase(),
            maxLines: 1,
            style: const TextStyle(
              fontSize: 11, 
              fontWeight: FontWeight.bold, 
              color: Colors.white,
              overflow: TextOverflow.ellipsis
            ),
          ),
          Text(
            movie.releaseDate,
            style: const TextStyle(fontSize: 9, color: Colors.white38),
          ),
        ],
      ),
    );
  }
}
