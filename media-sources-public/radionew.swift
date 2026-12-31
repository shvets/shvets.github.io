// Radio New: Radio described here, in Swift, for a while beside Radio (made from the app's repo); media-source-swift
// turns this file into radionew.json beside it, and the app can read it as it is (plain values only: no functions).

import media_source_dsl

// Internet radio as a description: the stations of Radio Browser (radio-browser.info), an open directory of some
// 50,000, with no sign-in and no key, answering in JSON. Its lists: the stations, most voted for first, of a language
// or a country if one is chosen in its pickers, and a search by name. Stations it found broken are left out.
//
// A station is a book of one track, its live stream (its address resolved from a .pls or .m3u, as the directory
// gives it, and its id), so it plays in the audio player, the lock screen and the car, and is kept in My Stations
// (long-press, Add to Queue). The player shows it live, with the stream's "now playing" titles. All data: no steps of
// its own.

extension MediaSourceDescription {
  public static let radionew = MediaSourceDescription(
    "Radio New", url: "https://www.radio-browser.info", kind: .audio,
    // The directory asks its clients to say who they are.
    userAgent: "MediaApp/1.0",
    icon: .symbol("radio"), revision: "2026-12-31d", whatsNew: "Featured stations of Russia, Ukraine, the US, Canada and the UK",
    shelf: Shelf("My Stations", icon: "star"),
    // Stations by name: searched here, not among the books and films of All Sources.
    searchesAlone: true) {
      // A country's main stations, a short list, first (its country chosen above them, Russia at first); then all the
      // directory's, most voted for first: of a language or a country if one is chosen above them.
      MenuEntry("Stations", icon: "radio", variants: .radioFeatured, asTabs: true) {
        Choice("Featured", list: "featured", icon: "star")
        Choice("All Stations", list: "stations", icon: "globe")
      }

      MenuEntry("Search", icon: "magnifyingglass", list: "search")

      // Any of the directory's servers (the name's addresses are all of them), working stations only, most voted
      // for first: a language's or a country's (the filters, one at a time), else all.
      Recipe("radioStations",
             read: [.page(Template([
               "https://all.api.radio-browser.info/json/stations/bylanguageexact/{language}?order=votes&reverse=true&hidebroken=true&limit=300",
               "https://all.api.radio-browser.info/json/stations/bycountrycodeexact/{country}?order=votes&reverse=true&hidebroken=true&limit=300",
               "https://all.api.radio-browser.info/json/stations?order=votes&reverse=true&hidebroken=true&limit=300"
             ]))],
             makes: .items(.radioStations))

      Recipe("radioSearch",
             read: [.page("https://all.api.radio-browser.info/json/stations/search?name={query}&order=votes&reverse=true&hidebroken=true&limit=100")],
             makes: .items(.radioStations))

      // A country's chosen few, asked for by their ids in one request: their streams as the directory keeps them
      // (checked, moved), in the list's order and by its names (RadioStations.swift).
      Recipe.radioFeatured

      // A station's one track, its stream (its id); named by the app with the station's name.
      Recipe("radioStream", read: [], makes: .tracks(Recipe.Tracks(title: "", url: "{item}")))

      // Their logos, square, several to a row; without one, the name's initials. Read whole: a field filters them.
      // In the player, swipes switch to the list's other stations.
      Listing("stations", step: "radioStations", path: "/stations", style: .logos, icon: .thumbOrInitials,
              opens: .book(tracks: "radioStream"), filters: [.radioLanguage, .radioCountry], squarePictures: true,
              filterable: true, switchesItems: true)

      Listing("featured", step: "radioFeatured", path: "/featured", style: .logos, icon: .thumbOrInitials,
              opens: .book(tracks: "radioStream"), squarePictures: true, switchesItems: true)

      Listing("search", step: "radioSearch", path: "/search", query: ["name": "{query}"], style: .logos,
              icon: .thumbOrInitials, opens: .book(tracks: "radioStream"), squarePictures: true,
              switchesItems: true)
  }
}

extension Recipe.Items {
  /// The directory's stations: each its stream (resolved) as its id, its name and logo, by its country and its
  /// stream's kind ("MP3", "AAC").
  static let radioStations = Recipe.Items(id: "{url_resolved}", name: "{name}", thumb: "{favicon}",
                                          tags: [.radioCountry, "{codec}"], kind: .book)
}

