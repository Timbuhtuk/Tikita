package com.tikita.server;

import com.tikita.server.Models.Booking;
import com.tikita.server.Models.Event;
import com.tikita.server.Models.EventInput;
import com.tikita.server.Models.Insights;
import com.tikita.server.Models.User;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RequestPart;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;
import java.nio.charset.StandardCharsets;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/v1")
public class ApiController {
    private final AuthService auth;
    private final TikitaRepository repository;
    private final TikitaService service;

    public ApiController(AuthService auth, TikitaRepository repository, TikitaService service) {
        this.auth = auth; this.repository = repository; this.service = service;
    }

    public record Signup(String name, String email, String password, String role) { }
    public record Login(String email, String password) { }
    public record Refresh(String refreshToken) { }
    public record ProfileUpdate(String name, String organizationName) { }
    public record BookRequest(String eventId, int quantity) { }
    public record CheckInRequest(String ticketCode) { }
    public record DoorSaleRequest(String eventId, int quantity, String paymentMethod) { }

    @GetMapping("/health") public Map<String, String> health() { return Map.of("status", "ok"); }
    @PostMapping("/auth/signup") public Map<String, Object> signup(@RequestBody Signup request) {
        return auth.signup(request.name(), request.email(), request.password(), request.role());
    }
    @PostMapping("/auth/login") public Map<String, Object> login(@RequestBody Login request) {
        return auth.login(request.email(), request.password());
    }
    @PostMapping("/auth/demo") public Map<String, Object> demo() { return auth.demo(); }
    @PostMapping("/auth/refresh") public Map<String, Object> refresh(@RequestBody Refresh request) {
        return auth.refresh(request.refreshToken());
    }

    @GetMapping("/me") public User me(HttpServletRequest request) { return auth.require(request, null); }
    @PutMapping("/me") public User updateMe(HttpServletRequest request, @RequestBody ProfileUpdate input) {
        User user = auth.require(request, null);
        if (input.name() == null || input.name().isBlank()) throw new ApiError(HttpStatus.BAD_REQUEST, "BAD_INPUT", "Name is required.");
        return repository.updateProfile(user.id(), input.name().trim(), input.organizationName());
    }

    @GetMapping("/events") public List<Event> events(@RequestParam(required = false) String city,
                                                       @RequestParam(required = false) String category,
                                                       @RequestParam(name = "q", required = false) String query) {
        return service.events(city, category, query);
    }
    @GetMapping("/events/{id}") public Event event(@PathVariable String id) { return service.event(id); }
    @GetMapping("/events/{id}/poster") public ResponseEntity<byte[]> poster(@PathVariable String id) {
        TikitaRepository.Poster poster = service.poster(id);
        return ResponseEntity.ok().contentType(MediaType.parseMediaType(poster.mime()))
                .header(HttpHeaders.CACHE_CONTROL, "public, max-age=3600").body(poster.bytes());
    }

    @GetMapping("/organizer/events") public List<Event> organizerEvents(HttpServletRequest request) {
        return service.organizerEvents(auth.require(request, "ORGANIZER"));
    }
    @PostMapping("/organizer/events") public ResponseEntity<Event> createEvent(HttpServletRequest request, @RequestBody EventInput input) {
        return ResponseEntity.status(HttpStatus.CREATED).body(service.createEvent(auth.require(request, "ORGANIZER"), input));
    }
    @PutMapping("/organizer/events/{id}") public Event updateEvent(HttpServletRequest request, @PathVariable String id, @RequestBody EventInput input) {
        return service.updateEvent(auth.require(request, "ORGANIZER"), id, input);
    }
    @PostMapping(value = "/organizer/events/{id}/poster", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public Event uploadPoster(HttpServletRequest request, @PathVariable String id, @RequestPart("file") MultipartFile file) {
        return service.uploadPoster(auth.require(request, "ORGANIZER"), id, file);
    }

    @GetMapping("/me/favorites") public List<Event> favorites(HttpServletRequest request) {
        return service.favorites(auth.require(request, "GUEST"));
    }
    @PutMapping("/me/favorites/{eventId}") public ResponseEntity<Void> addFavorite(HttpServletRequest request, @PathVariable String eventId) {
        service.addFavorite(auth.require(request, "GUEST"), eventId);
        return ResponseEntity.noContent().build();
    }
    @DeleteMapping("/me/favorites/{eventId}") public ResponseEntity<Void> removeFavorite(HttpServletRequest request, @PathVariable String eventId) {
        service.removeFavorite(auth.require(request, "GUEST"), eventId);
        return ResponseEntity.noContent().build();
    }
    @PostMapping("/bookings") public ResponseEntity<Booking> book(HttpServletRequest request, @RequestBody BookRequest input) {
        return ResponseEntity.status(HttpStatus.CREATED).body(service.reserve(auth.require(request, "GUEST"), input.eventId(), input.quantity()));
    }
    @GetMapping("/me/bookings") public List<Booking> myBookings(HttpServletRequest request) {
        return service.guestBookings(auth.require(request, "GUEST"));
    }

    @GetMapping("/organizer/events/{id}/insights") public Insights insights(HttpServletRequest request, @PathVariable String id) {
        return service.insights(auth.require(request, "ORGANIZER"), id);
    }
    @GetMapping("/organizer/events/{id}/bookings") public List<Booking> eventBookings(HttpServletRequest request, @PathVariable String id) {
        return service.eventBookings(auth.require(request, "ORGANIZER"), id);
    }
    @GetMapping(value = "/organizer/events/{id}/guests.csv", produces = "text/csv")
    public ResponseEntity<byte[]> guestCsv(HttpServletRequest request, @PathVariable String id) {
        String csv = service.guestCsv(auth.require(request, "ORGANIZER"), id);
        return ResponseEntity.ok().contentType(MediaType.parseMediaType("text/csv; charset=UTF-8"))
                .header(HttpHeaders.CONTENT_DISPOSITION, "attachment; filename=guests.csv")
                .body(csv.getBytes(StandardCharsets.UTF_8));
    }
    @PostMapping("/organizer/check-ins") public Map<String, Object> checkIn(HttpServletRequest request, @RequestBody CheckInRequest input) {
        return service.checkIn(auth.require(request, "ORGANIZER"), input.ticketCode());
    }
    @PostMapping("/organizer/door-sales") public ResponseEntity<Booking> doorSale(HttpServletRequest request, @RequestBody DoorSaleRequest input) {
        return ResponseEntity.status(HttpStatus.CREATED).body(service.doorSale(auth.require(request, "ORGANIZER"), input.eventId(), input.quantity(), input.paymentMethod()));
    }
}
