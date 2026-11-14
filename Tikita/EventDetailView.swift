import SwiftUI
import UIKit

private enum TicketFlowSheet: Identifiable {
    case registration, checkout
    var id: String { switch self { case .registration: "registration"; case .checkout: "checkout" } }
}

struct EventDetailView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var quantity = 1
    @State private var ticketFlow: TicketFlowSheet?

    let event: Event
    var onReserve: (() -> Void)? = nil

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    ZStack(alignment: .bottomLeading) {
                        if let data = event.posterData, let poster = UIImage(data: data) {
                            Image(uiImage: poster).resizable().scaledToFill()
                        } else {
                            Rectangle().fill(Color(white: 0.15))
                            Image(systemName: event.symbol).resizable().scaledToFit().foregroundStyle(.white.opacity(0.14))
                                .frame(width: 200, height: 200).rotationEffect(.degrees(-12))
                                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing).padding(24)
                        }
                        LinearGradient(colors: [.clear, .black.opacity(0.82)], startPoint: .center, endPoint: .bottom)
                        VStack(alignment: .leading, spacing: 7) {
                            Text(event.tag.uppercased()).font(.caption.weight(.heavy)).tracking(1.4)
                            Text(event.title.uppercased()).font(.system(size: 36, weight: .black, design: .rounded)).tracking(-1.7)
                        }.padding(18)
                    }.frame(height: 250).clipped().clipShape(RoundedRectangle(cornerRadius: 10))

                    VStack(alignment: .leading, spacing: 10) {
                        Text(event.title).font(.title2.bold())
                        Label(event.date.formatted(date: .complete, time: .shortened), systemImage: "calendar")
                        Label("\(event.city) · \(event.venue)", systemImage: "mappin.and.ellipse")
                        Text(event.description).font(.body).foregroundStyle(.secondary).padding(.top, 4)
                        NavigationLink { VenueMapView(event: event) } label: {
                            Label("View venue map", systemImage: "map")
                                .font(.subheadline.weight(.semibold)).padding(.vertical, 4)
                        }
                    }.font(.subheadline)

                    HStack {
                        Text("Tickets").font(.headline)
                        Spacer()
                        Button { quantity = max(1, quantity - 1) } label: { Image(systemName: "minus.circle") }.disabled(quantity <= 1)
                        Text("\(quantity)").font(.headline.monospacedDigit()).frame(minWidth: 28)
                        Button { quantity = min(8, min(event.seats, quantity + 1)) } label: { Image(systemName: "plus.circle") }
                            .disabled(quantity >= min(8, event.seats))
                    }.font(.title3)
                    HStack { Text("Total").foregroundStyle(.secondary); Spacer(); Text("\(event.price * quantity) RON").font(.headline) }
                    Button {
                        if store.isRegistered {
                            ticketFlow = .checkout
                        } else {
                            ticketFlow = .registration
                        }
                    } label: {
                        Text(store.isRegistered ? "Continue to payment · \(event.price * quantity) RON" : "Register to continue · \(event.price * quantity) RON")
                            .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 15)
                            .foregroundStyle(.black).background(.white, in: Capsule())
                    }
                    Text(store.isRegistered ? "Secure checkout preview · Demo payment only." : "Phone registration is required before checkout.")
                        .font(.caption).foregroundStyle(.tertiary).frame(maxWidth: .infinity)
                }.padding(16)
            }
            .background(Color.black)
            .navigationTitle("Event")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Done") { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { store.toggleFavorite(event) } label: { Image(systemName: store.favorites.contains(event.id) ? "heart.fill" : "heart") }
                        .accessibilityLabel(store.favorites.contains(event.id) ? "Remove from saved events" : "Save event")
                }
            }
        }
        .preferredColorScheme(.dark)
        .sheet(item: $ticketFlow) { flow in
            switch flow {
            case .registration: PhoneRegistrationView(event: event, quantity: quantity)
            case .checkout: CheckoutDemoView(event: event, quantity: quantity) { onReserve?() }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}
