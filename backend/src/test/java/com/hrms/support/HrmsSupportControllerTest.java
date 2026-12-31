package com.hrms.support;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.hrms.dto.response.ApiResponse;
import com.hrms.entity.Department;
import com.hrms.entity.Employee;
import com.hrms.entity.LeaveRequest;
import com.hrms.entity.User;
import com.hrms.enums.EmploymentStatus;
import com.hrms.enums.LeaveStatus;
import com.hrms.enums.LeaveType;
import com.hrms.modules.expense.service.ExpenseService;
import com.hrms.modules.helpdesk.service.HelpdeskService;
import com.hrms.modules.leave.entity.EmployeeLeaveBalance;
import com.hrms.modules.leave.repository.EmployeeLeaveBalanceRepository;
import com.hrms.modules.leave.service.LeaveService;
import com.hrms.modules.payroll.service.PayrollService;
import com.hrms.repository.EmployeeRepository;
import com.hrms.repository.LeaveRequestRepository;
import com.hrms.repository.UserRepository;
import com.supportplatform.sdk.SupportActionRegistry;
import com.supportplatform.sdk.SupportHmacSigner;
import com.supportplatform.sdk.SupportSdkEndpointController;
import com.supportplatform.sdk.SupportSdkProperties;
import com.supportplatform.sdk.model.SupportActionResult;
import com.supportplatform.sdk.model.SupportExecutionContext;
import io.jsonwebtoken.Claims;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;
import org.junit.jupiter.api.Test;
import org.springframework.context.support.StaticApplicationContext;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.transaction.TransactionStatus;
import org.springframework.transaction.support.SimpleTransactionStatus;
import org.springframework.transaction.support.TransactionCallback;
import org.springframework.transaction.support.TransactionTemplate;

import java.math.BigDecimal;
import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

class HrmsSupportControllerTest {

    private static final String TEST_SECRET = "edsk_test_hrms_hmac_secret_256bit_key_material_001";

    private TransactionTemplate directTxTemplate() {
        return new TransactionTemplate() {
            @Override
            public <T> T execute(TransactionCallback<T> action) {
                return action.doInTransaction(new SimpleTransactionStatus());
            }
        };
    }

    @Test
    void hrmsActionsResolveEmployeeScopeAndReturnMissingInputCleanly() {
        EmployeeRepository employeeRepo = mock(EmployeeRepository.class);
        UserRepository userRepo = mock(UserRepository.class);
        EmployeeLeaveBalanceRepository balanceRepo = mock(EmployeeLeaveBalanceRepository.class);
        LeaveRequestRepository leaveRepo = mock(LeaveRequestRepository.class);
        LeaveService leaveService = mock(LeaveService.class);
        PayrollService payrollService = mock(PayrollService.class);
        HelpdeskService helpdeskService = mock(HelpdeskService.class);
        ExpenseService expenseService = mock(ExpenseService.class);

        Department eng = Department.builder().id(1L).name("Engineering").build();
        Employee emp = Employee.builder()
                .id(4L)
                .employeeNumber("EMP-ENG-0004")
                .firstName("Rahul")
                .lastName("Kumar")
                .email("emp@hrms.com")
                .designation("Senior Software Engineer")
                .department(eng)
                .employmentStatus(EmploymentStatus.ACTIVE)
                .dateOfJoining(LocalDate.of(2025, 1, 15))
                .leaveBalance(24)
                .sickLeaveBalance(12)
                .casualLeaveBalance(8)
                .build();
        emp.setTenantId("eoxys");

        when(employeeRepo.findByEmployeeNumber("EMP-ENG-0004")).thenReturn(Optional.of(emp));
        when(balanceRepo.findByEmployeeIdAndYear(eq(4L), any(Integer.class))).thenReturn(List.of(
                EmployeeLeaveBalance.builder()
                        .employee(emp)
                        .leaveType(LeaveType.ANNUAL)
                        .year(LocalDate.now().getYear())
                        .allocatedDays(BigDecimal.valueOf(24))
                        .usedDays(BigDecimal.valueOf(2))
                        .balanceDays(BigDecimal.valueOf(22))
                        .build()
        ));
        LeaveRequest lr = LeaveRequest.builder()
                .id(91L)
                .employee(emp)
                .leaveType(LeaveType.CASUAL)
                .startDate(LocalDate.now().plusDays(3))
                .endDate(LocalDate.now().plusDays(3))
                .numberOfDays(1)
                .status(LeaveStatus.PENDING)
                .build();
        when(leaveRepo.findByEmployeeIdOrderByCreatedAtDesc(eq(4L), any(PageRequest.class)))
                .thenReturn(new PageImpl<>(List.of(lr)));

        HrmsSupportActionController controller = new HrmsSupportActionController(
                employeeRepo, userRepo, balanceRepo, leaveRepo,
                leaveService, payrollService, helpdeskService, expenseService,
                directTxTemplate()
        );

        SupportExecutionContext ctx = SupportExecutionContext.builder()
                .tenantKey("hrms_eoxys")
                .verifiedCustomerId("EMP-ENG-0004")
                .customerEmail("emp@hrms.com")
                .verificationLevel("HOST_SSO")
                .build();

        SupportActionResult<Map<String, Object>> balRes = controller.getLeaveBalance(ctx);
        assertThat(balRes.getStatus()).isEqualTo("SUCCEEDED");
        assertThat(balRes.getData().get("annualLeaveBalance")).isEqualTo(22);
        assertThat(balRes.getData().get("sickLeaveBalance")).isEqualTo(12);
        assertThat(balRes.getData().get("casualLeaveBalance")).isEqualTo(8);
        assertThat((List<?>) balRes.getData().get("granularLedger")).hasSize(1);
        assertThat((List<?>) balRes.getData().get("recentLeaveRequests")).hasSize(1);

        SupportActionResult<Map<String, Object>> missingType = controller.applyLeave(
                ctx, "INVALID_TYPE", "2026-12-20", "2026-12-21", "Family event");
        assertThat(missingType.getStatus()).isEqualTo("MISSING_INPUT");
        assertThat(missingType.getMissingField().getFieldName()).isEqualTo("leave_type");

        // Mixed-case email stored in HRMS must still match lowercased SSO identity
        Employee mixedCaseEmp = Employee.builder()
                .id(12L)
                .employeeNumber("EMP-2026-0006")
                .firstName("Bhuvan")
                .lastName("Vadlamudi")
                .email("Bhuvan@eoxys.com")
                .leaveBalance(24).sickLeaveBalance(12).casualLeaveBalance(8)
                .build();
        mixedCaseEmp.setTenantId("default");
        when(employeeRepo.findByEmailIgnoreCase("bhuvan@eoxys.com")).thenReturn(Optional.of(mixedCaseEmp));
        SupportExecutionContext mixedCtx = SupportExecutionContext.builder()
                .tenantKey("hrms_eoxys")
                .verifiedCustomerId("bhuvan@eoxys.com")
                .customerEmail("bhuvan@eoxys.com")
                .verificationLevel("HOST_SSO")
                .build();
        SupportActionResult<Map<String, Object>> mixedProfile = controller.getMyEmployeeProfile(mixedCtx);
        assertThat(mixedProfile.getStatus()).isEqualTo("SUCCEEDED");
        assertThat(mixedProfile.getData().get("employeeNumber")).isEqualTo("EMP-2026-0006");
    }

