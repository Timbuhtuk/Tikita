import AVFoundation
import Charts
import CoreImage.CIFilterBuiltins
import MapKit
import PhotosUI
import SwiftUI
import UIKit

struct PhoneCountry: Identifiable {
    var name: String
    var dialCode: String
    var id: String { dialCode + name }

    static let options = [
        PhoneCountry(name: "Romania", dialCode: "+40"), PhoneCountry(name: "United States / Canada", dialCode: "+1"),
        PhoneCountry(name: "United Kingdom", dialCode: "+44"), PhoneCountry(name: "Moldova", dialCode: "+373"),
        PhoneCountry(name: "Germany", dialCode: "+49"), PhoneCountry(name: "France", dialCode: "+33"),
        PhoneCountry(name: "Italy", dialCode: "+39"), PhoneCountry(name: "Spain", dialCode: "+34"),
        PhoneCountry(name: "Netherlands", dialCode: "+31"), PhoneCountry(name: "Austria", dialCode: "+43"),
        PhoneCountry(name: "Belgium", dialCode: "+32"), PhoneCountry(name: "Bulgaria", dialCode: "+359"),
        PhoneCountry(name: "Croatia", dialCode: "+385"), PhoneCountry(name: "Czechia", dialCode: "+420"),
        PhoneCountry(name: "Greece", dialCode: "+30"), PhoneCountry(name: "Hungary", dialCode: "+36"),
        PhoneCountry(name: "Ireland", dialCode: "+353"), PhoneCountry(name: "Poland", dialCode: "+48"),
        PhoneCountry(name: "Portugal", dialCode: "+351"), PhoneCountry(name: "Serbia", dialCode: "+381"),
        PhoneCountry(name: "Sweden", dialCode: "+46"), PhoneCountry(name: "Switzerland", dialCode: "+41"),
        PhoneCountry(name: "Türkiye", dialCode: "+90"), PhoneCountry(name: "Ukraine", dialCode: "+380")
    ]
}

struct RoleSelectionView: View {
    var onSelect: (TikitaMode) -> Void

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 26) {
                Spacer()
                HStack(spacing: 8) {
                    Image(systemName: "ticket.fill").font(.title2)
                    Text("TIKITA").font(.system(size: 23, weight: .black, design: .rounded)).tracking(1.5)
                }
                VStack(alignment: .leading, spacing: 7) {
                    Text("What brings you in?").font(.system(size: 36, weight: .bold, design: .rounded)).tracking(-1)
                    Text("Choose how you’d like to use Tikita.").font(.subheadline).foregroundStyle(.secondary)
                }
                roleCard(title: "I’m here for a night out", subtitle: "Find events, save plans and keep your tickets together.", icon: "sparkle.magnifyingglass", mode: .guest)
                roleCard(title: "I organize events", subtitle: "Publish parties, manage your guest list and check in tickets.", icon: "megaphone", mode: .organizer)
                Text("Romania · English · Prices in RON").font(.caption).foregroundStyle(.tertiary).frame(maxWidth: .infinity)
                Spacer()
                Spacer(minLength: 10)
            }.padding(24).frame(maxWidth: 560)
        }
        .preferredColorScheme(.dark)
    }

    private func roleCard(title: String, subtitle: String, icon: String, mode: TikitaMode) -> some View {
        Button { onSelect(mode) } label: {
            HStack(spacing: 16) {
                Image(systemName: icon).font(.title2).frame(width: 48, height: 48).background(Color(white: 0.18), in: Circle())
                VStack(alignment: .leading, spacing: 5) {
                    Text(title).font(.headline)
                    Text(subtitle).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                Image(systemName: "arrow.right").font(.subheadline.weight(.bold))
            }.foregroundStyle(.white).padding(17).background(Color(white: 0.1), in: RoundedRectangle(cornerRadius: 15))
                .overlay(RoundedRectangle(cornerRadius: 15).stroke(Color.white.opacity(0.12), lineWidth: 1))
        }.buttonStyle(.plain)
    }
}

