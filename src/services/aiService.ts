import { GoogleGenAI, Type } from "@google/genai";
import { Movie, Mood } from "../types";

const ai = new GoogleGenAI({ apiKey: process.env.GEMINI_API_KEY as string });

export const getAIRecommendations = async (mood: Mood, page: number = 1): Promise<Movie[]> => {
  try {
    const response = await ai.models.generateContent({
      model: "gemini-3-flash-preview",
      contents: `Suggest a diverse list of 20 real popular movies that perfectly match the mood: ${mood}. 
      Batch number: ${page} (Provide different movies than previous batches).
      Return a JSON array of objects with: id (unique int), title, overview (short), 
      poster_path (empty string), vote_average (0-10 float), release_date (YYYY-MM-DD).`,
      config: {
        responseMimeType: "application/json",
        responseSchema: {
          type: Type.ARRAY,
          items: {
            type: Type.OBJECT,
            properties: {
              id: { type: Type.INTEGER },
              title: { type: Type.STRING },
              overview: { type: Type.STRING },
              poster_path: { type: Type.STRING },
              vote_average: { type: Type.NUMBER },
              release_date: { type: Type.STRING },
            },
            required: ["id", "title", "overview", "vote_average", "release_date"],
          },
        },
      },
    });

    const movies = JSON.parse(response.text);
    
    return movies.map((m: any) => ({
      ...m,
      poster_path: `https://images.unsplash.com/featured/?movie,${encodeURIComponent(m.title)}`,
      genre_ids: []
    }));
  } catch (error) {
    console.error("AI Recommendation failed:", error);
    return [];
  }
};

export const searchAI = async (query: string): Promise<Movie[]> => {
  try {
    const response = await ai.models.generateContent({
      model: "gemini-3-flash-preview",
      contents: `Search curated cinema for real movies matching: "${query}". 
      Return a JSON array of up to 10 objects with: id (unique int), title, overview (short), 
      poster_path (empty string), vote_average (0-10 float), release_date (YYYY-MM-DD).`,
      config: {
        responseMimeType: "application/json",
        responseSchema: {
          type: Type.ARRAY,
          items: {
            type: Type.OBJECT,
            properties: {
              id: { type: Type.INTEGER },
              title: { type: Type.STRING },
              overview: { type: Type.STRING },
              poster_path: { type: Type.STRING },
              vote_average: { type: Type.NUMBER },
              release_date: { type: Type.STRING },
            },
            required: ["id", "title", "overview", "vote_average", "release_date"],
          },
        },
      },
    });

    const movies = JSON.parse(response.text);
    
    return movies.map((m: any) => ({
      ...m,
      poster_path: `https://images.unsplash.com/featured/?movie,${encodeURIComponent(m.title)}`,
      genre_ids: []
    }));
  } catch (error) {
    console.error("AI Search failed:", error);
    return [];
  }
};

export const getIMDbRecommendations = async (mood: Mood, page: number = 1): Promise<Movie[]> => {
  try {
    const response = await ai.models.generateContent({
      model: "gemini-3-flash-preview",
      contents: `Suggest a diverse list of 20 real popular movies that perfectly match the mood: ${mood}. 
      Act as an IMDb relay: strictly provide real movies with their actual IMDb-style ratings and release years.
      Batch number: ${page}.
      Return a JSON array of objects with: id (unique int), title, overview (short), 
      poster_path (empty string), vote_average (actual IMDb rating out of 10), release_date (YYYY-MM-DD).`,
      config: {
        responseMimeType: "application/json",
        responseSchema: {
          type: Type.ARRAY,
          items: {
            type: Type.OBJECT,
            properties: {
              id: { type: Type.INTEGER },
              title: { type: Type.STRING },
              overview: { type: Type.STRING },
              poster_path: { type: Type.STRING },
              vote_average: { type: Type.NUMBER },
              release_date: { type: Type.STRING },
            },
            required: ["id", "title", "overview", "vote_average", "release_date"],
          },
        },
      },
    });

    const movies = JSON.parse(response.text);
    
    return movies.map((m: any) => ({
      ...m,
      poster_path: `https://images.unsplash.com/featured/?movie,${encodeURIComponent(m.title)}`,
      genre_ids: []
    }));
  } catch (error) {
    console.error("IMDb Recommendation failed:", error);
    return [];
  }
};

export const getMovieDetailsAI = async (title: string): Promise<{ reviews: string[] }> => {
  try {
    const response = await ai.models.generateContent({
      model: "gemini-3-flash-preview",
      contents: `Provide 3 compelling user reviews/critiques for the movie "${title}". 
      Return as a JSON array of strings.`,
      config: {
        responseMimeType: "application/json",
        responseSchema: {
          type: Type.ARRAY,
          items: { type: Type.STRING }
        },
      },
    });
    return { reviews: JSON.parse(response.text) };
  } catch (error) {
    return { reviews: ["No reviews found for this title."] };
  }
};
