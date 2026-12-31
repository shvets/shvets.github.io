// NASA+ New: NASA+ described here, in Swift, for a while beside NASA+ (made from the app's repo). The app
// downloads this file and reads it as it is (plain values only: no functions); it still compiles too:
// `swift run media-source-swift nasaplusnew.swift` checks it.

import media_source_dsl

// NASA+ (plus.nasa.gov), NASA's own streaming service, as a description: its series, documentaries and shorts, and
// its live events (launches, dockings, spacewalks, briefings), from the site's WordPress JSON API (open, no sign-in).
// Every video is an HLS stream of several sizes; a live event's stream is up only while it's on. All data: no steps of
// its own.
//
// WordPress gives a list's page count in its answer's headers, which a recipe doesn't read: `_envelope` puts them in
// the answer itself ({"body": [...], "headers": {"X-WP-TotalPages": 305}}). Titles and abouts are HTML.

extension MediaSourceDescription {
  public static let nasaplusnew = MediaSourceDescription(
    "NASA+ New", url: "https://plus.nasa.gov", kind: .video, icon: .asset("nasaplus-tile"), publicArchive: true) {
      // What's on now and coming: launches, dockings and spacewalks, SpaceX's flights for NASA among them.
      MenuEntry("Live Events", icon: "dot.radiowaves.left.and.right", list: "live")

      MenuEntry("Latest", icon: "sparkles", list: "latest")

      // The site's topics, by their ids.
      MenuEntry("Topics", icon: "square.grid.2x2") {
        Choice("Humans in Space", list: "topic", icon: "person.2", ["topic": "5"])
        Choice("Documentaries", list: "topic", icon: "film", ["topic": "36"])
        Choice("NASA+ Originals", list: "topic", icon: "star", ["topic": "35"])
        Choice("Launches", list: "topic", icon: "airplane.departure", ["topic": "605"])
        Choice("The Universe", list: "topic", icon: "moon.stars", ["topic": "22"])
        Choice("Solar System", list: "topic", icon: "sun.max", ["topic": "28"])
        Choice("Earth", list: "topic", icon: "globe.americas", ["topic": "29"])
        Choice("Technology", list: "topic", icon: "cpu", ["topic": "31"])
        Choice("Aeronautics", list: "topic", icon: "airplane", ["topic": "30"])
        Choice("History", list: "topic", icon: "clock.arrow.circlepath", ["topic": "37"])
        Choice("Kids", list: "topic", icon: "figure.and.child.holdinghands", ["topic": "33"])
        Choice("Español", list: "topic", icon: "globe", ["topic": "34"])
      }

      // The series, picked at the top of the page, their episodes under it.
      MenuEntry("Series", icon: "rectangle.stack", picker: "series")

      MenuEntry("Search", icon: "magnifyingglass", list: "search")

      Recipe("nasaPlusLatest",
             read: [.page("https://plus.nasa.gov/wp-json/wp/v2/video?per_page=24&page={page}&_envelope=1")],
             makes: .items(.nasaPlus))

      Recipe("nasaPlusTopic",
             read: [.page("https://plus.nasa.gov/wp-json/wp/v2/video?topic={topic}&per_page=24&page={page}&_envelope=1")],
             makes: .items(.nasaPlus))

      // A series' episodes, by its id.
      Recipe("nasaPlusSeriesVideos",
             read: [.page("https://plus.nasa.gov/wp-json/wp/v2/video?series={id}&per_page=24&page={page}&_envelope=1")],
             makes: .items(.nasaPlus))

      Recipe("nasaPlusSearch",
             read: [.page("https://plus.nasa.gov/wp-json/wp/v2/video?search={query}&per_page=24&page={page}&_envelope=1")],
             makes: .items(.nasaPlus))

      // The series with episodes, in one page (there are about 60).
      Recipe("nasaPlusSeries",
             read: [.page("https://plus.nasa.gov/wp-json/wp/v2/series?hide_empty=true&per_page=100")],
             makes: .items(Recipe.Items(id: "{id}", name: .html("{name}"), description: .html("{description}"),
                                        kind: .list)))

      // The live events, newest first (the coming ones on top), each with its picture embedded.
      Recipe("nasaPlusLive",
             read: [.page(Template(["https://plus.nasa.gov/wp-json/wp/v2/scheduled_video?per_page=24&page={page}" +
                                    "&_envelope=1&_embed=wp:featuredmedia"]))],
             makes: .items(.nasaPlusLive))

      // A video's stream, from its own record: each picture height a quality of its own (for the player's quality
      // menu), and the adaptive one.
      Recipe("nasaPlusStream",
             read: [.page("https://plus.nasa.gov/wp-json/wp/v2/video/{item}?_fields=id,meta"), .field("meta")],
             makes: .stream(Recipe.Stream(url: "{video-url}", qualitiesFolder: "nasa-plus",
                                          qualitiesName: "{item}")))

      Recipe("nasaPlusLiveStream",
             read: [.page("https://plus.nasa.gov/wp-json/wp/v2/scheduled_video/{item}?_fields=id,meta"), .field("meta")],
             makes: .stream(Recipe.Stream(url: "{video-url}", qualitiesFolder: "nasa-plus",
                                          qualitiesName: "{item}")))

      Listing("live", step: "nasaPlusLive", path: "/scheduled-events/", style: .tiles, opens: .video(.nasaPlusLive))

      Listing("latest", step: "nasaPlusLatest", path: "/", style: .tiles, opens: .video(.nasaPlus))

      Listing("topic", step: "nasaPlusTopic", path: "/topics/", query: ["id": "{topic}"], style: .tiles,
              opens: .video(.nasaPlus))

      Listing("series", step: "nasaPlusSeries", path: "/series/", opens: .list("seriesVideos"))

      Listing("seriesVideos", step: "nasaPlusSeriesVideos", path: "/series/", query: ["id": "{id}"], style: .tiles,
              opens: .video(.nasaPlus))

      Listing("search", step: "nasaPlusSearch", path: "/", query: ["s": "{query}"], style: .tiles,
              opens: .video(.nasaPlus))
  }
}

extension Recipe.Items {
  /// A page of NASA+'s videos, in its answer's "body", its page count in its "headers": each one's title and about
  /// (HTML), picture, and rating.
  static let nasaPlus = Recipe.Items(list: ["body"], pages: "headers.X-WP-TotalPages", id: "{id}",
                                     name: .html("{title.rendered}"), thumb: "{featured_image}",
                                     description: .html("{excerpt.rendered}"), tags: ["{meta.rating}"])

  /// A page of NASA+'s live events, as its videos, the picture of each embedded in it.
  static let nasaPlusLive = Recipe.Items(list: ["body"], pages: "headers.X-WP-TotalPages", id: "{id}",
                                         name: .html("{title.rendered}"),
                                         thumb: "{_embedded.wp:featuredmedia.0.source_url}",
                                         description: .html("{content.rendered}"))
}

extension Video {
  /// Movies only: each video's adaptive stream.
  static let nasaPlus = Video(series: .never, streams: "nasaPlusStream", seasons: .step("nasaPlusStream"),
                              episodes: .step("nasaPlusStream"))

  /// A live event: its stream, up while it's on.
  static let nasaPlusLive = Video(series: .never, streams: "nasaPlusLiveStream", seasons: .step("nasaPlusLiveStream"),
                                  episodes: .step("nasaPlusLiveStream"))
}
