package com.tikita.app;

import org.json.JSONObject;
import org.junit.Test;

import static org.junit.Assert.assertEquals;

public class ApiContractTest {
    @Test
    public void eventReadsApiFields() throws Exception {
        JSONObject json = new JSONObject("{\"id\":\"evt-1\",\"title\":\"Night\",\"city\":\"Bucharest\",\"venue\":\"Hall\",\"startsAt\":\"2026-12-01T20:00:00Z\",\"priceRon\":90,\"category\":\"Indie\",\"tag\":\"Live\",\"description\":\"Music\",\"capacity\":120,\"posterUrl\":\"/api/v1/events/evt-1/poster\"}");
        Event event = Event.fromJson(json);

        assertEquals("evt-1", event.id);
        assertEquals(90, event.priceRon);
        assertEquals(120, event.capacity);
        assertEquals("/api/v1/events/evt-1/poster", event.posterUrl);
    }

    @Test
    public void bookingUsesServerIssuedTicketCode() throws Exception {
        JSONObject json = new JSONObject("{\"id\":\"b-1\",\"eventId\":\"evt-1\",\"eventTitle\":\"Night\",\"quantity\":2,\"totalRon\":180,\"bookedAt\":\"2026-11-16T10:00:00Z\",\"ticketCode\":\"TKT-SERVER-123\",\"status\":\"RESERVED_DEMO\"}");
        TicketBooking booking = TicketBooking.fromJson(json);

        assertEquals("TKT-SERVER-123", booking.ticketCode);
        assertEquals(2, booking.quantity);
        assertEquals("RESERVED_DEMO", booking.status);
    }
}