struct PhoneRegistrationView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var country = PhoneCountry.options[0]
    @State private var phone = ""
    @State private var name = ""
    @State private var email = ""
    @State private var code = ""
    @State private var sentCode = false
    @State private var error: String?
    var event: Event? = nil
    var quantity: Int = 1

    var body: some View {
        NavigationStack {
            ScrollView {
              VStack(alignment: .leading, spacing: 16) {
                if let event {
                    HStack {
                        VStack(alignment: .leading, spacing: 5) {
                            Text("TIKITA ENTRY").font(.caption2.weight(.heavy)).tracking(1.3).foregroundStyle(.secondary)
                            Text(event.title).font(.headline)
                            Text("\(quantity) ticket(s) · \(event.price * quantity) RON · \(event.venue)").font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "ticket.fill").font(.title2)
                    }
                    .padding(17).background(Color(white: 0.13), in: RoundedRectangle(cornerRadius: 14))
                    .overlay(alignment: .leading) { Circle().fill(Color.black).frame(width: 18, height: 18).offset(x: -9) }
                    .overlay(alignment: .trailing) { Circle().fill(Color.black).frame(width: 18, height: 18).offset(x: 9) }
                }
                Text(sentCode ? "Enter your code" : "A night out starts here")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                Text(sentCode ? "We’d normally text a sign-in code to \(country.dialCode) \(phone)." : "Add your details to continue to tickets.")
                    .foregroundStyle(.secondary)
                if !sentCode {
                    TextField("Full name", text: $name).textContentType(.name).textFieldStyle(.roundedBorder)
                    TextField("Email address", text: $email).keyboardType(.emailAddress).textInputAutocapitalization(.never).autocorrectionDisabled().textContentType(.emailAddress).textFieldStyle(.roundedBorder)
                }
                if sentCode {
                    Text("Demo code: 123456 · No SMS is sent")
                        .font(.footnote.weight(.semibold)).padding(12).frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(white: 0.13), in: RoundedRectangle(cornerRadius: 10))
                    TextField("6-digit code", text: $code).keyboardType(.numberPad).textContentType(.oneTimeCode)
                        .textFieldStyle(.roundedBorder)
                    Button("Verify and continue") {
                        guard code == "123456" else { error = "That code doesn’t match. Use the demo code shown above."; return }
                        store.registerDemoAccount(name: name.trimmingCharacters(in: .whitespaces), email: email.trimmingCharacters(in: .whitespaces), phone: "\(country.dialCode) \(phone)")
                        dismiss()
                    }.buttonStyle(PrimaryButtonStyle())
                } else {
                    HStack(spacing: 10) {
                        Menu {
                            ForEach(PhoneCountry.options) { option in
                                Button("\(option.name)  \(option.dialCode)") { country = option }
                            }
                        } label: {
                            HStack(spacing: 4) { Text(country.dialCode); Image(systemName: "chevron.down").font(.caption2) }
                                .padding(12).background(Color(white: 0.13), in: RoundedRectangle(cornerRadius: 8))
                        }
                        TextField("Phone number", text: $phone).keyboardType(.phonePad).textContentType(.telephoneNumber)
                            .padding(12).background(Color(white: 0.13), in: RoundedRectangle(cornerRadius: 8))
                    }
                    Button("Send demo code") {
                        let digits = phone.filter(\.isNumber)
                        guard name.trimmingCharacters(in: .whitespaces).count >= 2 else { error = "Enter your name to continue."; return }
                        guard email.contains("@"), email.split(separator: "@").last?.contains(".") == true else { error = "Enter a valid email address to continue."; return }
                        guard digits.count >= 6 else { error = "Enter a valid phone number to continue."; return }
                        sentCode = true
                        error = nil
                    }.buttonStyle(PrimaryButtonStyle())
                }
                if let error { Text(error).font(.footnote).foregroundStyle(.red) }
                Text("Demo sign-in · Details stay on this iPhone; no SMS is sent.")
                    .font(.caption).foregroundStyle(.tertiary).frame(maxWidth: .infinity)
              }.padding(22)
            }
            .background(Color.black)
            .navigationTitle("Phone sign-in")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Close") { dismiss() } } }
        }.preferredColorScheme(.dark).presentationDetents([.medium, .large]).presentationDragIndicator(.visible)
    }
}

struct SpotifyDemoView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                Label("LISTENING PROFILE", systemImage: "waveform")
                    .font(.caption.weight(.heavy)).tracking(1.5).foregroundStyle(.secondary)
                Text(store.spotifyConnected ? "Your next night, on repeat." : "Find nights that sound like you.")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                Text("Connect Spotify to get event suggestions based on your playlists and listening. This presentation build uses a local sample profile; no Spotify account is contacted.")
                    .font(.subheadline).foregroundStyle(.secondary)
                VStack(alignment: .leading, spacing: 13) {
                    Label("Indie Discovery", systemImage: "music.note.list")
                    Label("Electronic After Hours", systemImage: "music.note.list")
                    Label("On Repeat", systemImage: "music.note.list")
                    Text("Demo listening profile · Indie + Electronic")
                        .font(.caption).foregroundStyle(.tertiary).padding(.top, 4)
                }.padding(17).frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(white: 0.12), in: RoundedRectangle(cornerRadius: 14))
                Button(store.spotifyConnected ? "Disconnect demo profile" : "Connect demo Spotify profile") {
                    if store.spotifyConnected { store.disconnectSpotifyDemo() } else { store.connectSpotifyDemo() }
                    dismiss()
                }.buttonStyle(PrimaryButtonStyle())
                Text("Real Spotify OAuth and playlist access are not configured in this demo.")
                    .font(.caption).foregroundStyle(.tertiary)
                Spacer()
            }
            .padding(20).background(Color.black)
            .navigationTitle("For your sound").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() } } }
        }.preferredColorScheme(.dark)
    }
}

struct VenueMapView: View {
    let event: Event
    @State private var position: MapCameraPosition
    @State private var venueName: String
    @State private var lookupComplete = false
    @State private var lookupFound = false

    init(event: Event) {
        self.event = event
        let city = Self.cityCenter[event.city] ?? Self.cityCenter["Bucharest"]!
        _position = State(initialValue: .region(MKCoordinateRegion(center: city, span: MKCoordinateSpan(latitudeDelta: 0.035, longitudeDelta: 0.035))))
        _venueName = State(initialValue: event.venue)
        _currentCoordinate = State(initialValue: city)
    }

    private static let cityCenter: [String: CLLocationCoordinate2D] = [
        "Bucharest": .init(latitude: 44.4268, longitude: 26.1025), "Cluj-Napoca": .init(latitude: 46.7712, longitude: 23.6236),
        "Timișoara": .init(latitude: 45.7489, longitude: 21.2087), "Iași": .init(latitude: 47.1585, longitude: 27.6014),
        "Brașov": .init(latitude: 45.6427, longitude: 25.5887), "Constanța": .init(latitude: 44.1598, longitude: 28.6348)
    ]

