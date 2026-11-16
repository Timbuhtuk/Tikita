package com.tikita.server;

import com.tikita.server.Models.Booking;
import com.tikita.server.Models.Event;
import com.tikita.server.Models.EventInput;
import com.tikita.server.Models.User;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.mock.web.MockHttpServletRequest;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import static org.junit.jupiter.api.Assertions.*;

@SpringBootTest(properties = "spring.datasource.url=jdbc:sqlite:./build/test-tikita.db")
@ActiveProfiles("default")
class TikitaServiceTest {
    @Autowired TikitaService service;
    @Autowired TikitaRepository repository;
    @Autowired AuthService auth;
    @Autowired JdbcTemplate db;
    User owner, outsider, guest;
    Event event;

    @BeforeEach void prepare() {
        db.update("DELETE FROM favorites");
        db.update("DELETE FROM bookings");
        db.update("DELETE FROM events");
        db.update("DELETE FROM sessions");
        db.update("DELETE FROM profiles");
        owner = new User(UUID.randomUUID().toString(), "Organizer", "organizer@example.com", "ORGANIZER", null);
        outsider = new User(UUID.randomUUID().toString(), "Other", "other@example.com", "ORGANIZER", null);
        guest = new User(UUID.randomUUID().toString(), "=Guest", "guest@example.com", "GUEST", null);
        for (User user : new User[]{owner, outsider, guest}) db.update("INSERT INTO profiles(id,email,name,role,password_hash) VALUES (?,?,?,?,?)",
                user.id(), user.email(), user.name(), user.role(), "test-only");
        event = service.createEvent(owner, new EventInput("Show", "Bucharest", "Club", Instant.now().plus(3, ChronoUnit.DAYS),
                70, "Live music", "Live", "Demo event", 2, 10));
    }

    @Test void reservationsRespectCapacityAndCalculateTotals() {
        Booking booking = service.reserve(guest, event.id(), 2);
        assertEquals(140, booking.totalRon());
        assertEquals(2, repository.sold(event.id()));
        ApiError error = assertThrows(ApiError.class, () -> service.reserve(guest, event.id(), 1));
        assertEquals(HttpStatus.CONFLICT, error.status);
        assertEquals(1, service.guestBookings(guest).size());
    }

    @Test void checkInIsOwnedAndIdempotent() {
        Booking booking = service.reserve(guest, event.id(), 1);
        assertEquals("NOT_FOUND", service.checkIn(outsider, booking.ticketCode()).get("status"));
        assertEquals("ACCEPTED", service.checkIn(owner, booking.ticketCode()).get("status"));
        assertEquals("ALREADY_USED", service.checkIn(owner, booking.ticketCode()).get("status"));
        assertEquals(1, service.insights(owner, event.id()).checkedIn());
    }

    @Test void organizerCannotReadAnotherGuestListAndCsvEscapesFormula() {
        service.reserve(guest, event.id(), 1);
        assertThrows(ApiError.class, () -> service.eventBookings(outsider, event.id()));
        assertTrue(service.guestCsv(owner, event.id()).contains("\"'=Guest\""));
    }

    @Test void localAuthHashesPasswordAndRotatesRefreshToken() {
        Map<String, Object> first = auth.signup("New guest", "new@example.com", "secret123", "GUEST");
        ApiError duplicate = assertThrows(ApiError.class,
                () -> auth.signup("Other", "NEW@example.com", "another123", "ORGANIZER"));
        assertEquals(HttpStatus.CONFLICT, duplicate.status);
        assertFalse(db.queryForObject("SELECT password_hash FROM profiles WHERE email='new@example.com'", String.class).contains("secret123"));
        Map<String, Object> login = auth.login("NEW@example.com", "secret123");
        MockHttpServletRequest request = new MockHttpServletRequest();
        request.addHeader("Authorization", "Bearer " + login.get("accessToken"));
        assertEquals("GUEST", auth.require(request, "GUEST").role());
        assertThrows(ApiError.class, () -> auth.require(request, "ORGANIZER"));
        assertThrows(ApiError.class, () -> auth.login("new@example.com", "wrong"));
        Map<String, Object> next = auth.refresh((String) first.get("refreshToken"));
        assertNotEquals(first.get("refreshToken"), next.get("refreshToken"));
        assertThrows(ApiError.class, () -> auth.refresh((String) first.get("refreshToken")));
    }

    @Test void demoSignInIsHiddenByDefault() throws Exception {
        ApiError error = assertThrows(ApiError.class, () -> auth.demo());
        assertEquals(HttpStatus.NOT_FOUND, error.status);
        assertThrows(IllegalStateException.class, () -> DemoDatabaseGuard.validate(true, "./tikita.db"));
        assertThrows(IllegalStateException.class, () -> DemoDatabaseGuard.validate(true, "./other.db"));
        java.nio.file.Path unmarked = java.nio.file.Files.createTempFile(java.nio.file.Path.of("build"), "unmarked", ".demo.db");
        try { assertThrows(IllegalStateException.class, () -> DemoDatabaseGuard.validate(true, unmarked.toString())); }
        finally { java.nio.file.Files.deleteIfExists(unmarked); }
    }

    @Test void organizerCanScanUnownedDemoBookingOnlyWithTicketCode() {
        String demoId = UUID.randomUUID().toString();
        db.update("INSERT INTO events(id,organizer_id,title,city,venue,starts_at,price_ron,category,tag,description,capacity,expenses_ron) VALUES (?,NULL,?,?,?,?,?,?,?,?,?,?)",
                demoId, "Demo", "Bucharest", "Venue", Instant.now().plus(2, ChronoUnit.DAYS).toString(),
                10, "Music", "Demo", "Seeded", 10, 0);
        Booking booking = service.reserve(guest, demoId, 1);
        assertEquals("ACCEPTED", service.checkIn(outsider, booking.ticketCode()).get("status"));
        assertThrows(ApiError.class, () -> service.eventBookings(outsider, demoId));
    }

    @Test void concurrentReservationsCannotExceedCapacity() throws Exception {
        var pool = Executors.newFixedThreadPool(2);
        try {
            CountDownLatch start = new CountDownLatch(1);
            java.util.concurrent.Callable<String> reserve = () -> {
                start.await();
                try { service.reserve(guest, event.id(), 2); return "BOOKED"; }
                catch (ApiError error) { return error.code; }
            };
            Future<String> first = pool.submit(reserve);
            Future<String> second = pool.submit(reserve);
            start.countDown();
            assertEquals(java.util.Set.of("BOOKED", "CAPACITY"), java.util.Set.of(first.get(), second.get()));
            assertEquals(2, repository.sold(event.id()));
        } finally { pool.shutdownNow(); }
    }
}
