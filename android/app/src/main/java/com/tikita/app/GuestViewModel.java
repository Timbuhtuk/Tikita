package com.tikita.app;

import android.content.Context;
import android.content.SharedPreferences;
import org.json.JSONObject;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;

public class GuestViewModel {
    public final List<String> cities = Arrays.asList("Bucharest", "All Romanian cities", "Cluj-Napoca", "Timișoara", "Iași", "Brașov", "Constanța");
    public final List<String> categories = Arrays.asList("All", "Live music", "Electronic", "Indie", "Stand-up");
    public final List<Event> events = new ArrayList<>();
    public final List<Event> favorites = new ArrayList<>();
    public final List<TicketBooking> bookings = new ArrayList<>();
    public String city, category, query;
    public boolean listeningDemo;
    public final SessionStore session;
    private final SharedPreferences ui;
    private final ApiClient api;

    public GuestViewModel(Context context) {
        session = new SessionStore(context);
        ui = context.getSharedPreferences("tikita_ui", Context.MODE_PRIVATE);
        city = ui.getString("city", "Bucharest");
        category = ui.getString("category", "All");
        query = ui.getString("query", "");
        listeningDemo = ui.getBoolean("listeningDemo", false);
        api = new ApiClient(context, session);
    }

    public String apiBaseUrl() { return api.baseUrl(); }
    public void setFilters(String city, String category, String query) {
        this.city = city; this.category = category; this.query = query;
        ui.edit().putString("city", city).putString("category", category).putString("query", query).apply();
    }
    public void setListeningDemo(boolean connected) {
        listeningDemo = connected; ui.edit().putBoolean("listeningDemo", connected).apply();
    }
    public boolean isFavorite(String id) {
        for (Event event : favorites) if (event.id.equals(id)) return true;
        return false;
    }

    public void loadEvents(ApiClient.Callback<List<Event>> callback) {
        api.getEvents(city.equals("All Romanian cities") ? "" : city,
                category.equals("All") ? "" : category, query, (result, error) -> {
                    events.clear(); if (result != null) events.addAll(result);
                    callback.complete(result, error);
                });
    }
    public void loadFavorites(ApiClient.Callback<List<Event>> callback) {
        if (!session.isSignedIn()) { favorites.clear(); callback.complete(favorites, null); return; }
        api.getFavorites((result, error) -> {
            favorites.clear(); if (result != null) favorites.addAll(result);
            callback.complete(result, error);
        });
    }
    public void loadBookings(ApiClient.Callback<List<TicketBooking>> callback) {
        if (!session.isSignedIn()) { bookings.clear(); callback.complete(bookings, null); return; }
        api.getBookings((result, error) -> {
            bookings.clear(); if (result != null) bookings.addAll(result);
            callback.complete(result, error);
        });
    }
    public void toggleFavorite(Event event, ApiClient.Callback<Boolean> callback) {
        boolean add = !isFavorite(event.id);
        api.setFavorite(event.id, add, (result, error) -> {
            if (error == null) loadFavorites((ignored, failure) -> callback.complete(result, failure));
            else callback.complete(null, error);
        });
    }
    public void book(Event event, int quantity, ApiClient.Callback<TicketBooking> callback) {
        api.createBooking(event.id, quantity, callback);
    }
    public void getPoster(String url, ApiClient.Callback<android.graphics.Bitmap> callback) {
        api.getPoster(url, callback);
    }
    public void getProfile(ApiClient.Callback<JSONObject> callback) { api.getProfile(callback); }

    public void authenticate(boolean signup, String name, String email, String password, ApiClient.Callback<JSONObject> callback) {
        ApiClient.Callback<JSONObject> finish = (response, error) -> {
            if (error != null || response == null) { callback.complete(response, error); return; }
            JSONObject user = response.optJSONObject("user");
            if (user != null && !"GUEST".equalsIgnoreCase(user.optString("role", "GUEST"))) {
                callback.complete(null, "This account belongs to an organizer. Sign in on the website."); return;
            }
            if (!response.isNull("accessToken") && !response.optString("accessToken").isEmpty())
                session.save(response);
            callback.complete(response, null);
        };
        if (signup) api.signup(name, email, password, finish);
        else api.login(email, password, finish);
    }

    public void logout() {
        session.clear(); favorites.clear(); bookings.clear();
    }
    public void close() { api.shutdown(); }
}
