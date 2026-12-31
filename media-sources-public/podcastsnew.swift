// Podcasts New: Podcasts described here, in Swift, for a while beside the app's own Podcasts (made from the app's
// repo). The app downloads this file and reads it as it is (plain values only: no functions); it still compiles too:
// `swift run media-source-swift podcastsnew.swift` checks it.

import media_source_dsl

// Podcasts as a description: the person's own podcasts and Apple's open podcast directory (no sign-in, no key).
//
// - The main page starts with My Podcasts and History only; its Add menu adds rows, each removed again by itself:
//   Apple Podcasts (the directory's top chart, its country chosen above it, in JSON), and podcast lists, any number,
//   each an address: an OPML file (a podcast app's export) or one RSS feed.
// - My Podcasts is the app's shelf, kept on the device: podcasts get there only from the lists (long-press, Add to
//   Queue).
// - The search is the directory's, in the chosen country's store (as the chart).
//
// A podcast from the directory plays its latest 200 episodes, as the directory lists them; one from a feed, all its
// feed's episodes, read as XML. Newest first, as their tracks. It's the template of the Podcast source type: a source
// added in the app (Add Source) and switched to it gets a copy. All data: no steps of its own.

extension MediaSourceDescription {
  public static let podcastsnew = MediaSourceDescription(
    "Podcasts New", url: "https://podcasts.apple.com", kind: .audio, type: .podcast,
    icon: .symbol("antenna.radiowaves.left.and.right"),
    revision: "2026-12-31", whatsNew: "All countries' chart",
    shelf: Shelf("My Podcasts", icon: "star"),
    settings: [
      Setting("country", title: "Country", footer: "Apple Podcasts' country.",
              // All: no country, the charts of the others together, and the search in the directory's default store.
              choices: [SettingChoice("All", ""), SettingChoice("Russia", "ru"), SettingChoice("United States", "us"),
                        SettingChoice("United Kingdom", "gb"), SettingChoice("Germany", "de"),
                        SettingChoice("Ukraine", "ua"), SettingChoice("Kazakhstan", "kz"),
                        SettingChoice("Israel", "il"), SettingChoice("Canada", "ca")],
              value: "ru")
    ],
    // The main page's rows the person adds: the chart (once), and podcast lists by their addresses.
    additions: [Addition("Apple Podcasts", icon: "apple.podcasts.pages", entry: "Apple Podcasts"),
                Addition("Podcast List", icon: "list.bullet", list: "feeds", prompt: "OPML or RSS feed address")]) {
      // The directory's chart, on the main page once added; its country chosen above it.
      MenuEntry("Apple Podcasts", icon: "apple.podcasts.pages", list: "top")

      MenuEntry("Search", icon: "magnifyingglass", list: "search")

      // The country's chart (the edit page's): its podcasts' ids, names and pictures (small ones, asked for larger).
      // With no country (All), none is read: the other countries' charts instead.
      Recipe("podcastsTop",
             read: [.page("https://rss.marketingtools.apple.com/api/v2/{country}/podcasts/top/100/podcasts.json"),
                    .field("feed")],
             makes: .items(Recipe.Items(list: ["results"], id: "{id}", name: "{name}",
                                        thumb: Template(["{artworkUrl100}"], replace: ["100x100bb": "600x600bb"]),
                                        tags: ["{artistName}", "{genres.0.name}"], kind: .book)),
             orElse: "podcastsTopAll")

      // The countries' charts together, by their places: each country's first, then their second, and so on (a
      // podcast in several once).
      Recipe("podcastsTopAll",
             read: [.pages(Recipe.Pages(page: Template(["https://rss.marketingtools.apple.com/api/v2/{page}/podcasts/top/100/podcasts.json"],
                                                        values: ["page": Self.chartCountries]),
                                        // As many pages as countries below (chartCountries): change them together.
                                        list: "feed.results", pages: "8", max: 8))],
             makes: .items(Recipe.Items(id: "{id}", name: "{name}",
                                        thumb: Template(["{artworkUrl100}"], replace: ["100x100bb": "600x600bb"]),
                                        tags: ["{artistName}", "{genres.0.name}"], kind: .book, order: "{index}")))

      // The directory's search, in the chosen country's store (the chart's): its podcasts first. The directory has no
      // language to search by: the country, and the query's own language, choose.
      Recipe("podcastsSearch",
             read: [.page(Template([
               "https://itunes.apple.com/search?media=podcast&entity=podcast&limit=100&country={country}&term={query}",
               "https://itunes.apple.com/search?media=podcast&entity=podcast&limit=100&term={query}"
             ]))],
             makes: .items(.directoryPodcasts))

      // A directory podcast's episodes, newest first: the answer starts with the podcast itself, left out.
      Recipe("podcastEpisodes",
             read: [.page("https://itunes.apple.com/lookup?id={item}&entity=podcastEpisode&limit=200"),
                    .field("results"), .filter(Recipe.Condition("wrapperType", is: ["podcastEpisode"]))],
             makes: .tracks(Recipe.Tracks(title: "{trackName}", url: "{episodeUrl}")))

      // A list added to the main page, by its address (`{item}`): an OPML file's feeds, those in its folders too; if
      // the address is a feed instead, that podcast.
      Recipe("podcastList",
             read: [.page("{item}"), .xml(lists: ["outline"]), .field("opml.body.outline"), .flatten("outline")],
             makes: .items(Recipe.Items(id: "{xmlUrl}", name: ["{title}", "{text}"], kind: .book)),
             orElse: "podcastFeed")

      // A feed as its podcast, by its address (`{item}`: a list's that is one feed).
      Recipe("podcastFeed",
             read: [.page("{item}"), .xml(lists: ["item"]), .field("rss")],
             makes: .items(Recipe.Items(list: ["channel"], id: "{item}", name: "{title}",
                                        thumb: ["{itunes:image.href}", "{image.url}"],
                                        tags: ["{itunes:author}"], kind: .book)))

      // A feed's episodes, newest first as feeds list them: each its enclosure's file.
      Recipe("feedEpisodes",
             read: [.page("{item}"), .xml(lists: ["item"]), .field("rss.channel.item")],
             makes: .tracks(Recipe.Tracks(title: "{title}", url: "{enclosure.url}")))

      // Its page filters its hundred by name (the search above the main page asks the whole directory).
      Listing("top", step: "podcastsTop", path: "/charts", query: ["country": "{country}"], style: .tiles,
              opens: .book(tracks: "podcastEpisodes"), squarePictures: true, filterable: true)

      Listing("search", step: "podcastsSearch", path: "/search", query: ["term": "{query}"], style: .tiles,
              opens: .book(tracks: "podcastEpisodes"), squarePictures: true)

      // A podcast list added to the main page (its address as the item).
      Listing("feeds", step: "podcastList", path: "/feeds", style: .tiles, icon: .thumbOrInitials,
              opens: .book(tracks: "feedEpisodes"), squarePictures: true, filterable: true)

      Listing("feed", step: "podcastFeed", path: "/feed", query: ["url": "{id}"], style: .tiles,
              icon: .thumbOrInitials, opens: .book(tracks: "feedEpisodes"), squarePictures: true)
  }
}

extension Recipe.Items {
  /// The directory's podcasts, as its chart and search answer them.
  static let directoryPodcasts = Recipe.Items(list: ["results"], id: "{collectionId}", name: "{collectionName}",
                                              thumb: "{artworkUrl600}", tags: ["{artistName}", "{primaryGenreName}"],
                                              kind: .book)
}

extension MediaSourceDescription {
  /// The charts read together for All, by the pages' numbers: the setting's countries.
  static let chartCountries = ["1": "us", "2": "gb", "3": "ru", "4": "de", "5": "ua", "6": "kz", "7": "il", "8": "ca"]
}
