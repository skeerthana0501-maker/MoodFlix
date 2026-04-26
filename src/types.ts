export type Mood = 'Happy' | 'Sad' | 'Energetic' | 'Calm' | 'Lonely' | 'Scared' | 'Curious';

export type MovieSource = 'tmdb' | 'ai' | 'imdb';

export interface Movie {
  id: number;
  title: string;
  overview: string;
  poster_path: string | null;
  backdrop_path?: string | null;
  vote_average: number;
  release_date: string;
  genre_ids: number[];
  cast?: string[];
  director?: string;
  producers?: string;
  trailer_key?: string;
}

export interface UserProfile {
  uid: string;
  email: string;
  displayName: string;
  photoURL: string;
}

export const MOOD_CONFIG: Record<Mood, { genres: number[]; color: string; icon: string }> = {
  Happy: { genres: [35, 16, 10402], color: 'from-yellow-400 to-orange-500', icon: '😊' },
  Sad: { genres: [18, 10749], color: 'from-blue-400 to-indigo-600', icon: '😢' },
  Energetic: { genres: [28, 12, 53], color: 'from-red-500 to-orange-600', icon: '⚡' },
  Calm: { genres: [99, 14], color: 'from-teal-400 to-emerald-500', icon: '🧘' },
  Lonely: { genres: [18, 10402], color: 'from-purple-500 to-indigo-700', icon: '👤' },
  Scared: { genres: [27, 9648], color: 'from-slate-700 to-black', icon: '👻' },
  Curious: { genres: [9648, 878], color: 'from-cyan-400 to-blue-500', icon: '🤔' },
};
