package com.tikita.server;

import org.junit.jupiter.api.Test;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.web.servlet.config.annotation.CorsRegistry;
import org.springframework.web.cors.CorsConfiguration;
import java.util.Map;
import static org.junit.jupiter.api.Assertions.*;

class WebConfigTest {
    static class InspectableCorsRegistry extends CorsRegistry {
        Map<String, CorsConfiguration> configurations() { return getCorsConfigurations(); }
    }

    @Test void allowsNgrokHeaderOnApiPreflight() {
        WebConfig config = new WebConfig();
        ReflectionTestUtils.setField(config, "origin", "https://example.github.io");
        InspectableCorsRegistry registry = new InspectableCorsRegistry();
        config.addCorsMappings(registry);
        assertTrue(registry.configurations().get("/api/**").getAllowedHeaders()
                .contains("ngrok-skip-browser-warning"));
    }
}
