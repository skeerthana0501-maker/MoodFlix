/// <reference types="vite/client" />
import { Movie } from '../types';

const API_KEY = (import.meta as any).env.VITE_TMDB_API_KEY;
const BASE_URL = '/api/tmdb';

export const getMoviesByGenres = async (genreIds: number[]): Promise<Movie[]> => {
  const genres = genreIds.join(',');
  const url = `${BASE_URL}/discover/movie?with_genres=${genres}&sort_by=popularity.desc&include_adult=false`;

  try {
    const response = await fetch(url);
    if (!response.ok) throw new Error("TMDb access restricted");
    const data = await response.json();
    return data.results || [];
  } catch (error) {
    console.warn("TMDb unreachable through proxy. Falling back to AI.");
    return [];
  }
};

export const searchMovies = async (query: string): Promise<Movie[]> => {
  const url = `${BASE_URL}/search/movie?query=${encodeURIComponent(query)}&include_adult=false`;

  try {
    const response = await fetch(url);
    if (!response.ok) throw new Error("TMDb access restricted");
    const data = await response.json();
    return data.results || [];
  } catch (error) {
    console.warn("TMDb search failed via proxy. Falling back to AI.");
    return [];
  }
};

export const getTrendingMovies = async (): Promise<Movie[]> => {
  const url = `${BASE_URL}/trending/movie/week`;

  try {
    const response = await fetch(url);
    if (!response.ok) throw new Error("TMDb access restricted");
    const data = await response.json();
    return data.results || [];
  } catch (error) {
    console.warn("TMDb trending failed via proxy. Falling back to AI.");
    return [];
  }
};

export const getMovieDetails = async (movieId: number): Promise<Partial<Movie>> => {
  const url = `${BASE_URL}/movie/${movieId}?append_to_response=credits,videos`;

  try {
    const response = await fetch(url);
    if (!response.ok) return {};
    const data = await response.json();

    const cast = data.credits?.cast?.slice(0, 5).map((c: any) => c.name) || [];
    const director = data.credits?.crew?.find((c: any) => c.job === 'Director')?.name || '';
    const producers = data.credits?.crew?.filter((c: any) => c.job === 'Producer').slice(0, 2).map((c: any) => c.name).join(', ') || '';
    const trailer = data.videos?.results?.find((v: any) => v.type === 'Trailer' && v.site === 'YouTube')?.key || '';

    return {
      cast,
      director,
      producers,
      trailer_key: trailer,
      backdrop_path: data.backdrop_path
    };
  } catch (error) {
    return {};
  }
};
