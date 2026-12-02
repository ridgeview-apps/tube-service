import Testing

@testable import SeedDataCore

struct BusStopNameCleanerTests {

    @Test(arguments: [
        ("King's Cross Station   / York Way", "King's Cross Station / York Way"),
        (".Heathrow Central", "Heathrow Central"),
        (" Abbey Road ", "Abbey Road")
    ])
    func collapsesSpacesAndDropsLeadingDots(name: String, expected: String) {
        #expect(BusStopNameCleaner.name(name, fullName: nil) == expected)
    }

    @Test(arguments: [
        ("Mornington Cres Stn / Camden Tn Library", "Mornington Crescent Stn / Camden Town Library"),
        ("Harbinger School / Masthouse Ter. Pier", "Harbinger School / Masthouse Terrace Pier"),
        ("Portland Road / Norwood Jct Station", "Portland Road / Norwood Junction Station"),
        ("Royal Docks Rd/ Gallions Reach Retail Pk", "Royal Docks Rd/ Gallions Reach Retail Pk"),
        ("Tottenham Ct Rd Stn / Gt Russell St", "Tottenham Ct Rd Stn / Great Russell St"),
        ("Crystal Palace Pk Rd / Charleville Cir", "Crystal Palace Pk Rd / Charleville Circus"),
        ("Stand Tnx", "Stand Tnx")
    ])
    func expandsOnlyRareAbbreviations(name: String, expected: String) {
        #expect(BusStopNameCleaner.name(name, fullName: nil) == expected)
    }

    @Test(arguments: [
        ("Halstead / the Cock", "Halstead / The Cock"),
        ("Windmill on the Common", "Windmill on the Common"),
        ("Albert Terrace / Zsl London Zoo", "Albert Terrace / ZSL London Zoo"),
        ("Northwick Park Hospital / A&e Department", "Northwick Park Hospital / A&E Department"),
        ("Hammersmith Stn / H&c and Circle Lines", "Hammersmith Stn / H&C and Circle Lines")
    ])
    func fixesTfLsCapitalisation(name: String, expected: String) {
        #expect(BusStopNameCleaner.name(name, fullName: nil) == expected)
    }

    @Test(arguments: [
        ("Bruce Grove Station / Tottenham High Ro", "Bruce Grove Station / Tottenham High Road"),
        ("Oxford Circus Station / Great Titchfiel", "Oxford Circus Station / Great Titchfield Street")
    ])
    func restoresNamesCutShortFromTheFullName(name: String, fullName: String) {
        #expect(BusStopNameCleaner.name(name, fullName: fullName) == fullName)
    }

    @Test(arguments: [
        ("Wanstead High St / Wanstead Station Appr", "Wanstead High Street / Wanstead Station Approach"),
        ("Cannon St Stn / Bank Station / Walbrook Wh", "Cannon Street Station / Bank Station / Walbrook Wharf")
    ])
    func matchesStAsStreetAtTheEndOfAPartOrBeforeAStation(name: String, fullName: String) {
        #expect(BusStopNameCleaner.name(name, fullName: fullName) == fullName)
    }

    @Test
    func keepsCommonAbbreviationsInANameThatWasNotCut() {
        #expect(
            BusStopNameCleaner.name("Canada Square South / Canary Wharf Stn", fullName: "Canada Square South / Canary Wharf Station") == "Canada Square South / Canary Wharf Stn"
        )
    }

    @Test
    func restoresTheFullNameWithTheSameTidying() {
        let name = BusStopNameCleaner.name(
            "Thamesmead Town Centre / the Watersmee",
            fullName: "Thamesmead Town Centre  / the Watersmeet Place"
        )

        #expect(name == "Thamesmead Town Centre / The Watersmeet Place")
    }

    @Test
    func keepsTfLsNameWhenTheFullNameOnlyAddsWords() {
        let name = BusStopNameCleaner.name("Welling High Street / Upper Wickham Lane", fullName: "Welling High Street / Upper Wickham Lane (DA16)")

        #expect(name == "Welling High Street / Upper Wickham Lane")
    }

    @Test
    func keepsShortNamesEvenWhenTheFullNameContinuesThem() {
        #expect(BusStopNameCleaner.name("Bank", fullName: "Bankside") == "Bank")
    }

    @Test
    func keepsTfLsNameWhenTheFullNameDiffers() {
        let name = BusStopNameCleaner.name(
            "Royal Hospital Chelsea / Lower Sloane St",
            fullName: "Chelsea Royal Hospital / Lower Sloane Street"
        )

        #expect(name == "Royal Hospital Chelsea / Lower Sloane St")
    }

    static let towardsCases: [(String, String?)] = [
        ("Richmond Or  Barnes", "Richmond or Barnes"),
        ("Baker Street And Euston", "Baker Street and Euston"),
        ("Tottenham Crt Rd, Aldwych Or King's Cross", "Tottenham Court Rd, Aldwych or King's Cross"),
        ("Beckton Bus Stn Or Newham Uni Hospital", "Beckton Bus Stn or Newham University Hospital"),
        ("Kentish Town Or Zsl London Zoo", "Kentish Town or ZSL London Zoo"),
        ("Oxford Circus", "Oxford Circus"),
        ("  ", nil)
    ]

    @Test(arguments: towardsCases)
    func cleansTowards(towards: String, expected: String?) {
        #expect(BusStopNameCleaner.towards(towards) == expected)
    }
}
