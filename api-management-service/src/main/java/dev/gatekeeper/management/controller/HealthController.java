package dev.gatekeeper.management.controller;

import dev.gatekeeper.management.dto.responseDto.HealthResponse;
import dev.gatekeeper.management.service.HealthService;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.time.LocalDateTime;

@RestController
@RequestMapping("/health")
public class HealthController {

    private final String serviceName;
    private final String serviceDescription;

    private final HealthService healthService;

    public HealthController(@Value("${info.app.name}") String serviceName,
                            @Value("${info.app.description}") String serviceDescription,
                            HealthService healthService) {
        this.serviceName = serviceName;
        this.serviceDescription = serviceDescription;
        this.healthService = healthService;
    }

    @GetMapping
    public ResponseEntity<HealthResponse> health() {
        String dbStatus = healthService.getDbHealth();
        return ResponseEntity.ok(
                new HealthResponse(serviceName, serviceDescription, "Up", dbStatus, LocalDateTime.now())
        );
    }
}
