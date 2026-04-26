import React, { useState, useEffect, FormEvent } from 'react';
import { onAuthStateChanged, User, updateProfile } from 'firebase/auth';
import { doc, setDoc, getDoc, collection, query, getDocs, deleteDoc } from 'firebase/firestore';
import { motion, AnimatePresence } from 'motion/react';
import { Search, Film, Heart, LogIn, LogOut, Star, Play, X, User as UserIcon, Settings, Info, Library, Compass, Home } from 'lucide-react';
import { auth, signInWithGoogle, logout, db } from './lib/firebase';
import { getMoviesByGenres, searchMovies as searchTMDB, getTrendingMovies, getMovieDetails } from './services/tmdb';
import { getAIRecommendations, searchAI, getMovieDetailsAI, getIMDbRecommendations } from './services/aiService';
import { Mood, Movie, UserProfile, MOOD_CONFIG, MovieSource } from './types';

export default function App() {
  const [user, setUser] = useState<User | null>(null);
  const [selectedMood, setSelectedMood] = useState<Mood | null>(null);
  const [movies, setMovies] = useState<Movie[]>([]);
  const [favorites, setFavorites] = useState<Set<number>>(new Set());
  const [favoriteMovies, setFavoriteMovies] = useState<Movie[]>([]);
  const [searchQuery, setSearchQuery] = useState('');
  const [loading, setLoading] = useState(false);
  const [activeTab, setActiveTab] = useState<'home' | 'discover' | 'library' | 'profile'>('home');
  const [source, setSource] = useState<MovieSource>('tmdb');
  const [isAiMode, setIsAiMode] = useState(false);
  const [selectedMovie, setSelectedMovie] = useState<Movie | null>(null);
  const [movieReviews, setMovieReviews] = useState<string[]>([]);
  const [page, setPage] = useState(1);
  const [hasMore, setHasMore] = useState(true);

  useEffect(() => {
    const unsubscribe = onAuthStateChanged(auth, (currentUser) => {
      setUser(currentUser);
      if (currentUser) {
        syncUserToFirestore(currentUser);
        fetchFavorites(currentUser.uid);
      }
    });
    return () => unsubscribe();
  }, []);

  useEffect(() => {
    if (activeTab === 'home') {
      if (selectedMood) {
        handleMoodSelect(selectedMood, 1, false);
      } else {
        fetchTrending();
      }
    } else if (activeTab === 'discover') {
      fetchDiscover();
    } else if (activeTab === 'library' && user) {
      fetchFavorites(user.uid);
    }
  }, [selectedMood, activeTab, source]);

  const syncUserToFirestore = async (user: User) => {
    const userRef = doc(db, 'users', user.uid);
    await setDoc(userRef, {
      uid: user.uid,
      email: user.email,
      displayName: user.displayName,
      photoURL: user.photoURL,
      lastLogin: new Date().toISOString(),
    }, { merge: true });
  };

  const fetchFavorites = async (uid: string) => {
    const favsRef = collection(db, 'users', uid, 'favorites');
    const q = query(favsRef);
    const snapshot = await getDocs(q);
    const favIds = new Set(snapshot.docs.map(doc => doc.data().movieId as number));
    setFavorites(favIds);
    setFavoriteMovies(snapshot.docs.map(doc => doc.data() as any));
  };

  const fetchTrending = async () => {
    setLoading(true);
    let results: Movie[] = [];
    
    if (source === 'tmdb') {
      results = await getTrendingMovies();
      if (results.length === 0) {
        setIsAiMode(true);
        results = await getAIRecommendations('Energetic'); 
      } else {
        setIsAiMode(false);
      }
    } else if (source === 'imdb') {
      setIsAiMode(true);
      results = await getIMDbRecommendations('Energetic');
    } else {
      setIsAiMode(true);
      results = await getAIRecommendations('Energetic');
    }
    
    setMovies(results);
    setLoading(false);
  };

  const fetchDiscover = async () => {
    setLoading(true);
    let results: Movie[] = [];
    
    if (source === 'tmdb') {
      results = await getTrendingMovies();
      if (results.length === 0) {
        setIsAiMode(true);
        results = await getAIRecommendations('Curious');
      } else {
        setIsAiMode(false);
      }
    } else if (source === 'imdb') {
      setIsAiMode(true);
      results = await getIMDbRecommendations('Curious');
    } else {
      setIsAiMode(true);
      results = await getAIRecommendations('Curious');
    }
    
    setMovies(results);
    setLoading(false);
  };

  const handleMoodSelect = async (mood: Mood, p: number = 1, append: boolean = false) => {
    setSelectedMood(mood);
    setLoading(true);
    setPage(p);
    
    let results: Movie[] = [];
    
    if (source === 'tmdb') {
      results = await getMoviesByGenres(MOOD_CONFIG[mood].genres);
      if (results.length === 0) {
        setIsAiMode(true);
        results = await getAIRecommendations(mood, p);
      } else {
        setIsAiMode(false);
      }
    } else if (source === 'imdb') {
      setIsAiMode(true);
      results = await getIMDbRecommendations(mood, p);
    } else {
      setIsAiMode(true);
      results = await getAIRecommendations(mood, p);
    }
    
    if (append) {
      setMovies(prev => [...prev, ...results]);
    } else {
      setMovies(results);
    }
    setHasMore(results.length > 0);
    setLoading(false);
  };

  const loadMore = () => {
    if (selectedMood) {
      handleMoodSelect(selectedMood, page + 1, true);
    }
  };

  const handleSearch = async (e: FormEvent) => {
    e.preventDefault();
    if (!searchQuery.trim()) return;
    setLoading(true);
    setActiveTab('home');
    setSelectedMood(null);

    let results: Movie[] = [];
    if (source === 'tmdb') {
      results = await searchTMDB(searchQuery);
      if (results.length === 0) {
        setIsAiMode(true);
        results = await searchAI(searchQuery);
      } else {
        setIsAiMode(false);
      }
    } else {
      setIsAiMode(true);
      results = await searchAI(searchQuery);
    }
    setMovies(results);
    setLoading(false);
  };

  const toggleFavorite = async (movie: Movie) => {
    if (!user) {
      alert("Please sign in to save favorites");
      return;
    }

    const favRef = doc(db, 'users', user.uid, 'favorites', movie.id.toString());
    
    if (favorites.has(movie.id)) {
      await deleteDoc(favRef);
      setFavorites(prev => {
        const next = new Set(prev);
        next.delete(movie.id);
        return next;
      });
      setFavoriteMovies(prev => prev.filter(m => m.id !== movie.id));
    } else {
      const data = {
        id: movie.id,
        movieId: movie.id,
        title: movie.title,
        poster_path: movie.poster_path,
        overview: movie.overview,
        vote_average: movie.vote_average,
        release_date: movie.release_date,
        userId: user.uid,
        addedAt: new Date().toISOString()
      };
      await setDoc(favRef, data);
      setFavorites(prev => new Set(prev).add(movie.id));
      setFavoriteMovies(prev => [...prev, movie]);
    }
  };

  const openMovieDetails = async (movie: Movie) => {
    // Open immediately with initial data
    setSelectedMovie({ ...movie });
    setMovieReviews([]);
    
    // Fetch extra details asynchronously
    if (source === 'tmdb') {
      try {
        const details = await getMovieDetails(movie.id);
        setSelectedMovie(prev => {
          if (!prev || prev.id !== movie.id) return prev;
          return { ...prev, ...details };
        });
      } catch (err) {
        console.error("Failed to load extra TMDB data", err);
      }
    }

    try {
      if (isAiMode || source !== 'tmdb') {
        const detail = await getMovieDetailsAI(movie.title);
        setMovieReviews(detail.reviews || []);
      }
    } catch (err) {
      console.error("Failed to load AI reviews", err);
    }
  };

  return (
    <div className="flex min-h-screen bg-[#050505]">
      {/* Sidebar Rail */}
      <aside className="w-20 hidden md:flex flex-col items-center justify-between border-r border-white/10 pb-8 pt-8 sticky top-0 h-screen shrink-0 z-40 bg-black">
        <div className="text-2xl font-black tracking-tighter text-orange-500 cursor-pointer" onClick={() => setActiveTab('home')}>M/F</div>
        <nav className="flex flex-col gap-12 items-center">
          <SidebarIcon icon={<Home size={20} />} active={activeTab === 'home'} onClick={() => setActiveTab('home')} label="Home" />
          <SidebarIcon icon={<Compass size={20} />} active={activeTab === 'discover'} onClick={() => setActiveTab('discover')} label="Discover" />
          <SidebarIcon icon={<Library size={20} />} active={activeTab === 'library'} onClick={() => setActiveTab('library')} label="Library" />
          <SidebarIcon icon={<UserIcon size={20} />} active={activeTab === 'profile'} onClick={() => setActiveTab('profile')} label="Profile" />
        </nav>
        {user ? (
          <img src={user.photoURL || ''} alt="" className="w-10 h-10 rounded-full border border-white/20 cursor-pointer" onClick={() => setActiveTab('profile')} />
        ) : (
          <div className="w-10 h-10 rounded-full bg-gradient-to-tr from-orange-600 to-yellow-400 cursor-pointer" onClick={signInWithGoogle}></div>
        )}
      </aside>

      <main className="flex-1 flex flex-col min-w-0">
        {/* Top Navbar */}
        <nav className="flex items-center justify-between px-8 py-6 border-b border-white/10 backdrop-blur-sm sticky top-0 z-30 bg-black/50">
          <div className="flex-1 max-w-2xl pr-8 flex items-center gap-4">
             <form onSubmit={handleSearch} className="flex-1 relative group">
                <Search className="absolute left-0 top-1/2 -translate-y-1/2 w-4 h-4 text-zinc-600" />
                <input
                  type="text"
                  placeholder={`EXPLORE VIA ${source.toUpperCase()}...`}
                  value={searchQuery}
                  onChange={(e) => setSearchQuery(e.target.value)}
                  className="w-full bg-transparent border-none py-2 pl-8 pr-4 text-[10px] tracking-widest uppercase focus:outline-none placeholder:text-zinc-700 font-bold"
                />
              </form>
              
              <div className="flex gap-2 border-l border-white/10 pl-4">
                {(['tmdb', 'imdb', 'ai'] as MovieSource[]).map((s) => (
                  <button
                    key={s}
                    onClick={() => setSource(s)}
                    className={`text-[8px] uppercase tracking-widest px-2 py-1 rounded transition-all ${
                      source === s 
                        ? 'bg-orange-500 text-black font-black' 
                        : 'text-zinc-500 hover:text-white'
                    }`}
                  >
                    {s}
                  </button>
                ))}
              </div>
              
              {source === 'tmdb' && !(import.meta as any).env.VITE_TMDB_API_KEY && (
                <div className="bg-orange-500/10 border border-orange-500/20 px-3 py-1 rounded-md ml-4 hidden lg:flex items-center gap-2">
                  <Info size={10} className="text-orange-500" />
                  <span className="text-[8px] text-orange-200 uppercase tracking-tighter">TMDB KEY MISSING (Check Secrets)</span>
                </div>
              )}
          </div>

          <div className="flex items-center gap-6">
             {user ? (
                <button onClick={logout} className="text-[10px] uppercase tracking-[0.3em] opacity-40 hover:opacity-100 transition-opacity">Sign Out</button>
             ) : (
                <button onClick={signInWithGoogle} className="text-[10px] uppercase tracking-[0.3em] font-bold text-orange-500 hover:text-orange-400">Sign In</button>
             )}
          </div>
        </nav>

        <div className="px-8 py-12 flex-1">
          {activeTab === 'home' && (
            <>
              <header className="flex flex-col md:flex-row justify-between items-start mb-16 gap-8">
                <div className="max-w-xl">
                  <p className="text-[10px] uppercase tracking-[0.4em] text-orange-500 font-bold mb-4">Curated Experience</p>
                  <h2 className="text-3xl md:text-5xl font-light leading-[1.1] tracking-tight">
                    Select your <span className="serif-accent">emotional state</span> to adjust the visual frequency.
                  </h2>
                </div>
                <div className="flex flex-wrap gap-2">
                  {(Object.keys(MOOD_CONFIG) as Mood[]).map((mood) => (
                    <button
                      key={mood}
                      onClick={() => handleMoodSelect(mood)}
                      className={`px-6 py-2 rounded-full text-[10px] uppercase tracking-widest transition-all duration-300 ${
                        selectedMood === mood 
                          ? 'bg-orange-500 text-black font-bold' 
                          : 'glass-card opacity-50 hover:opacity-100'
                      }`}
                    >
                      {mood}
                    </button>
                  ))}
                </div>
              </header>

              <div className="relative mb-16 h-32 md:h-48 flex items-end">
                <AnimatePresence mode="wait">
                  <motion.div
                    key={selectedMood || (searchQuery ? 'search' : 'trending')}
                    initial={{ opacity: 0, x: -20 }}
                    animate={{ opacity: 1, x: 0 }}
                    exit={{ opacity: 0, x: 20 }}
                    className="relative"
                  >
                    <h1 className="editorial-title text-white/5 absolute -top-12 md:-top-20 -left-1 select-none whitespace-nowrap">
                       {searchQuery ? "DISCOVER" : selectedMood ? MOOD_CONFIG[selectedMood].icon.repeat(3) : "CINEMA"}
                    </h1>
                    <h1 className="editorial-title text-white relative z-10">
                      {searchQuery ? `Search Results` : selectedMood || 'Trending'}
                    </h1>
                  </motion.div>
                </AnimatePresence>
              </div>

              <section>
                {loading && movies.length === 0 ? (
                  <LoadingGrid />
                ) : movies.length > 0 ? (
                  <>
                    <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-x-8 gap-y-16">
                      {movies.map((movie, idx) => (
                        <MovieCard 
                          key={`${movie.id}-${idx}`} 
                          movie={movie} 
                          isFavorite={favorites.has(movie.id)}
                          onToggleFavorite={() => toggleFavorite(movie)}
                          onClick={() => openMovieDetails(movie)}
                          delay={idx % 20 * 0.05}
                        />
                      ))}
                    </div>
                    {isAiMode && hasMore && (
                      <div className="mt-16 flex justify-center">
                        <button 
                          onClick={loadMore}
                          disabled={loading}
                          className="px-12 py-3 rounded-full border border-orange-500/30 text-orange-500 text-[10px] uppercase tracking-[0.4em] font-bold hover:bg-orange-500 hover:text-black transition-all"
                        >
                          {loading ? "Discovering More..." : "Discover More Artifacts"}
                        </button>
                      </div>
                    )}
                  </>
                ) : (
                  <EmptyState message="No archives found in this frequency." />
                )}
              </section>
            </>
          )}

          {activeTab === 'discover' && (
            <div className="max-w-7xl mx-auto">
              <header className="mb-16">
                <p className="text-[10px] uppercase tracking-[0.4em] text-orange-500 font-bold mb-4">Discovery Engine</p>
                <h2 className="text-5xl font-light tracking-tight italic playfair">Global Curator Feed</h2>
              </header>
              {loading ? <LoadingGrid /> : (
                <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-8">
                  {movies.map((movie, idx) => (
                    <FeaturedCard key={movie.id} movie={movie} onClick={() => openMovieDetails(movie)} idx={idx} />
                  ))}
                </div>
              )}
            </div>
          )}

          {activeTab === 'library' && (
            <div className="max-w-7xl mx-auto">
              <header className="mb-16">
                <p className="text-[10px] uppercase tracking-[0.4em] text-orange-500 font-bold mb-4">Saved Archives</p>
                <h2 className="text-5xl font-light tracking-tight italic playfair">Your Private Collection</h2>
              </header>
              {favoriteMovies.length > 0 ? (
                 <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-8">
                    {favoriteMovies.map((movie, idx) => (
                      <MovieCard 
                        key={movie.id} 
                        movie={movie} 
                        isFavorite={true}
                        onToggleFavorite={() => toggleFavorite(movie)}
                        onClick={() => openMovieDetails(movie)}
                        delay={idx * 0.05}
                      />
                    ))}
                 </div>
              ) : (
                <EmptyState message="You haven't saved any frequency artifacts yet." />
              )}
            </div>
          )}

          {activeTab === 'profile' && (
             <ProfileView user={user} />
          )}
        </div>

        <footer className="mt-auto flex flex-col md:flex-row justify-between items-center px-8 py-12 border-t border-white/10 gap-8">
          <div className="flex gap-16">
            <div className="flex flex-col">
              <span className="text-[8px] uppercase tracking-[0.2em] opacity-40 mb-1">Active Backend</span>
              <span className="text-[10px] font-mono uppercase tracking-wider">
                {source === 'tmdb' ? (isAiMode ? "TMDB_AI_FALLBACK" : "TMDB_CLOUD_SYNC") : 
                 source === 'imdb' ? "IMDB_AI_RELAY" : "GEMINI_V3_ULTRA"}
              </span>
            </div>
            <div className="flex flex-col">
              <span className="text-[8px] uppercase tracking-[0.2em] opacity-40 mb-1">Global Database</span>
              <span className="text-[10px] font-mono uppercase tracking-wider">
                100,000+ ENCODED TITLES
              </span>
            </div>
          </div>
          <div className="text-[9px] uppercase tracking-[0.3em] opacity-30 text-center md:text-right">
            © 2026 MOODFLIX • EMOTIONAL RECOGNITION INTERFACE • INDIA_REGION_READY
          </div>
        </footer>
      </main>

      <AnimatePresence>
        {selectedMovie && (
          <MovieModal 
            movie={selectedMovie} 
            reviews={movieReviews} 
            onClose={() => setSelectedMovie(null)} 
            onToggleFavorite={() => toggleFavorite(selectedMovie)}
            isFavorite={favorites.has(selectedMovie.id)}
          />
        )}
      </AnimatePresence>
    </div>
  );
}