extension Template {
  /// A station's country, by a short name for those the app lists (the directory's are long, like "The Russian
  /// Federation"), else by its code ("NL"): the player's title starts with it ("Russia · 5 of 29").
  static let radioCountry = Template(["{countrycode}"], values: ["countrycode": [
    "US": "US", "GB": "UK", "RU": "Russia", "UA": "Ukraine", "CA": "Canada", "DE": "Germany", "FR": "France",
    "ES": "Spain", "IT": "Italy", "PL": "Poland", "IL": "Israel"
  ]])
}

extension Filter {
  /// The languages with the most stations, and a few more, by the directory's names of them.
  static let radioLanguage = Filter(name: "language", title: "Language", icon: "character.bubble", noneName: "All",
                                    excludes: ["country"],
                                    options: .fixed([
                                      Filter.Option("English", value: "english"),
                                      Filter.Option("Russian", value: "russian"),
                                      Filter.Option("Ukrainian", value: "ukrainian"),
                                      Filter.Option("German", value: "german"),
                                      Filter.Option("French", value: "french"),
                                      Filter.Option("Spanish", value: "spanish"),
                                      Filter.Option("Italian", value: "italian"),
                                      Filter.Option("Polish", value: "polish"),
                                      Filter.Option("Hebrew", value: "hebrew")
                                    ]))

  /// Countries, by their ISO codes.
  static let radioCountry = Filter(name: "country", title: "Country", icon: "flag", noneName: "All",
                                   excludes: ["language"],
                                   options: .fixed([
                                     Filter.Option("US", value: "US"),
                                     Filter.Option("UK", value: "GB"),
                                     Filter.Option("Russia", value: "RU"),
                                     Filter.Option("Ukraine", value: "UA"),
                                     Filter.Option("Germany", value: "DE"),
                                     Filter.Option("France", value: "FR"),
                                     Filter.Option("Spain", value: "ES"),
                                     Filter.Option("Italy", value: "IT"),
                                     Filter.Option("Poland", value: "PL"),
                                     Filter.Option("Israel", value: "IL")
                                   ]))
}


// Radio's featured stations: each country's main ones, a short list of the directory's own (by their ids), as tidier
// names and in an order of their own, news and talk first, then music. All plain values, so the app can read this file
// itself: a country is added to the picker (its title a key of the app's strings), to the recipe's ids, and its
// stations to the names and the ranks.

extension Variants {
  /// The Featured tab's picker: a country each, the first chosen at first.
  static let radioFeatured = Variants(title: "Country", choices: [
    Variant(title: "Russia", icon: "flag", arguments: ["country": "RU"], isDefault: true),
    Variant(title: "Ukraine", icon: "flag", arguments: ["country": "UA"]),
    Variant(title: "US", icon: "flag", arguments: ["country": "US"]),
    Variant(title: "Canada", icon: "flag", arguments: ["country": "CA"]),
    Variant(title: "UK", icon: "flag", arguments: ["country": "GB"])
  ], lists: ["featured"])
}

