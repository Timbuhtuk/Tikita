package com.tikita.app;

import android.content.Context;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.os.Handler;
import android.os.Looper;
import org.json.JSONArray;
import org.json.JSONObject;

import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

public class ApiClient {
    public interface Callback<T> { void complete(T value, String error); }
    private interface Decoder<T> { T decode(String body) throws Exception; }

    private final String baseUrl;
    private final SessionStore session;
    private final ExecutorService executor = Executors.newSingleThreadExecutor();
    private final ExecutorService imageExecutor = Executors.newFixedThreadPool(2);
    private final Handler main = new Handler(Looper.getMainLooper());

    public ApiClient(Context context, SessionStore session) {
        baseUrl = context.getString(R.string.api_base_url).replaceAll("/+$", "");
        this.session = session;
    }

    public String baseUrl() { return baseUrl; }

    private static String encode(String value) {
        return android.net.Uri.encode(value);
    }

    private <T> void run(String method, String path, JSONObject body, boolean authenticated,
                         Decoder<T> decoder, Callback<T> callback) {
        executor.execute(() -> {
            T value = null;
            String error = null;
            try {
                Response response = request(method, path, body, authenticated);
                if (response.code == 401 && authenticated && !session.refreshToken().isEmpty()) {
                    Response refreshed = request("POST", "/auth/refresh",
                            new JSONObject().put("refreshToken", session.refreshToken()), false);
                    if (refreshed.code >= 200 && refreshed.code < 300) {
                        session.save(new JSONObject(refreshed.body));
                        response = request(method, path, body, true);
                    }
                }
                if (response.code == 401 && authenticated) session.clear();
                if (response.code < 200 || response.code >= 300) {
                    try {
                        JSONObject failure = new JSONObject(response.body.isEmpty() ? "{}" : response.body);
                        error = failure.optString("message", "Request failed (HTTP " + response.code + ").");
                    } catch (Exception invalidJson) {
                        error = "Request failed (HTTP " + response.code + ").";
                    }
                } else value = decoder.decode(response.body);
            } catch (Exception exception) {
                error = "Could not reach Tikita. Check your connection and server address.";
            }
            T finalValue = value;
            String finalError = error;
            main.post(() -> callback.complete(finalValue, finalError));
        });
    }

    private Response request(String method, String path, JSONObject body, boolean authenticated) throws Exception {
        HttpURLConnection connection = (HttpURLConnection) new URL(baseUrl + "/api/v1" + path).openConnection();
        try {
            connection.setRequestMethod(method);
            connection.setConnectTimeout(10000);
            connection.setReadTimeout(15000);
            connection.setRequestProperty("Accept", "application/json");
            if (authenticated) connection.setRequestProperty("Authorization", "Bearer " + session.accessToken());
            if (body != null) {
                connection.setDoOutput(true);
                connection.setRequestProperty("Content-Type", "application/json; charset=utf-8");
                try (OutputStream output = connection.getOutputStream()) {
                    output.write(body.toString().getBytes(StandardCharsets.UTF_8));
                }
            }
            int code = connection.getResponseCode();
            InputStream source = code >= 400 ? connection.getErrorStream() : connection.getInputStream();
            if (source == null) return new Response(code, "");
            try (InputStream input = source; ByteArrayOutputStream bytes = new ByteArrayOutputStream()) {
                byte[] buffer = new byte[8192];
                int count;
                while ((count = input.read(buffer)) >= 0) bytes.write(buffer, 0, count);
                return new Response(code, new String(bytes.toByteArray(), StandardCharsets.UTF_8));
            }
        } finally { connection.disconnect(); }
    }

    private static class Response {
        final int code;
        final String body;
        Response(int code, String body) { this.code = code; this.body = body; }
    }

    private List<Event> events(String body) throws Exception {
        JSONArray array = new JSONArray(body);
        List<Event> result = new ArrayList<>();
        for (int q = 0; q < array.length(); q++) result.add(Event.fromJson(array.getJSONObject(q)));
        return result;
    }

    private List<TicketBooking> bookings(String body) throws Exception {
        JSONArray array = new JSONArray(body);
        List<TicketBooking> result = new ArrayList<>();
        for (int q = 0; q < array.length(); q++) result.add(TicketBooking.fromJson(array.getJSONObject(q)));
        return result;
    }

    public void getEvents(String city, String category, String query, Callback<List<Event>> callback) {
        String path = "/events?city=" + encode(city) + "&category=" + encode(category) + "&q=" + encode(query);
        run("GET", path, null, false, this::events, callback);
    }
    public void getFavorites(Callback<List<Event>> callback) {
        run("GET", "/me/favorites", null, true, this::events, callback);
    }
    public void getBookings(Callback<List<TicketBooking>> callback) {
        run("GET", "/me/bookings", null, true, this::bookings, callback);
    }
    public void getProfile(Callback<JSONObject> callback) {
        run("GET", "/me", null, true, JSONObject::new, callback);
    }
    public void login(String email, String password, Callback<JSONObject> callback) {
        try {
            run("POST", "/auth/login", new JSONObject().put("email", email).put("password", password),
                    false, JSONObject::new, callback);
        } catch (Exception error) { callback.complete(null, "Could not prepare sign-in request."); }
    }
    public void signup(String name, String email, String password, Callback<JSONObject> callback) {
        try {
            JSONObject body = new JSONObject().put("name", name).put("email", email)
                    .put("password", password).put("role", "GUEST");
            run("POST", "/auth/signup", body, false, JSONObject::new, callback);
        } catch (Exception error) { callback.complete(null, "Could not prepare registration request."); }
    }
    public void setFavorite(String eventId, boolean add, Callback<Boolean> callback) {
        run(add ? "PUT" : "DELETE", "/me/favorites/" + encode(eventId), null, true,
                body -> true, callback);
    }
    public void createBooking(String eventId, int quantity, Callback<TicketBooking> callback) {
        try {
            JSONObject body = new JSONObject().put("eventId", eventId).put("quantity", quantity);
            run("POST", "/bookings", body, true, value -> TicketBooking.fromJson(new JSONObject(value)), callback);
        } catch (Exception error) { callback.complete(null, "Could not prepare booking request."); }
    }

    public void getPoster(String posterUrl, Callback<Bitmap> callback) {
        imageExecutor.execute(() -> {
            Bitmap bitmap = null;
            String error = null;
            try {
                String url = posterUrl.startsWith("/") ? baseUrl + posterUrl : posterUrl;
                if (!url.startsWith(baseUrl + "/")) throw new IllegalArgumentException("Unexpected poster origin");
                HttpURLConnection connection = (HttpURLConnection) new URL(url).openConnection();
                connection.setConnectTimeout(10000); connection.setReadTimeout(15000);
                try (InputStream input = connection.getInputStream()) { bitmap = BitmapFactory.decodeStream(input); }
                finally { connection.disconnect(); }
            } catch (Exception exception) { error = "Poster unavailable."; }
            Bitmap result = bitmap; String failure = error;
            main.post(() -> callback.complete(result, failure));
        });
    }

    public void shutdown() { executor.shutdownNow(); imageExecutor.shutdownNow(); }
}
