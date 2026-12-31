package com.hrms.support;

import com.hrms.dto.response.ApiResponse;
import com.hrms.entity.Employee;
import com.hrms.entity.User;
import com.hrms.exception.BadRequestException;
import com.hrms.infrastructure.multitenancy.context.TenantContext;
import com.hrms.repository.EmployeeRepository;
import com.hrms.repository.UserRepository;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.SignatureAlgorithm;
import io.jsonwebtoken.security.Keys;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.nio.charset.StandardCharsets;
import java.security.Key;
import java.time.Instant;
import java.util.Date;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * Issues short-lived HS256 Host SSO assertions signed with the E-Desk workspace widget secret
 * so logged-in HRMS employees enter E-Desk Support already verified without re-logging in.
 */
@RestController
@RequestMapping("/v1/auth")
@RequiredArgsConstructor
@SecurityRequirement(name = "bearerAuth")
@Tag(name = "Support Widget SSO", description = "Host SSO JWT handshake for embedded E-Desk widget")
public class HrmsSupportSsoController {

    private final UserRepository userRepository;
    private final EmployeeRepository employeeRepository;

    @Value("${edesk.sso.enabled:false}")
    private boolean ssoEnabled;

    @Value("${edesk.sso.tenant-key:}")
    private String edeskTenantKey;

    @Value("${edesk.sso.secret:}")
    private String edeskSsoSecret;

    @Value("${edesk.sso.ttl-seconds:900}")
    private long ssoTtlSeconds;

    @GetMapping("/support-sso-token")
    @Operation(summary = "Mint signed E-Desk Host SSO token for current authenticated HRMS user")
    public ResponseEntity<ApiResponse<Map<String, Object>>> issueSupportSsoToken(
            @AuthenticationPrincipal UserDetails userDetails) {
        if (userDetails == null || userDetails.getUsername() == null) {
            throw new BadRequestException("Authenticated HRMS session required.");
        }
        if (!ssoEnabled || edeskSsoSecret == null || edeskSsoSecret.isBlank()
                || edeskTenantKey == null || edeskTenantKey.isBlank()) {
            return ResponseEntity.ok(ApiResponse.success("E-Desk Host SSO is not configured.",
                    Map.of("configured", false)));
        }

        User user = userRepository.findByEmailIgnoreCase(userDetails.getUsername())
                .or(() -> userRepository.findByEmail(userDetails.getUsername()))
                .orElse(null);
        Employee emp = employeeRepository.findByEmailIgnoreCase(userDetails.getUsername())
                .or(() -> employeeRepository.findByEmail(userDetails.getUsername()))
                .or(() -> user != null ? employeeRepository.findByUserId(user.getId()) : java.util.Optional.empty())
                .orElse(null);

        String subject = emp != null && emp.getEmployeeNumber() != null
                ? emp.getEmployeeNumber()
                : userDetails.getUsername();
        String fullName = emp != null
                ? emp.getFullName()
                : (user != null ? (user.getFirstName() + " " + user.getLastName()).trim() : userDetails.getUsername());
        String email = emp != null ? emp.getEmail() : userDetails.getUsername();

        Instant now = Instant.now();
        Instant expiresAt = now.plusSeconds(Math.max(60L, Math.min(ssoTtlSeconds, 3600L)));

        Map<String, Object> claims = new LinkedHashMap<>();
        claims.put("tenantKey", edeskTenantKey.trim());
        claims.put("email", email);
        claims.put("name", fullName);
        if (emp != null && emp.getPhoneNumber() != null && !emp.getPhoneNumber().isBlank()) {
            claims.put("phone", emp.getPhoneNumber());
        }
        claims.put("hrmsTenantId", TenantContext.getTenantId());
        if (emp != null && emp.getEmployeeNumber() != null) {
            claims.put("employeeNumber", emp.getEmployeeNumber());
        }

        Key signingKey = Keys.hmacShaKeyFor(edeskSsoSecret.getBytes(StandardCharsets.UTF_8));
        String jwt = Jwts.builder()
                .setClaims(claims)
                .setSubject(subject)
                .setIssuedAt(Date.from(now))
                .setExpiration(Date.from(expiresAt))
                .signWith(signingKey, SignatureAlgorithm.HS256)
                .compact();

        Map<String, Object> payload = new LinkedHashMap<>();
        payload.put("configured", true);
        payload.put("tenantKey", edeskTenantKey.trim());
        payload.put("hostJwt", jwt);
        payload.put("expiresAtEpochSec", expiresAt.getEpochSecond());
        return ResponseEntity.ok(ApiResponse.success("Support SSO token generated", payload));
    }
}
