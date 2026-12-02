/// Tidies TfL's bus stop names and "towards" text: TfL shortens and title-cases them, and cuts names at 40 characters.
public enum BusStopNameCleaner {

    static let minimumCutNameLength = 38

    static let rareAbbreviations = [
        "Cir": "Circus",
        "Coll": "College",
        "Cres": "Crescent",
        "Crt": "Court",
        "Gdns": "Gardens",
        "Grn": "Green",
        "Gt": "Great",
        "Gte": "Gate",
        "Hth": "Heath",
        "Jct": "Junction",
        "Nth": "North",
        "Sch": "School",
        "Sth": "South",
        "Ter.": "Terrace",
        "Terr": "Terrace",
        "Tn": "Town",
        "Uni": "University"
    ]

    /// Abbreviations as well understood as the words, so they're kept; they're expanded only to match a cut name to NaPTAN's.
    static let commonAbbreviations = [
        "Ave": "Avenue",
        "Ct": "Court",
        "Ctr": "Centre",
        "Hosp": "Hospital",
        "Pk": "Park",
        "Rd": "Road",
        "Sq": "Square",
        "Stn": "Station",
        "Stns": "Stations"
    ]

    static let initialisms: Set<String> = ["A&E", "BRL", "CU", "DLR", "H&C", "UCL", "YMCA", "ZSL"]

    private static let separators: Set<Character> = [" ", "/", ","]

    /// `fullName` is NaPTAN's name for the stop, which restores a name TfL cut short.
    public static func name(_ name: String, fullName: String?) -> String {
        let cleaned = tidiedWords(in: String(collapsingSpaces(in: name).drop { $0 == "." }))
        guard name.count >= minimumCutNameLength, let fullName else { return cleaned }

        let collapsedFullName = collapsingSpaces(in: fullName)
        let isCut = isCut(
            tidiedWords(in: cleaned, expandingCommonAbbreviations: true),
            from: tidiedWords(in: collapsedFullName, expandingCommonAbbreviations: true)
        )
        return isCut ? tidiedWords(in: collapsedFullName) : cleaned
    }

    public static func towards(_ towards: String) -> String? {
        let cleaned = tidiedWords(in: collapsingSpaces(in: towards))
            .replacingOccurrences(of: " Or ", with: " or ")
            .replacingOccurrences(of: " And ", with: " and ")
        return cleaned.isEmpty ? nil : cleaned
    }

    /// "Tottenham High Ro" is cut from "Tottenham High Road", but "Cross Road" isn't from "Cross Road (IG8)".
    private static func isCut(_ name: String, from fullName: String) -> Bool {
        guard fullName.lowercased().hasPrefix(name.lowercased()) else { return false }
        return fullName.dropFirst(name.count).first?.isLetter == true
    }

    private static func tidiedWords(in text: String, expandingCommonAbbreviations: Bool = false) -> String {
        var words = Word.split(text)
        for index in words.indices {
            let word = words[index].text
            let separatorBefore = index > 0 ? words[index - 1].separator : ""
            let nextWord = index + 1 < words.count ? words[index + 1].text : nil
            if let expanded = rareAbbreviations[word] ?? (expandingCommonAbbreviations ? commonAbbreviations[word] : nil) {
                words[index].text = expanded
            } else if expandingCommonAbbreviations && word == "St" && isStreet(separatorAfter: words[index].separator, nextWord: nextWord) {
                words[index].text = "Street"
            } else if word == "the" && separatorBefore.contains("/") {
                words[index].text = "The"
            } else if initialisms.contains(word.uppercased()) {
                words[index].text = word.uppercased()
            }
        }
        return words.map { $0.text + $0.separator }.joined()
    }

    /// "High St" and "Cannon St Stn" are streets; "St Mary's Church" is a saint.
    private static func isStreet(separatorAfter: String, nextWord: String?) -> Bool {
        guard let nextWord, !separatorAfter.contains("/"), !separatorAfter.contains(",") else { return true }
        return nextWord == "Stn" || nextWord == "Station"
    }

    private static func collapsingSpaces(in text: String) -> String {
        text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    private struct Word {
        var text: String
        var separator: String

        static func split(_ text: String) -> [Word] {
            var words: [Word] = []
            for character in text {
                if separators.contains(character) && !words.isEmpty {
                    words[words.count - 1].separator.append(character)
                } else if words.isEmpty || !words[words.count - 1].separator.isEmpty {
                    words.append(Word(text: String(character), separator: ""))
                } else {
                    words[words.count - 1].text.append(character)
                }
            }
            return words
        }
    }
}
