INSERT INTO management_users (
    organization_id, role_id, username, password_hash, enabled, created_at, updated_at
)
SELECT
    NULL,
    roles.id,
    'platform-admin',
    "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJwYXNzd29yZCI6InBsYXRmb3JtLWFkbWluMTIzIn0.uj5CBWVjoksKUuvv4cJCcuafsaBzgmGRXapzEHig4kY",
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
    "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJwYXNzd29yZCI6ImdhdGV3YXktc2VydmljZTEyMyJ9.kES9JXIBB6Y9fY8s-acsJmAnp_mnxgyY7l3BlsBays0",
    TRUE,
    CURRENT_TIMESTAMP,
    CURRENT_TIMESTAMP
FROM roles WHERE roles.name = 'GATEWAY_SERVICE';