function SidebarIcon({ icon, active, onClick, label }: { icon: React.ReactNode, active: boolean, onClick: () => void, label: String }) {
  return (
    <div className="flex flex-col items-center gap-2 group cursor-pointer" onClick={onClick}>
      <div className={`p-3 rounded-full transition-all duration-300 ${active ? 'bg-orange-500 text-black shadow-[0_0_20px_rgba(249,115,22,0.4)]' : 'text-zinc-600 hover:text-white'}`}>
        {icon}
      </div>
      <span className={`text-[8px] uppercase tracking-[0.2em] transition-opacity duration-300 ${active ? 'opacity-100 font-bold' : 'opacity-0 group-hover:opacity-40'}`}>
        {label}
      </span>
    </div>
  );
}

function LoadingGrid() {
  return (
    <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-12">
      {[...Array(8)].map((_, i) => (
        <div key={i} className="aspect-[2/3] bg-zinc-900/50 rounded-lg animate-pulse" />
      ))}
    </div>
  );
}

function EmptyState({ message }: { message: string }) {
  return (
    <div className="text-center py-48">
       <div className="inline-block p-12 rounded-full border border-white/5 mb-8">
          <Film className="w-12 h-12 text-zinc-800" />
       </div>
       <p className="text-zinc-600 uppercase tracking-[0.5em] text-[10px] leading-relaxed">{message}</p>
    </div>
  );
}

