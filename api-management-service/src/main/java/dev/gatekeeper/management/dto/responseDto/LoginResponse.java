package dev.gatekeeper.management.dto.responseDto;

import lombok.AllArgsConstructor;
import lombok.Getter;

@Getter
@AllArgsConstructor
public class LoginResponse {
    private final String token;
    private final String tokenType;
    private final Long expiresInSeconds;
    private final String role;
    private final Long organizationId;
}
