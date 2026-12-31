// Library of Congress New: the Library of Congress described here, in Swift, for a while beside the Library of
// Congress (made from the app's repo). The app downloads this file and reads it as it is (plain values only: no
// functions); it still compiles too: `swift run media-source-swift libraryofcongressnew.swift` checks it.

import media_source_dsl

// The Library of Congress (loc.gov) as a description: its historic films (the National Screening Room, early films of
// work and leisure, the first cartoons, Edison's and the Spanish-American War's films) and recordings (the National
// Jukebox's early discs, Edison's cylinders), from its open JSON (any page of its site with `?fo=json`, no key). Both
// videos and audio (a mixed source): a film plays its stream, a recording is a book of one track. All data.
//
// Every list's answer already has each item's files (`resources`), and the item's own JSON is slow (seconds) and
// rate-limited, so an item's id is its file's address: a film's adaptive stream (else its MP4), a recording's MP3.
// Opening one reads nothing more. Lists ask for items online as video or audio only (`fa=online-format:…`); the
// site's facets can't ask for either, so the app's search finds films.

// Choices' titles short (one word or so): a picker in the phone's bar showing a long one moves into its "…" menu.

extension MediaSourceDescription {
  public static let libraryofcongressnew = MediaSourceDescription(
    "Library of Congress New", url: "https://www.loc.gov", icon: .url("https://www.loc.gov/static/images/favicons/apple-touch-icon.png"),
    publicArchive: true) {
      MenuEntry("Films", icon: "film") {
        Choice("Screening Room", list: "films", icon: "film", ["collection": "national-screening-room"])
        Choice("1894–1915", list: "films", icon: "figure.walk",
               ["collection": "america-at-work-and-leisure-1894-to-1915"])
        Choice("Animation", list: "films", icon: "paintpalette",
               ["collection": "origins-of-american-animation"])
        Choice("Edison", list: "films", icon: "lightbulb",
               ["collection": "edison-company-motion-pictures-and-sound-recordings"])
        Choice("War of 1898", list: "films", icon: "flag",
               ["collection": "spanish-american-war-in-motion-pictures"])
      }

      MenuEntry("Recordings", icon: "music.note") {
        Choice("Jukebox", list: "recordings", icon: "music.quarternote.3", ["collection": "national-jukebox"])
        Choice("Cylinders", list: "recordings", icon: "waveform",
               ["collection": "edison-company-motion-pictures-and-sound-recordings"])
      }

      MenuEntry("Search", icon: "magnifyingglass", list: "search")

      Recipe("locFilms",
             read: [.page(Template(["https://www.loc.gov/collections/{collection}/?fo=json&c=24&sp={page}"
                                    + "&fa=online-format:video"]))],
             makes: .items(.locFilm))

      Recipe("locRecordings",
             read: [.page(Template(["https://www.loc.gov/collections/{collection}/?fo=json&c=24&sp={page}"
                                    + "&fa=online-format:audio"]))],
             makes: .items(.locRecording))

      Recipe("locSearch",
             read: [.page("https://www.loc.gov/search/?fo=json&c=24&sp={page}&q={query}&fa=online-format:video")],
             makes: .items(.locFilm))

      // The film's stream is its id: nothing more is read.
      Recipe("locStreams", read: [], makes: .streams(Recipe.Links(from: "{item}")))

      // A recording's one track, its id.
      Recipe("locTrack", read: [], makes: .tracks(Recipe.Tracks(title: "Recording", url: "{item}")))

      Listing("films", step: "locFilms", path: "/collections/{collection}/", style: .tiles, opens: .video(.loc))

      Listing("recordings", step: "locRecordings", path: "/collections/{collection}/", style: .tiles,
              opens: .book(tracks: "locTrack"), squarePictures: true)

      Listing("search", step: "locSearch", path: "/search/", query: ["q": "{query}"], style: .tiles,
              opens: .video(.loc))
  }
}

// An item of a list's answer: its file's address as its id (see above), its title, about, date and first
// contributor, and its picture (a recording's label, larger than the first size listed).

extension Recipe.Items {
  /// A film: its adaptive stream as its id, else its MP4.
  static let locFilm = Recipe.Items(
    list: ["results"], page: "pagination.current", pages: "pagination.total",
    id: ["{resources.0.video_stream}", "{resources.0.video}"],
    name: "{title}", thumb: ["{image_url.1}", "{image_url.0}"], description: "{description.0}",
    tags: ["{date}", "{contributor.0}"], kind: .movie)

  /// A recording: its MP3 as its id, else its file.
  static let locRecording = Recipe.Items(
    list: ["results"], page: "pagination.current", pages: "pagination.total",
    id: ["{resources.0.audio}", "{resources.0.media}"],
    name: "{title}", thumb: ["{image_url.1}", "{image_url.0}"], description: "{description.0}",
    tags: ["{date}", "{contributor.0}"], kind: .book)
}

extension Video {
  /// Films only, each its one stream.
  static let loc = Video(series: .never, streams: "locStreams", seasons: .step("locStreams"),
                         episodes: .step("locStreams"))
}
