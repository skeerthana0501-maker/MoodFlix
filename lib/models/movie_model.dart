class Movie {
  final int id;
  final String title;
  final String overview;
  final String posterPath;
  final String? backdropPath;
  final double rating;
  final String releaseDate;
  final List<Map<String, String>> ratings;
  final String? trailerKey;
  final List<String> cast;
  final String director;
  final String producers;

  Movie({
    required this.id,
    required this.title,
    required this.overview,
    required this.posterPath,
    this.backdropPath,
    required this.rating,
    required this.releaseDate,
    required this.ratings,
    this.trailerKey,
    this.cast = const [],
    this.director = '',
    this.producers = '',
  });

  factory Movie.fromJson(Map<String, dynamic> json) {
    var ratingsList = <Map<String, String>>[];
    if (json['Ratings'] != null) {
      for (var r in json['Ratings']) {
        ratingsList.add({
          'Source': r['Source']?.toString() ?? '',
          'Value': r['Value']?.toString() ?? '',
        });
      }
    }

    return Movie(
      id: json['imdbID'].hashCode,
      title: json['Title'] ?? '',
      overview: json['Plot'] ?? '',
      posterPath: (json['Poster'] != null && json['Poster'] != 'N/A') 
          ? json['Poster'] 
          : 'https://images.unsplash.com/photo-1485846234645-a62644f84728?auto=format&fit=crop&w=800',
      rating: double.tryParse(json['imdbRating'] ?? '0.0') ?? 0.0,
      releaseDate: json['Released'] ?? '',
      ratings: ratingsList,
    );
  }

  factory Movie.fromTmdb(Map<String, dynamic> json) {
    String? trailer;
    if (json['videos'] != null && json['videos']['results'] != null) {
      final videos = json['videos']['results'] as List;
      final trailerObj = videos.firstWhere(
        (v) => v['type'] == 'Trailer' && v['site'] == 'YouTube',
        orElse: () => null,
      );
      if (trailerObj != null) trailer = trailerObj['key'];
    }

    List<String> castList = [];
    String dir = '';
    String prods = '';

    if (json['credits'] != null) {
      final cast = json['credits']['cast'] as List?;
      if (cast != null) {
        castList = cast.take(5).map((c) => c['name'].toString()).toList();
      }

      final crew = json['credits']['crew'] as List?;
      if (crew != null) {
        dir = crew
            .firstWhere((c) => c['job'] == 'Director', orElse: () => {'name': ''})['name']
            .toString();
        prods = crew
            .where((c) => c['job'] == 'Producer')
            .take(2)
            .map((c) => c['name'].toString())
            .join(', ');
      }
    }

    return Movie(
      id: json['id'] ?? 0,
      title: json['title'] ?? json['name'] ?? '',
      overview: json['overview'] ?? '',
      posterPath: json['poster_path'] != null 
          ? 'https://image.tmdb.org/t/p/w500${json['poster_path']}' 
          : 'https://images.unsplash.com/photo-1485846234645-a62644f84728?auto=format&fit=crop&w=800',
      backdropPath: json['backdrop_path'] != null 
          ? 'https://image.tmdb.org/t/p/original${json['backdrop_path']}' 
          : null,
      rating: (json['vote_average'] ?? 0.0).toDouble(),
      releaseDate: json['release_date'] ?? json['first_air_date'] ?? '',
      ratings: [],
      trailerKey: trailer,
      cast: castList,
      director: dir,
      producers: prods,
    );
  }
}
