package com.tikita.app;

import org.json.JSONObject;

public class TicketBooking {
    public final String id;
    public final String eventId;
    public final String eventTitle;
    public final int quantity;
    public final int totalRon;
    public final String bookedAt;
    public final String ticketCode;
    public final String status;
    public final String checkedInAt;

    public TicketBooking(String id, String eventId, String eventTitle, int quantity, int totalRon,
                         String bookedAt, String ticketCode, String status, String checkedInAt) {
        this.id = id;
        this.eventId = eventId;
        this.eventTitle = eventTitle;
        this.quantity = quantity;
        this.totalRon = totalRon;
        this.bookedAt = bookedAt;
        this.ticketCode = ticketCode;
        this.status = status;
        this.checkedInAt = checkedInAt;
    }

    public static TicketBooking fromJson(JSONObject json) {
        return new TicketBooking(json.optString("id"), json.optString("eventId"),
                json.optString("eventTitle"), json.optInt("quantity"), json.optInt("totalRon"),
                json.optString("bookedAt"), json.optString("ticketCode"),
                json.optString("status"), json.isNull("checkedInAt") ? "" : json.optString("checkedInAt", ""));
    }
}
