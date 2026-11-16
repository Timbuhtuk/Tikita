package com.tikita.server;

import com.tikita.server.Models.Booking;
import com.tikita.server.Models.Event;
import com.tikita.server.Models.EventInput;
import com.tikita.server.Models.Insights;
import com.tikita.server.Models.User;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;
import java.io.IOException;
import java.time.Instant;
import java.util.List;
import java.util.Locale;
import java.util.Map;

@Service
public class TikitaService {
    private final TikitaRepository repository;
    public TikitaService(TikitaRepository repository) { this.repository = repository; }

    public List<Event> events(String city, String category, String query) {
        return repository.events(blankToNull(city), blankToNull(category), blankToNull(query));
    }

    public Event event(String id) {
        Event event = repository.event(id);
        if (event == null) throw new ApiError(HttpStatus.NOT_FOUND, "NOT_FOUND", "Event not found.");
        return event;
    }

    public Event createEvent(User owner, EventInput input) {
        validateEvent(input);
        return repository.createEvent(owner.id(), input);
    }

    public Event updateEvent(User owner, String id, EventInput input) {
        validateEvent(input);
        requireOwner(id, owner);
        Event updated = repository.updateEvent(id, owner.id(), input);
        if (updated == null) throw new ApiError(HttpStatus.CONFLICT, "CAPACITY", "Capacity is below tickets already issued.");
        return updated;
    }

    public List<Event> organizerEvents(User owner) { return repository.organizerEvents(owner.id()); }

    public TikitaRepository.Poster poster(String id) {
        TikitaRepository.Poster poster = repository.poster(id);
        if (poster == null) throw new ApiError(HttpStatus.NOT_FOUND, "NOT_FOUND", "Poster not found.");
        return poster;
    }

    public Event uploadPoster(User owner, String id, MultipartFile file) {
        requireOwner(id, owner);
        String mime = file.getContentType();
        if (file.isEmpty() || file.getSize() > 750_000 || !("image/jpeg".equals(mime) || "image/png".equals(mime)))
            throw new ApiError(HttpStatus.BAD_REQUEST, "BAD_INPUT", "Use a JPEG or PNG up to 750 KB.");
        try { repository.savePoster(id, owner.id(), file.getBytes(), mime); }
        catch (IOException error) { throw new ApiError(HttpStatus.BAD_REQUEST, "BAD_INPUT", "Could not read poster."); }
        return event(id);
    }

    public List<Event> favorites(User guest) { return repository.favorites(guest.id()); }
    public void addFavorite(User guest, String event) { event(event); repository.addFavorite(guest.id(), event); }
    public void removeFavorite(User guest, String event) { repository.removeFavorite(guest.id(), event); }

    @Transactional
    public Booking reserve(User guest, String eventId, int quantity) {
        return issue(eventId, guest, quantity, "ONLINE_DEMO", null);
    }

    @Transactional
    public Booking doorSale(User organizer, String eventId, int quantity, String method) {
        if (!("CASH_DEMO".equals(method) || "TAP_DEMO".equals(method)))
            throw new ApiError(HttpStatus.BAD_REQUEST, "BAD_INPUT", "Invalid payment method.");
        return issue(eventId, null, quantity, method, organizer);
    }

    private Booking issue(String eventId, User guest, int quantity, String source, User organizer) {
        if (quantity < 1 || quantity > 8) throw new ApiError(HttpStatus.BAD_REQUEST, "BAD_INPUT", "Quantity must be 1 to 8.");
        if (!repository.reserveCapacity(eventId, quantity, organizer == null ? null : organizer.id())) {
            Event current = repository.event(eventId);
            if (current == null) throw new ApiError(HttpStatus.NOT_FOUND, "NOT_FOUND", "Event not found.");
            if (organizer != null && !organizer.id().equals(current.organizerId()))
                throw new ApiError(HttpStatus.FORBIDDEN, "FORBIDDEN", "Event does not belong to your account.");
            throw new ApiError(HttpStatus.CONFLICT, "CAPACITY", "Not enough tickets remain.");
        }
        Event event = repository.event(eventId);
        return repository.insertBooking(event, guest, quantity, source);
    }

    public List<Booking> guestBookings(User guest) { return repository.guestBookings(guest.id()); }

    public Insights insights(User owner, String eventId) {
        requireOwner(eventId, owner);
        long[] totals = repository.eventFinancials(eventId);
        long fee = totals[2] / 20;
        return new Insights(totals[0], totals[1], totals[2], fee, totals[3], totals[2] - fee - totals[3]);
    }

    public List<Booking> eventBookings(User owner, String eventId) {
        requireOwner(eventId, owner);
        return repository.eventBookings(eventId);
    }

    @Transactional
    public Map<String, Object> checkIn(User organizer, String code) {
        if (code == null || code.isBlank()) throw new ApiError(HttpStatus.BAD_REQUEST, "BAD_INPUT", "Ticket code required.");
        boolean accepted;
        try { accepted = repository.checkIn(code.trim(), organizer.id()); }
        catch (ApiError error) { return Map.of("status", "NOT_FOUND"); }
        Booking booking = repository.ownedBookingByCode(code.trim(), organizer.id());
        if (booking == null) return Map.of("status", "NOT_FOUND");
        String status = accepted ? "ACCEPTED" : "ALREADY_USED";
        return Map.of("status", status, "quantity", booking.quantity(), "eventId", booking.eventId());
    }

    public String guestCsv(User owner, String eventId) {
        List<Booking> bookings = eventBookings(owner, eventId);
        StringBuilder csv = new StringBuilder("\"Guest\",\"Email\",\"Tickets\",\"Amount RON\",\"Sale type\",\"Check-in\"\r\n");
        for (Booking booking : bookings) {
            String[] row = {booking.guestName(), booking.guestEmail(), String.valueOf(booking.quantity()),
                    String.valueOf(booking.totalRon()), booking.source(), booking.status().equals("CHECKED_IN") ? "Checked in" : "Not checked in"};
            for (int q = 0; q < row.length; q++) { if (q > 0) csv.append(','); csv.append(csvCell(row[q])); }
            csv.append("\r\n");
        }
        return csv.toString();
    }

    private String csvCell(String value) {
        if (value == null) value = "";
        if (!value.isEmpty() && "=+-@\t\r\n".indexOf(value.charAt(0)) >= 0) value = "'" + value;
        return "\"" + value.replace("\"", "\"\"") + "\"";
    }

    private void requireOwner(String id, User owner) {
        event(id);
        if (!repository.ownsEvent(id, owner.id())) throw new ApiError(HttpStatus.FORBIDDEN, "FORBIDDEN", "Event does not belong to your account.");
    }

    private void validateEvent(EventInput input) {
        if (input == null || blankToNull(input.title()) == null || blankToNull(input.city()) == null || blankToNull(input.venue()) == null
                || blankToNull(input.category()) == null || input.tag() == null || input.description() == null
                || input.startsAt() == null || !input.startsAt().isAfter(Instant.now())
                || input.priceRon() < 0 || input.priceRon() > 100_000 || input.capacity() < 1 || input.capacity() > 100_000
                || input.expensesRon() < 0) throw new ApiError(HttpStatus.BAD_REQUEST, "BAD_INPUT", "Invalid event details.");
    }

    private String blankToNull(String value) { return value == null || value.isBlank() ? null : value.trim(); }
}
