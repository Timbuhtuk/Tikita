import Foundation

struct Event: Identifiable, Hashable, Codable {
    let id: String
    let title: String
    let city: String
    let venue: String
    let date: Date
    let price: Int
    let category: String
    let tag: String
    let symbol: String
    let description: String
    let seats: Int
    var posterData: Data? = nil
    var expensesRON: Int? = nil

    static let samples: [Event] = {
        let calendar = Calendar(identifier: .gregorian)
        func date(_ month: Int, _ day: Int, _ hour: Int) -> Date {
            calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour))!
        }
        return [
            Event(id: "ro-101", title: "Velvet Nights", city: "Bucharest", venue: "Control Club", date: date(11, 13, 20), price: 74, category: "Live music", tag: "Live · intimate", symbol: "circle.hexagongrid.fill", description: "An intimate live set, warm lights and choruses that stay with you. Doors open at 7 pm.", seats: 32),
            Event(id: "ro-102", title: "Electric Hours", city: "Bucharest", venue: "Expirat", date: date(11, 14, 22), price: 89, category: "Electronic", tag: "Club · late night", symbol: "waveform", description: "Fresh electronic sounds, warm grooves and a dance floor that keeps moving.", seats: 26),
            Event(id: "ro-103", title: "The Echo Room", city: "Cluj-Napoca", venue: "FORM Space", date: date(11, 21, 20), price: 68, category: "Indie", tag: "Indie · live", symbol: "waveform.path", description: "Three independent acts, one stage and a night with nowhere else to be.", seats: 40),
            Event(id: "ro-104", title: "Bega After Dark", city: "Timișoara", venue: "D’arc", date: date(11, 26, 21), price: 55, category: "Electronic", tag: "Dance · all night", symbol: "circle.dotted", description: "Favorite records, unexpected selections and stories from the riverbank.", seats: 35),
            Event(id: "ro-105", title: "Palace Sessions", city: "Iași", venue: "Underground Pub", date: date(11, 28, 19), price: 62, category: "Live music", tag: "Live · local", symbol: "sparkles", description: "Local acts in a room with warm acoustics and an up-close feel.", seats: 28),
            Event(id: "ro-106", title: "Laugh Track", city: "Bucharest", venue: "The Fool", date: date(11, 20, 19), price: 49, category: "Stand-up", tag: "Stand-up · live", symbol: "quote.bubble.fill", description: "One mic, fresh jokes and the kind of show that keeps you for another round.", seats: 22),
            Event(id: "ro-107", title: "Late Autumn", city: "Brașov", venue: "Kruhnen Musik Halle", date: date(12, 5, 20), price: 78, category: "Indie", tag: "Indie · live", symbol: "moon.stars.fill", description: "Guitars, stories and one last night that still feels a little like autumn.", seats: 37),
            Event(id: "ro-108", title: "Coastline Signals", city: "Constanța", venue: "Doors Club", date: date(12, 12, 21), price: 59, category: "Live music", tag: "Live · club", symbol: "water.waves", description: "Live music, good people and a little sea air in the middle of winter.", seats: 29)
        ]
    }()
}

struct TicketBooking: Identifiable, Codable {
    var id: String
    var eventID: String
    var quantity: Int
    var total: Int
    var bookedAt: Date
    var source: String? = "Online demo"
    var guestName: String? = nil
    var guestEmail: String? = nil
    var guestPhone: String? = nil
}
