package com.tikita.server;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.mock.web.MockHttpServletRequest;
import java.util.Map;
import static org.junit.jupiter.api.Assertions.*;

@SpringBootTest(properties = {
        "tikita.demo-mode=true",
        "tikita.db-path=./build/test-auth.demo.db"
})
@ActiveProfiles("default")
class DemoAuthTest {
    @Autowired AuthService auth;
    @Autowired JdbcTemplate db;

    @Test void demoCreatesOrReusesOrganizerAndIssuesNormalSession() {
        Map<String, Object> first = auth.demo();
        Map<String, Object> second = auth.demo();
        assertNotEquals(first.get("accessToken"), second.get("accessToken"));
        assertEquals(false, first.get("confirmationRequired"));
        MockHttpServletRequest request = new MockHttpServletRequest();
        request.addHeader("Authorization", "Bearer " + first.get("accessToken"));
        assertEquals("ORGANIZER", auth.require(request, "ORGANIZER").role());
        assertEquals(1, db.queryForObject("SELECT count(*) FROM profiles WHERE email='demo-organizer@tikita.invalid'", Integer.class));
        assertEquals("demo", db.queryForObject("SELECT value FROM app_settings WHERE key='mode'", String.class));
        assertThrows(ApiError.class, () -> auth.login("demo-organizer@tikita.invalid", "some-password"));
    }
}
