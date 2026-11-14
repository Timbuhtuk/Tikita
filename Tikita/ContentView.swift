import SwiftUI
import UIKit

private enum TikitaTab: Hashable { case discover, saved, tickets }
enum TikitaMode: Equatable { case choose, guest, organizer }
private enum TikitaSheet: Identifiable {
    case search, spotify, event(Event), ticket(Event, TicketBooking)
    var id: String {
        switch self {
        case .search: "search"
        case .spotify: "spotify"
        case .event(let event): "event-\(event.id)"
        case .ticket(_, let booking): "ticket-\(booking.id)"
        }
    }
}

struct ContentView: View {
    @Environment(AppStore.self) private var store
    @State private var mode: TikitaMode = .choose
    @State private var tab: TikitaTab = .discover
    @State private var presentedSheet: TikitaSheet?

    var body: some View {
        Group {
            switch mode {
            case .choose: RoleSelectionView { mode = $0 }
            case .guest: guestInterface
            case .organizer: OrganizerView(onSwitchMode: { mode = .choose })
            }
        }
        .animation(.snappy(duration: 0.28), value: mode)
    }

    private var guestInterface: some View {
        TabView(selection: $tab) {
            NavigationStack { discover }
                .tabItem { Label("Discover", systemImage: "sparkle.magnifyingglass") }
                .tag(TikitaTab.discover)
            NavigationStack { saved }
                .tabItem { Label("Saved", systemImage: "heart") }
                .tag(TikitaTab.saved)
            NavigationStack { tickets }
                .tabItem { Label("Tickets", systemImage: "ticket") }
                .tag(TikitaTab.tickets)
        }
        .tint(.white)
        .sheet(item: $presentedSheet) { sheet in
            switch sheet {
            case .search: SearchView()
            case .spotify: SpotifyDemoView()
            case .event(let event): EventDetailView(event: event) { tab = .tickets; presentedSheet = nil }
            case .ticket(let event, let booking): TicketPassView(event: event, booking: booking)
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private var discover: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                cityPicker
                VStack(alignment: .leading, spacing: 6) {
                    Text("Go out?").font(.system(size: 42, weight: .heavy, design: .rounded)).tracking(-2)
                    Text("Find your next night out.").font(.subheadline).foregroundStyle(.secondary)
                }
                categoryPicker
                listeningSection
                if store.visibleEvents.isEmpty {
                    ContentUnavailableView("No events here", systemImage: "ticket", description: Text("Try another city or category."))
                        .frame(maxWidth: .infinity, minHeight: 230)
                } else {
                    LazyVStack(spacing: 24) {
                        ForEach(store.visibleEvents) { event in
                            Button { presentedSheet = .event(event) } label: { EventRow(event: event) }
                                .buttonStyle(.plain)
                                .contextMenu { favoriteButton(event) }
                        }
                    }
                }
                Text("Demo listings · Romania · Prices in RON")
                    .font(.caption2).foregroundStyle(.tertiary).frame(maxWidth: .infinity).padding(.top, 4)
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 24)
        }
        .background(Color.black)
        .navigationTitle("TIKITA")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Menu {
                    Button("Switch role", systemImage: "person.2") { mode = .choose }
                } label: { Image(systemName: "person.crop.circle") }
                    .accessibilityLabel("Switch role")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button { presentedSheet = .search } label: { Image(systemName: "magnifyingglass") }
                    .accessibilityLabel("Search events")
            }
        }
    }

    @ViewBuilder private var listeningSection: some View {
        if store.spotifyConnected {
            VStack(alignment: .leading, spacing: 11) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Picked for your playlists").font(.title3.bold())
                        Text("DEMO LISTENING PROFILE · \(store.listeningGenres.joined(separator: " · ").uppercased())")
                            .font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button { presentedSheet = .spotify } label: { Image(systemName: "slider.horizontal.3") }
                        .accessibilityLabel("Listening profile settings")
                }
                if store.recommendedEvents.isEmpty {
                    Text("No matching events yet.").font(.subheadline).foregroundStyle(.secondary)
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(store.recommendedEvents) { event in
                                Button { presentedSheet = .event(event) } label: {
                                    VStack(alignment: .leading, spacing: 8) {
                                        Image(systemName: event.symbol).font(.system(size: 29)).frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
                                        Text(event.title).font(.headline).lineLimit(1)
                                        Text("\(event.city) · \(event.category)").font(.caption).foregroundStyle(.secondary).lineLimit(1)
                                    }.padding(12).frame(width: 215, alignment: .leading)
                                        .background(Color(white: 0.13), in: RoundedRectangle(cornerRadius: 12))
                                }.buttonStyle(.plain)
                            }
                        }
                    }.contentMargins(.trailing, 2)
                }
            }.padding(.top, 2)
        } else {
            Button { presentedSheet = .spotify } label: {
                HStack(spacing: 12) {
                    Image(systemName: "waveform").font(.title3)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Find parties for your playlists").font(.subheadline.weight(.bold))
                        Text("Connect Spotify · demo preview").font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "arrow.up.right")
                }.foregroundStyle(.white).padding(15).background(Color(white: 0.12), in: RoundedRectangle(cornerRadius: 12))
            }.buttonStyle(.plain)
        }
    }

    private var cityPicker: some View {
        Menu {
            ForEach(store.cities, id: \.self) { city in
                Button { store.city = city } label: { if store.city == city { Label(city, systemImage: "checkmark") } else { Text(city) } }
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "location.fill").font(.caption)
                Text(store.city).font(.subheadline.weight(.semibold))
                Image(systemName: "chevron.down").font(.caption2.weight(.bold))
            }.foregroundStyle(.white).padding(.vertical, 8)
        }
    }

    private var categoryPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 9) {
                ForEach(store.categories, id: \.self) { item in
                    Button { withAnimation(.snappy(duration: 0.2)) { store.category = item } } label: {
                        Text(item).font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 15).padding(.vertical, 9)
                            .foregroundStyle(store.category == item ? .black : .white)
                            .background(store.category == item ? Color.white : Color(white: 0.13), in: Capsule())
                    }.buttonStyle(.plain)
                }
            }
        }.contentMargins(.trailing, 2)
    }

    private var saved: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Text("Saved events").font(.largeTitle.bold())
                if store.savedEvents.isEmpty {
                    ContentUnavailableView("Keep the good ones close", systemImage: "heart", description: Text("Save an event and it will show up here."))
                        .frame(maxWidth: .infinity, minHeight: 320)
                } else {
                    LazyVStack(spacing: 24) {
                        ForEach(store.savedEvents) { event in Button { presentedSheet = .event(event) } label: { EventRow(event: event) }.buttonStyle(.plain) }
                    }
                }
            }.padding(16)
        }
        .background(Color.black).navigationTitle("Saved").navigationBarTitleDisplayMode(.inline)
    }

    private var tickets: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Your tickets").font(.largeTitle.bold())
                if store.bookings.isEmpty {
                    ContentUnavailableView("Your calendar is still open", systemImage: "ticket", description: Text("Find an event and reserve demo tickets. No payment is taken."))
                        .frame(maxWidth: .infinity, minHeight: 320)
                } else {
                    ForEach(store.bookings.reversed()) { booking in
                        if let event = store.event(for: booking) {
                            Button { presentedSheet = .ticket(event, booking) } label: { TicketRow(event: event, booking: booking) }
                                .buttonStyle(.plain)
                        }
                    }
                }
            }.padding(16)
        }
        .background(Color.black).navigationTitle("Tickets").navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder private func favoriteButton(_ event: Event) -> some View {
        Button { store.toggleFavorite(event) } label: {
            Label(store.favorites.contains(event.id) ? "Remove from Saved" : "Save event", systemImage: "heart")
        }
    }
}