    var body: some View {
        VStack(spacing: 0) {
            Map(position: $position) {
                Marker(venueName, coordinate: currentCoordinate)
            }
            .mapControls { MapCompass(); MapScaleView() }
            VStack(alignment: .leading, spacing: 6) {
                Text(event.venue).font(.headline)
                Text("\(event.city) · Romania").font(.subheadline).foregroundStyle(.secondary)
                Text(!lookupComplete ? "Looking up venue location…" : lookupFound ? "Venue location found." : "Showing the city map; venue lookup was unavailable.")
                    .font(.caption).foregroundStyle(.tertiary)
            }.frame(maxWidth: .infinity, alignment: .leading).padding(18)
        }
        .task { await findVenue() }
        .navigationTitle("Venue map").navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { openInAppleMaps() } label: { Label("Directions", systemImage: "arrow.triangle.turn.up.right.diamond") }
                    .accessibilityLabel("Open directions in Apple Maps")
            }
        }
    }

    @State private var currentCoordinate: CLLocationCoordinate2D

    private func findVenue() async {
        let center = Self.cityCenter[event.city] ?? Self.cityCenter["Bucharest"]!
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = "\(event.venue), \(event.city), Romania"
        request.region = MKCoordinateRegion(center: center, span: MKCoordinateSpan(latitudeDelta: 0.12, longitudeDelta: 0.12))
        if let item = try? await MKLocalSearch(request: request).start().mapItems.first {
            lookupFound = true
            currentCoordinate = item.placemark.coordinate
            venueName = item.name ?? event.venue
            position = .region(MKCoordinateRegion(center: currentCoordinate, span: MKCoordinateSpan(latitudeDelta: 0.012, longitudeDelta: 0.012)))
        } else {
            currentCoordinate = center
        }
        lookupComplete = true
    }

    private func openInAppleMaps() {
        let item = MKMapItem(placemark: MKPlacemark(coordinate: currentCoordinate))
        item.name = venueName
        item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeWalking])
    }
}

private enum OrganizerTab: Hashable { case overview, events, insights, operations }

struct OrganizerView: View {
    @Environment(AppStore.self) private var store
    @State private var tab: OrganizerTab = .overview
    @State private var showProfile = false
    var onSwitchMode: () -> Void

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack { OrganizerOverviewView(onSwitchMode: onSwitchMode, onProfile: { showProfile = true }) }
                .tabItem { Label("Overview", systemImage: "square.grid.2x2.fill") }.tag(OrganizerTab.overview)
            NavigationStack { OrganizerEventsView() }
                .tabItem { Label("Events", systemImage: "calendar") }.tag(OrganizerTab.events)
            NavigationStack { OrganizerInsightsView() }
                .tabItem { Label("Insights", systemImage: "chart.bar.fill") }.tag(OrganizerTab.insights)
            NavigationStack { OrganizerOperationsView() }
                .tabItem { Label("At the door", systemImage: "qrcode.viewfinder") }.tag(OrganizerTab.operations)
        }
        .tint(.white)
        .sheet(isPresented: $showProfile) {
            NavigationStack { OrganizerProfileView() }
                .presentationDetents([.large]).interactiveDismissDisabled(store.organizerEmail.isEmpty)
        }
        .onAppear { if store.organizerEmail.isEmpty { showProfile = true } }
    }
}

private struct OrganizerOverviewView: View {
    @Environment(AppStore.self) private var store
    var onSwitchMode: () -> Void
    var onProfile: () -> Void
    private var nextEvent: Event? { store.organizerEvents.sorted { $0.date < $1.date }.first }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 7) {
                    Text("Good evening").font(.subheadline).foregroundStyle(.secondary)
                    Text(store.organizationName.isEmpty ? "Your promoter workspace" : store.organizationName)
                        .font(.largeTitle.bold()).tracking(-0.7)
                    Text("Your events, sales and door tools.").font(.subheadline).foregroundStyle(.secondary)
                }.padding(.vertical, 8)
            }
            Section("At a glance") {
                HStack(spacing: 8) {
                    OrganizerMetric(title: "Tickets", value: "\(store.organizerBookings.reduce(0) { $0 + $1.quantity })")
                    OrganizerMetric(title: "Attended", value: "\(store.organizerBookings.filter { store.isCheckedIn($0) }.reduce(0) { $0 + $1.quantity })")
                    OrganizerMetric(title: "Gross", value: "\(store.organizerBookings.reduce(0) { $0 + $1.total }) RON")
                }
            }
            Section("Next up") {
                if let event = nextEvent {
                    NavigationLink { OrganizerEventDashboard(event: event) } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(event.title).font(.headline)
                            Text("\(event.date.formatted(date: .complete, time: .shortened)) · \(event.venue), \(event.city)")
                                .font(.caption).foregroundStyle(.secondary)
                            Text("\(store.ticketCount(for: event)) / \(event.seats) tickets sold")
                                .font(.caption.weight(.semibold))
                        }.padding(.vertical, 4)
                    }
                } else {
                    ContentUnavailableView("No events yet", systemImage: "calendar.badge.plus", description: Text("Create your first event post to start selling tickets."))
                    NavigationLink { CreateEventView() } label: { Label("Create an event", systemImage: "plus") }
                }
            }
            Section("Quick actions") {
                NavigationLink { CreateEventView() } label: { Label("Create event", systemImage: "plus.square.fill") }
                NavigationLink { TicketScannerView() } label: { Label("Scan tickets", systemImage: "qrcode.viewfinder") }
                NavigationLink { DoorSalesView() } label: { Label("Record a door sale", systemImage: "wave.3.right") }
            }
            Section {
                Text("Demo workspace · Sales and check-ins are stored on this device.")
                    .font(.caption).foregroundStyle(.tertiary)
            }
        }
        .scrollContentBackground(.hidden).background(Color.black)
        .navigationTitle("TIKITA · PROMOTER").navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) { Button("Switch role", systemImage: "person.2", action: onSwitchMode) }
            ToolbarItem(placement: .topBarTrailing) { Button(action: onProfile) { Image(systemName: "person.crop.circle") }.accessibilityLabel("Organizer profile") }
        }
    }
}