    @Test
    void ssoControllerMintsValidHs256JwtAndSdkEndpointEnforcesHmac() throws Exception {
        UserRepository userRepo = mock(UserRepository.class);
        EmployeeRepository empRepo = mock(EmployeeRepository.class);
        User user = User.builder().email("emp@hrms.com").firstName("Rahul").lastName("Kumar").build();
        Employee emp = Employee.builder().employeeNumber("EMP-ENG-0004").firstName("Rahul").lastName("Kumar").email("emp@hrms.com").build();
        when(userRepo.findByEmail("emp@hrms.com")).thenReturn(Optional.of(user));
        when(empRepo.findByEmail("emp@hrms.com")).thenReturn(Optional.of(emp));

        HrmsSupportSsoController ssoController = new HrmsSupportSsoController(userRepo, empRepo);
        ReflectionTestUtils.setField(ssoController, "ssoEnabled", true);
        ReflectionTestUtils.setField(ssoController, "edeskTenantKey", "hrms_eoxys");
        ReflectionTestUtils.setField(ssoController, "edeskSsoSecret", TEST_SECRET);
        ReflectionTestUtils.setField(ssoController, "ssoTtlSeconds", 900L);

        UserDetails principal = org.springframework.security.core.userdetails.User.withUsername("emp@hrms.com")
                .password("ignored").authorities("ROLE_EMPLOYEE").build();
        ResponseEntity<ApiResponse<Map<String, Object>>> ssoRes = ssoController.issueSupportSsoToken(principal);
        assertThat(ssoRes.getStatusCode()).isEqualTo(HttpStatus.OK);
        String jwt = (String) ssoRes.getBody().getData().get("hostJwt");
        Claims claims = Jwts.parserBuilder()
                .setSigningKey(Keys.hmacShaKeyFor(TEST_SECRET.getBytes(StandardCharsets.UTF_8)))
                .build()
                .parseClaimsJws(jwt)
                .getBody();
        assertThat(claims.getSubject()).isEqualTo("EMP-ENG-0004");
        assertThat(claims.get("email", String.class)).isEqualTo("emp@hrms.com");
        assertThat(claims.get("tenantKey", String.class)).isEqualTo("hrms_eoxys");

        StaticApplicationContext appCtx = new StaticApplicationContext();
        appCtx.refresh();
        SupportActionRegistry registry = new SupportActionRegistry(appCtx, new ObjectMapper());
        registry.afterPropertiesSet();
        SupportSdkProperties props = new SupportSdkProperties();
        props.setSdkKeyId("sdk_hrms_eoxys_key");
        props.setSigningSecret(TEST_SECRET);
        props.setAllowUnsignedLocal(false);

        SupportSdkEndpointController endpoint = new SupportSdkEndpointController(registry, props, new ObjectMapper());
        var mockReq = new org.springframework.mock.web.MockHttpServletRequest();
        ResponseEntity<?> unsigned = endpoint.listCapabilities(null, null, null, mockReq);
        assertThat(unsigned.getStatusCode()).isEqualTo(HttpStatus.UNAUTHORIZED);

        String ts = String.valueOf(Instant.now().getEpochSecond());
        String sig = SupportHmacSigner.computeSignature(TEST_SECRET, ts, "", "capabilities");
        ResponseEntity<?> signed = endpoint.listCapabilities(ts, sig, "sdk_hrms_eoxys_key", mockReq);
        assertThat(signed.getStatusCode()).isEqualTo(HttpStatus.OK);
    }
}