interface MovieCardProps {
  movie: Movie;
  isFavorite: boolean;
  onToggleFavorite: () => void | Promise<void>;
  onClick: () => void | Promise<void>;
  delay: number;
}

function FeaturedCard({ movie, onClick, idx }: { movie: any, onClick: () => void | Promise<void>, idx: number }) {
  const year = movie.release_date ? movie.release_date.split('-')[0] : 'N/A';
  return (
    <motion.div
      initial={{ opacity: 0, y: 30 }}
      animate={{ opacity: 1, y: 0 }}
      transition={{ delay: idx * 0.1 }}
      onClick={onClick}
      className="group relative cursor-pointer"
    >
      <div className="aspect-video w-full rounded-2xl overflow-hidden bg-zinc-900 border border-white/5">
        <img 
          src={movie.poster_path?.startsWith('http') ? movie.poster_path : `https://image.tmdb.org/t/p/w1280${movie.poster_path}`} 
          alt={movie.title}
          className="w-full h-full object-cover transition-transform duration-700 group-hover:scale-105"
        />
        <div className="absolute inset-0 bg-gradient-to-t from-black via-black/30 to-transparent" />
        <div className="absolute bottom-0 p-8">
           <div className="flex items-center gap-2 mb-3">
              <span className="px-2 py-0.5 bg-orange-500 text-black text-[8px] font-bold rounded uppercase">Trending</span>
              <span className="text-[10px] text-white/40">{year}</span>
           </div>
           <h3 className="text-3xl font-display font-black tracking-tight text-white">{movie.title}</h3>
        </div>
      </div>
    </motion.div>
  );
}

