package com.tikita.server;

import com.tikita.server.Models.Booking;
import com.tikita.server.Models.Event;
import com.tikita.server.Models.EventInput;
import com.tikita.server.Models.User;
import org.springframework.dao.EmptyResultDataAccessException;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.Instant;
import java.time.ZoneOffset;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.UUID;

@Repository
public class TikitaRepository {
    private static final DateTimeFormatter UTC_TEXT = DateTimeFormatter.ofPattern("uuuu-MM-dd'T'HH:mm:ss.SSS'Z'").withZone(ZoneOffset.UTC);
    private final JdbcTemplate db;
    public TikitaRepository(JdbcTemplate db) { this.db = db; }

    private static String uuid(String value) {
        try { return UUID.fromString(value).toString(); }
        catch (Exception error) { throw new ApiError(HttpStatus.BAD_REQUEST, "BAD_INPUT", "Invalid identifier."); }
    }

    private final RowMapper<User> userRow = (rs, row) -> new User(rs.getString("id"), rs.getString("name"),
            rs.getString("email"), rs.getString("role"), rs.getString("organization_name"));

    public User profile(String id) {
        try { return db.queryForObject("SELECT id,email,name,role,organization_name FROM profiles WHERE id=?", userRow, uuid(id)); }
        catch (EmptyResultDataAccessException ignored) { return null; }
    }

    public User updateProfile(String id, String name, String organizationName) {
        db.update("UPDATE profiles SET name=?, organization_name=? WHERE id=?", name, organizationName, uuid(id));
        return profile(id);
    }

    private Event eventRow(ResultSet rs, int row) throws SQLException {
        String id = rs.getString("id");
        String poster = rs.getBoolean("has_poster") ? "/api/v1/events/" + id + "/poster" : null;
        return new Event(id, rs.getString("title"), rs.getString("city"), rs.getString("venue"),
                Instant.parse(rs.getString("starts_at")), rs.getInt("price_ron"), rs.getString("category"),
                rs.getString("tag"), rs.getString("description"), rs.getInt("capacity"), poster,
                rs.getString("organizer_id"));
    }

    private static final String EVENT_SELECT = "SELECT e.id,e.title,e.city,e.venue,e.starts_at,e.price_ron,e.category,e.tag,e.description,e.capacity,e.organizer_id, "
            + "e.poster_data IS NOT NULL AS has_poster FROM events e ";