private struct OrganizerEventsView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        List {
            if store.organizerEvents.isEmpty {
                ContentUnavailableView("No events yet", systemImage: "calendar", description: Text("Create and publish your first event post."))
            } else {
                ForEach(store.organizerEvents) { event in
                    NavigationLink { OrganizerEventDashboard(event: event) } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(event.title).font(.headline)
                            Text("\(event.city) · \(event.venue) · \(event.date.formatted(date: .abbreviated, time: .shortened))")
                                .font(.caption).foregroundStyle(.secondary)
                            ProgressView(value: min(Double(store.ticketCount(for: event)) / Double(max(event.seats, 1)), 1))
                            Text("\(store.ticketCount(for: event)) / \(event.seats) tickets · \(store.grossSales(for: event)) RON")
                                .font(.caption2).foregroundStyle(.tertiary)
                        }.padding(.vertical, 5)
                    }
                }
            }
        }
        .scrollContentBackground(.hidden).background(Color.black)
        .navigationTitle("Your events").navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { NavigationLink { CreateEventView() } label: { Image(systemName: "plus") }.accessibilityLabel("Create event") } }
    }
}

private struct OrganizerInsightsView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        List {
            Section("All events") {
                HStack(spacing: 8) {
                    OrganizerMetric(title: "Tickets", value: "\(store.organizerBookings.reduce(0) { $0 + $1.quantity })")
                    OrganizerMetric(title: "Checked in", value: "\(store.organizerBookings.filter { store.isCheckedIn($0) }.reduce(0) { $0 + $1.quantity })")
                    OrganizerMetric(title: "Gross sales", value: "\(store.organizerBookings.reduce(0) { $0 + $1.total }) RON")
                }
                if !store.organizerEvents.isEmpty {
                    Chart(store.organizerEvents) { event in
                        BarMark(x: .value("Gross sales", store.grossSales(for: event)), y: .value("Event", event.title))
                            .foregroundStyle(.white)
                    }
                    .chartXAxisLabel("Gross sales · RON")
                    .frame(height: CGFloat(max(store.organizerEvents.count, 2) * 38))
                } else {
                    ContentUnavailableView("Insights will appear here", systemImage: "chart.bar", description: Text("Create an event and record demo sales to see performance."))
                }
                Text("Estimated net subtracts a demo 5% platform fee and the event costs you enter.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section("Event performance") {
                ForEach(store.organizerEvents) { event in
                    NavigationLink { OrganizerEventDashboard(event: event) } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(event.title).font(.headline)
                            Text("\(store.grossSales(for: event)) RON gross · \(store.attendance(for: event)) attended")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .scrollContentBackground(.hidden).background(Color.black)
        .navigationTitle("Insights").navigationBarTitleDisplayMode(.inline)
    }
}

private struct OrganizerOperationsView: View {
    var body: some View {
        List {
            Section {
                Text("Manage entry and walk-up sales from one place.")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            Section("Event night") {
                NavigationLink { TicketScannerView() } label: {
                    Label { VStack(alignment: .leading, spacing: 4) { Text("Scan tickets"); Text("Check guests in and catch duplicate scans.").font(.caption).foregroundStyle(.secondary) } } icon: { Image(systemName: "qrcode.viewfinder") }
                }
                NavigationLink { DoorSalesView() } label: {
                    Label { VStack(alignment: .leading, spacing: 4) { Text("Door sales"); Text("Record cash or run the Tap to Pay demo.").font(.caption).foregroundStyle(.secondary) } } icon: { Image(systemName: "wave.3.right") }
                }
            }
            Section {
                Text("Tap to Pay is simulated. No card is read and no payment is processed.")
                    .font(.caption).foregroundStyle(.tertiary)
            }
        }
        .scrollContentBackground(.hidden).background(Color.black)
        .navigationTitle("At the door").navigationBarTitleDisplayMode(.inline)
    }
}

struct OrganizerEventDashboard: View {
    @Environment(AppStore.self) private var store
    let event: Event

    private var ticketCount: Int { store.ticketCount(for: event) }
    private var checkedIn: Int { store.attendance(for: event) }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text(event.title).font(.title2.bold())
                    Text("\(event.date.formatted(date: .complete, time: .shortened)) · \(event.venue), \(event.city)")
                        .font(.subheadline).foregroundStyle(.secondary)
                    ProgressView(value: min(Double(ticketCount) / Double(max(event.seats, 1)), 1))
                    Text("\(ticketCount) / \(event.seats) tickets sold · \(checkedIn) guests checked in")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            Section("Performance") {
                LabeledContent("Tickets sold", value: "\(ticketCount)")
                LabeledContent("Attendance", value: "\(checkedIn) checked in")
                LabeledContent("Gross ticket sales", value: "\(store.grossSales(for: event)) RON")
                LabeledContent("Estimated platform fee · 5%", value: "\(store.grossSales(for: event) / 20) RON")
                LabeledContent("Event costs", value: "\(event.expensesRON ?? 0) RON")
                LabeledContent("Estimated net", value: "\(store.estimatedNet(for: event)) RON")
                Text("Demo estimate before taxes and any costs not entered above.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section("Guests") {
                NavigationLink { GuestListView(event: event) } label: {
                    Label("Open guest list · \(store.bookings(for: event).count) orders", systemImage: "person.3")
                }
            }
        }
        .scrollContentBackground(.hidden).background(Color.black)
        .navigationTitle("Event performance").navigationBarTitleDisplayMode(.inline)
    }
}

struct GuestListView: View {
    @Environment(AppStore.self) private var store
    let event: Event
    @State private var exportURL: URL?
    @State private var exportError: String?

    var body: some View {
        List {
            Section {
                LabeledContent("Tickets", value: "\(store.ticketCount(for: event))")
                LabeledContent("Checked in", value: "\(store.attendance(for: event))")
                if let exportURL { ShareLink(item: exportURL, preview: SharePreview("\(event.title) guest list.csv")) { Label("Share or save guest CSV", systemImage: "square.and.arrow.up") } }
                else { Button("Prepare guest list CSV", systemImage: "arrow.down.to.line") { prepareCSV() } }
                if let exportError { Text(exportError).font(.caption).foregroundStyle(.red) }
            } header: { Text("Guest list") }
            Section("Orders · \(store.bookings(for: event).count)") {
                if store.bookings(for: event).isEmpty {
                    Text("Guest orders will appear here as demo tickets are issued.").foregroundStyle(.secondary)
                } else {
                    ForEach(store.bookings(for: event)) { booking in
                        VStack(alignment: .leading, spacing: 5) {
                            HStack {
                                Text(booking.guestName ?? "Walk-up guest").font(.headline)
                                Spacer()
                                Text(store.isCheckedIn(booking) ? "CHECKED IN" : "NOT CHECKED IN")
                                    .font(.caption2.weight(.heavy)).tracking(0.5).foregroundStyle(store.isCheckedIn(booking) ? .green : .secondary)
                            }
                            Text(booking.guestEmail ?? "")
                            Text(booking.guestPhone ?? "")
                            Text("\(booking.quantity) ticket(s) · \(booking.total) RON · \(booking.source ?? "Online demo")")
                                .font(.caption).foregroundStyle(.secondary)
                        }.font(.subheadline)
                    }
                }
            }
        }
        .scrollContentBackground(.hidden).background(Color.black)
        .navigationTitle("Guests").navigationBarTitleDisplayMode(.inline)
    }

    private func prepareCSV() {
        let escape: (String) -> String = { value in
            let safe = value.first.map { "=+-@\t\r\n".contains($0) ? "'\(value)" : value } ?? value
            return "\"\(safe.replacingOccurrences(of: "\"", with: "\"\""))\""
        }
        var rows = [["Guest", "Email", "Phone", "Tickets", "Amount RON", "Sale type", "Check-in"]]
        rows += store.bookings(for: event).map { booking in
            [booking.guestName ?? "Walk-up guest", booking.guestEmail ?? "", booking.guestPhone ?? "", "\(booking.quantity)", "\(booking.total)", booking.source ?? "Online demo", store.isCheckedIn(booking) ? "Checked in" : "Not checked in"]
        }
        let csv = rows.map { $0.map(escape).joined(separator: ",") }.joined(separator: "\r\n")
        let url = FileManager.default.temporaryDirectory.appending(path: "tikita-\(UUID().uuidString)-guests.csv")
        do {
            try Data(csv.utf8).write(to: url, options: .atomic)
            exportURL = url
            exportError = nil
        } catch {
            exportError = "Could not create the CSV. Please try again."
        }
    }
}