function ProfileView({ user }: { user: User | null }) {
  const [displayName, setDisplayName] = useState(user?.displayName || '');
  const [age, setAge] = useState('');
  const [bio, setBio] = useState('');
  const [saving, setSaving] = useState(false);

  useEffect(() => {
    if (user) {
      const fetchProfile = async () => {
        const docRef = doc(db, 'users', user.uid);
        const snap = await getDoc(docRef);
        if (snap.exists()) {
          const data = snap.data();
          setAge(data.age || '');
          setBio(data.bio || '');
        }
      };
      fetchProfile();
    }
  }, [user]);

  const saveProfile = async () => {
    if (!user) return;
    setSaving(true);
    try {
      await updateProfile(user, { displayName });
      await setDoc(doc(db, 'users', user.uid), {
        displayName,
        age,
        bio,
        updatedAt: new Date().toISOString()
      }, { merge: true });
      alert("Archive record updated.");
    } catch (e) {
      console.error(e);
    }
    setSaving(false);
  };

  if (!user) {
    return (
      <div className="max-w-lg mx-auto text-center py-24">
        <h2 className="text-3xl font-light italic mb-8">Access Restricted</h2>
        <p className="text-zinc-500 text-[10px] uppercase tracking-widest leading-loose mb-12">Please authenticate your account to access custom frequency records.</p>
        <button onClick={signInWithGoogle} className="px-12 py-3 bg-white text-black font-bold uppercase tracking-widest text-[10px] rounded-full hover:bg-orange-500 transition-colors">Sign In With Google</button>
      </div>
    );
  }

  return (
    <div className="max-w-2xl mx-auto">
      <header className="mb-16">
        <p className="text-[10px] uppercase tracking-[0.4em] text-orange-500 font-bold mb-4">Identity Sync</p>
        <h2 className="text-5xl font-light tracking-tight italic playfair">Account Interface</h2>
      </header>

      <div className="space-y-12">
        <div className="flex items-center gap-8 mb-16">
          <img src={user.photoURL || ''} alt="" className="w-24 h-24 rounded-full border-2 border-orange-500 p-1" />
          <div>
            <h3 className="text-2xl font-bold mb-1">{user.displayName || 'Cinema User'}</h3>
            <p className="text-zinc-500 font-mono text-[10px]">{user.email}</p>
          </div>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-2 gap-8">
          <InputField label="DISPLAY NAME" value={displayName} onChange={setDisplayName} />
          <InputField label="AGE / ACTIVATION YEAR" value={age} onChange={setAge} />
        </div>
        <div className="w-full">
           <label className="text-[8px] uppercase tracking-widest text-zinc-500 font-bold mb-4 block">Personal Cinema Bio</label>
           <textarea 
             value={bio}
             onChange={(e) => setBio(e.target.value)}
             className="w-full bg-white/5 border border-white/10 rounded-lg p-4 text-[12px] min-h-32 focus:outline-none focus:border-orange-500/50 transition-colors"
             placeholder="What kind of cinephile are you?"
           />
        </div>

        <button 
          onClick={saveProfile}
          disabled={saving}
          className="w-full py-4 bg-orange-500 text-black font-black text-[10px] uppercase tracking-[0.4em] rounded hover:bg-orange-400 transition-all disabled:opacity-50"
        >
          {saving ? "SYNCING..." : "UPDATE IDENTITY RECORD"}
        </button>
      </div>
    </div>
  );
}