extension Recipe {
  /// The chosen country's stations, asked for by their ids in one request ("{country}" replaced by them).
  static let radioFeatured = Recipe("radioFeatured",
    read: [.page(Template(["https://all.api.radio-browser.info/json/stations/byuuid?uuids={country}"], values: ["country": [
      "RU": "9606d076-0601-11e8-ae97-52543be04c81,9614aa8d-0601-11e8-ae97-52543be04c81,711f2e4e-90b0-4117-86dd-7905f0e1c27e,961acb20-0601-11e8-ae97-52543be04c81,fb9bcbf8-67c9-40ee-9f92-e643e796fd72,756183e3-cc68-4195-b2c7-531a6cbc2f5a,39094c88-fc5d-4628-b5e7-5884b58ba8a5,bd9f56b0-1bb3-4f93-b681-a93ba7035f66,82c68413-fc62-4ce2-97d1-087f89eeb13c,5066b732-444c-4e9b-9bf2-bd0b79a0af06,033fe547-b71c-4ea0-8274-e6522444629c,1b364a9c-f308-49df-be90-51725d264493,922d21a3-6883-4aa7-9278-43fdc58a5814,9643f966-0601-11e8-ae97-52543be04c81,4c6b99d6-4a4f-452d-af3a-3a8bb4b0a155,d84bd295-68b9-4621-9b01-2344a1e0efb5,996ea893-621d-11e9-a622-52543be04c81,16ba795e-2c04-49a2-8fdf-5aa06e877b86,e6e752b8-db40-4e6a-8313-9d5758548733,008647d2-bb5b-4c4e-a552-dcf803313cc8,37909169-8089-4cc9-9914-51e37e0ab068,961e5274-0601-11e8-ae97-52543be04c81,e4a7e1e4-263c-11e9-a80b-52543be04c81,afa1652d-7afa-43b9-933c-e1d3820ab304,63688c44-e90b-11e8-a471-52543be04c81,c6ab651b-a2ff-47d8-a6f9-1cc886d23498,780b212d-189c-45e2-828d-76cc6164ef5f,af96a136-3249-4686-9ab0-c0f7c86fc2d3,f7abedb5-6ae8-44c1-89b4-1980f0a4c1e3",
      "UA": "0988bac7-46ac-4a26-b674-f0f15d53715f,ab5868c3-aa07-4403-8e63-814b215f5936,47d8dc09-03d4-4a34-970c-128695ee4c0f,94f5bf2e-641d-11e8-b15b-52543be04c81,eb80d934-0983-4e13-ae40-c49058120b48,e75c8795-d8e6-456e-a0b2-6f5992966969,bd9c1301-562d-451f-94bf-6a76e3bb898e,7333e47a-a190-11e9-a787-52543be04c81,1f900b9a-ea3b-4eac-9505-1df5bef175be,55275efc-1ee2-4a52-9aef-7fb632c7f3e8,47aa6e21-7933-4476-9c1d-f23fdb8b9e7a,c44104ea-4963-49f1-ad49-f74bc8080763,871d49cd-8d7e-4956-85a5-20e0540512b1,c67c1183-a504-4ca8-9c33-ab8bb8a49aa0,d4faa904-e82f-41f1-a4a6-a95e7d333fab,b7caee61-7dd5-4b82-8b88-8fb5edf31420,7a3745cd-bf32-493d-97b7-dac324354b7c,a39688fa-2959-4b0c-8bf7-8cf0bc9dd108,e7d77827-84cb-4090-8afb-840d6eb85ec7,1ea69d4e-3c4a-40f6-bcf0-6118562ffe34",
      "US": "7ba4c184-fc2b-11e9-bbf2-52543be04c81,f34ae431-42cd-4ef1-8a24-f4eca8a70cc1,56032d64-d678-49e0-bb2b-457a96317dd9,96332540-0601-11e8-ae97-52543be04c81,11c28f97-0177-47d3-bf88-eb24b492c34f,c09b844a-3a77-4a1a-a4b6-2859ccfad399,96224885-0601-11e8-ae97-52543be04c81,dd02972f-8d91-449d-8d64-bd636a4a9ed0,8dab6197-8529-4ae7-9fa3-01bfa4f8a25a,9a7a93aa-244a-4a94-8676-c43fc38d0be7,32209ffa-e04a-4bc9-88c0-356832c9e371,9617a958-0601-11e8-ae97-52543be04c81,a2bd7f10-4831-416a-939c-729be46ec76a,a8e597b3-7b13-4ff5-9b7d-d7c000ad9861,a3a37dbb-823d-49da-88f9-9d22e308c0c1,c624a501-939a-11e9-a605-52543be04c81,c60cb1ef-b88f-4bbc-a24b-e911a534259f,3487079b-91b1-4fb8-b315-c4150e705b7a,960a4ad1-0601-11e8-ae97-52543be04c81",
      "CA": "95c2beb2-7c97-435c-b2e8-0cafcbae1d37,e3cebe3a-feaf-4f15-955f-3efbf9b8e6e0,d1229ae6-3fa4-4d02-8d83-7b6ab8b6b08e,89e485ba-ea69-460a-b112-803e82687d9e,9620b36f-0601-11e8-ae97-52543be04c81,d8275ce6-a7dd-4d91-9703-55eca0410744,cf28b06b-dc39-4846-82cf-8c8f7d62bc24,32a34345-1f08-4302-be61-14450c32c602,98bb1771-7f29-46ab-a0b9-54a664b10ae0,7c451d62-d147-4cc8-9a9a-08a82d2db488,9613ed33-0601-11e8-ae97-52543be04c81,96213ce2-0601-11e8-ae97-52543be04c81,80e56153-1af2-43eb-8352-424524f804ed,1b237b6a-9023-44c9-8c53-dfcde1d51dac,53291f37-699a-11e9-af37-52543be04c81",
      "GB": "a740cc4c-9563-4fbe-a13f-e7f9e89b7441,3606ef8c-cd58-4440-8c47-dbf1e0cacdac,03e68f6d-1ca3-459f-891a-c55d84711646,19621204-3051-48ea-ba58-1de4e02d034f,cae35448-1285-4f12-b3e0-2f4fdde00002,1c6dcd6f-88c6-4fd4-8191-078435168e85,598c4d0e-6b06-43fb-bff4-717c591213a9,963ad02f-0601-11e8-ae97-52543be04c81,ac233e42-27af-4c7a-a067-ed54da3808c7,9f5d0645-ae1e-4e9f-9b2f-91fa63d5b1fa,32da2113-229c-11e9-a80b-52543be04c81,4ad5bdc7-01e5-47c9-a1f9-751671b4707e,9639448b-0601-11e8-ae97-52543be04c81,942218e4-32f2-4131-8a73-e3432a8cf4d0,f7986bb3-8584-4aae-933b-2d6ccf8369e1,172d8c95-fecd-40b7-af6f-9cdf4e8829e4,c781e30d-aa66-42ff-a83e-07451feaecd1,9617bbd8-0601-11e8-ae97-52543be04c81,691d0dd3-c50a-479e-87b0-d0347f6413fc,ac80d266-8184-48bd-b227-4cff08c72886"
    ]]))],
    makes: .items(.radioFeatured))
}