private struct OrganizerMetric: View {
    var title: String
    var value: String
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.headline).minimumScaleFactor(0.75).lineLimit(1)
        }.frame(maxWidth: .infinity, alignment: .leading).padding(10).background(Color(white: 0.14), in: RoundedRectangle(cornerRadius: 9))
    }
}

struct OrganizerProfileView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var email = ""
    @State private var error: String?

    var body: some View {
        Form {
            Section("Organizer account") {
                TextField("Organization name", text: $name).textContentType(.organizationName)
                TextField("Registered email", text: $email).keyboardType(.emailAddress).textInputAutocapitalization(.never).autocorrectionDisabled().textContentType(.emailAddress)
                LabeledContent("Plan", value: "Starter · Demo")
                Text("This demo profile is stored on this iPhone. Organizer sign-up and subscriptions are not connected.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section {
                Button("Save organizer profile") { save() }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || !email.contains("@"))
            }
            if let error { Text(error).foregroundStyle(.red) }
        }
        .navigationTitle("Organizer profile").navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() }.disabled(store.organizerEmail.isEmpty) } }
        .onAppear { name = store.organizationName; email = store.organizerEmail }
    }

    private func save() {
        let cleanedName = name.trimmingCharacters(in: .whitespaces)
        let cleanedEmail = email.trimmingCharacters(in: .whitespaces)
        guard !cleanedName.isEmpty, cleanedEmail.contains("@"), cleanedEmail.split(separator: "@").last?.contains(".") == true else {
            error = "Enter an organization name and valid email address."; return
        }
        store.saveOrganizerProfile(name: cleanedName, email: cleanedEmail)
        dismiss()
    }
}

