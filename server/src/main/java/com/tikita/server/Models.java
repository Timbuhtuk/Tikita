package com.tikita.server;

import java.time.Instant;

public final class Models {
    private Models() { }

    public record User(String id, String name, String email, String role, String organizationName) { }
    public record Event(String id, String title, String city, String venue, Instant startsAt, int priceRon,
                        String category, String tag, String description, int capacity, String posterUrl, String organizerId) { }
    public record EventInput(String title, String city, String venue, Instant startsAt, int priceRon,
                             String category, String tag, String description, int capacity, int expensesRon) { }
    public record Booking(String id, String eventId, String eventTitle, int quantity, int totalRon,
                          Instant bookedAt, String ticketCode, String status, Instant checkedInAt,
                          String guestName, String guestEmail, String source) { }
    public record Insights(long ticketsSold, long checkedIn, long grossRon, long feeRon, long expensesRon, long estimatedNetRon) { }
}
