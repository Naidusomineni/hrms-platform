package com.hrms.config;

import com.hrms.entity.Tenant;
import com.hrms.entity.User;
import com.hrms.enums.Role;
import com.hrms.infrastructure.multitenancy.context.TenantContext;
import com.hrms.repository.TenantRepository;
import com.hrms.repository.UserRepository;
import org.springframework.boot.sql.init.dependency.DependsOnDatabaseInitialization;
import org.springframework.context.annotation.Profile;
import org.springframework.core.env.Environment;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;
import org.springframework.transaction.support.TransactionTemplate;

/** A dedicated deployment has one organization and no public enrollment. */
@Component
@Profile("prod")
@DependsOnDatabaseInitialization
@org.springframework.context.annotation.DependsOn("productionSecurityValidator")
public class ProductionOrganization {
    public ProductionOrganization(Environment env, JdbcTemplate jdbc, TransactionTemplate transactions,
                                  TenantRepository tenants, UserRepository users, PasswordEncoder encoder) {
        String id = env.getRequiredProperty("HRMS_TENANT_ID");
        if (!id.matches("[a-z][a-z0-9_]{1,49}")) {
            throw new IllegalStateException("Invalid HRMS_TENANT_ID");
        }
        TenantContext.bindDeployment(id);
        transactions.executeWithoutResult(tx -> {
            jdbc.execute("LOCK TABLE public.tenants IN SHARE ROW EXCLUSIVE MODE");
            if (tenants.count() > 0) {
                if (tenants.count() != 1 || !tenants.existsById(id)) {
                    throw new IllegalStateException("Database organization does not match HRMS_TENANT_ID");
                }
            } else {
                if (users.count() != 0) throw new IllegalStateException("Existing users require reviewed migration");
                String name = env.getRequiredProperty("HRMS_TENANT_NAME");
                String email = env.getRequiredProperty("HRMS_ADMIN_EMAIL").trim().toLowerCase(java.util.Locale.ROOT);
                String password = env.getRequiredProperty("HRMS_INITIAL_ADMIN_PASSWORD");
                if (name.isBlank() || !email.matches("[^@ ]+@[^@ ]+[.][^@ ]+")
                        || password.isBlank() || password.length() < 16
                        || password.getBytes(java.nio.charset.StandardCharsets.UTF_8).length > 72) {
                    throw new IllegalStateException("Invalid initial organization or administrator configuration");
                }
                tenants.saveAndFlush(Tenant.builder().id(id).code(id.toUpperCase(java.util.Locale.ROOT))
                        .name(name).status("ACTIVE").build());
                users.saveAndFlush(User.builder().email(email).password(encoder.encode(password))
                        .firstName("Organization").lastName("Administrator").role(Role.ROLE_ADMIN)
                        .emailVerified(true).mustChangePassword(true).build());
            }
            // Verify all tenant-bearing tables, including modules outside BaseTenantEntity.
            var tables = jdbc.queryForList("""
                    SELECT quote_ident(table_name) FROM information_schema.columns
                    WHERE table_schema = 'public' AND column_name = 'tenant_id'
                    """, String.class);
            for (String table : tables) {
                if (Boolean.TRUE.equals(jdbc.queryForObject(
                        "SELECT EXISTS (SELECT 1 FROM public." + table + " WHERE tenant_id IS DISTINCT FROM ?)",
                        Boolean.class, id))) {
                    throw new IllegalStateException("Mixed tenant records in " + table);
                }
            }
        });
    }
}
