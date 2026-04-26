import 'package:flutter/material.dart';
import '../models/movie_model.dart';

class LibraryProvider extends ChangeNotifier {
  final List<Movie> _favorites = [];

  List<Movie> get favorites => _favorites;

  void toggleFavorite(Movie movie) {
    final index = _favorites.indexWhere((m) => m.title == movie.title);
    if (index >= 0) {
      _favorites.removeAt(index);
      debugPrint("LIB: Removed ${movie.title}");
    } else {
      _favorites.add(movie);
      debugPrint("LIB: Added ${movie.title}");
    }
    notifyListeners();
  }

  bool isFavorite(Movie movie) {
    return _favorites.any((m) => m.title == movie.title);
  }
}
