// LibriVox New: LibriVox described here, in Swift, for a while beside LibriVox (made from the app's repo). The app
// downloads this file and reads it as it is: plain values, and a few helpers whose body is one expression. It still
// compiles too: `swift run media-source-swift librivoxnew.swift` checks it.

import media_source_dsl

// LibriVox's public-domain audiobooks, read by volunteers, as a description: an audio source, all data. Its books are
// read from the Internet Archive, where every LibriVox recording is kept (its "librivoxaudio" collection), rather than
// from librivox.org's own API, which is often down: the latest and most listened to, by genre (the archive's subjects)
// and by language, and the app's search. A book's chapters are its tracks.

extension MediaSourceDescription {
  public static let librivoxnew = MediaSourceDescription(
    "LibriVox New", url: "https://librivox.org", kind: .audio,
    icon: .url("https://archive.org/services/img/librivoxaudio"), publicArchive: true) {
      MenuEntry("Latest", icon: "sparkles", list: "latest")

      MenuEntry("Popular", icon: "chart.bar", list: "popular")

      MenuEntry("Genres", icon: "books.vertical") {
        Choice("Adventure", list: "genre", icon: "map", ["subject": "adventure"])
        Choice("Mystery", list: "genre", icon: "magnifyingglass", ["subject": "mystery"])
        Choice("Science Fiction", list: "genre", icon: "sparkles", ["subject": "science fiction"])
        Choice("Fantasy", list: "genre", icon: "wand.and.stars", ["subject": "fantasy"])
        Choice("Horror", list: "genre", icon: "moon", ["subject": "horror"])
        Choice("Romance", list: "genre", icon: "heart", ["subject": "romance"])
        Choice("Humor", list: "genre", icon: "face.smiling", ["subject": "humor"])
        Choice("Short Stories", list: "genre", icon: "text.book.closed", ["subject": "short stories"])
        Choice("Poetry", list: "genre", icon: "text.quote", ["subject": "poetry"])
        Choice("Drama", list: "genre", icon: "theatermasks", ["subject": "drama"])
        Choice("Children's", list: "genre", icon: "teddybear", ["subject": "children's"])
        Choice("History", list: "genre", icon: "building.columns", ["subject": "history"])
        Choice("Biography", list: "genre", icon: "person", ["subject": "biography"])
        Choice("Philosophy", list: "genre", icon: "brain", ["subject": "philosophy"])
        Choice("Religion", list: "genre", icon: "book", ["subject": "religion"])
      }

      // The archive's language codes, as LibriVox's items have them (German as "deu", French mostly "fre").
      MenuEntry("Languages", icon: "globe") {
        Choice("English", list: "language", ["language": "eng"])
        Choice("Russian", list: "language", ["language": "rus"])
        Choice("German", list: "language", ["language": "deu"])
        Choice("Spanish", list: "language", ["language": "spa"])
        Choice("French", list: "language", ["language": "fre"])
        Choice("Dutch", list: "language", ["language": "nld"])
        Choice("Italian", list: "language", ["language": "ita"])
        Choice("Portuguese", list: "language", ["language": "por"])
        Choice("Japanese", list: "language", ["language": "jpn"])
        Choice("Polish", list: "language", ["language": "pol"])
      }

      // The app's search.
      MenuEntry("Search", icon: "magnifyingglass", list: "search")

      Recipe("libriVoxLatest", read: [.page(Self.archiveSearch(Self.libriVoxBooks, sort: "publicdate+desc")),
                                      .field("response")],
             makes: .items(.archive(.book)))

      Recipe("libriVoxPopular", read: [.page(Self.archiveSearch(Self.libriVoxBooks)), .field("response")],
             makes: .items(.archive(.book)))

      Recipe("libriVoxGenre",
             read: [.page(Self.archiveSearch(Self.libriVoxBooks + "+AND+subject%3A%22{subject}%22")), .field("response")],
             makes: .items(.archive(.book)))

      Recipe("libriVoxLanguage",
             read: [.page(Self.archiveSearch(Self.libriVoxBooks + "+AND+language%3A{language}")), .field("response")],
             makes: .items(.archive(.book)))

      Recipe("libriVoxSearch",
             read: [.page(Self.archiveSearch(Self.libriVoxBooks + "+AND+{query}")), .field("response")],
             makes: .items(.archive(.book)))

      // A book's chapters: its VBR MP3s (the best), else its 64 kbps ones; each named by its chapter's title.
      Recipe("libriVoxTracks", read: Self.archiveFiles(["VBR MP3"]), makes: .tracks(.archive),
             orElse: "libriVoxTracks64")
      Recipe("libriVoxTracks64", read: Self.archiveFiles(["64Kbps MP3"]), makes: .tracks(.archive))

      Listing("latest", step: "libriVoxLatest", path: "/latest", style: .tiles,
              opens: .book(tracks: "libriVoxTracks"), squarePictures: true)

      Listing("popular", step: "libriVoxPopular", path: "/popular", style: .tiles,
              opens: .book(tracks: "libriVoxTracks"), squarePictures: true)

      Listing("genre", step: "libriVoxGenre", path: "/genre", query: ["subject": "{subject}"], style: .tiles,
              opens: .book(tracks: "libriVoxTracks"), squarePictures: true)

      Listing("language", step: "libriVoxLanguage", path: "/language", query: ["language": "{language}"],
              style: .tiles, opens: .book(tracks: "libriVoxTracks"), squarePictures: true)

      Listing("search", step: "libriVoxSearch", path: "/search", query: ["query": "{query}"], style: .tiles,
              opens: .book(tracks: "libriVoxTracks"), squarePictures: true)
  }

  /// LibriVox's books on the archive: its collection's items with MP3s to play, but the M4B collections (whole
  /// shelves of books in one item).
  static let libriVoxBooks = "collection%3Alibrivoxaudio+AND+%28format%3A%22VBR+MP3%22+OR+format%3A%2264Kbps+MP3%22%29"
    + "+AND+-identifier%3ALibrivoxM4b%2A" + archiveOpen
}

// MARK: - Shared with the Internet Archive

// LibriVox's books are the archive's, read the same way: these are the Internet Archive description's own
// helpers, copied here so this file stands alone (internetarchivenew.swift has the same).

extension MediaSourceDescription {
  /// The advanced search's page of items for a query (encoded), most downloaded first (or by `sort`, like
  /// "publicdate+desc"), 24 a page.
  static func archiveSearch(_ query: String, sort: String = "downloads+desc") -> Template {
    Template(["https://archive.org/advancedsearch.php?q=" + query
              + "&fl%5B%5D=identifier&fl%5B%5D=title&fl%5B%5D=description&fl%5B%5D=creator&fl%5B%5D=year"
              + "&fl%5B%5D=mediatype"
              + "&sort%5B%5D=" + sort + "&rows=24&page={page}&output=json"])
  }

  /// Items open to all (not lending-only).
  static let archiveOpen = "+AND+-access-restricted-item%3Atrue"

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
