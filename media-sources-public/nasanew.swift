// NASA New: NASA described here, in Swift, for a while beside NASA (made from the app's repo). The app
// downloads this file and reads it as it is (plain values only: no functions); it still compiles too:
// `swift run media-source-swift nasanew.swift` checks it.

import media_source_dsl

// NASA's image and video library (images.nasa.gov) as a description: its videos, from its open JSON API (no sign-in,
// most of them public domain): topics and a search, each video in the sizes NASA made of it. All data: no steps of its
// own.

extension MediaSourceDescription {
  public static let nasanew = MediaSourceDescription(
    "NASA New", url: "https://images.nasa.gov", kind: .video,
    icon: .url("https://www.nasa.gov/wp-content/plugins/nasa-hds-core-setup/assets/favicons/apple-touch-icon-180x180.png"), publicArchive: true) {
      // The library's videos on a topic, picked at the top of the page.
      MenuEntry("Topics", icon: "sparkles") {
        Choice("Artemis", list: "videos", icon: "moon.stars", ["topic": "artemis"])
        Choice("Apollo", list: "videos", icon: "moon", ["topic": "apollo"])
        Choice("Space Station", list: "videos", icon: "globe.americas", ["topic": "international space station"])
        Choice("Mars", list: "videos", icon: "circle.circle", ["topic": "mars"])
        Choice("Hubble", list: "videos", icon: "scope", ["topic": "hubble"])
        Choice("James Webb", list: "videos", icon: "hexagon", ["topic": "james webb space telescope"])
        Choice("Earth", list: "videos", icon: "globe", ["topic": "earth"])
        Choice("The Sun", list: "videos", icon: "sun.max", ["topic": "sun"])
        Choice("Launches", list: "videos", icon: "airplane.departure", ["topic": "launch"])
        Choice("Spacewalks", list: "videos", icon: "figure.walk", ["topic": "spacewalk"])
      }

      // SpaceX's flights for NASA (crew and cargo), an item of its own.
      MenuEntry("SpaceX", icon: "flame", list: "spacex")

      MenuEntry("Search", icon: "magnifyingglass", list: "search")

      // A page of the library's videos found by words: each entry's own fields are in its "data" (its title, about,
      // NASA centre) and its pictures in its "links"; the answer counts what it found, not its pages.
      Recipe("nasaVideos",
             read: [.page("https://images-api.nasa.gov/search?media_type=video&q={topic}&page_size=24&page={page}"),
                    .field("collection")],
             makes: .items(.nasa))

      Recipe("nasaSpaceX",
             read: [.page("https://images-api.nasa.gov/search?media_type=video&q=spacex&page_size=24&page={page}"),
                    .field("collection")],
             makes: .items(.nasa))

      Recipe("nasaSearch",
             read: [.page("https://images-api.nasa.gov/search?media_type=video&q={query}&page_size=24&page={page}"),
                    .field("collection")],
             makes: .items(.nasa))

      // A video's files: its sizes as streams, largest first, without the original (often huge, or not MP4) and the
      // preview. Listed as http, served as https too.
      Recipe("nasaStreams",
             read: [.page("https://images-api.nasa.gov/asset/{item}"), .field("collection.items")],
             makes: .streams(Recipe.Links(from: "{href}", match: #"~(large|medium|small|mobile)\.mp4$"#,
                                          replace: ["http://": "https://"])))

      Listing("videos", step: "nasaVideos", path: "/search", query: ["q": "{topic}"], style: .tiles,
              opens: .video(.nasa))

      Listing("spacex", step: "nasaSpaceX", path: "/search", query: ["q": "spacex"], style: .tiles,
              opens: .video(.nasa))

      Listing("search", step: "nasaSearch", path: "/search", query: ["q": "{query}"], style: .tiles,
              opens: .video(.nasa))
  }
}

extension Recipe.Items {
  /// A video of the library's answer: its id (NASA's), title, about and centre, and its picture (as https).
  static let nasa = Recipe.Items(list: ["items"], total: "metadata.total_hits", perPage: 24, id: "{data.0.nasa_id}",
                                 name: "{data.0.title}",
                                 thumb: Template(["{links.0.href}"], replace: ["http://": "https://"]),
                                 description: "{data.0.description}", tags: ["{data.0.center}"])
}

extension Video {
  /// Movies only: each video's sizes from its files.
  static let nasa = Video(series: .never, streams: "nasaStreams", seasons: .step("nasaStreams"),
                          episodes: .step("nasaStreams"))
}
