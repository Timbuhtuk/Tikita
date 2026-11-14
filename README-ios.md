# Tikita for iPhone

This is a native SwiftUI iPhone app (iOS 17 or later), separate from the web prototype in `outputs/`.

## Run it on your iPhone

1. Open `Tikita.xcodeproj` in Xcode.
2. Select the Tikita target, then **Signing & Capabilities**. Choose your Apple development team.
3. Connect and unlock your iPhone, accept its trust prompt, enable Developer Mode if asked, and select it as Xcode's run destination.
4. Press **Run**.

## Demo flows

- Every launch opens a role chooser: Guest or Organizer. The guest tab bar contains Discover, Saved, and Tickets only; organizer tools are separate.
- Guest checkout keeps the event underneath a ticket-shaped half-sheet. It collects name, email, phone, and country calling code; demo code `123456` verifies it. The data stays on this iPhone; no SMS is sent.
- Checkout offers Apple Pay or card demo paths. Completing the short animation issues a QR ticket that the local scanner accepts.
- “Connect Spotify” loads a sample Indie + Electronic listening profile and matching event suggestions. No Spotify account is contacted.
- Event details show an Apple MapKit map, look up the venue, and offer directions in Apple Maps.
- Organizer mode has a local profile and Starter demo plan, poster upload, event posts, per-event sales/attendance/net estimates, guest lists, and CSV export.
- Organizer QR scanning uses the camera and also supports manual codes. Door sales animate a simulated Tap to Pay approval into a ticket.
- Event posts, guest profiles, reservations, tickets, and check-ins are stored locally. Native `ScrollView`/`List` scrolling is used throughout.
- Stripe, Spotify OAuth, SMS delivery, subscriptions, and production ticket inventory are not connected. Tap to Pay and checkout are simulations; demo tickets are only valid in the local check-in flow.

## Five-minute demo walkthrough

1. On the role chooser, select **Organizer**. Save an organization name and email in the profile.
2. Choose **Create an event post**, upload a poster, enter details and costs, then publish it.
3. Switch role to **Guest**. The new event appears first in its Romanian city with the uploaded poster and price.
4. Open the event, select a quantity, choose **Register to continue**, enter a test name/email/phone, then verify with `123456`.
5. Choose Apple Pay or card demo checkout. Watch the payment animation turn into a QR ticket; open it from the Tickets tab.
6. Switch to Organizer, open the event, and show sales/attendance estimates, the guest list, or its Share/Save CSV action.
7. Scan a ticket QR from a second screen or enter its code manually. Scan again to show duplicate check-in detection.
8. Use Door sales and **Simulate approved tap** to animate a walk-up sale into another ticket.
9. On the Guest side, connect the demo listening profile to show recommendations; open an event and view its Apple map or directions.
