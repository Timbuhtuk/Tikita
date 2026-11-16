package com.tikita.server;

import com.tikita.server.Models.User;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.dao.DataAccessException;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.sqlite.SQLiteErrorCode;
import org.sqlite.SQLiteException;
import java.security.MessageDigest;
import java.security.SecureRandom;
import java.time.Instant;
import java.util.Base64;
import java.util.HexFormat;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Locale;
import java.util.UUID;

@Service
public class AuthService {
    private static final int ACCESS_SECONDS = 1800;
    private static final int REFRESH_SECONDS = 30 * 24 * 60 * 60;
    private static final String DEMO_ID = "d3a00000-0000-4000-8000-000000000001";
    private final JdbcTemplate db;
    private final TikitaRepository repository;
    private final PasswordHasher passwords;
    private final boolean demoMode;
    private final SecureRandom random = new SecureRandom();

    public AuthService(JdbcTemplate db, TikitaRepository repository, PasswordHasher passwords,
                       @Value("${tikita.demo-mode:false}") boolean demoMode) {
        this.db = db; this.repository = repository; this.passwords = passwords; this.demoMode = demoMode;
    }

    public User require(HttpServletRequest request, String role) {
        String header = request.getHeader("Authorization");
        if (header == null || !header.startsWith("Bearer "))
            throw new ApiError(HttpStatus.UNAUTHORIZED, "UNAUTHORIZED", "Sign in required.");
        String token = header.substring(7).trim();
        if (token.isEmpty()) throw new ApiError(HttpStatus.UNAUTHORIZED, "UNAUTHORIZED", "Sign in required.");
        List<String> ids = db.query("SELECT user_id FROM sessions WHERE access_hash=? AND access_expires_at>?",
                (rs, row) -> rs.getString(1), digest(token), Instant.now().toEpochMilli());
        if (ids.isEmpty()) throw new ApiError(HttpStatus.UNAUTHORIZED, "UNAUTHORIZED", "Session expired or invalid.");
        User user = repository.profile(ids.get(0));
        if (user == null) throw new ApiError(HttpStatus.UNAUTHORIZED, "UNAUTHORIZED", "Session expired or invalid.");
        if (role != null && !role.equals(user.role()))
            throw new ApiError(HttpStatus.FORBIDDEN, "FORBIDDEN", "This action requires a " + role.toLowerCase() + " account.");
        return user;
    }

    @Transactional
    public Map<String, Object> signup(String name, String email, String password, String role) {
        if (name == null || name.isBlank() || email == null || !email.contains("@") || password == null || password.length() < 8
                || !("GUEST".equals(role) || "ORGANIZER".equals(role)))
            throw new ApiError(HttpStatus.BAD_REQUEST, "BAD_INPUT", "Enter a name, email, password (8+ characters) and role.");
        String id = UUID.randomUUID().toString();
        try {
            db.update("INSERT INTO profiles(id,email,name,role,password_hash) VALUES (?,?,?,?,?)",
                    id, email.trim().toLowerCase(Locale.ROOT), name.trim(), role, passwords.hash(password));
        } catch (DuplicateKeyException error) {
            throw new ApiError(HttpStatus.CONFLICT, "EMAIL_EXISTS", "Email is already registered.");
        } catch (DataAccessException error) {
            Throwable cause = error.getMostSpecificCause();
            if (cause instanceof SQLiteException sqlite && sqlite.getResultCode() == SQLiteErrorCode.SQLITE_CONSTRAINT_UNIQUE)
                throw new ApiError(HttpStatus.CONFLICT, "EMAIL_EXISTS", "Email is already registered.");
            throw error;
        }
        return session(repository.profile(id));
    }

    public Map<String, Object> login(String email, String password) {
        if (email == null || email.isBlank() || password == null || password.isBlank())
            throw new ApiError(HttpStatus.BAD_REQUEST, "BAD_INPUT", "Email and password are required.");
        List<String[]> users = db.query("SELECT id,password_hash FROM profiles WHERE email=?",
                (rs, row) -> new String[]{rs.getString(1), rs.getString(2)}, email.trim().toLowerCase(Locale.ROOT));
        if (users.isEmpty() || !passwords.verify(password, users.get(0)[1]))
            throw new ApiError(HttpStatus.UNAUTHORIZED, "AUTH_FAILED", "Invalid email or password.");
        return session(repository.profile(users.get(0)[0]));
    }

    @Transactional
    public Map<String, Object> demo() {
        if (!demoMode) throw new ApiError(HttpStatus.NOT_FOUND, "NOT_FOUND", "Demo sign-in is disabled.");
        db.update("INSERT INTO profiles(id,email,name,role,password_hash,organization_name) VALUES (?,?,?,?,?,?) ON CONFLICT(id) DO NOTHING",
                DEMO_ID, "demo-organizer@tikita.invalid", "Demo Organizer", "ORGANIZER", "disabled-demo-login", "Tikita Demo");
        User user = repository.profile(DEMO_ID);
        if (user == null || !"ORGANIZER".equals(user.role()) || !"demo-organizer@tikita.invalid".equals(user.email()))
            throw new IllegalStateException("Demo profile is inconsistent.");
        return session(user);
    }

    @Transactional
    public Map<String, Object> refresh(String token) {
        if (token == null || token.isBlank()) throw new ApiError(HttpStatus.BAD_REQUEST, "BAD_INPUT", "Refresh token is required.");
        List<String> ids = db.query("DELETE FROM sessions WHERE refresh_hash=? AND refresh_expires_at>? RETURNING user_id",
                (rs, row) -> rs.getString(1), digest(token), Instant.now().toEpochMilli());
        if (ids.isEmpty()) throw new ApiError(HttpStatus.UNAUTHORIZED, "AUTH_FAILED", "Refresh token expired or invalid.");
        User user = repository.profile(ids.get(0));
        if (user == null) throw new ApiError(HttpStatus.UNAUTHORIZED, "AUTH_FAILED", "Refresh token expired or invalid.");
        return session(user);
    }

    private Map<String, Object> session(User user) {
        String access = randomToken(), refresh = randomToken();
        long now = Instant.now().toEpochMilli();
        db.update("INSERT INTO sessions(id,user_id,access_hash,refresh_hash,access_expires_at,refresh_expires_at) VALUES (?,?,?,?,?,?)",
                UUID.randomUUID().toString(), user.id(), digest(access), digest(refresh),
                now + ACCESS_SECONDS * 1000L, now + REFRESH_SECONDS * 1000L);
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("accessToken", access);
        result.put("refreshToken", refresh);
        result.put("expiresIn", ACCESS_SECONDS);
        result.put("user", user);
        result.put("confirmationRequired", false);
        return result;
    }

    private String randomToken() {
        byte[] bytes = new byte[32];
        random.nextBytes(bytes);
        return Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
    }

    private String digest(String value) {
        try { return HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(value.getBytes(java.nio.charset.StandardCharsets.UTF_8))); }
        catch (Exception error) { throw new IllegalStateException("SHA-256 unavailable", error); }
    }
}
