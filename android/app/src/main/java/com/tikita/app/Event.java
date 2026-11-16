package com.tikita.app;

import org.json.JSONObject;

import java.time.OffsetDateTime;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.Locale;

public class Event {
    public final String id;
    public final String title;
    public final String city;
    public final String venue;
    public final String startsAt;
    public final int priceRon;
    public final String category;
    public final String tag;
    public final String description;
    public final int capacity;
    public final String posterUrl;

    public Event(String id, String title, String city, String venue, String startsAt, int priceRon,
                 String category, String tag, String description, int capacity, String posterUrl) {
        this.id = id;
        this.title = title;
        this.city = city;
        this.venue = venue;
        this.startsAt = startsAt;
        this.priceRon = priceRon;
        this.category = category;
        this.tag = tag;
        this.description = description;
        this.capacity = capacity;
        this.posterUrl = posterUrl;
    }

    public static Event fromJson(JSONObject json) {
        return new Event(json.optString("id"), json.optString("title"), json.optString("city"),
                json.optString("venue"), json.optString("startsAt"), json.optInt("priceRon"),
                json.optString("category"), json.optString("tag"), json.optString("description"),
                json.optInt("capacity"), json.isNull("posterUrl") ? "" : json.optString("posterUrl", ""));
    }

    public String formattedDate() {
        try {
            return OffsetDateTime.parse(startsAt).atZoneSameInstant(ZoneId.systemDefault())
                    .format(DateTimeFormatter.ofPattern("EEE, d MMM yyyy · HH:mm", Locale.ENGLISH));
        } catch (Exception ignored) {
            return startsAt;
        }
    }
}