struct CreateEventView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var venue = ""
    @State private var city = "Bucharest"
    @State private var category = "Live music"
    @State private var date = Calendar.current.date(byAdding: .day, value: 14, to: .now) ?? .now
    @State private var price = 75
    @State private var capacity = 80
    @State private var expenses = 0
    @State private var description = ""
    @State private var showError = false
    @State private var posterItem: PhotosPickerItem?
    @State private var posterData: Data?
    @State private var posterError: String?

    var body: some View {
        Form {
            Section("Poster") {
                if let posterData, let image = UIImage(data: posterData) {
                    Image(uiImage: image).resizable().scaledToFill().frame(height: 185).frame(maxWidth: .infinity).clipped().clipShape(RoundedRectangle(cornerRadius: 10))
                } else {
                    RoundedRectangle(cornerRadius: 10).fill(Color(white: 0.14)).frame(height: 130)
                        .overlay { Label("Add a party poster", systemImage: "photo.badge.plus").foregroundStyle(.secondary) }
                }
                PhotosPicker(selection: $posterItem, matching: .images) {
                    Label(posterData == nil ? "Upload poster" : "Replace poster", systemImage: "photo")
                }
                if let posterError { Text(posterError).font(.caption).foregroundStyle(.red) }
            }
            Section("Event details") {
                TextField("Event name", text: $title)
                TextField("Venue", text: $venue)
                Picker("City", selection: $city) { ForEach(store.cities.filter { $0 != "All Romanian cities" }, id: \.self) { Text($0) } }
                Picker("Category", selection: $category) { ForEach(store.categories.filter { $0 != "All" }, id: \.self) { Text($0) } }
                DatePicker("Date and time", selection: $date, in: Date.now..., displayedComponents: [.date, .hourAndMinute])
                Stepper("Ticket price · \(price) RON", value: $price, in: 0...1000, step: 5)
                Stepper("Capacity · \(capacity)", value: $capacity, in: 1...2000, step: 10)
                Stepper("Estimated event costs · \(expenses) RON", value: $expenses, in: 0...50000, step: 100)
                TextField("Description", text: $description, axis: .vertical).lineLimit(3...6)
            }
            Section { Button("Publish demo event") { publish() }.disabled(title.trimmingCharacters(in: .whitespaces).isEmpty || venue.trimmingCharacters(in: .whitespaces).isEmpty) }
            Section { Text("This creates a local demo listing visible in Discover. It is not published to a live service.").font(.caption).foregroundStyle(.secondary) }
        }
        .navigationTitle("New event").navigationBarTitleDisplayMode(.inline)
        .alert("Add an event description", isPresented: $showError) { Button("OK", role: .cancel) { } }
        .onChange(of: posterItem) { _, item in if let item { Task { await loadPoster(item) } } }
    }

    private func publish() {
        guard !title.trimmingCharacters(in: .whitespaces).isEmpty, !venue.trimmingCharacters(in: .whitespaces).isEmpty else { showError = true; return }
        let event = Event(id: "organizer-\(UUID().uuidString)", title: title.trimmingCharacters(in: .whitespaces), city: city, venue: venue.trimmingCharacters(in: .whitespaces), date: date, price: price, category: category, tag: "Organizer · new", symbol: "sparkles", description: description.isEmpty ? "A new event in \(city)." : description, seats: capacity, posterData: posterData, expensesRON: expenses)
        store.createEvent(event)
        dismiss()
    }

    @MainActor private func loadPoster(_ item: PhotosPickerItem) async {
        guard let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) else { posterError = "That image could not be opened."; return }
        let scale = min(1, 1200 / max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: size)
        let compressed = renderer.jpegData(withCompressionQuality: 0.68) { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
        guard compressed.count <= 750_000 else { posterError = "Choose a smaller poster image (max 750 KB after compression)."; return }
        posterData = compressed
        posterError = nil
    }
}

private enum DoorSalePresentation: Identifiable {
    case reader, ticket(Event, TicketBooking)
    var id: String { switch self { case .reader: "reader"; case .ticket(_, let booking): "ticket-\(booking.id)" } }
}

struct DoorSalesView: View {
    @Environment(AppStore.self) private var store
    @State private var eventID = ""
    @State private var quantity = 1
    @State private var payment = "Tap to Pay · demo"
    @State private var presentation: DoorSalePresentation?

    private var selectedEvent: Event? { store.organizerEvents.first(where: { $0.id == eventID }) ?? store.organizerEvents.first }

    var body: some View {
        Group {
            if let event = selectedEvent {
                Form {
                    Section("Walk-up ticket") {
                        Picker("Event", selection: $eventID) {
                            ForEach(store.organizerEvents) { item in Text("\(item.title) · \(item.city)").tag(item.id) }
                        }
                        Stepper("Tickets · \(quantity)", value: $quantity, in: 1...8)
                        Picker("Payment", selection: $payment) {
                            Text("Tap to Pay · demo").tag("Tap to Pay · demo")
                            Text("Cash · demo").tag("Cash · demo")
                        }
                        HStack { Text("Total"); Spacer(); Text("\(event.price * quantity) RON").fontWeight(.bold) }
                    }
                    Section {
                        Button(payment.hasPrefix("Tap") ? "Start Tap to Pay demo" : "Complete cash sale") {
                            if payment.hasPrefix("Tap") { presentation = .reader } else { recordSale(for: event, payment: payment) }
                        }.buttonStyle(.plain)
                    }
                    Section {
                        Text("The contactless reader is a presentation simulation. No card is read and no payment is processed.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            } else {
                ContentUnavailableView("Create an event first", systemImage: "calendar.badge.plus", description: Text("Door sales are available for events you created in Organizer."))
            }
        }
        .navigationTitle("Door sales").navigationBarTitleDisplayMode(.inline)
        .onAppear { if eventID.isEmpty { eventID = store.organizerEvents.first?.id ?? "" } }
        .sheet(item: $presentation) { sheet in
            switch sheet {
            case .reader:
                NavigationStack {
                    if let event = selectedEvent { TapReaderView(event: event, quantity: quantity) { booking in presentation = .ticket(event, booking) } }
                }
            case .ticket(let event, let booking):
                TicketPassView(event: event, booking: booking)
            }
        }
    }

    private func recordSale(for event: Event, payment: String) {
        let booking = store.sellAtDoor(event, quantity: quantity, payment: payment)
        withAnimation(.spring(response: 0.55, dampingFraction: 0.78)) { presentation = .ticket(event, booking) }
    }
}

private struct TapReaderView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var stage = 0
    let event: Event
    let quantity: Int
    var onApproved: (TicketBooking) -> Void

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: stage == 2 ? "checkmark.circle.fill" : "wave.3.right")
                .font(.system(size: 56, weight: .light)).contentTransition(.symbolEffect(.replace))
            Text(stage == 2 ? "Payment approved" : stage == 1 ? "Processing tap…" : "Ready for contactless")
                .font(.title2.bold())
            Text("\(event.title) · \(quantity) ticket(s)").foregroundStyle(.secondary)
            Text("\(event.price * quantity) RON").font(.system(size: 32, weight: .bold, design: .rounded))
            if stage == 1 { ProgressView().controlSize(.large) }
            if stage == 0 {
                Button("Simulate approved tap") { simulate() }.buttonStyle(PrimaryButtonStyle())
            }
            Text("DEMO READER · NO NFC OR STRIPE CONNECTION")
                .font(.caption2.weight(.heavy)).tracking(1.2).foregroundStyle(.tertiary)
        }
        .padding(24).frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.black)
        .navigationTitle("Tap to Pay").navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Cancel") { dismiss() }.disabled(stage == 1) } }
        .preferredColorScheme(.dark).presentationDetents([.medium, .large]).presentationDragIndicator(.visible)
    }

    private func simulate() {
        withAnimation(.easeInOut(duration: 0.22)) { stage = 1 }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 900_000_000)
            let booking = store.sellAtDoor(event, quantity: quantity, payment: "Tap to Pay · demo")
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            withAnimation(.spring(response: 0.5, dampingFraction: 0.78)) { stage = 2 }
            try? await Task.sleep(nanoseconds: 450_000_000)
            onApproved(booking)
        }
    }
}

