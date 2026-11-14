import Foundation
import Observation

@MainActor @Observable
final class AppStore {
    let cities = ["Bucharest", "All Romanian cities", "Cluj-Napoca", "Timișoara", "Iași", "Brașov", "Constanța"]
    let categories = ["All", "Live music", "Electronic", "Indie", "Stand-up"]
    var city = "Bucharest"
    var category = "All"
    var query = ""
    var favorites: Set<String> = []
    var bookings: [TicketBooking] = []
    var events = Event.samples
    var isRegistered = UserDefaults.standard.bool(forKey: "tikita.demoRegistered") &&
        UserDefaults.standard.string(forKey: "tikita.guestName") != nil &&
        UserDefaults.standard.string(forKey: "tikita.guestEmail") != nil
    var guestName = UserDefaults.standard.string(forKey: "tikita.guestName") ?? ""
    var guestEmail = UserDefaults.standard.string(forKey: "tikita.guestEmail") ?? ""
    var guestPhone = UserDefaults.standard.string(forKey: "tikita.guestPhone") ?? ""
    var spotifyConnected = UserDefaults.standard.bool(forKey: "tikita.spotifyDemoConnected")
    var listeningGenres: [String] = UserDefaults.standard.stringArray(forKey: "tikita.demoListeningGenres") ?? []
    var checkedInIDs: Set<String> = []
    var organizationName = UserDefaults.standard.string(forKey: "tikita.organizationName") ?? ""
    var organizerEmail = UserDefaults.standard.string(forKey: "tikita.organizerEmail") ?? ""

    init() {
        if let data = UserDefaults.standard.data(forKey: "tikita.favorites"),
           let ids = try? JSONDecoder().decode([String].self, from: data) { favorites = Set(ids) }
        if let data = UserDefaults.standard.data(forKey: "tikita.bookings"),
           let saved = try? JSONDecoder().decode([TicketBooking].self, from: data) { bookings = saved }
        if let data = UserDefaults.standard.data(forKey: "tikita.organizerEvents"),
           let saved = try? JSONDecoder().decode([Event].self, from: data) { events.append(contentsOf: saved) }
        if let data = UserDefaults.standard.data(forKey: "tikita.checkedIn"),
           let saved = try? JSONDecoder().decode([String].self, from: data) { checkedInIDs = Set(saved) }
    }

    var visibleEvents: [Event] {
        events.filter { event in
            (city == "All Romanian cities" || event.city == city) &&
            (category == "All" || event.category == category) &&
            (query.isEmpty || "\(event.title) \(event.city) \(event.venue) \(event.category)".localizedCaseInsensitiveContains(query))
        }
    }

    var savedEvents: [Event] { events.filter { favorites.contains($0.id) } }
    var recommendedEvents: [Event] { events.filter { spotifyConnected && listeningGenres.contains($0.category) } }
    var organizerEvents: [Event] { events.filter { $0.id.hasPrefix("organizer-") } }
    var organizerBookings: [TicketBooking] { bookings.filter { booking in organizerEvents.contains { $0.id == booking.eventID } } }

    func toggleFavorite(_ event: Event) {
        if favorites.contains(event.id) { favorites.remove(event.id) } else { favorites.insert(event.id) }
        persist(favorites.sorted(), key: "tikita.favorites")
    }

    @discardableResult func reserve(_ event: Event, quantity: Int) -> TicketBooking {
        createBooking(event, quantity: quantity, source: "Online demo")
    }

    func registerDemoAccount(name: String, email: String, phone: String) {
        isRegistered = true
        guestName = name
        guestEmail = email
        guestPhone = phone
        UserDefaults.standard.set(true, forKey: "tikita.demoRegistered")
        UserDefaults.standard.set(name, forKey: "tikita.guestName")
        UserDefaults.standard.set(email, forKey: "tikita.guestEmail")
        UserDefaults.standard.set(phone, forKey: "tikita.guestPhone")
    }

    func saveOrganizerProfile(name: String, email: String) {
        organizationName = name
        organizerEmail = email
        UserDefaults.standard.set(name, forKey: "tikita.organizationName")
        UserDefaults.standard.set(email, forKey: "tikita.organizerEmail")
    }

    func connectSpotifyDemo() {
        spotifyConnected = true
        listeningGenres = ["Electronic", "Indie"]
        UserDefaults.standard.set(true, forKey: "tikita.spotifyDemoConnected")
        UserDefaults.standard.set(listeningGenres, forKey: "tikita.demoListeningGenres")
    }

    func disconnectSpotifyDemo() {
        spotifyConnected = false
        listeningGenres = []
        UserDefaults.standard.removeObject(forKey: "tikita.spotifyDemoConnected")
        UserDefaults.standard.removeObject(forKey: "tikita.demoListeningGenres")
    }

    func createEvent(_ event: Event) {
        events.insert(event, at: 0)
        city = event.city
        category = "All"
        query = ""
        persist(Array(events.filter { !$0.id.hasPrefix("ro-") }), key: "tikita.organizerEvents")
    }

    @discardableResult func sellAtDoor(_ event: Event, quantity: Int, payment: String) -> TicketBooking {
        createBooking(event, quantity: quantity, source: payment, walkUp: true)
    }

    func checkIn(_ code: String) -> String {
        guard let booking = bookings.first(where: { $0.id == code }) else { return "Ticket not found. Check the code and try again." }
        guard !checkedInIDs.contains(booking.id) else { return "Already checked in. This ticket has been used." }
        checkedInIDs.insert(booking.id)
        persist(checkedInIDs.sorted(), key: "tikita.checkedIn")
        return "Ticket accepted · \(booking.quantity) \(booking.quantity == 1 ? "guest" : "guests")"
    }

    func event(for booking: TicketBooking) -> Event? { events.first { $0.id == booking.eventID } }

    func bookings(for event: Event) -> [TicketBooking] { bookings.filter { $0.eventID == event.id } }
    func ticketCount(for event: Event) -> Int { bookings(for: event).reduce(0) { $0 + $1.quantity } }
    func attendance(for event: Event) -> Int { bookings(for: event).filter { checkedInIDs.contains($0.id) }.reduce(0) { $0 + $1.quantity } }
    func grossSales(for event: Event) -> Int { bookings(for: event).reduce(0) { $0 + $1.total } }
    func estimatedNet(for event: Event) -> Int { grossSales(for: event) - grossSales(for: event) / 20 - (event.expensesRON ?? 0) }
    func isCheckedIn(_ booking: TicketBooking) -> Bool { checkedInIDs.contains(booking.id) }

    private func createBooking(_ event: Event, quantity: Int, source: String) -> TicketBooking {
        createBooking(event, quantity: quantity, source: source, walkUp: false)
    }

    @discardableResult private func createBooking(_ event: Event, quantity: Int, source: String, walkUp: Bool) -> TicketBooking {
        let booking = TicketBooking(id: UUID().uuidString.uppercased(), eventID: event.id, quantity: quantity, total: event.price * quantity, bookedAt: .now, source: source, guestName: walkUp ? "Walk-up guest" : guestName, guestEmail: walkUp ? "" : guestEmail, guestPhone: walkUp ? "" : guestPhone)
        bookings.append(booking)
        persist(bookings, key: "tikita.bookings")
        return booking
    }

    private func persist<T: Encodable>(_ value: T, key: String) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }
}
