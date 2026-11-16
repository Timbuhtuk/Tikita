package com.tikita.server;

import org.springframework.beans.factory.config.BeanFactoryPostProcessor;
import org.springframework.boot.ApplicationRunner;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.env.Environment;
import org.springframework.jdbc.core.JdbcTemplate;
import java.nio.file.Files;
import java.nio.file.Path;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.Statement;
import java.util.Properties;

@Configuration
public class DemoDatabaseGuard {
    @Bean
    static BeanFactoryPostProcessor demoDatabasePreflight(Environment environment) {
        return factory -> {
            boolean demo = environment.getProperty("tikita.demo-mode", Boolean.class, false);
            boolean supabase = java.util.Arrays.asList(environment.getActiveProfiles()).contains("supabase");
            if (supabase && !demo && !"tikita".equals(environment.getProperty("tikita.schema", "tikita")))
                throw new IllegalStateException("The regular Supabase profile must use the private tikita schema.");
            if (!demo) return;
            if (supabase) {
                String url = environment.getProperty("spring.datasource.url", "");
                String user = environment.getProperty("spring.datasource.username", "");
                String password = environment.getProperty("spring.datasource.password", "");
                String schema = environment.getProperty("tikita.schema", "");
                validateSupabaseDemoSettings(url, user, schema);
                validateExistingSupabaseDemo(url, user, password, schema);
            } else validate(true, environment.getProperty("tikita.db-path", "./tikita.db"));
        };
    }

    static void validateSupabaseDemoSettings(String url, String user, String schema) {
        if (!"tikita_demo".equals(schema) || !"postgres.kwmpiwtjormbwsdwvgyw".equals(user)
                || url == null || !url.startsWith("jdbc:postgresql://")
                || !url.contains(".pooler.supabase.com:5432/")
                || !url.matches("(?i).*([?&]sslmode=(require|verify-full))(&.*)?$"))
            throw new IllegalStateException("Supabase demo requires the dedicated tikita_demo schema in the approved project via the TLS session pooler.");
    }

    private static void validateExistingSupabaseDemo(String url, String user, String password, String schema) {
        try {
            Class.forName("org.postgresql.Driver");
            Properties credentials = new Properties();
            credentials.setProperty("user", user);
            credentials.setProperty("password", password);
            credentials.setProperty("sslmode", "require");
            try (Connection connection = DriverManager.getConnection(url, credentials);
                 PreparedStatement exists = connection.prepareStatement("SELECT EXISTS (SELECT 1 FROM pg_namespace WHERE nspname=?)")) {
                exists.setString(1, schema);
                try (ResultSet result = exists.executeQuery()) {
                    result.next();
                    if (!result.getBoolean(1)) return;
                }
                try (Statement markerQuery = connection.createStatement();
                     ResultSet marker = markerQuery.executeQuery("SELECT value FROM tikita_demo.app_settings WHERE key='mode'")) {
                    if (!marker.next() || !"demo".equals(marker.getString(1)))
                        throw new IllegalStateException("Existing Supabase schema is not marked as a Tikita demo schema.");
                }
            }
        } catch (IllegalStateException error) { throw error; }
        catch (Exception error) {
            throw new IllegalStateException("Could not verify the isolated Supabase demo schema before startup.", error);
        }
    }

    static void validate(boolean demoMode, String databasePath) {
        if (!demoMode) return;
        Path path = Path.of(databasePath).toAbsolutePath().normalize();
        Path defaultPath = Path.of("./tikita.db").toAbsolutePath().normalize();
        if (path.equals(defaultPath) || !path.getFileName().toString().endsWith(".demo.db"))
            throw new IllegalStateException("Demo mode requires a separate TIKITA_DB_PATH ending in .demo.db.");
        if (!Files.exists(path)) return;
        try {
            Class.forName("org.sqlite.JDBC");
            try (Connection connection = DriverManager.getConnection("jdbc:sqlite:" + path);
                 Statement statement = connection.createStatement();
                 ResultSet marker = statement.executeQuery("SELECT value FROM app_settings WHERE key='mode'")) {
                if (!marker.next() || !"demo".equals(marker.getString(1)))
                    throw new IllegalStateException("Existing SQLite file is not marked as a Tikita demo database.");
            }
        } catch (IllegalStateException error) { throw error; }
        catch (Exception error) {
            throw new IllegalStateException("Existing SQLite file is not marked as a Tikita demo database.", error);
        }
    }

    @Bean
    ApplicationRunner markDemoDatabase(Environment environment, JdbcTemplate db) {
        return args -> {
            if (environment.getProperty("tikita.demo-mode", Boolean.class, false))
                db.update("INSERT INTO app_settings(key,value) VALUES ('mode','demo') ON CONFLICT(key) DO NOTHING");
        };
    }
}