struct TicketScannerView: View {
    @Environment(AppStore.self) private var store
    @State private var code = ""
    @State private var result = "Point the camera at a Tikita ticket QR code."

    private var accepted: Bool { result.hasPrefix("Ticket accepted") }

    var body: some View {
        VStack(spacing: 16) {
            QRScannerPreview { scanned in code = scanned; result = store.checkIn(scanned) }
                .frame(height: 300).clipShape(RoundedRectangle(cornerRadius: 14))
            Text(result).font(.headline).multilineTextAlignment(.center)
                .foregroundStyle(accepted ? .green : .primary).frame(minHeight: 44)
            TextField("Or enter ticket code", text: $code).textInputAutocapitalization(.characters)
                .autocorrectionDisabled().textFieldStyle(.roundedBorder)
            Button("Validate ticket") { result = store.checkIn(code.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()) }
                .buttonStyle(PrimaryButtonStyle()).disabled(code.isEmpty)
            Text("The first scan checks a local demo ticket in. A second scan shows it was already used.")
                .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
            Spacer()
        }.padding(18).background(Color.black).navigationTitle("Scan tickets").navigationBarTitleDisplayMode(.inline)
    }
}

private struct QRScannerPreview: UIViewControllerRepresentable {
    var onCode: (String) -> Void
    func makeUIViewController(context: Context) -> CameraScannerController {
        let controller = CameraScannerController()
        controller.onCode = onCode
        return controller
    }
    func updateUIViewController(_ uiViewController: CameraScannerController, context: Context) { uiViewController.onCode = onCode }
}

private final class CameraScannerController: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
    private let session = AVCaptureSession()
    private var preview: AVCaptureVideoPreviewLayer?
    private var configured = false
    private var lastCode: String?
    var onCode: ((String) -> Void)?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        let layer = AVCaptureVideoPreviewLayer(session: session)
        layer.videoGravity = .resizeAspectFill
        view.layer.addSublayer(layer)
        preview = layer
        configure()
    }

    override func viewDidLayoutSubviews() { super.viewDidLayoutSubviews(); preview?.frame = view.bounds }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: DispatchQueue.global(qos: .userInitiated).async { if !self.session.isRunning { self.session.startRunning() } }
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                if granted { DispatchQueue.global(qos: .userInitiated).async { if !self.session.isRunning { self.session.startRunning() } } }
            }
        default: break
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if session.isRunning { DispatchQueue.global(qos: .utility).async { self.session.stopRunning() } }
    }

    private func configure() {
        guard !configured, let camera = AVCaptureDevice.default(for: .video), let input = try? AVCaptureDeviceInput(device: camera) else { return }
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        guard session.canAddInput(input) else { return }
        session.addInput(input)
        let output = AVCaptureMetadataOutput()
        guard session.canAddOutput(output) else { return }
        session.addOutput(output)
        output.setMetadataObjectsDelegate(self, queue: .main)
        output.metadataObjectTypes = [.qr]
        configured = true
    }

    func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject], from connection: AVCaptureConnection) {
        guard let value = (metadataObjects.first as? AVMetadataMachineReadableCodeObject)?.stringValue, value != lastCode else { return }
        lastCode = value
        onCode?(value)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            if self?.lastCode == value { self?.lastCode = nil }
        }
    }
}

struct TicketPassView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var revealed = false
    let event: Event
    let booking: TicketBooking

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    TicketPassCard(event: event, booking: booking)
                        .rotation3DEffect(.degrees(revealed ? 0 : -78), axis: (x: 0, y: 1, z: 0))
                        .opacity(revealed ? 1 : 0.3)
                    Text("This demo QR is accepted by the local organizer scanner on this device.")
                        .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }.padding(.horizontal, 24).padding(.vertical, 20).frame(maxWidth: .infinity)
            }
            .background(Color.black)
            .navigationTitle("Your ticket").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() } } }
        }
        .preferredColorScheme(.dark).presentationDetents([.large])
        .onAppear { withAnimation(.spring(response: 0.65, dampingFraction: 0.78).delay(0.08)) { revealed = true } }
    }
}

