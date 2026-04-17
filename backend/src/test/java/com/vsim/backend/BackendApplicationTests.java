package com.vsim.backend;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import jakarta.websocket.ClientEndpoint;
import jakarta.websocket.ContainerProvider;
import jakarta.websocket.OnMessage;
import jakarta.websocket.Session;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.web.client.TestRestTemplate;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.test.annotation.DirtiesContext;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpMethod;
import org.springframework.http.MediaType;

import java.net.URI;
import java.util.List;
import java.util.Map;
import java.util.concurrent.CopyOnWriteArrayList;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.TimeUnit;

import static org.assertj.core.api.Assertions.assertThat;

@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
@DirtiesContext(classMode = DirtiesContext.ClassMode.AFTER_EACH_TEST_METHOD)
@ActiveProfiles("test")
class BackendApplicationTests {

    @LocalServerPort
    private int port;

    @Autowired
    private TestRestTemplate restTemplate;

    @Autowired
    private ObjectMapper objectMapper;

    private Session webSocketSession;

    @AfterEach
    void tearDown() throws Exception {
        if (webSocketSession != null && webSocketSession.isOpen()) {
            webSocketSession.close();
        }
    }

    @Test
    void shouldListConversations() {
        JsonNode payload = restTemplate.exchange(
            "http://localhost:" + port + "/api/v1/conversations",
            HttpMethod.GET,
            new HttpEntity<>(headers("mock_token_u_10001")),
            JsonNode.class
        ).getBody();

        assertThat(payload.path("code").asInt()).isEqualTo(0);
        assertThat(payload.path("data").path("items")).hasSize(5);
        assertThat(payload.path("data").path("items").get(0).path("conversation_id").asText()).isEqualTo("c_1003");
    }

    @Test
    void shouldBeIdempotentWhenSendingSameTextMessage() {
        HttpEntity<Map<String, Object>> entity = new HttpEntity<>(
            Map.of(
                "client_msg_id", "client_test_java_001",
                "conversation_id", "c_1001",
                "text", "到时见。"
            ),
            headers("mock_token_u_10001")
        );

        JsonNode first = restTemplate.postForObject(
            "http://localhost:" + port + "/api/v1/messages/text",
            entity,
            JsonNode.class
        );
        JsonNode second = restTemplate.postForObject(
            "http://localhost:" + port + "/api/v1/messages/text",
            entity,
            JsonNode.class
        );

        assertThat(first.path("data").path("message_id").asText()).isEqualTo(second.path("data").path("message_id").asText());
        assertThat(first.path("data").path("seq").asLong()).isEqualTo(second.path("data").path("seq").asLong());
    }

    @Test
    void shouldReceiveWsEventWhenRemoteUserSendsMessage() throws Exception {
        CountDownLatch latch = new CountDownLatch(1);
        CopyOnWriteArrayList<JsonNode> received = new CopyOnWriteArrayList<>();

        webSocketSession = ContainerProvider.getWebSocketContainer().connectToServer(
            new WsTestClient(objectMapper, received, latch),
            URI.create("ws://localhost:" + port + "/ws?token=mock_token_u_10001")
        );

        restTemplate.postForObject(
            "http://localhost:" + port + "/api/v1/messages/text",
            new HttpEntity<>(
                Map.of(
                    "client_msg_id", "client_remote_java_001",
                    "conversation_id", "c_1001",
                    "text", "到时见。☕️"
                ),
                headers("mock_token_u_2001")
            ),
            JsonNode.class
        );

        assertThat(latch.await(3, TimeUnit.SECONDS)).isTrue();

        JsonNode messageNew = received.stream()
            .filter(node -> "message.new".equals(node.path("event").asText()))
            .findFirst()
            .orElseThrow();

        JsonNode updated = received.stream()
            .filter(node -> "conversation.updated".equals(node.path("event").asText()))
            .findFirst()
            .orElseThrow();

        assertThat(messageNew.path("data").path("conversation_id").asText()).isEqualTo("c_1001");
        assertThat(messageNew.path("data").path("message").path("sender_user_id").asText()).isEqualTo("u_2001");
        assertThat(updated.path("data").path("unread_count").asInt()).isEqualTo(3);
    }

    private HttpHeaders headers(String token) {
        HttpHeaders headers = new HttpHeaders();
        headers.setBearerAuth(token);
        headers.setContentType(MediaType.APPLICATION_JSON);
        return headers;
    }

    @ClientEndpoint
    public static class WsTestClient {

        private final ObjectMapper objectMapper;
        private final List<JsonNode> received;
        private final CountDownLatch latch;

        public WsTestClient(ObjectMapper objectMapper, List<JsonNode> received, CountDownLatch latch) {
            this.objectMapper = objectMapper;
            this.received = received;
            this.latch = latch;
        }

        @OnMessage
        public void onMessage(String payload) throws Exception {
            JsonNode node = objectMapper.readTree(payload);
            received.add(node);
            if ("message.new".equals(node.path("event").asText())) {
                latch.countDown();
            }
        }
    }
}