    public List<Event> events(String city, String category, String query) {
        StringBuilder sql = new StringBuilder(EVENT_SELECT + "WHERE 1=1");
        java.util.List<Object> args = new java.util.ArrayList<>();
        if (city != null) { sql.append(" AND LOWER(e.city)=LOWER(?)"); args.add(city); }
        if (category != null) { sql.append(" AND LOWER(e.category)=LOWER(?)"); args.add(category); }
        if (query != null) {
            sql.append(" AND LOWER(e.title || ' ' || e.venue || ' ' || e.city || ' ' || e.category) LIKE ? ESCAPE '\\'");
            args.add("%" + query.toLowerCase().replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_") + "%");
        }
        sql.append(" ORDER BY e.starts_at, e.title");
        return db.query(sql.toString(), this::eventRow, args.toArray());
    }

    public Event event(String id) {
        try { return db.queryForObject(EVENT_SELECT + "WHERE e.id=?", this::eventRow, uuid(id)); }
        catch (EmptyResultDataAccessException ignored) { return null; }
    }

    public List<Event> organizerEvents(String organizerId) {
        return db.query(EVENT_SELECT + "WHERE e.organizer_id=? ORDER BY e.starts_at", this::eventRow, uuid(organizerId));
    }

    public Event createEvent(String owner, EventInput input) {
        String id = UUID.randomUUID().toString();
        db.update("INSERT INTO events (id,organizer_id,title,city,venue,starts_at,price_ron,category,tag,description,capacity,expenses_ron) VALUES (?,?,?,?,?,?,?,?,?,?,?,?)",
                uuid(id), uuid(owner), input.title(), input.city(), input.venue(), UTC_TEXT.format(input.startsAt()),
                input.priceRon(), input.category(), input.tag(), input.description(), input.capacity(), input.expensesRon());
        return event(id);
    }

    public Event updateEvent(String id, String owner, EventInput input) {
        int count = db.update("UPDATE events SET title=?,city=?,venue=?,starts_at=?,price_ron=?,category=?,tag=?,description=?,capacity=?,expenses_ron=? WHERE id=? AND organizer_id=? AND tickets_sold<=?",
                input.title(), input.city(), input.venue(), UTC_TEXT.format(input.startsAt()), input.priceRon(),
                input.category(), input.tag(), input.description(), input.capacity(), input.expensesRon(), uuid(id), uuid(owner), input.capacity());
        return count == 0 ? null : event(id);
    }

    public boolean reserveCapacity(String eventId, int quantity, String organizerId) {
        String sql = "UPDATE events SET tickets_sold=tickets_sold+? WHERE id=? AND tickets_sold+?<=capacity";
        if (organizerId != null) sql += " AND organizer_id=?";
        int count = organizerId == null ? db.update(sql, quantity, uuid(eventId), quantity)
                : db.update(sql, quantity, uuid(eventId), quantity, uuid(organizerId));
        return count == 1;
    }

    public boolean ownsEvent(String id, String owner) {
        Integer count = db.queryForObject("SELECT count(*) FROM events WHERE id=? AND organizer_id=?", Integer.class, uuid(id), uuid(owner));
        return count != null && count > 0;
    }

    public record Poster(byte[] bytes, String mime) { }
    public Poster poster(String id) {
        try { return db.queryForObject("SELECT poster_data,poster_mime FROM events WHERE id=? AND poster_data IS NOT NULL",
                (rs, row) -> new Poster(rs.getBytes(1), rs.getString(2)), uuid(id)); }
        catch (EmptyResultDataAccessException ignored) { return null; }
    }
    public void savePoster(String id, String owner, byte[] bytes, String mime) {
        db.update("UPDATE events SET poster_data=?,poster_mime=? WHERE id=? AND organizer_id=?", bytes, mime, uuid(id), uuid(owner));
    }

    public List<Event> favorites(String guest) {
        return db.query(EVENT_SELECT + "JOIN favorites f ON f.event_id=e.id WHERE f.guest_id=? ORDER BY e.starts_at",
                this::eventRow, uuid(guest));
    }
    public void addFavorite(String guest, String event) {
        db.update("INSERT INTO favorites (guest_id,event_id) VALUES (?,?) ON CONFLICT DO NOTHING", uuid(guest), uuid(event));
    }
    public void removeFavorite(String guest, String event) {
        db.update("DELETE FROM favorites WHERE guest_id=? AND event_id=?", uuid(guest), uuid(event));
    }

    private Booking bookingRow(ResultSet rs, int row) throws SQLException {
        String checked = rs.getString("checked_in_at");
        return new Booking(rs.getString("id"), rs.getString("event_id"), rs.getString("event_title"),
                rs.getInt("quantity"), rs.getInt("total_ron"), Instant.parse(rs.getString("booked_at")),
                rs.getString("ticket_code"), checked == null ? "RESERVED_DEMO" : "CHECKED_IN",
                checked == null ? null : Instant.parse(checked), rs.getString("guest_name"), rs.getString("guest_email"), rs.getString("source"));
    }
    private static final String BOOKING_SELECT = "SELECT b.*,e.title AS event_title FROM bookings b JOIN events e ON e.id=b.event_id ";

    public int sold(String eventId) {
        Integer value = db.queryForObject("SELECT tickets_sold FROM events WHERE id=?", Integer.class, uuid(eventId));
        return value == null ? 0 : value;
    }
    public Booking insertBooking(Event event, User guest, int quantity, String source) {
        String id = UUID.randomUUID().toString(), code = UUID.randomUUID().toString().toUpperCase();
        db.update("INSERT INTO bookings (id,event_id,guest_id,guest_name,guest_email,quantity,total_ron,source,ticket_code) VALUES (?,?,?,?,?,?,?,?,?)",
                uuid(id), uuid(event.id()), guest == null ? null : uuid(guest.id()),
                guest == null ? "Walk-up guest" : guest.name(), guest == null ? "" : guest.email(),
                quantity, event.priceRon() * quantity, source, uuid(code));
        return booking(id);
    }
    public Booking booking(String id) {
        try { return db.queryForObject(BOOKING_SELECT + "WHERE b.id=?", this::bookingRow, uuid(id)); }
        catch (EmptyResultDataAccessException ignored) { return null; }
    }
    public List<Booking> guestBookings(String guest) {
        return db.query(BOOKING_SELECT + "WHERE b.guest_id=? ORDER BY b.booked_at DESC", this::bookingRow, uuid(guest));
    }
    public List<Booking> eventBookings(String event) {
        return db.query(BOOKING_SELECT + "WHERE b.event_id=? ORDER BY b.booked_at DESC", this::bookingRow, uuid(event));
    }
    public Booking ownedBookingByCode(String code, String organizer) {
        try { return db.queryForObject(BOOKING_SELECT + "WHERE b.ticket_code=? AND (e.organizer_id=? OR e.organizer_id IS NULL)",
                this::bookingRow, uuid(code), uuid(organizer)); }
        catch (EmptyResultDataAccessException ignored) { return null; }
    }
    public boolean checkIn(String code, String organizerId) {
        return db.update("UPDATE bookings SET checked_in_at=? WHERE ticket_code=? AND checked_in_at IS NULL AND EXISTS "
                        + "(SELECT 1 FROM events e WHERE e.id=bookings.event_id AND (e.organizer_id=? OR e.organizer_id IS NULL))",
                UTC_TEXT.format(Instant.now()), uuid(code), uuid(organizerId)) == 1;
    }
    public long[] eventFinancials(String eventId) {
        return db.queryForObject("SELECT COALESCE(sum(b.quantity),0), COALESCE(sum(CASE WHEN b.checked_in_at IS NOT NULL THEN b.quantity ELSE 0 END),0), COALESCE(sum(b.total_ron),0), e.expenses_ron "
                + "FROM events e LEFT JOIN bookings b ON b.event_id=e.id WHERE e.id=? GROUP BY e.expenses_ron",
                (rs, row) -> new long[]{rs.getLong(1), rs.getLong(2), rs.getLong(3), rs.getLong(4)}, uuid(eventId));
    }
}