struct TicketPassCard: View {
    let event: Event
    let booking: TicketBooking

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("TIKITA ENTRY").font(.caption2.weight(.heavy)).tracking(1.6)
                    Text(event.title).font(.title3.bold()).lineLimit(2)
                }
                Spacer()
                Image(systemName: "ticket.fill").font(.title2)
            }
            Rectangle().fill(.black.opacity(0.2)).frame(height: 1).overlay(alignment: .center) {
                HStack(spacing: 5) { ForEach(0..<12, id: \.self) { _ in Circle().fill(Color.black.opacity(0.2)).frame(width: 3, height: 3) } }
            }
            HStack(alignment: .top, spacing: 15) {
                QRCodeTile(value: booking.id).frame(width: 120, height: 120).padding(7).background(.white, in: RoundedRectangle(cornerRadius: 8))
                VStack(alignment: .leading, spacing: 8) {
                    Text(event.date.formatted(date: .complete, time: .shortened)).font(.subheadline.weight(.semibold))
                    Text("\(event.venue) · \(event.city)").font(.subheadline)
                    Text("\(booking.quantity) ticket(s) · \(booking.total) RON").font(.caption.weight(.semibold))
                    Text(booking.guestName ?? "Guest").font(.caption).foregroundStyle(.secondary)
                }.frame(maxWidth: .infinity, alignment: .leading).padding(.top, 4)
            }
            Text(booking.id).font(.caption2.monospaced()).textSelection(.enabled)
            Text("DEMO PASS · LOCAL CHECK-IN ONLY").font(.caption2.weight(.heavy)).tracking(1.2).foregroundStyle(.secondary)
        }
        .foregroundStyle(.black).padding(19).background(.white, in: RoundedRectangle(cornerRadius: 18))
        .overlay(alignment: .leading) { Circle().fill(Color.black).frame(width: 20, height: 20).offset(x: -10) }
        .overlay(alignment: .trailing) { Circle().fill(Color.black).frame(width: 20, height: 20).offset(x: 10) }
        .padding(.horizontal, 11)
    }
}

private enum CheckoutStage: Equatable { case payment, processing, ticket }

struct CheckoutDemoView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var method = "Apple Pay · demo"
    @State private var stage = CheckoutStage.payment
    @State private var booking: TicketBooking?
    @State private var revealed = false

    let event: Event
    let quantity: Int
    var onComplete: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if let booking, stage == .ticket {
                        VStack(spacing: 18) {
                            Text("You’re on the list.").font(.title2.bold())
                            TicketPassCard(event: event, booking: booking)
                                .rotation3DEffect(.degrees(revealed ? 0 : -82), axis: (x: 0, y: 1, z: 0))
                                .opacity(revealed ? 1 : 0.3)
                            Button("View my tickets") { onComplete(); dismiss() }.buttonStyle(PrimaryButtonStyle())
                        }.transition(.opacity)
                    } else if stage == .processing {
                        VStack(spacing: 17) {
                            ProgressView().controlSize(.large)
                            Text("Confirming demo payment…").font(.headline)
                            Text("This is a local presentation flow. No card or payment service is contacted.")
                                .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
                        }.frame(maxWidth: .infinity, minHeight: 280)
                    } else {
                        VStack(alignment: .leading, spacing: 17) {
                            Text("One last step").font(.title2.bold())
                            Text(event.title).font(.headline)
                            Text("\(quantity) ticket(s) · \(event.date.formatted(date: .abbreviated, time: .shortened))")
                                .font(.subheadline).foregroundStyle(.secondary)
                            HStack {
                                Text("Total").foregroundStyle(.secondary)
                                Spacer()
                                Text("\(event.price * quantity) RON").font(.title3.bold())
                            }.padding(.vertical, 7)
                            HStack(spacing: 10) {
                                paymentChoice("Apple Pay · demo", icon: "apple.logo")
                                paymentChoice("Card · demo", icon: "creditcard")
                            }
                            if method.hasPrefix("Card") {
                                HStack { Image(systemName: "creditcard"); Text("••••  ••••  ••••  4242"); Spacer(); Text("DEMO") }
                                    .font(.subheadline.monospaced()).padding(14).background(Color(white: 0.13), in: RoundedRectangle(cornerRadius: 10))
                            }
                            Button(method.hasPrefix("Apple") ? "Pay with Apple Pay · demo" : "Pay with card · demo") { startPayment() }
                                .buttonStyle(PrimaryButtonStyle())
                            Text("TEST CHECKOUT · No money is taken")
                                .font(.caption2.weight(.heavy)).tracking(1.2).foregroundStyle(.tertiary).frame(maxWidth: .infinity)
                        }.padding(21).background(Color(white: 0.1), in: RoundedRectangle(cornerRadius: 17))
                    }
                }.padding(20)
            }
            .background(Color.black)
            .navigationTitle(stage == .ticket ? "Ticket issued" : "Checkout")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button(stage == .ticket ? "Done" : "Close") { dismiss() } } }
        }
        .preferredColorScheme(.dark).presentationDetents([.medium, .large]).presentationDragIndicator(.visible)
        .onChange(of: stage) { _, updated in
            if updated == .ticket {
                withAnimation(.spring(response: 0.65, dampingFraction: 0.76).delay(0.08)) { revealed = true }
            }
        }
    }

    private func paymentChoice(_ title: String, icon: String) -> some View {
        Button { method = title } label: {
            Label(title, systemImage: icon).font(.caption.weight(.semibold)).lineLimit(1)
                .frame(maxWidth: .infinity).padding(11)
                .foregroundStyle(method == title ? .black : .white)
                .background(method == title ? Color.white : Color(white: 0.17), in: RoundedRectangle(cornerRadius: 9))
        }.buttonStyle(.plain)
    }

    private func startPayment() {
        guard stage == .payment else { return }
        withAnimation(.easeInOut(duration: 0.2)) { stage = .processing }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 900_000_000)
            booking = store.reserve(event, quantity: quantity)
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) { stage = .ticket }
        }
    }
}

struct QRCodeTile: View {
    let value: String
    private static let context = CIContext()

    var body: some View {
        if let image = Self.image(for: value) {
            Image(uiImage: image).interpolation(.none).resizable().scaledToFit()
        } else {
            Image(systemName: "qrcode").resizable().scaledToFit().padding(20)
        }
    }

    private static func image(for value: String) -> UIImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(value.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage?.transformed(by: CGAffineTransform(scaleX: 10, y: 10)),
              let cgImage = context.createCGImage(output, from: output.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline).frame(maxWidth: .infinity).padding(.vertical, 14)
            .foregroundStyle(.black).background(.white.opacity(configuration.isPressed ? 0.82 : 1), in: Capsule())
    }
}