extension Recipe.Items {
  /// The stations' items, by the lists' names and in their order (by their ranks in their list, as "001").
  static let radioFeatured = Recipe.Items(id: "{url_resolved}", name: .radioFeaturedNames, thumb: "{favicon}",
                                          tags: [.radioCountry, "{codec}"], kind: .book, order: .radioFeaturedRanks)
}

extension Template {
  /// The featured stations' names, by their ids.
  static let radioFeaturedNames = Template(["{stationuuid}"], values: ["stationuuid": [
    // Russia
    "9606d076-0601-11e8-ae97-52543be04c81": "Радио России",
    "9614aa8d-0601-11e8-ae97-52543be04c81": "Маяк",
    "711f2e4e-90b0-4117-86dd-7905f0e1c27e": "Вести FM",
    "961acb20-0601-11e8-ae97-52543be04c81": "Радио Культура",
    "fb9bcbf8-67c9-40ee-9f92-e643e796fd72": "Business FM",
    "756183e3-cc68-4195-b2c7-531a6cbc2f5a": "Коммерсантъ FM",
    "39094c88-fc5d-4628-b5e7-5884b58ba8a5": "Звезда",
    "bd9f56b0-1bb3-4f93-b681-a93ba7035f66": "Радио Мир",
    "82c68413-fc62-4ce2-97d1-087f89eeb13c": "Орфей",
    "5066b732-444c-4e9b-9bf2-bd0b79a0af06": "Европа Плюс",
    "033fe547-b71c-4ea0-8274-e6522444629c": "Русское Радио",
    "1b364a9c-f308-49df-be90-51725d264493": "Ретро FM",
    "922d21a3-6883-4aa7-9278-43fdc58a5814": "Авторадио",
    "9643f966-0601-11e8-ae97-52543be04c81": "Радио Шансон",
    "4c6b99d6-4a4f-452d-af3a-3a8bb4b0a155": "Хит FM",
    "d84bd295-68b9-4621-9b01-2344a1e0efb5": "DFM",
    "996ea893-621d-11e9-a622-52543be04c81": "Наше Радио",
    "16ba795e-2c04-49a2-8fdf-5aa06e877b86": "Rock FM",
    "e6e752b8-db40-4e6a-8313-9d5758548733": "Радио Ultra",
    "008647d2-bb5b-4c4e-a552-dcf803313cc8": "Радио Jazz",
    "37909169-8089-4cc9-9914-51e37e0ab068": "Серебряный Дождь",
    "961e5274-0601-11e8-ae97-52543be04c81": "Дорожное радио",
    "e4a7e1e4-263c-11e9-a80b-52543be04c81": "Радио 7",
    "afa1652d-7afa-43b9-933c-e1d3820ab304": "Новое Радио",
    "63688c44-e90b-11e8-a471-52543be04c81": "Радио Ваня",
    "c6ab651b-a2ff-47d8-a6f9-1cc886d23498": "Радио Дача",
    "780b212d-189c-45e2-828d-76cc6164ef5f": "Юмор FM",
    "af96a136-3249-4686-9ab0-c0f7c86fc2d3": "Comedy Radio",
    "f7abedb5-6ae8-44c1-89b4-1980f0a4c1e3": "Детское радио",
    // Ukraine
    "0988bac7-46ac-4a26-b674-f0f15d53715f": "Українське радіо",
    "ab5868c3-aa07-4403-8e63-814b215f5936": "Радіо Промінь",
    "47d8dc09-03d4-4a34-970c-128695ee4c0f": "Радіо Культура",
    "94f5bf2e-641d-11e8-b15b-52543be04c81": "Радіо НВ",
    "eb80d934-0983-4e13-ae40-c49058120b48": "Радіо Байрактар",
    "e75c8795-d8e6-456e-a0b2-6f5992966969": "Хіт FM",
    "bd9c1301-562d-451f-94bf-6a76e3bb898e": "Kiss FM",
    "7333e47a-a190-11e9-a787-52543be04c81": "Radio ROKS",
    "1f900b9a-ea3b-4eac-9505-1df5bef175be": "Люкс FM",
    "55275efc-1ee2-4a52-9aef-7fb632c7f3e8": "Радіо Максимум",
    "47aa6e21-7933-4476-9c1d-f23fdb8b9e7a": "Наше Радіо",
    "c44104ea-4963-49f1-ad49-f74bc8080763": "Мелодія FM",
    "871d49cd-8d7e-4956-85a5-20e0540512b1": "Країна FM",
    "c67c1183-a504-4ca8-9c33-ab8bb8a49aa0": "Авторадіо",
    "d4faa904-e82f-41f1-a4a6-a95e7d333fab": "Power FM",
    "b7caee61-7dd5-4b82-8b88-8fb5edf31420": "DJFM",
    "7a3745cd-bf32-493d-97b7-dac324354b7c": "Radio Relax",
    "a39688fa-2959-4b0c-8bf7-8cf0bc9dd108": "Lounge FM",
    "e7d77827-84cb-4090-8afb-840d6eb85ec7": "Radio Jazz",
    "1ea69d4e-3c4a-40f6-bcf0-6118562ffe34": "Classic Radio",
    // US
    "7ba4c184-fc2b-11e9-bbf2-52543be04c81": "NPR",
    "f34ae431-42cd-4ef1-8a24-f4eca8a70cc1": "WNYC",
    "56032d64-d678-49e0-bb2b-457a96317dd9": "KQED",
    "96332540-0601-11e8-ae97-52543be04c81": "WBUR",
    "11c28f97-0177-47d3-bf88-eb24b492c34f": "WAMU",
    "c09b844a-3a77-4a1a-a4b6-2859ccfad399": "KPCC",
    "96224885-0601-11e8-ae97-52543be04c81": "Bloomberg Radio",
    "dd02972f-8d91-449d-8d64-bd636a4a9ed0": "KEXP",
    "8dab6197-8529-4ae7-9fa3-01bfa4f8a25a": "KCRW",
    "9a7a93aa-244a-4a94-8676-c43fc38d0be7": "The Current",
    "32209ffa-e04a-4bc9-88c0-356832c9e371": "WXPN",
    "9617a958-0601-11e8-ae97-52543be04c81": "Radio Paradise",
    "a2bd7f10-4831-416a-939c-729be46ec76a": "WQXR",
    "a8e597b3-7b13-4ff5-9b7d-d7c000ad9861": "WFMT",
    "a3a37dbb-823d-49da-88f9-9d22e308c0c1": "Classical KING FM",
    "c624a501-939a-11e9-a605-52543be04c81": "KUSC",
    "c60cb1ef-b88f-4bbc-a24b-e911a534259f": "Jazz24",
    "3487079b-91b1-4fb8-b315-c4150e705b7a": "WBGO",
    "960a4ad1-0601-11e8-ae97-52543be04c81": "WWOZ",
    // Canada
    "95c2beb2-7c97-435c-b2e8-0cafcbae1d37": "CBC Radio One",
    "e3cebe3a-feaf-4f15-955f-3efbf9b8e6e0": "CBC Music",
    "d1229ae6-3fa4-4d02-8d83-7b6ab8b6b08e": "ICI Première",
    "89e485ba-ea69-460a-b112-803e82687d9e": "ICI Musique",
    "9620b36f-0601-11e8-ae97-52543be04c81": "Newstalk 1010",
    "d8275ce6-a7dd-4d91-9703-55eca0410744": "CJAD 800",
    "cf28b06b-dc39-4846-82cf-8c8f7d62bc24": "CKNW",
    "32a34345-1f08-4302-be61-14450c32c602": "TSN 1050",
    "98bb1771-7f29-46ab-a0b9-54a664b10ae0": "CHFI",
    "7c451d62-d147-4cc8-9a9a-08a82d2db488": "KiSS 92.5",
    "9613ed33-0601-11e8-ae97-52543be04c81": "Q107",
    "96213ce2-0601-11e8-ae97-52543be04c81": "102.1 The Edge",
    "80e56153-1af2-43eb-8352-424524f804ed": "Indie88",
    "1b237b6a-9023-44c9-8c53-dfcde1d51dac": "JAZZ.FM91",
    "53291f37-699a-11e9-af37-52543be04c81": "CKUA",
    // UK
    "a740cc4c-9563-4fbe-a13f-e7f9e89b7441": "BBC Radio 1",
    "3606ef8c-cd58-4440-8c47-dbf1e0cacdac": "BBC Radio 2",
    "03e68f6d-1ca3-459f-891a-c55d84711646": "BBC Radio 3",
    "19621204-3051-48ea-ba58-1de4e02d034f": "BBC Radio 4",
    "cae35448-1285-4f12-b3e0-2f4fdde00002": "BBC Radio 5 Live",
    "1c6dcd6f-88c6-4fd4-8191-078435168e85": "BBC Radio 6 Music",
    "598c4d0e-6b06-43fb-bff4-717c591213a9": "BBC World Service",
    "963ad02f-0601-11e8-ae97-52543be04c81": "LBC",
    "ac233e42-27af-4c7a-a067-ed54da3808c7": "Times Radio",
    "9f5d0645-ae1e-4e9f-9b2f-91fa63d5b1fa": "talkSPORT",
    "32da2113-229c-11e9-a80b-52543be04c81": "Classic FM",
    "4ad5bdc7-01e5-47c9-a1f9-751671b4707e": "Capital",
    "9639448b-0601-11e8-ae97-52543be04c81": "Heart",
    "942218e4-32f2-4131-8a73-e3432a8cf4d0": "Absolute Radio",
    "f7986bb3-8584-4aae-933b-2d6ccf8369e1": "Smooth",
    "172d8c95-fecd-40b7-af6f-9cdf4e8829e4": "Magic",
    "c781e30d-aa66-42ff-a83e-07451feaecd1": "KISS",
    "9617bbd8-0601-11e8-ae97-52543be04c81": "Radio X",
    "691d0dd3-c50a-479e-87b0-d0347f6413fc": "Greatest Hits Radio",
    "ac80d266-8184-48bd-b227-4cff08c72886": "Jazz FM"
  ]])

