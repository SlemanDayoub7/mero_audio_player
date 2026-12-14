/// Lightweight counters for profiling query paths during development.
///
/// They do not affect behavior: each field increments once when the matching operation runs.
/// Used by tool/perf/query_benchmark.dart for on-device before/after comparisons.
class MediaQueryStats {
  MediaQueryStats._();

  // MediaStore queries
  static int permissionStatus = 0;
  static int permissionRequest = 0;
  static int querySongs = 0;
  static int queryArtists = 0;
  static int queryAlbums = 0;
  static int queryAudiosFrom = 0;
  static int queryArtwork = 0;

  // Artwork cache
  static int artworkCacheLoads = 0;
  static int artworkExistsChecks = 0;
  static int artworkFileDeletes = 0;
  static int artworkBoxDeletes = 0;

  // Smart playlists
  static int smartPlaylistBuilds = 0;
  static int playCountGets = 0;

  // Search and sorting
  static int searchCalls = 0;
  static int searchItems = 0;
  static int searchLowercaseOps = 0;
  static int sortCalls = 0;
  static int sortComparatorCalls = 0;
  static int sortLowercaseOps = 0;

  static void reset() {
    permissionStatus = 0;
    permissionRequest = 0;
    querySongs = 0;
    queryArtists = 0;
    queryAlbums = 0;
    queryAudiosFrom = 0;
    queryArtwork = 0;
    artworkCacheLoads = 0;
    artworkExistsChecks = 0;
    artworkFileDeletes = 0;
    artworkBoxDeletes = 0;
    smartPlaylistBuilds = 0;
    playCountGets = 0;
    searchCalls = 0;
    searchItems = 0;
    searchLowercaseOps = 0;
    sortCalls = 0;
    sortComparatorCalls = 0;
    sortLowercaseOps = 0;
  }

  static Map<String, int> snapshot() => {
    'permission_status': permissionStatus,
    'permission_request': permissionRequest,
    'query_songs': querySongs,
    'query_artists': queryArtists,
    'query_albums': queryAlbums,
    'query_audios_from': queryAudiosFrom,
    'query_artwork': queryArtwork,
    'artwork_cache_loads': artworkCacheLoads,
    'artwork_exists_checks': artworkExistsChecks,
    'artwork_file_deletes': artworkFileDeletes,
    'artwork_box_deletes': artworkBoxDeletes,
    'smart_playlist_builds': smartPlaylistBuilds,
    'play_count_gets': playCountGets,
    'search_calls': searchCalls,
    'search_items': searchItems,
    'search_lowercase_ops': searchLowercaseOps,
    'sort_calls': sortCalls,
    'sort_comparator_calls': sortComparatorCalls,
    'sort_lowercase_ops': sortLowercaseOps,
  };
}
