package com.tikita.app;

import android.content.Context;
import android.content.SharedPreferences;
import org.json.JSONObject;

public class SessionStore {
    private final SharedPreferences preferences;

    public SessionStore(Context context) {
        preferences = context.getSharedPreferences("tikita_session", Context.MODE_PRIVATE);
    }

    public boolean isSignedIn() {
        return !accessToken().isEmpty() || !refreshToken().isEmpty();
    }

    public String accessToken() { return preferences.getString("accessToken", ""); }
    public String refreshToken() { return preferences.getString("refreshToken", ""); }
    public String name() { return preferences.getString("name", ""); }
    public String email() { return preferences.getString("email", ""); }

    public void save(JSONObject response) {
        JSONObject user = response.optJSONObject("user");
        SharedPreferences.Editor edit = preferences.edit()
                .putString("accessToken", response.isNull("accessToken") ? "" : response.optString("accessToken"))
                .putString("refreshToken", response.isNull("refreshToken") ? "" : response.optString("refreshToken"));
        if (user != null) {
            edit.putString("name", user.optString("name"));
            edit.putString("email", user.optString("email"));
        }
        edit.apply();
    }

    public void clear() { preferences.edit().clear().apply(); }
}