function InputField({ label, value, onChange }: { label: string, value: string, onChange: (v: string) => void }) {
  return (
    <div className="flex flex-col gap-3">
      <label className="text-[8px] uppercase tracking-widest text-zinc-500 font-bold">{label}</label>
      <input 
        type="text" 
        value={value} 
        onChange={(e) => onChange(e.target.value)}
        className="bg-transparent border-b border-white/10 py-2 text-[14px] focus:outline-none focus:border-orange-500 transition-colors uppercase tracking-widest"
      />
    </div>
  );
}

function MovieCard({ movie, isFavorite, onToggleFavorite, onClick, delay }: any) {
  const posterUrl = movie.poster_path?.startsWith('http') 
    ? movie.poster_path 
    : `https://image.tmdb.org/t/p/w500${movie.poster_path}`;

  return (
    <motion.div
      initial={{ opacity: 0, y: 30 }}
      animate={{ opacity: 1, y: 0 }}
      transition={{ delay }}
      className="group relative cursor-pointer"
      onClick={onClick}
    >
      <div className="relative aspect-[11/16] w-full bg-zinc-900 rounded-lg overflow-hidden poster-shadow border border-white/5 transition-all duration-700 ease-out group-hover:scale-[1.02] group-hover:-translate-y-2">
        {movie.poster_path ? (
          <img 
            src={posterUrl} 
            alt={movie.title}
            className="w-full h-full object-cover grayscale-[0.2] group-hover:grayscale-0 transition-all duration-700"
            referrerPolicy="no-referrer"
          />
        ) : (
          <div className="w-full h-full bg-zinc-800 flex items-center justify-center">
            <Film className="w-12 h-12 text-zinc-700" />
          </div>
        )}
        
        <div className="absolute inset-0 bg-gradient-to-t from-black via-black/20 to-transparent opacity-80" />

        <div className="absolute bottom-0 p-6 w-full z-10 translate-y-4 group-hover:translate-y-0 transition-transform duration-500">
          <p className="text-[9px] font-bold text-orange-500 uppercase mb-2 tracking-[0.2em]">
            {(movie.vote_average * 10).toFixed(0)}% Visual Sync
          </p>
          <h3 className="text-xl md:text-2xl font-semibold mb-3 leading-tight uppercase font-display line-clamp-1">{movie.title}</h3>
          
          <div className="max-h-0 overflow-hidden group-hover:max-h-24 transition-all duration-500 ease-in-out opacity-0 group-hover:opacity-100">
             <p className="text-[10px] leading-relaxed opacity-60 line-clamp-2 md:line-clamp-3 mb-4">{movie.overview}</p>
          </div>
          
          <button className="w-full text-white border border-white/20 py-2 rounded-full text-[8px] uppercase tracking-widest font-bold hover:bg-white hover:text-black transition-all duration-300">
            View Analysis
          </button>
        </div>

        <button 
          onClick={(e) => { e.stopPropagation(); onToggleFavorite(); }}
          className={`absolute top-4 right-4 p-2 rounded-full transition-all duration-500 z-20 ${
            isFavorite 
              ? 'text-pink-500 scale-110' 
              : 'text-white scale-100 opacity-0 group-hover:opacity-100'
          }`}
        >
          <Heart className={`w-5 h-5 ${isFavorite ? 'fill-current' : ''}`} />
        </button>
      </div>
    </motion.div>
  );
}

