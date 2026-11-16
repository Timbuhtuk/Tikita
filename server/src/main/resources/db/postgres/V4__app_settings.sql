CREATE TABLE ${tikitadb}.app_settings (
    key text PRIMARY KEY,
    value text NOT NULL
);
ALTER TABLE ${tikitadb}.app_settings ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON ${tikitadb}.app_settings FROM PUBLIC, anon, authenticated;
