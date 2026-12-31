// Internet Archive New: the Internet Archive described here, in Swift, for a while beside the Internet Archive (made
// from the app's repo). The app downloads this file and reads it as it is: plain values, and a few helpers whose body
// is one expression (like `archiveSearch(_:sort:)`). It still compiles too:
// `swift run media-source-swift internetarchivenew.swift` checks it.

import media_source_dsl

// The Internet Archive (archive.org) as a description: its public-domain films, old TV, LibriVox audiobooks, old-time
// radio and concert recordings, from its open JSON APIs (no sign-in). Both videos and audio (a mixed source): videos
// play their MP4 files, audio items are books of their MP3 tracks. All data: no steps of its own.
//
// Lists come from the advanced search (`advancedsearch.php`, most downloaded first), restricted to items with files
// that play (MP4 for videos) and not lending-only; an item's files from `/metadata/{id}`, each played from
// `/download/{id}/{name}`.

extension MediaSourceDescription {
  public static let internetarchivenew = MediaSourceDescription(
    "Internet Archive New", url: "https://archive.org", icon: .url("https://archive.org/apple-touch-icon.png"),
    publicArchive: true) {
      MenuEntry("Movies", icon: "film") {
        Choice("Feature Films", list: "videos", icon: "film", ["collection": "feature_films"])
        Choice("Silent Films", list: "videos", icon: "speaker.slash", ["collection": "silent_films"])
        Choice("Sci-Fi & Horror", list: "videos", icon: "moon.stars", ["collection": "SciFi_Horror"])
        Choice("Cartoons", list: "videos", icon: "paintpalette", ["collection": "animationandcartoons"])
        Choice("Ephemeral Films", list: "videos", icon: "film.stack", ["collection": "prelinger"])
      }

      // Old TV series, each item a series of its episodes (a whole series, or a few episodes).
      MenuEntry("Classic TV", icon: "tv", list: "tv")

      MenuEntry("Audio", icon: "headphones") {
        Choice("Audiobooks", list: "audio", icon: "book", ["collection": "librivoxaudio"])
        Choice("Old Time Radio", list: "audio", icon: "radio", ["collection": "oldtimeradio"])
        Choice("Grateful Dead", list: "audio", icon: "music.mic", ["collection": "GratefulDead"])
      }

      // The app's search (its one list): films and recordings together, each opening by its kind.
      MenuEntry("Search", icon: "magnifyingglass", list: "search")

      Recipe("archiveVideos", read: [.page(Self.archiveSearch("collection%3A{collection}" + Self.archivePlayableVideo)),
                                     .field("response")],
             makes: .items(.archive(.movie)))

      Recipe("archiveTV", read: [.page(Self.archiveSearch("collection%3Aclassic_tv" + Self.archivePlayableVideo)),
                                 .field("response")],
             makes: .items(.archive(.serie)))

      // Videos with an MP4 and audio items (recordings, and concerts' "etree"), open to all; audio ones are books.
      Recipe("archiveSearch",
             read: [.page(Self.archiveSearch("{query}+AND+%28%28mediatype%3Amovies" + Self.archiveVideoFormatQuery
                                             + "%29+OR+mediatype%3A%28audio+OR+etree%29%29" + Self.archiveOpen)),
                    .field("response")],
             makes: .items(.archive(.movie, book: Recipe.Condition("mediatype", is: ["audio", "etree"]))))

      Recipe("archiveAudio", read: [.page(Self.archiveSearch("collection%3A{collection}" + Self.archiveOpen)),
                                    .field("response")],
             makes: .items(.archive(.book)))

      // A film's MP4s as its qualities: the full one and the archive's smaller copy ("_512kb").
      Recipe("archiveStreams",
             read: [.page("https://archive.org/metadata/{item}"), .field("files"),
                    .filter(Recipe.Condition("format", is: Self.archiveVideoFormats))],
             makes: .streams(Recipe.Links(from: "https://archive.org/download/{item}/{name}",
                                          match: #"_(512kb)\.mp4$|\.mp4$"#)))

      // A TV item is its own one season; its files are the episodes.
      Recipe("archiveSeason", read: [.itemMatch(".+")],
             makes: .seasons(Recipe.Seasons(id: "{item}", name: "{item}", orItself: "Episodes")))

      // The episodes: their full MP4s, else (an item with only the smaller copies) those, so none is there twice.
      Recipe("archiveEpisodes",
             read: [.page("https://archive.org/metadata/{item}"), .field("files"),
                    .filter(Recipe.Condition("format", is: ["h.264", "h.264 IA"]))],
             makes: .episodes(.archive), orElse: "archiveSmallEpisodes")

      Recipe("archiveSmallEpisodes",
             read: [.page("https://archive.org/metadata/{item}"), .field("files"),
                    .filter(Recipe.Condition("format", is: ["512Kb MPEG4"]))],
             makes: .episodes(.archive))

      // An audio item's tracks, in the files' order: its VBR MP3s (LibriVox's, a concert's), else its other MP3s.
      Recipe("archiveTracks", read: Self.archiveFiles(["VBR MP3"]), makes: .tracks(.archive), orElse: "archiveTracks128")
      Recipe("archiveTracks128", read: Self.archiveFiles(["128Kbps MP3"]), makes: .tracks(.archive),
             orElse: "archiveTracks64")
      Recipe("archiveTracks64", read: Self.archiveFiles(["64Kbps MP3"]), makes: .tracks(.archive),
             orElse: "archiveTracksMP3")
      Recipe("archiveTracksMP3", read: Self.archiveFiles(["MP3"]), makes: .tracks(.archive))

      Listing("videos", step: "archiveVideos", path: "/details", query: ["collection": "{collection}"], style: .tiles,
              opens: .video(.archive))

      Listing("tv", step: "archiveTV", path: "/details/classic_tv", style: .tiles, opens: .video(.archive))

      // Its items open by their kind: books their tracks, films their MP4s.
      Listing("search", step: "archiveSearch", path: "/search", query: ["query": "{query}"], style: .tiles,
              opens: .list("videos"), bookTracks: "archiveTracks", movieStreams: "archiveStreams")

      Listing("audio", step: "archiveAudio", path: "/details", query: ["collection": "{collection}"], style: .tiles,
              opens: .book(tracks: "archiveTracks"), squarePictures: true)
  }

  /// The advanced search's page of items for a query (encoded), most downloaded first (or by `sort`, like
  /// "publicdate+desc"), 24 a page.
  static func archiveSearch(_ query: String, sort: String = "downloads+desc") -> Template {
    Template(["https://archive.org/advancedsearch.php?q=" + query
              + "&fl%5B%5D=identifier&fl%5B%5D=title&fl%5B%5D=description&fl%5B%5D=creator&fl%5B%5D=year"
              + "&fl%5B%5D=mediatype"
              + "&sort%5B%5D=" + sort + "&rows=24&page={page}&output=json"])
  }

  /// The MP4 formats the archive makes of a video (its own "h.264 IA" for newer uploads).
  static let archiveVideoFormats = ["h.264", "h.264 IA", "512Kb MPEG4"]

  /// Items open to all (not lending-only).
  static let archiveOpen = "+AND+-access-restricted-item%3Atrue"

  /// Items with an MP4 (one of `archiveVideoFormats`).
  static let archiveVideoFormatQuery = "+AND+format%3A%28%22h.264%22+OR+%22h.264+IA%22+OR+%22512Kb+MPEG4%22%29"

  /// Videos with an MP4 to play, open to all.
  static let archivePlayableVideo = archiveVideoFormatQuery + archiveOpen

  /// An item's files of these formats.
  static func archiveFiles(_ formats: [String]) -> [Recipe.Read] {
    [.page("https://archive.org/metadata/{item}"), .field("files"), .filter(Recipe.Condition("format", is: formats))]
  }
}

extension Recipe.Items {
  /// An item of the advanced search's answer: its id, title, about (HTML), creator and year, its picture the archive's
  /// tile of it.
  static func archive(_ kind: MediaItemKind, book: Recipe.Condition? = nil) -> Recipe.Items {
    Recipe.Items(list: ["docs"], total: "numFound", perPage: 24, id: "{identifier}", name: "{title}",
                 thumb: "https://archive.org/services/img/{identifier}", description: .html("{description}"),
                 tags: ["{creator}", "{year}"], book: book, kind: kind)
  }
}

extension Recipe.Tracks {
  /// A file as a track: its title (LibriVox's chapters have them), else its name.
  static let archive = Recipe.Tracks(title: Template(["{title}", "{name}"], replace: [".mp3": ""]),
                                     url: "https://archive.org/download/{item}/{name}")
}

extension Recipe.Episodes {
  /// A file as an episode: its title, else its name without the extension (".ia.mp4" too: the replacements apply in
  /// any order).
  static let archive = Recipe.Episodes(title: Template(["{title}", "{name}"], replace: [".mp4": "", ".ia": ""]),
                                       streams: Recipe.Links(from: "https://archive.org/download/{item}/{name}",
                                                             match: #"\.mp4$"#))
}

extension Video {
  /// A film plays its MP4s; a TV item (a series) is one season of its files.
  static let archive = Video(series: .never, streams: "archiveStreams", seasons: .step("archiveSeason"),
                             episodes: .step("archiveEpisodes"))
}
