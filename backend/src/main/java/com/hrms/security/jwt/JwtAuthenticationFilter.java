package com.hrms.security.jwt;

import com.hrms.infrastructure.multitenancy.context.TenantContext;
import com.hrms.infrastructure.redis.DistributedTokenBlacklistService;
import com.hrms.security.service.UserDetailsServiceImpl;
import jakarta.servlet.*;
import jakarta.servlet.http.*;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.lang.NonNull;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.web.authentication.WebAuthenticationDetailsSource;
import org.springframework.stereotype.Component;
import org.springframework.util.StringUtils;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;

@Component @Slf4j @RequiredArgsConstructor
public class JwtAuthenticationFilter extends OncePerRequestFilter {

    private final JwtUtils jwtUtils;
    private final UserDetailsServiceImpl userDetailsService;
    private final DistributedTokenBlacklistService tokenBlacklistService;

    @Override
    protected void doFilterInternal(@NonNull HttpServletRequest request,
                                    @NonNull HttpServletResponse response,
                                    @NonNull FilterChain filterChain) throws ServletException, IOException {
        try {
            String jwt = parseJwt(request);
            if (jwt != null && SecurityContextHolder.getContext().getAuthentication() == null) {
                String tokenTenant = jwtUtils.extractTenantId(jwt);
                if (TenantContext.isDedicated() && !TenantContext.getTenantId().equals(tokenTenant)) {
                    response.sendError(HttpServletResponse.SC_UNAUTHORIZED);
                    return;
                }
                if (tokenTenant != null && !tokenTenant.isBlank()) {
                    TenantContext.setTenantId(tokenTenant);
                }
                String username = jwtUtils.extractUsername(jwt);
                if (username != null && !tokenBlacklistService.isTokenBlacklisted(jwt)) {
                    UserDetails userDetails = userDetailsService.loadUserByUsername(username);
                    if (userDetails.isEnabled() && userDetails.isAccountNonLocked() && jwtUtils.isTokenValid(jwt, userDetails)) {
                        String path = request.getServletPath();
                        if (userDetails.getAuthorities().stream().anyMatch(a -> "PASSWORD_CHANGE_REQUIRED".equals(a.getAuthority()))
                                && !path.equals("/v1/auth/change-password") && !path.equals("/v1/auth/logout")
                                && !path.equals("/v1/tenants/current")) {
                            response.sendError(HttpServletResponse.SC_FORBIDDEN, "Password change required");
                            return;
                        }
                        var authToken = new UsernamePasswordAuthenticationToken(
                            userDetails, null, userDetails.getAuthorities());
                        authToken.setDetails(new WebAuthenticationDetailsSource().buildDetails(request));
                        SecurityContextHolder.getContext().setAuthentication(authToken);

                        // Enforce tenant isolation: prevent tenant header spoofing
                        boolean isSuperAdmin = userDetails.getAuthorities().stream()
                                .anyMatch(a -> a.getAuthority().equals("ROLE_SUPER_ADMIN"));
                        String requestedHeader = request.getHeader("X-Tenant-ID");
                        if (!isSuperAdmin && requestedHeader != null && !requestedHeader.isBlank() && !requestedHeader.equalsIgnoreCase(tokenTenant)) {
                            log.warn("Tenant context tampering detected: User '{}' (tenant '{}') attempted to set header to '{}'. Forcing authenticated tenant context.",
                                    username, tokenTenant, requestedHeader);
                            TenantContext.setTenantId(tokenTenant);
                            response.setHeader("X-Tenant-ID", tokenTenant);
                        }
                    }
                }
            }
        } catch (Exception e) {
            log.error("JWT error for {}: {}", request.getRequestURI(), e.getMessage());
        }
        filterChain.doFilter(request, response);
    }

    private String parseJwt(HttpServletRequest request) {
        String header = request.getHeader("Authorization");
        if (StringUtils.hasText(header) && header.startsWith("Bearer ")) {
            return header.substring(7);
        }
        return null;
    }

    @Override
    protected boolean shouldNotFilter(HttpServletRequest request) {
        String path = request.getServletPath();
        boolean isPublicAuth = path.equals("/v1/auth/login") ||
                               path.equals("/v1/auth/register") ||
                               path.equals("/v1/auth/refresh") ||
                               path.equals("/v1/auth/forgot-password") ||
                               path.equals("/v1/auth/reset-password") ||
                               path.equals("/v1/auth/verify-email") ||
                               path.equals("/v1/auth/resend-verification");

        return isPublicAuth ||
               path.startsWith("/support-sdk") ||
               path.startsWith("/swagger-ui") ||
               path.startsWith("/v3/api-docs") ||
               path.startsWith("/actuator/health") ||
               path.startsWith("/actuator/info") ||
               path.startsWith("/v1/recruitment/interviews/guest/");
    }
}