function MovieModal({ movie, reviews, onClose, onToggleFavorite, isFavorite }: { movie: Movie, reviews: string[], onClose: () => void, onToggleFavorite: () => void, isFavorite: boolean }) {
  const posterUrl = movie.poster_path?.startsWith('http') 
    ? movie.poster_path 
    : `https://image.tmdb.org/t/p/w780${movie.poster_path}`;

  const playTrailer = () => {
    if (movie.trailer_key) {
      window.open(`https://www.youtube.com/watch?v=${movie.trailer_key}`, '_blank');
    }
  };

  const [showTrailer, setShowTrailer] = useState(false);
  const year = movie.release_date ? movie.release_date.split('-')[0] : 'N/A';

  return (
    <motion.div 
      initial={{ opacity: 0 }}
      animate={{ opacity: 1 }}
      exit={{ opacity: 0 }}
      className="fixed inset-0 z-[60] flex items-center justify-center p-4 md:p-8"
      onPointerDown={() => console.log('Modal rendering for:', movie.title)}
    >
      <div className="absolute inset-0 bg-black/95 backdrop-blur-3xl" onClick={onClose} />
      
      <motion.div 
        initial={{ scale: 0.9, y: 40 }}
        animate={{ scale: 1, y: 0 }}
        exit={{ scale: 0.9, y: 40 }}
        className="bg-[#0a0a0a] w-full max-w-6xl max-h-[90vh] rounded-3xl overflow-hidden relative z-10 border border-white/10 flex flex-col md:flex-row"
      >
        <button onClick={onClose} className="absolute top-6 right-6 z-50 p-2 rounded-full bg-white/10 hover:bg-white/20 transition-colors">
          <X className="w-5 h-5 text-white" />
        </button>

        <div className="w-full md:w-2/5 relative h-64 md:h-auto overflow-hidden bg-zinc-900">
          {showTrailer && movie.trailer_key ? (
            <div className="w-full h-full">
              <iframe
                title="Movie Trailer"
                className="w-full h-full"
                src={`https://www.youtube.com/embed/${movie.trailer_key}?autoplay=1`}
                frameBorder="0"
                allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture"
                allowFullScreen
              ></iframe>
              <div className="absolute top-4 left-4 flex gap-2">
                <button 
                  onClick={() => setShowTrailer(false)}
                  className="bg-black/70 backdrop-blur-md px-3 py-1 rounded-full text-[8px] uppercase tracking-widest font-bold border border-white/10"
                >
                  Back
                </button>
                <button 
                  onClick={playTrailer}
                  className="bg-orange-500 px-3 py-1 rounded-full text-[8px] uppercase tracking-widest font-bold text-black"
                >
                  New Tab
                </button>
              </div>
            </div>
          ) : (
            <>
              <img 
                src={posterUrl} 
                alt={movie.title} 
                className="w-full h-full object-cover"
                referrerPolicy="no-referrer"
              />
              <div className="absolute inset-0 bg-gradient-to-t from-black via-transparent to-transparent hidden md:block" />
              
              {movie.trailer_key && (
                <div className="absolute inset-0 flex items-center justify-center">
                  <div className="flex flex-col items-center gap-4">
                    <button 
                      onClick={() => setShowTrailer(true)}
                      className="group w-20 h-20 rounded-full bg-orange-500 flex items-center justify-center text-black hover:scale-110 transition-all shadow-[0_0_50px_rgba(249,115,22,0.4)]"
                    >
                      <Play className="w-10 h-10 fill-current group-hover:scale-110 transition-transform" />
                    </button>
                    <button 
                      onClick={playTrailer}
                      className="flex items-center gap-2 px-3 py-1 bg-black/60 backdrop-blur-md rounded-full text-[9px] uppercase tracking-widest font-bold border border-white/10 hover:bg-white/10 transition-all"
                    >
                      <Compass size={12} /> External Play
                    </button>
                  </div>
                </div>
              )}
            </>
          )}
        </div>

        <div className="flex-1 overflow-y-auto p-8 md:p-16 custom-scrollbar bg-black">
          <div className="flex items-center justify-between mb-8">
            <div className="flex gap-4">
              <span className="text-orange-500 font-mono text-[10px] tracking-widest px-3 py-1 border border-orange-500/30 rounded uppercase font-bold">
                {year}
              </span>
              <span className="text-pink-500 font-mono text-[10px] tracking-widest px-3 py-1 border border-pink-500/30 rounded uppercase font-bold flex items-center gap-2">
                <Star className="w-3 h-3 fill-current" /> {movie.vote_average.toFixed(1)}
              </span>
              <a 
                href={`https://www.themoviedb.org/movie/${movie.id}`}
                target="_blank"
                rel="noreferrer"
                className="flex items-center gap-2 font-mono text-[8px] tracking-widest text-zinc-500 hover:text-orange-400 transition-colors uppercase ml-2"
              >
                <Compass size={10} /> View on TMDB
              </a>
            </div>
            <button 
              onClick={onToggleFavorite}
              className={`p-2 rounded-full transition-all duration-300 ${isFavorite ? 'text-pink-500' : 'text-white/40 hover:text-white'}`}
            >
              <Heart className={`w-6 h-6 ${isFavorite ? 'fill-current' : ''}`} />
            </button>
          </div>

          <h2 className="text-4xl md:text-6xl font-black italic playfair tracking-tighter mb-8 uppercase line-clamp-2">{movie.title}</h2>
          
          <div className="space-y-12">
            {(movie.director || movie.cast) && (
              <div className="flex flex-wrap gap-x-12 gap-y-6">
                {movie.director && (
                  <div>
                    <h4 className="text-[8px] uppercase tracking-[0.3em] text-zinc-500 mb-2">Director</h4>
                    <p className="text-sm border-l-2 border-orange-500 pl-3 font-semibold">{movie.director}</p>
                  </div>
                )}
                {movie.cast && movie.cast.length > 0 && (
                  <div>
                    <h4 className="text-[8px] uppercase tracking-[0.3em] text-zinc-500 mb-2">Lead Cast</h4>
                    <p className="text-sm border-l-2 border-zinc-800 pl-3 text-zinc-300">{movie.cast.join(', ')}</p>
                  </div>
                )}
              </div>
            )}

            <div>
              <h3 className="text-[10px] uppercase tracking-[0.4em] text-zinc-500 font-bold mb-6">Archive Summary</h3>
              <p className="text-lg leading-relaxed text-zinc-300 font-light">{movie.overview}</p>
            </div>

            {reviews.length > 0 && (
              <div>
                <h3 className="text-[10px] uppercase tracking-[0.4em] text-orange-500 font-bold mb-8">Curator Reviews</h3>
                <div className="space-y-6">
                  {reviews.map((review, i) => (
                    <div key={i} className="p-6 bg-white/5 rounded-2xl border border-white/5">
                      <p className="text-sm italic leading-relaxed text-zinc-400">"{review}"</p>
                      <div className="mt-4 flex items-center justify-between opacity-30">
                         <span className="text-[8px] uppercase tracking-widest">Verified Alumnus</span>
                         <div className="flex gap-1 text-orange-500">
                           <Star size={8} /> <Star size={8} /> <Star size={8} /> <Star size={8} /> <Star size={8} />
                         </div>
                      </div>
                    </div>
                  ))}
                </div>
              </div>
            )}

            <div className="flex gap-4">
               <button className="flex-1 py-4 bg-white text-black font-black text-[10px] uppercase tracking-[0.4em] rounded hover:bg-orange-500 transition-all flex items-center justify-center gap-3">
                 <Play className="w-4 h-4 fill-current" /> Access Experience
               </button>
               {movie.trailer_key && (
                 <button 
                  onClick={playTrailer}
                  className="px-8 py-4 bg-transparent border border-white/20 text-white font-bold text-[10px] uppercase tracking-[0.4em] rounded hover:border-white transition-all flex items-center gap-2"
                 >
                   <Play className="w-3 h-3" /> Trailer
                 </button>
               )}
            </div>
          </div>
        </div>
      </motion.div>
    </motion.div>
  );
}
