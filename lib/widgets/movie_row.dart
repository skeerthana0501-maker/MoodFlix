import 'package:flutter/material.dart';
import '../models/movie_model.dart';
import '../service/movie_service.dart';
import '../widgets/movie_card.dart';

class MovieRow extends StatelessWidget {
  final String title;
  final List<Movie> movies;

  const MovieRow({super.key, required this.title, required this.movies});

  @override
  Widget build(BuildContext context) {
    if (movies.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          child: Text(
            title.toUpperCase(), 
            style: const TextStyle(
              fontSize: 12, 
              letterSpacing: 2, 
              fontWeight: FontWeight.bold, 
              color: Colors.white54
            )
          ),
        ),
        SizedBox(
          height: 280,
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            scrollDirection: Axis.horizontal,
            itemCount: movies.length,
            itemBuilder: (c, i) => Container(
              width: 160, 
              margin: const EdgeInsets.only(right: 16), 
              child: MovieCard(movie: movies[i])
            ),
          ),
        )
      ],
    );
  }
}