  /// Their places in their lists, by their ids.
  static let radioFeaturedRanks = Template(["{stationuuid}"], values: ["stationuuid": [
    // Russia
    "9606d076-0601-11e8-ae97-52543be04c81": "001",
    "9614aa8d-0601-11e8-ae97-52543be04c81": "002",
    "711f2e4e-90b0-4117-86dd-7905f0e1c27e": "003",
    "961acb20-0601-11e8-ae97-52543be04c81": "004",
    "fb9bcbf8-67c9-40ee-9f92-e643e796fd72": "005",
    "756183e3-cc68-4195-b2c7-531a6cbc2f5a": "006",
    "39094c88-fc5d-4628-b5e7-5884b58ba8a5": "007",
    "bd9f56b0-1bb3-4f93-b681-a93ba7035f66": "008",
    "82c68413-fc62-4ce2-97d1-087f89eeb13c": "009",
    "5066b732-444c-4e9b-9bf2-bd0b79a0af06": "010",
    "033fe547-b71c-4ea0-8274-e6522444629c": "011",
    "1b364a9c-f308-49df-be90-51725d264493": "012",
    "922d21a3-6883-4aa7-9278-43fdc58a5814": "013",
    "9643f966-0601-11e8-ae97-52543be04c81": "014",
    "4c6b99d6-4a4f-452d-af3a-3a8bb4b0a155": "015",
    "d84bd295-68b9-4621-9b01-2344a1e0efb5": "016",
    "996ea893-621d-11e9-a622-52543be04c81": "017",
    "16ba795e-2c04-49a2-8fdf-5aa06e877b86": "018",
    "e6e752b8-db40-4e6a-8313-9d5758548733": "019",
    "008647d2-bb5b-4c4e-a552-dcf803313cc8": "020",
    "37909169-8089-4cc9-9914-51e37e0ab068": "021",
    "961e5274-0601-11e8-ae97-52543be04c81": "022",
    "e4a7e1e4-263c-11e9-a80b-52543be04c81": "023",
    "afa1652d-7afa-43b9-933c-e1d3820ab304": "024",
    "63688c44-e90b-11e8-a471-52543be04c81": "025",
    "c6ab651b-a2ff-47d8-a6f9-1cc886d23498": "026",
    "780b212d-189c-45e2-828d-76cc6164ef5f": "027",
    "af96a136-3249-4686-9ab0-c0f7c86fc2d3": "028",
    "f7abedb5-6ae8-44c1-89b4-1980f0a4c1e3": "029",
    // Ukraine
    "0988bac7-46ac-4a26-b674-f0f15d53715f": "001",
    "ab5868c3-aa07-4403-8e63-814b215f5936": "002",
    "47d8dc09-03d4-4a34-970c-128695ee4c0f": "003",
    "94f5bf2e-641d-11e8-b15b-52543be04c81": "004",
    "eb80d934-0983-4e13-ae40-c49058120b48": "005",
    "e75c8795-d8e6-456e-a0b2-6f5992966969": "006",
    "bd9c1301-562d-451f-94bf-6a76e3bb898e": "007",
    "7333e47a-a190-11e9-a787-52543be04c81": "008",
    "1f900b9a-ea3b-4eac-9505-1df5bef175be": "009",
    "55275efc-1ee2-4a52-9aef-7fb632c7f3e8": "010",
    "47aa6e21-7933-4476-9c1d-f23fdb8b9e7a": "011",
    "c44104ea-4963-49f1-ad49-f74bc8080763": "012",
    "871d49cd-8d7e-4956-85a5-20e0540512b1": "013",
    "c67c1183-a504-4ca8-9c33-ab8bb8a49aa0": "014",
    "d4faa904-e82f-41f1-a4a6-a95e7d333fab": "015",
    "b7caee61-7dd5-4b82-8b88-8fb5edf31420": "016",
    "7a3745cd-bf32-493d-97b7-dac324354b7c": "017",
    "a39688fa-2959-4b0c-8bf7-8cf0bc9dd108": "018",
    "e7d77827-84cb-4090-8afb-840d6eb85ec7": "019",
    "1ea69d4e-3c4a-40f6-bcf0-6118562ffe34": "020",
    // US
    "7ba4c184-fc2b-11e9-bbf2-52543be04c81": "001",
    "f34ae431-42cd-4ef1-8a24-f4eca8a70cc1": "002",
    "56032d64-d678-49e0-bb2b-457a96317dd9": "003",
    "96332540-0601-11e8-ae97-52543be04c81": "004",
    "11c28f97-0177-47d3-bf88-eb24b492c34f": "005",
    "c09b844a-3a77-4a1a-a4b6-2859ccfad399": "006",
    "96224885-0601-11e8-ae97-52543be04c81": "007",
    "dd02972f-8d91-449d-8d64-bd636a4a9ed0": "008",
    "8dab6197-8529-4ae7-9fa3-01bfa4f8a25a": "009",
    "9a7a93aa-244a-4a94-8676-c43fc38d0be7": "010",
    "32209ffa-e04a-4bc9-88c0-356832c9e371": "011",
    "9617a958-0601-11e8-ae97-52543be04c81": "012",
    "a2bd7f10-4831-416a-939c-729be46ec76a": "013",
    "a8e597b3-7b13-4ff5-9b7d-d7c000ad9861": "014",
    "a3a37dbb-823d-49da-88f9-9d22e308c0c1": "015",
    "c624a501-939a-11e9-a605-52543be04c81": "016",
    "c60cb1ef-b88f-4bbc-a24b-e911a534259f": "017",
    "3487079b-91b1-4fb8-b315-c4150e705b7a": "018",
    "960a4ad1-0601-11e8-ae97-52543be04c81": "019",
    // Canada
    "95c2beb2-7c97-435c-b2e8-0cafcbae1d37": "001",
    "e3cebe3a-feaf-4f15-955f-3efbf9b8e6e0": "002",
    "d1229ae6-3fa4-4d02-8d83-7b6ab8b6b08e": "003",
    "89e485ba-ea69-460a-b112-803e82687d9e": "004",
    "9620b36f-0601-11e8-ae97-52543be04c81": "005",
    "d8275ce6-a7dd-4d91-9703-55eca0410744": "006",
    "cf28b06b-dc39-4846-82cf-8c8f7d62bc24": "007",
    "32a34345-1f08-4302-be61-14450c32c602": "008",
    "98bb1771-7f29-46ab-a0b9-54a664b10ae0": "009",
    "7c451d62-d147-4cc8-9a9a-08a82d2db488": "010",
    "9613ed33-0601-11e8-ae97-52543be04c81": "011",
    "96213ce2-0601-11e8-ae97-52543be04c81": "012",
    "80e56153-1af2-43eb-8352-424524f804ed": "013",
    "1b237b6a-9023-44c9-8c53-dfcde1d51dac": "014",
    "53291f37-699a-11e9-af37-52543be04c81": "015",
    // UK
    "a740cc4c-9563-4fbe-a13f-e7f9e89b7441": "001",
    "3606ef8c-cd58-4440-8c47-dbf1e0cacdac": "002",
    "03e68f6d-1ca3-459f-891a-c55d84711646": "003",
    "19621204-3051-48ea-ba58-1de4e02d034f": "004",
    "cae35448-1285-4f12-b3e0-2f4fdde00002": "005",
    "1c6dcd6f-88c6-4fd4-8191-078435168e85": "006",
    "598c4d0e-6b06-43fb-bff4-717c591213a9": "007",
    "963ad02f-0601-11e8-ae97-52543be04c81": "008",
    "ac233e42-27af-4c7a-a067-ed54da3808c7": "009",
    "9f5d0645-ae1e-4e9f-9b2f-91fa63d5b1fa": "010",
    "32da2113-229c-11e9-a80b-52543be04c81": "011",
    "4ad5bdc7-01e5-47c9-a1f9-751671b4707e": "012",
    "9639448b-0601-11e8-ae97-52543be04c81": "013",
    "942218e4-32f2-4131-8a73-e3432a8cf4d0": "014",
    "f7986bb3-8584-4aae-933b-2d6ccf8369e1": "015",
    "172d8c95-fecd-40b7-af6f-9cdf4e8829e4": "016",
    "c781e30d-aa66-42ff-a83e-07451feaecd1": "017",
    "9617bbd8-0601-11e8-ae97-52543be04c81": "018",
    "691d0dd3-c50a-479e-87b0-d0347f6413fc": "019",
    "ac80d266-8184-48bd-b227-4cff08c72886": "020"
  ]])
}
