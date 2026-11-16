package com.tikita.server;

import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.*;

class DemoDatabaseGuardTest {
    private static final String URL = "jdbc:postgresql://aws-0-example.pooler.supabase.com:5432/postgres?sslmode=require";

    @Test void permitsOnlyApprovedProjectAndDedicatedTlsSchema() {
        assertDoesNotThrow(() -> DemoDatabaseGuard.validateSupabaseDemoSettings(
                URL, "postgres.kwmpiwtjormbwsdwvgyw", "tikita_demo"));
        assertThrows(IllegalStateException.class, () -> DemoDatabaseGuard.validateSupabaseDemoSettings(
                URL, "postgres.otherproject", "tikita_demo"));
        assertThrows(IllegalStateException.class, () -> DemoDatabaseGuard.validateSupabaseDemoSettings(
                URL, "postgres.kwmpiwtjormbwsdwvgyw", "tikita"));
        assertThrows(IllegalStateException.class, () -> DemoDatabaseGuard.validateSupabaseDemoSettings(
                URL.replace("sslmode=require", "sslmode=disable"), "postgres.kwmpiwtjormbwsdwvgyw", "tikita_demo"));
        assertThrows(IllegalStateException.class, () -> DemoDatabaseGuard.validateSupabaseDemoSettings(
                URL.replace(":5432/", ":6543/"), "postgres.kwmpiwtjormbwsdwvgyw", "tikita_demo"));
    }
}