private struct SearchView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var selectedEvent: Event?

    var body: some View {
        NavigationStack {
            List(store.visibleEvents) { event in
                Button { selectedEvent = event } label: { VStack(alignment: .leading, spacing: 3) { Text(event.title).font(.headline); Text("\(event.city) · \(event.venue)").font(.caption).foregroundStyle(.secondary) } }
            }
            .searchable(text: Binding(get: { store.query }, set: { store.query = $0 }), prompt: "Artists, events or venues")
            .navigationTitle("Search")
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done") { store.query = ""; dismiss() } } }
            .navigationDestination(item: $selectedEvent) { EventDetailView(event: $0) }
        }
        .preferredColorScheme(.dark)
    }
}

private struct EventRow: View {
    @Environment(AppStore.self) private var store
    let event: Event

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack(alignment: .bottomLeading) {
                if let data = event.posterData, let poster = UIImage(data: data) {
                    Image(uiImage: poster).resizable().scaledToFill()
                } else {
                    Rectangle().fill(Color(white: 0.15))
                }
                Image(systemName: event.symbol)
                    .resizable().scaledToFit().foregroundStyle(.white.opacity(0.15))
                    .frame(width: 155, height: 155).rotationEffect(.degrees(-12))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing).padding(24)
                LinearGradient(colors: [.clear, .black.opacity(0.8)], startPoint: .center, endPoint: .bottom)
                VStack(alignment: .leading, spacing: 5) {
                    Text(event.tag.uppercased()).font(.caption2.weight(.heavy)).tracking(1.4)
                    Text(event.title.uppercased()).font(.system(size: 34, weight: .black, design: .rounded)).tracking(-1.6).lineLimit(2)
                }.padding(16)
                VStack {
                    HStack {
                        Text(event.date.formatted(.dateTime.day().month(.abbreviated)).uppercased())
                            .font(.caption.weight(.heavy)).padding(.horizontal, 10).padding(.vertical, 7)
                            .background(.white, in: Capsule()).foregroundStyle(.black)
                        Spacer()
                        Button { store.toggleFavorite(event) } label: {
                            Image(systemName: store.favorites.contains(event.id) ? "heart.fill" : "heart")
                                .font(.headline).foregroundStyle(.white).frame(width: 38, height: 38)
                                .background(.black.opacity(0.65), in: Circle())
                        }.buttonStyle(.plain).accessibilityLabel(store.favorites.contains(event.id) ? "Remove saved event" : "Save event")
                    }
                    Spacer()
                }.padding(12)
            }
            .frame(height: 235).clipped().clipShape(RoundedRectangle(cornerRadius: 8))
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(event.title).font(.headline)
                    Text("\(event.city) · \(event.venue)").font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                Text("\(event.price) RON").font(.subheadline.weight(.bold))
            }
        }
        .contentShape(Rectangle())
    }
}

private struct TicketRow: View {
    let event: Event
    let booking: TicketBooking

    var body: some View {
        HStack(spacing: 14) {
            VStack(spacing: 2) {
                Text(event.date.formatted(.dateTime.day())).font(.title2.bold())
                Text(event.date.formatted(.dateTime.month(.abbreviated)).uppercased()).font(.caption2.weight(.bold))
            }.frame(width: 58, height: 62).background(.white, in: RoundedRectangle(cornerRadius: 8)).foregroundStyle(.black)
            VStack(alignment: .leading, spacing: 4) {
                Text(event.title).font(.headline)
                Text("\(event.city) · \(event.venue)").font(.caption).foregroundStyle(.secondary)
                Text("\(booking.quantity) \(booking.quantity == 1 ? "ticket" : "tickets") · \(booking.total) RON · DEMO")
                    .font(.caption2.weight(.semibold)).foregroundStyle(.white.opacity(0.72))
            }
            Spacer(minLength: 0)
        }.padding(13).background(Color(white: 0.11), in: RoundedRectangle(cornerRadius: 10))
    }
}
