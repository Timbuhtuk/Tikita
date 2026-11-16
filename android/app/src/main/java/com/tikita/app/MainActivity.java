package com.tikita.app;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.Intent;
import android.graphics.Bitmap;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.net.Uri;
import android.os.Bundle;
import android.text.InputType;
import android.view.Gravity;
import android.view.View;
import android.widget.Button;
import android.widget.EditText;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;

import com.google.zxing.BarcodeFormat;
import com.google.zxing.MultiFormatWriter;
import com.google.zxing.common.BitMatrix;

import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

public class MainActivity extends Activity {
    private static final int BLACK = Color.rgb(5, 5, 5), PANEL = Color.rgb(28, 28, 28);
    private static final int LINE = Color.rgb(56, 56, 56), MUTED = Color.rgb(153, 153, 153), WHITE = Color.WHITE;
    private GuestViewModel model;
    private String tab = "Discover";
    private Event selectedEvent;
    private Event pendingBooking;
    private Event pendingFavorite;
    private int pendingQuantity;
    private long screenToken;
    private Runnable backAction;
    private LinearLayout root, content;
    private final Map<String, Bitmap> posters = new HashMap<>();

    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        getWindow().setStatusBarColor(BLACK);
        getWindow().setNavigationBarColor(BLACK);
        model = new GuestViewModel(this);
        showTab("Discover");
    }

    @Override public void onBackPressed() {
        if (backAction != null) backAction.run();
        else if (!tab.equals("Discover")) showTab("Discover");
        else super.onBackPressed();
    }
    @Override protected void onDestroy() { model.close(); super.onDestroy(); }

    private int dp(int value) { return (int) (value * getResources().getDisplayMetrics().density + 0.5f); }
    private GradientDrawable background(int color, int radius) {
        GradientDrawable shape = new GradientDrawable();
        shape.setColor(color);
        shape.setCornerRadius(dp(radius));
        shape.setStroke(dp(1), LINE);
        return shape;
    }
    private LinearLayout column() { LinearLayout box = new LinearLayout(this); box.setOrientation(LinearLayout.VERTICAL); return box; }
    private LinearLayout row() { LinearLayout box = new LinearLayout(this); box.setOrientation(LinearLayout.HORIZONTAL); box.setGravity(Gravity.CENTER_VERTICAL); return box; }
    private void gap(LinearLayout box, int height) { box.addView(new View(this), new LinearLayout.LayoutParams(1, dp(height))); }
    private TextView text(String value, int size, int color, boolean bold) {
        TextView view = new TextView(this);
        view.setText(value); view.setTextColor(color); view.setTextSize(size);
        if (bold) view.setTypeface(Typeface.DEFAULT, Typeface.BOLD);
        return view;
    }
    private void addText(LinearLayout box, String value, int size, int color, boolean bold) {
        box.addView(text(value, size, color, bold));
    }
    private Button button(String value, boolean primary, Runnable action) {
        Button result = new Button(this);
        result.setText(value); result.setTextSize(14); result.setAllCaps(false);
        result.setTextColor(primary ? BLACK : WHITE);
        result.setBackground(background(primary ? WHITE : PANEL, 24));
        result.setOnClickListener(v -> action.run());
        return result;
    }
    private void fullButton(LinearLayout box, String label, boolean primary, Runnable action) {
        box.addView(button(label, primary, action), new LinearLayout.LayoutParams(-1, dp(50)));
    }
    private EditText field(LinearLayout box, String hint, String value, int inputType) {
        EditText edit = new EditText(this);
        edit.setSingleLine(true); edit.setHint(hint); edit.setText(value);
        edit.setTextColor(WHITE); edit.setHintTextColor(MUTED); edit.setInputType(inputType);
        edit.setPadding(dp(14), dp(8), dp(14), dp(8)); edit.setBackground(background(PANEL, 10));
        box.addView(edit, new LinearLayout.LayoutParams(-1, dp(50))); gap(box, 10);
        return edit;
    }
    private String value(EditText field) { return field.getText().toString().trim(); }
    private void notice(String message) { Toast.makeText(this, message, Toast.LENGTH_LONG).show(); }

    private void page(String title, Runnable back) {
        screenToken++;
        backAction = back;
        root = column(); root.setBackgroundColor(BLACK);
        LinearLayout header = row(); header.setPadding(dp(16), dp(14), dp(16), dp(10));
        if (back != null) header.addView(button("‹", false, back), new LinearLayout.LayoutParams(dp(48), dp(46)));
        TextView heading = text(title, 22, WHITE, true); heading.setPadding(dp(8), 0, 0, 0);
        header.addView(heading); root.addView(header);
        ScrollView scroll = new ScrollView(this); scroll.setFillViewport(true);
        content = column(); content.setPadding(dp(18), dp(18), dp(18), dp(26));
        scroll.addView(content); root.addView(scroll, new LinearLayout.LayoutParams(-1, 0, 1));
        setContentView(root);
    }
    private void bottomTabs() {
        LinearLayout tabs = row(); tabs.setPadding(dp(5), dp(5), dp(5), dp(7)); tabs.setBackgroundColor(PANEL);
        for (String label : new String[]{"Discover", "Saved", "Tickets", "Account"}) {
            Button item = button(label, label.equals(tab), () -> showTab(label));
            item.setMinWidth(0); item.setMinimumWidth(0); item.setPadding(0, 0, 0, 0); item.setTextSize(11);
            LinearLayout.LayoutParams size = new LinearLayout.LayoutParams(0, dp(48), 1);
            size.setMargins(dp(2), 0, dp(2), 0); tabs.addView(item, size);
        }
        root.addView(tabs);
    }

    private void showTab(String selected) {
        tab = selected; page(selected, null);
        switch (selected) {
            case "Saved": saved(); break;
            case "Tickets": tickets(); break;
            case "Account": account(); break;
            default: discover(); break;
        }
        bottomTabs();
    }

    private void discover() {
        fullButton(content, "⌖  " + model.city + "  ▾", false,
                () -> choose("City", model.cities, city -> { model.setFilters(city, model.category, model.query); showTab("Discover"); }));
        gap(content, 20); addText(content, "Go out?", 42, WHITE, true);
        addText(content, "Find your next night out.", 14, MUTED, false); gap(content, 18);
        fullButton(content, model.query.isEmpty() ? "Search artists, events or venues" : "Search · " + model.query,
                false, this::search); gap(content, 10);
        fullButton(content, "Category · " + model.category, false,
                () -> choose("Category", model.categories, category -> { model.setFilters(model.city, category, model.query); showTab("Discover"); }));
        gap(content, 12); listeningSection(); gap(content, 14);
        LinearLayout list = column(); content.addView(list);
        addText(list, "Loading events…", 14, MUTED, false);
        long token = screenToken;
        if (model.session.isSignedIn()) model.loadFavorites((ignored, error) -> fetchDiscover(list, token));
        else fetchDiscover(list, token);
    }
    private void fetchDiscover(LinearLayout list, long token) {
        model.loadEvents((events, error) -> {
            if (screenToken != token) return;
            list.removeAllViews();
            if (error != null) { showError(list, error, () -> showTab("Discover")); return; }
            if (events == null || events.isEmpty()) {
                addText(list, "No events here. Try another city or category.", 15, MUTED, false); return;
            }
            if (model.listeningDemo) {
                addText(list, "Picked for your playlists", 19, WHITE, true); gap(list, 10);
                int matches = 0;
                for (Event event : events) if (event.category.equals("Indie") || event.category.equals("Electronic")) {
                    compactEvent(list, event); matches++;
                }
                if (matches == 0) addText(list, "No matching events here yet.", 12, MUTED, false);
                gap(list, 18);
            }
            for (Event event : events) eventCard(list, event);
            addText(list, "Events and tickets come from the Tikita server.", 11, MUTED, false);
        });
    }
    private void listeningSection() {
        fullButton(content, model.listeningDemo ? "♫  Indie + Electronic demo profile · Disconnect" : "♫  Find parties for your playlists",
                false, () -> { model.setListeningDemo(!model.listeningDemo); showTab("Discover"); });
    }
    private void compactEvent(LinearLayout parent, Event event) {
        fullButton(parent, event.title + " · " + event.category, false, () -> showEvent(event)); gap(parent, 8);
    }
    private void search() {
        EditText input = new EditText(this); input.setSingleLine(true); input.setText(model.query); input.setHint("Search events");
        new AlertDialog.Builder(this).setTitle("Search events").setView(input)
                .setPositiveButton("Search", (dialog, which) -> { model.setFilters(model.city, model.category, value(input)); showTab("Discover"); })
                .setNeutralButton("Clear", (dialog, which) -> { model.setFilters(model.city, model.category, ""); showTab("Discover"); })
                .setNegativeButton("Cancel", null).show();
    }

    private void eventCard(LinearLayout parent, Event event) {
        LinearLayout card = column(); card.setPadding(dp(15), dp(15), dp(15), dp(15)); card.setBackground(background(PANEL, 14));
        addPoster(card, event, 180); gap(card, 10);
        addText(card, event.title, 18, WHITE, true);
        addText(card, event.city + " · " + event.venue + " · " + event.formattedDate(), 12, MUTED, false);
        gap(card, 5); addText(card, event.priceRon + " RON", 13, WHITE, true);
        card.setOnClickListener(v -> showEvent(event));
        parent.addView(card); gap(parent, 17);
    }
    private void addPoster(LinearLayout parent, Event event, int height) {
        if (event.posterUrl != null && !event.posterUrl.isEmpty()) {
            ImageView image = new ImageView(this); image.setScaleType(ImageView.ScaleType.CENTER_CROP);
            image.setBackground(background(LINE, 12));
            parent.addView(image, new LinearLayout.LayoutParams(-1, dp(height)));
            Bitmap cached = posters.get(event.posterUrl);
            if (cached != null) image.setImageBitmap(cached);
            else model.getPoster(event.posterUrl, (bitmap, error) -> {
                if (bitmap != null && image.getParent() != null) {
                    posters.put(event.posterUrl, bitmap); image.setImageBitmap(bitmap);
                }
            });
        } else {
            TextView art = text("✳\n" + event.title.toUpperCase(Locale.ROOT), 28, WHITE, true);
            art.setGravity(Gravity.BOTTOM); art.setPadding(dp(18), dp(18), dp(18), dp(18));
            art.setBackground(background(LINE, 12));
            parent.addView(art, new LinearLayout.LayoutParams(-1, dp(height)));
        }
    }
    private void showEvent(Event event) {
        selectedEvent = event; page(event.title, () -> showTab(tab));
        addPoster(content, event, 230); gap(content, 16);
        addText(content, event.title, 26, WHITE, true); gap(content, 7);
        addText(content, event.formattedDate() + " · " + event.city + " · " + event.venue, 13, MUTED, false);
        gap(content, 16); addText(content, event.description, 15, WHITE, false); gap(content, 18);
        fullButton(content, model.isFavorite(event.id) ? "♥  Remove from saved" : "♡  Save event", false,
                () -> favorite(event)); gap(content, 10);
        fullButton(content, "View venue map and directions", false, () -> map(event)); gap(content, 12);
        fullButton(content, "Get tickets · " + event.priceRon + " RON each", true, () -> quantity(event));
        gap(content, 12); addText(content, "Demo reservation · no payment is processed", 11, MUTED, false);
    }
    private void favorite(Event event) {
        if (!model.session.isSignedIn()) { pendingFavorite = event; showAuth(false); return; }
        model.toggleFavorite(event, (result, error) -> {
            if (error != null) notice(error);
            else showEvent(event);
        });
    }
    private void map(Event event) {
        Uri location = Uri.parse("geo:0,0?q=" + Uri.encode(event.venue + ", " + event.city + ", Romania"));
        Intent intent = new Intent(Intent.ACTION_VIEW, location);
        if (intent.resolveActivity(getPackageManager()) != null) startActivity(intent);
        else notice("No map application is installed.");
    }
    private void quantity(Event event) {
        int max = Math.min(8, Math.max(0, event.capacity));
        if (max == 0) { notice("No tickets are available."); return; }
        String[] options = new String[max];
        for (int q = 0; q < max; q++) options[q] = (q + 1) + " ticket(s) · " + event.priceRon * (q + 1) + " RON";
        new AlertDialog.Builder(this).setTitle("Choose ticket quantity").setItems(options, (dialog, selected) -> {
            if (model.session.isSignedIn()) checkout(event, selected + 1);
            else { pendingBooking = event; pendingQuantity = selected + 1; showAuth(false); }
        }).show();
    }
    private void checkout(Event event, int quantity) {
        page("Reserve tickets", () -> showEvent(event));
        addText(content, "One last step", 26, WHITE, true); gap(content, 15);
        addText(content, event.title, 19, WHITE, true); gap(content, 6);
        addText(content, quantity + " ticket(s) · " + event.formattedDate(), 13, MUTED, false); gap(content, 14);
        addText(content, "Total  " + event.priceRon * quantity + " RON", 20, WHITE, true); gap(content, 20);
        Button reserve = button("Reserve demo tickets", true, () -> { });
        reserve.setOnClickListener(v -> {
            reserve.setEnabled(false); reserve.setText("Issuing ticket…");
            model.book(event, quantity, (booking, error) -> {
                reserve.setEnabled(true); reserve.setText("Reserve demo tickets");
                if (error != null) { notice(error); return; }
                pendingBooking = null; showTicket(booking);
            });
        });
        content.addView(reserve, new LinearLayout.LayoutParams(-1, dp(50))); gap(content, 14);
        addText(content, "No card is charged. This demo booking is saved on the server.", 12, MUTED, false);
    }

    private void saved() {
        addText(content, "Saved events", 30, WHITE, true); gap(content, 20);
        if (!model.session.isSignedIn()) { signInPrompt("Sign in to sync your saved events."); return; }
        LinearLayout list = column(); content.addView(list); addText(list, "Loading saved events…", 14, MUTED, false);
        long token = screenToken;
        model.loadFavorites((events, error) -> {
            if (screenToken != token) return;
            list.removeAllViews();
            if (error != null) { showError(list, error, () -> showTab("Saved")); return; }
            if (events == null || events.isEmpty()) addText(list, "Keep the good ones close. Save an event to see it here.", 14, MUTED, false);
            else for (Event event : events) eventCard(list, event);
        });
    }
    private void tickets() {
        addText(content, "Your tickets", 30, WHITE, true); gap(content, 20);
        if (!model.session.isSignedIn()) { signInPrompt("Sign in to view your tickets."); return; }
        LinearLayout list = column(); content.addView(list); addText(list, "Loading tickets…", 14, MUTED, false);
        long token = screenToken;
        model.loadBookings((bookings, error) -> {
            if (screenToken != token) return;
            list.removeAllViews();
            if (error != null) { showError(list, error, () -> showTab("Tickets")); return; }
            if (bookings == null || bookings.isEmpty()) addText(list, "Your calendar is still open. Find an event and reserve demo tickets.", 14, MUTED, false);
            else for (TicketBooking booking : bookings) {
                fullButton(list, booking.eventTitle + " · " + booking.quantity + " ticket(s) · " + booking.totalRon + " RON",
                        false, () -> showTicket(booking)); gap(list, 10);
            }
        });
    }
    private void showTicket(TicketBooking booking) {
        page("Your ticket", () -> showTab("Tickets"));
        LinearLayout pass = column(); pass.setPadding(dp(20), dp(20), dp(20), dp(20)); pass.setBackground(background(WHITE, 18));
        addText(pass, "TIKITA ENTRY", 11, BLACK, true); gap(pass, 7);
        addText(pass, booking.eventTitle, 22, BLACK, true); gap(pass, 18);
        try {
            BitMatrix bits = new MultiFormatWriter().encode(booking.ticketCode, BarcodeFormat.QR_CODE, 350, 350);
            Bitmap bitmap = Bitmap.createBitmap(350, 350, Bitmap.Config.ARGB_8888);
            for (int y = 0; y < 350; y++) for (int x = 0; x < 350; x++) bitmap.setPixel(x, y, bits.get(x, y) ? BLACK : WHITE);
            ImageView qr = new ImageView(this); qr.setImageBitmap(bitmap);
            pass.addView(qr, new LinearLayout.LayoutParams(dp(200), dp(200)));
        } catch (Exception error) { addText(pass, "QR unavailable. Show your ticket code instead.", 12, BLACK, false); }
        gap(pass, 14); addText(pass, booking.quantity + " ticket(s) · " + booking.totalRon + " RON", 14, BLACK, true);
        gap(pass, 6); addText(pass, booking.ticketCode, 12, BLACK, false);
        gap(pass, 9); addText(pass, booking.status.equals("CHECKED_IN") ? "CHECKED IN" : "DEMO PASS · SERVER CHECK-IN", 10, Color.DKGRAY, true);
        content.addView(pass); gap(content, 16);
        addText(content, "This QR is checked against the Tikita server by the event organizer.", 12, MUTED, false);
    }

    private void account() {
        addText(content, "Your account", 30, WHITE, true); gap(content, 18);
        if (!model.session.isSignedIn()) { signInPrompt("Sign in to save plans and keep tickets together."); return; }
        addText(content, model.session.name().isEmpty() ? "Guest" : model.session.name(), 20, WHITE, true);
        addText(content, model.session.email(), 14, MUTED, false); gap(content, 22);
        LinearLayout profile = column(); content.addView(profile);
        long token = screenToken;
        model.getProfile((user, error) -> {
            if (screenToken != token) return;
            profile.removeAllViews();
            if (error != null) { addText(profile, error, 12, MUTED, false); return; }
            addText(profile, "Profile · " + user.optString("role", "GUEST"), 13, MUTED, false);
        });
        gap(content, 20); fullButton(content, "Sign out", false, () -> { model.logout(); showTab("Discover"); });
        gap(content, 20); addText(content, "Connected to " + model.apiBaseUrl(), 11, MUTED, false);
    }
    private void signInPrompt(String message) {
        addText(content, message, 15, MUTED, false); gap(content, 20);
        fullButton(content, "Sign in", true, () -> showAuth(false)); gap(content, 10);
        fullButton(content, "Create guest account", false, () -> showAuth(true));
    }
    private void showAuth(boolean signup) {
        page(signup ? "Create guest account" : "Sign in", () -> {
            if (pendingBooking != null) showEvent(pendingBooking);
            else if (pendingFavorite != null) showEvent(pendingFavorite);
            else showTab("Account");
        });
        addText(content, signup ? "A night out starts here" : "Welcome back", 28, WHITE, true); gap(content, 15);
        EditText name = signup ? field(content, "Full name", "", InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_CAP_WORDS) : null;
        EditText email = field(content, "Email address", "", InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS);
        EditText password = field(content, "Password", "", InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_VARIATION_PASSWORD);
        Button submit = button(signup ? "Create account" : "Sign in", true, () -> { });
        submit.setOnClickListener(v -> {
            String displayName = name == null ? "" : value(name);
            if ((signup && displayName.length() < 2) || !value(email).matches("[^@ ]+@[^@ ]+\\.[^@ ]+") || value(password).length() < (signup ? 8 : 1)) {
                notice("Enter a valid name, email and password (8+ characters for sign-up)."); return;
            }
            submit.setEnabled(false); submit.setText("Connecting…");
            model.authenticate(signup, displayName, value(email), value(password), (response, error) -> {
                submit.setEnabled(true); submit.setText(signup ? "Create account" : "Sign in");
                if (error != null) { notice(error); return; }
                if (response.optBoolean("confirmationRequired") || !model.session.isSignedIn()) {
                    pendingBooking = null; pendingFavorite = null;
                    new AlertDialog.Builder(this).setTitle("Check your email")
                            .setMessage("Confirm your account, then return to sign in.")
                            .setPositiveButton("Sign in", (dialog, which) -> showAuth(false)).show();
                    return;
                }
                if (pendingFavorite != null) {
                    Event event = pendingFavorite; pendingFavorite = null;
                    model.toggleFavorite(event, (done, failure) -> { if (failure != null) notice(failure); showEvent(event); });
                } else if (pendingBooking != null) {
                    Event event = pendingBooking; int count = pendingQuantity; pendingBooking = null;
                    checkout(event, count);
                } else showTab("Account");
            });
        });
        content.addView(submit, new LinearLayout.LayoutParams(-1, dp(50))); gap(content, 12);
        fullButton(content, signup ? "Already have an account? Sign in" : "New to Tikita? Create an account", false,
                () -> showAuth(!signup)); gap(content, 16);
        addText(content, "Your identity is verified by the Tikita server. No SMS or payment is sent.", 12, MUTED, false);
    }

    private void showError(LinearLayout list, String message, Runnable retry) {
        addText(list, message, 14, MUTED, false); gap(list, 12); fullButton(list, "Retry", false, retry);
    }
    private void choose(String title, List<String> options, java.util.function.Consumer<String> selected) {
        new AlertDialog.Builder(this).setTitle(title).setItems(options.toArray(new String[0]),
                (dialog, index) -> selected.accept(options.get(index))).show();
    }
}
