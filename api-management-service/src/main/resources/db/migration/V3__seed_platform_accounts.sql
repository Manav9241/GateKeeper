INSERT INTO management_users (
    organization_id, role_id, username, password_hash, enabled, created_at, updated_at
)
SELECT
    NULL,
    roles.id,
    'platform-admin',
    '$2a$10$ZB9RYxfncbg2KHS5ORzSg.Mfxcle7244HOeVgSUrQbcbDpcs21sDK',
    TRUE,
    CURRENT_TIMESTAMP,
    CURRENT_TIMESTAMP
FROM roles WHERE roles.name = 'PLATFORM_ADMIN';

INSERT INTO management_users (
    organization_id, role_id, username, password_hash, enabled, created_at, updated_at
)
SELECT
    NULL,
    roles.id,
    'gateway-service',
    '$2a$10$HPRus7NdTn8Io7EvNW.yLuNXgih8dpEBVw7iRB9xxm5K8D/NDieWW',
    TRUE,
    CURRENT_TIMESTAMP,
    CURRENT_TIMESTAMP
FROM roles WHERE roles.name = 'GATEWAY_SERVICE';
