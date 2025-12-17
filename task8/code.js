// ==========================================
// Task 1: Finding movies with a specific actor duo
// ==========================================
// Find all movies starring both "Tom Hanks" and "Tim Allen"

db.movies.aggregate([
  {
    $match: {
      cast: { $all: ["Tom Hanks", "Tim Allen"] }
    }
  },
  {
    $project: {
      title: 1,
      year: 1,
      cast: 1
    }
  }
])

// ==========================================
// Task 2: Analysis by decades
// ==========================================
// Calculate average movie runtime for each decade of the 20th century

db.movies.aggregate([
  {
    $match: {
      year: { $gte: 1900, $lte: 1999 },
      runtime: { $exists: true, $ne: null }
    }
  },
  {
    $group: {
      _id: {
        $multiply: [
          { $floor: { $divide: ["$year", 10] } },
          10
        ]
      },
      avgRuntime: { $avg: "$runtime" },
      filmCount: { $sum: 1 }
    }
  },
  {
    $sort: { _id: 1 }
  },
  {
    $project: {
      decade: "$_id",
      averageRuntime: { $round: ["$avgRuntime", 2] },
      numberOfFilms: "$filmCount",
      _id: 0
    }
  }
])

// ==========================================
// Task 3: Finding movies with the highest number of comments
// ==========================================
// Find the 10 movies with the most comments

db.movies.aggregate([
  {
    $lookup: {
      from: "comments",
      localField: "_id",
      foreignField: "movie_id",
      as: "comments"
    }
  },
  {
    $project: {
      title: 1,
      year: 1,
      commentCount: { $size: "$comments" }
    }
  },
  {
    $sort: { commentCount: -1 }
  },
  {
    $limit: 10
  }
])

// ==========================================
// Task 4: Flexible schema
// ==========================================
// Add documents with modified fields (for example, specifying movie type)

// First, analyze the structure of existing documents
db.movies.findOne()

// Add several documents with a new "type" field
db.movies.insertMany([
  {
    title: "Experimental Movie 1",
    year: 2023,
    type: "feature", // Feature film
    genres: ["Drama", "Experimental"],
    runtime: 95,
    cast: ["Actor A", "Actor B"],
    directors: ["Director X"],
    plot: "An experimental drama about life in a big city"
  },
  {
    title: "Short Film 1",
    year: 2023,
    type: "short", // Short film
    genres: ["Animation", "Comedy"],
    runtime: 15,
    cast: ["Actor C"],
    directors: ["Director Y"],
    plot: "A fun animated short film"
  },
  {
    title: "Documentary 1",
    year: 2023,
    type: "documentary", // Documentary
    genres: ["Documentary"],
    runtime: 78,
    directors: ["Director Z"],
    plot: "A documentary exploration of contemporary art",
    // A documentary might not have a cast field
    narrator: "Famous narrator"
  }
])

// Check that the documents were added
db.movies.find({ year: 2023 })

// Find all movies with a specified type
db.movies.find({ type: { $exists: true } })

// ==========================================
// Task 5: Analyzing covering index efficiency
// ==========================================
// Create a compound index

db.movies.createIndex({ year: 1, "imdb.rating": -1, title: 1 })

// Find the 10 highest-rated movies of the 2010s
db.movies.find(
  {
    year: { $gte: 2010, $lte: 2019 },
    "imdb.rating": { $exists: true }
  },
  {
    _id: 0,
    year: 1,
    "imdb.rating": 1,
    title: 1
  }
)
.sort({ "imdb.rating": -1 })
.limit(10)

// Analyze the execution plan
db.movies.find(
  {
    year: { $gte: 2010, $lte: 2019 },
    "imdb.rating": { $exists: true }
  },
  {
    _id: 0,
    year: 1,
    "imdb.rating": 1,
    title: 1
  }
)
.sort({ "imdb.rating": -1 })
.limit(10)
.explain("executionStats")

// What to look for in explain output:
// - winningPlan should contain only IXSCAN (Index Scan)
// - There should NOT be a FETCH stage
// - totalDocsExamined should be 0
// - totalKeysExamined will show the number of index keys examined

// ==========================================
// Task 6: Array indexing
// ==========================================
// Create a Multikey index on the genres field

db.movies.createIndex({ genres: 1 })

// Find all movies that are both "Action" and "Sci-Fi"
db.movies.find({
  genres: { $all: ["Action", "Sci-Fi"] }
})

// Analyze the execution plan
db.movies.find({
  genres: { $all: ["Action", "Sci-Fi"] }
}).explain("executionStats")

// What to look for in explain output:
// - winningPlan should contain IXSCAN (Index Scan)
// - isMultiKey should be true (indicates a Multikey index)
// - stage: "IXSCAN" shows index usage
// - indexName: "genres_1" confirms our index is being used

// Additional: check efficiency
db.movies.find({
  genres: { $all: ["Action", "Sci-Fi"] }
}, {
  title: 1,
  year: 1,
  genres: 1
}).limit(10)