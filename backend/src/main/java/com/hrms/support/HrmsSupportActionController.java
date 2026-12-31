package com.hrms.support;

import com.hrms.dto.request.LeaveApplicationRequest;
import com.hrms.dto.response.LeaveResponse;
import com.hrms.entity.Employee;
import com.hrms.entity.LeaveRequest;
import com.hrms.entity.PayrollSlip;
import com.hrms.entity.User;
import com.hrms.enums.LeaveType;
import com.hrms.infrastructure.multitenancy.context.TenantContext;
import com.hrms.modules.expense.dto.CreateExpenseClaimRequest;
import com.hrms.modules.expense.dto.ExpenseClaimDto;
import com.hrms.modules.expense.enums.ExpenseCategory;
import com.hrms.modules.expense.service.ExpenseService;
import com.hrms.modules.helpdesk.dto.TicketCreateRequest;
import com.hrms.modules.helpdesk.dto.TicketResponse;
import com.hrms.modules.helpdesk.service.HelpdeskService;
import com.hrms.modules.leave.entity.EmployeeLeaveBalance;
import com.hrms.modules.leave.repository.EmployeeLeaveBalanceRepository;
import com.hrms.modules.leave.service.LeaveService;
import com.hrms.modules.payroll.service.PayrollService;
import com.hrms.repository.EmployeeRepository;
import com.hrms.repository.LeaveRequestRepository;
import com.hrms.repository.UserRepository;
import com.supportplatform.sdk.annotation.RiskLevel;
import com.supportplatform.sdk.annotation.SupportAction;
import com.supportplatform.sdk.annotation.SupportController;
import com.supportplatform.sdk.annotation.SupportParam;
import com.supportplatform.sdk.model.MissingFieldPrompt;
import com.supportplatform.sdk.model.SupportActionResult;
import com.supportplatform.sdk.model.SupportExecutionContext;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.transaction.support.TransactionTemplate;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Optional;
import java.util.function.Function;

/**
 * Embedded E-Desk SDK controller exposing verified employee self-service HRMS actions.
 * Every action validates employee identity from SupportExecutionContext and executes
 * within that employee's TenantContext inside an explicit transaction.
 */
@Slf4j
@SupportController
@RequiredArgsConstructor
public class HrmsSupportActionController {

    private final EmployeeRepository employeeRepository;
    private final UserRepository userRepository;
    private final EmployeeLeaveBalanceRepository leaveBalanceRepository;
    private final LeaveRequestRepository leaveRequestRepository;
    private final LeaveService leaveService;
    private final PayrollService payrollService;
    private final HelpdeskService helpdeskService;
    private final ExpenseService expenseService;
    private final TransactionTemplate transactionTemplate;

    @SupportAction(
            name = "get_my_employee_profile",
            riskLevel = RiskLevel.LOW,
            description = "Read verified employee HR profile summary, department, designation, and reporting manager."
    )
    public SupportActionResult<Map<String, Object>> getMyEmployeeProfile(SupportExecutionContext ctx) {
        return withVerifiedEmployee(ctx, emp -> {
            Map<String, Object> profile = new LinkedHashMap<>();
            profile.put("employeeId", emp.getId());
            profile.put("employeeNumber", emp.getEmployeeNumber());
            profile.put("fullName", emp.getFullName());
            profile.put("email", emp.getEmail());
            profile.put("designation", emp.getDesignation());
            profile.put("department", emp.getDepartment() != null ? emp.getDepartment().getName() : null);
            profile.put("employmentStatus", emp.getEmploymentStatus() != null ? emp.getEmploymentStatus().name() : null);
            profile.put("shiftType", emp.getShiftType() != null ? emp.getShiftType().name() : null);
            profile.put("dateOfJoining", emp.getDateOfJoining() != null ? emp.getDateOfJoining().toString() : null);
            profile.put("managerName", emp.getManager() != null ? emp.getManager().getFullName() : null);
            profile.put("hrmsTenantId", emp.getTenantId());
            return SupportActionResult.success(profile);
        });
    }

    @SupportAction(
            name = "get_leave_balance",
            riskLevel = RiskLevel.LOW,
            description = "Check live HRMS annual, sick, casual leave balances and recent leave request statuses."
    )
    public SupportActionResult<Map<String, Object>> getLeaveBalance(SupportExecutionContext ctx) {
        return withVerifiedEmployee(ctx, emp -> {
            int currentYear = LocalDate.now().getYear();
            List<EmployeeLeaveBalance> ledger = leaveBalanceRepository.findByEmployeeIdAndYear(emp.getId(), currentYear);
            List<Map<String, Object>> ledgerItems = ledger.stream().map(b -> {
                Map<String, Object> item = new LinkedHashMap<>();
                item.put("leaveType", b.getLeaveType() != null ? b.getLeaveType().name() : null);
                item.put("allocatedDays", b.getAllocatedDays());
                item.put("usedDays", b.getUsedDays());
                item.put("balanceDays", b.getBalanceDays());
                return item;
            }).toList();

            Page<LeaveRequest> recent = leaveRequestRepository.findByEmployeeIdOrderByCreatedAtDesc(
                    emp.getId(), PageRequest.of(0, 5));
            List<Map<String, Object>> recentRequests = recent.getContent().stream().map(lr -> {
                Map<String, Object> row = new LinkedHashMap<>();
                row.put("leaveId", lr.getId());
                row.put("leaveType", lr.getLeaveType() != null ? lr.getLeaveType().name() : null);
                row.put("startDate", lr.getStartDate() != null ? lr.getStartDate().toString() : null);
                row.put("endDate", lr.getEndDate() != null ? lr.getEndDate().toString() : null);
                row.put("numberOfDays", lr.getNumberOfDays());
                row.put("status", lr.getStatus() != null ? lr.getStatus().name() : null);
                return row;
            }).toList();

            BigDecimal annualBal = ledger.stream()
                    .filter(b -> b.getLeaveType() == LeaveType.ANNUAL)
                    .map(EmployeeLeaveBalance::getBalanceDays)
                    .findFirst().orElse(null);
            BigDecimal sickBal = ledger.stream()
                    .filter(b -> b.getLeaveType() == LeaveType.SICK)
                    .map(EmployeeLeaveBalance::getBalanceDays)
                    .findFirst().orElse(null);
            BigDecimal casualBal = ledger.stream()
                    .filter(b -> b.getLeaveType() == LeaveType.CASUAL)
                    .map(EmployeeLeaveBalance::getBalanceDays)
                    .findFirst().orElse(null);

            Map<String, Object> result = new LinkedHashMap<>();
            result.put("employeeNumber", emp.getEmployeeNumber());
            result.put("employeeName", emp.getFullName());
            result.put("year", currentYear);
            result.put("annualLeaveBalance", annualBal != null ? annualBal.intValue() : emp.getLeaveBalance());
            result.put("sickLeaveBalance", sickBal != null ? sickBal.intValue() : emp.getSickLeaveBalance());
            result.put("casualLeaveBalance", casualBal != null ? casualBal.intValue() : emp.getCasualLeaveBalance());
            result.put("granularLedger", ledgerItems);
            result.put("recentLeaveRequests", recentRequests);
            return SupportActionResult.success(result);
        });
    }

    @SupportAction(
            name = "get_latest_payslip_summary",
            riskLevel = RiskLevel.LOW,
            description = "Retrieve approved or disbursed payslip summary (month, year, gross, deductions, net pay)."
    )
    public SupportActionResult<Map<String, Object>> getLatestPayslipSummary(
            SupportExecutionContext ctx,
            @SupportParam(name = "month", required = false, description = "Optional payroll month (1-12)") Integer month,
            @SupportParam(name = "year", required = false, description = "Optional payroll year (e.g. 2026)") Integer year) {
        return withVerifiedEmployee(ctx, emp -> {
            if (month != null && year != null) {
                Optional<PayrollSlip> exact = payrollService.getSlip(emp.getId(), month, year)
                        .filter(s -> s.getStatus() != null
                                && ("APPROVED".equals(s.getStatus().name()) || "PAID".equals(s.getStatus().name())));
                if (exact.isEmpty()) {
                    return SupportActionResult.success(Map.of(
                            "employeeNumber", emp.getEmployeeNumber(),
                            "month", month,
                            "year", year,
                            "available", false,
                            "message", "No approved or disbursed payslip found for " + month + "/" + year + "."
                    ));
                }
                return SupportActionResult.success(toSafePayslipMap(emp, exact.get()));
            }

            Page<PayrollSlip> slips = payrollService.getSlipsForEmployee(emp.getId(), PageRequest.of(0, 3), false);
            if (slips.isEmpty()) {
                return SupportActionResult.success(Map.of(
                        "employeeNumber", emp.getEmployeeNumber(),
                        "available", false,
                        "message", "No approved or disbursed payslips have been published yet."
                ));
            }
            Map<String, Object> out = new LinkedHashMap<>(toSafePayslipMap(emp, slips.getContent().get(0)));
            out.put("available", true);
            out.put("totalApprovedSlipsCount", slips.getTotalElements());
            return SupportActionResult.success(out);
        });
    }

    @SupportAction(
            name = "get_my_expense_claims",
            riskLevel = RiskLevel.LOW,
            description = "List recent corporate expense reimbursement claims and their approval statuses."
    )
    public SupportActionResult<Map<String, Object>> getMyExpenseClaims(SupportExecutionContext ctx) {
        return withVerifiedEmployee(ctx, emp -> {
            Page<ExpenseClaimDto> claims = expenseService.getMyClaims(emp.getId(), PageRequest.of(0, 5));
            List<Map<String, Object>> items = claims.getContent().stream().map(c -> {
                Map<String, Object> m = new LinkedHashMap<>();
                m.put("claimId", c.getId());
                m.put("claimNumber", c.getClaimNumber());
                m.put("title", c.getTitle());
                m.put("category", c.getCategory() != null ? c.getCategory().name() : null);
                m.put("amount", c.getAmount());
                m.put("expenseDate", c.getExpenseDate() != null ? c.getExpenseDate().toString() : null);
                m.put("status", c.getStatus() != null ? c.getStatus().name() : null);
                return m;
            }).toList();
            return SupportActionResult.success(Map.of(
                    "employeeNumber", emp.getEmployeeNumber(),
                    "claims", items,
                    "totalCount", claims.getTotalElements()
            ));
        });
    }

    @SupportAction(
            name = "apply_leave",
            riskLevel = RiskLevel.MEDIUM,
            requiresConfirmation = true,
            description = "Submit a leave application in HRMS for the verified employee and notify their reporting manager."
    )
    public SupportActionResult<Map<String, Object>> applyLeave(
            SupportExecutionContext ctx,
            @SupportParam(name = "leave_type", description = "Leave type: ANNUAL, SICK, CASUAL, COMPENSATORY, EMERGENCY") String leaveTypeRaw,
            @SupportParam(name = "start_date", description = "Leave start date in ISO format YYYY-MM-DD") String startDateRaw,
            @SupportParam(name = "end_date", description = "Leave end date in ISO format YYYY-MM-DD") String endDateRaw,
            @SupportParam(name = "reason", description = "Brief reason for leave") String reason) {
        LeaveType parsedType = parseEnum(LeaveType.class, leaveTypeRaw);
        if (parsedType == null) {
            return SupportActionResult.requiresAdditionalInput(MissingFieldPrompt.enumField(
                    "leave_type",
                    Arrays.stream(LeaveType.values()).map(Enum::name).toList(),
                    "Which leave type would you like to apply for (e.g., ANNUAL, SICK, CASUAL)?"));
        }
        LocalDate startDate = parseDate(startDateRaw);
        if (startDate == null) {
            return SupportActionResult.requiresAdditionalInput(MissingFieldPrompt.textField(
                    "start_date", "Please provide a valid start date in YYYY-MM-DD format."));
        }
        LocalDate endDate = parseDate(endDateRaw);
        if (endDate == null) {
            return SupportActionResult.requiresAdditionalInput(MissingFieldPrompt.textField(
                    "end_date", "Please provide a valid end date in YYYY-MM-DD format."));
        }

        return withVerifiedEmployee(ctx, emp -> {
            LeaveApplicationRequest req = new LeaveApplicationRequest();
            req.setLeaveType(parsedType);
            req.setStartDate(startDate);
            req.setEndDate(endDate);
            req.setReason(reason.trim());
            LeaveResponse created = leaveService.apply(emp.getId(), req);
            return SupportActionResult.success(Map.of(
                    "leaveId", created.getId(),
                    "employeeNumber", created.getEmployeeNumber(),
                    "leaveType", created.getLeaveType().name(),
                    "startDate", created.getStartDate().toString(),
                    "endDate", created.getEndDate().toString(),
                    "numberOfDays", created.getNumberOfDays(),
                    "status", created.getStatus().name()
            ));
        });
    }

    @SupportAction(
            name = "cancel_leave_request",
            riskLevel = RiskLevel.MEDIUM,
            requiresConfirmation = true,
            description = "Cancel a pending leave request owned by the verified employee."
    )
    public SupportActionResult<Map<String, Object>> cancelLeaveRequest(
            SupportExecutionContext ctx,
            @SupportParam(name = "leave_id", description = "Numeric HRMS leave request ID to cancel") Long leaveId) {
        return withVerifiedEmployee(ctx, emp -> {
            LeaveResponse cancelled = leaveService.cancel(leaveId, emp.getId());
            return SupportActionResult.success(Map.of(
                    "leaveId", cancelled.getId(),
                    "status", cancelled.getStatus().name(),
                    "leaveType", cancelled.getLeaveType().name(),
                    "startDate", cancelled.getStartDate().toString()
            ));
        });
    }

    @SupportAction(
            name = "create_hrms_ticket",
            riskLevel = RiskLevel.MEDIUM,
            requiresConfirmation = true,
            description = "Log an internal IT/HR service desk ticket with SLA tracking inside HRMS."
    )
    public SupportActionResult<Map<String, Object>> createHrmsTicket(
            SupportExecutionContext ctx,
            @SupportParam(name = "title", description = "Short summary title for the helpdesk ticket") String title,
            @SupportParam(name = "description", description = "Detailed description of the issue or request") String description,
            @SupportParam(name = "category", required = false, description = "HARDWARE, SOFTWARE, ACCESS_VPN, PAYROLL_QUERY, HR_POLICY, FACILITY") String categoryRaw,
            @SupportParam(name = "priority", required = false, description = "LOW, MEDIUM, HIGH, CRITICAL") String priorityRaw) {
        String category = (categoryRaw != null && !categoryRaw.isBlank())
                ? categoryRaw.trim().toUpperCase(Locale.ROOT)
                : "HR_POLICY";
        String priority = (priorityRaw != null && !priorityRaw.isBlank())
                ? priorityRaw.trim().toUpperCase(Locale.ROOT)
                : "MEDIUM";

        return withVerifiedEmployee(ctx, emp -> {
            TicketCreateRequest req = TicketCreateRequest.builder()
                    .employeeId(emp.getId())
                    .title(title.trim())
                    .description(description.trim())
                    .category(category)
                    .priority(priority)
                    .build();
            TicketResponse ticket = helpdeskService.createTicket(req);
            Map<String, Object> out = new LinkedHashMap<>();
            out.put("ticketId", ticket.getId());
            out.put("ticketNumber", ticket.getTicketNumber());
            out.put("category", ticket.getCategory());
            out.put("priority", ticket.getPriority());
            out.put("status", ticket.getStatus());
            out.put("slaDeadline", ticket.getSlaDeadline() != null ? ticket.getSlaDeadline().toString() : null);
            return SupportActionResult.success(out);
        });
    }

    @SupportAction(
            name = "submit_expense_reimbursement",
            riskLevel = RiskLevel.HIGH,
            requiresConfirmation = true,
            description = "Submit a financial expense reimbursement claim in HRMS (routed to E-Desk supervisor approval)."
    )
    public SupportActionResult<Map<String, Object>> submitExpenseReimbursement(
            SupportExecutionContext ctx,
            @SupportParam(name = "category", description = "TRAVEL, MEALS, INTERNET_WFH, OFFICE_SUPPLIES, FUEL, CERTIFICATION, OTHER") String categoryRaw,
            @SupportParam(name = "title", description = "Short expense claim title") String title,
            @SupportParam(name = "amount", description = "Expense amount in INR") BigDecimal amount,
            @SupportParam(name = "expense_date", required = false, description = "Expense date in YYYY-MM-DD (defaults to today)") String expenseDateRaw,
            @SupportParam(name = "description", required = false, description = "Additional business justification") String description) {
        ExpenseCategory category = parseEnum(ExpenseCategory.class, categoryRaw);
        if (category == null) {
            return SupportActionResult.requiresAdditionalInput(MissingFieldPrompt.enumField(
                    "category",
                    Arrays.stream(ExpenseCategory.values()).map(Enum::name).toList(),
                    "Which expense category applies (TRAVEL, MEALS, INTERNET_WFH, OFFICE_SUPPLIES, FUEL, CERTIFICATION, OTHER)?"));
        }
        LocalDate expDate = expenseDateRaw != null && !expenseDateRaw.isBlank()
                ? parseDate(expenseDateRaw)
                : LocalDate.now();
        if (expDate == null) {
            return SupportActionResult.requiresAdditionalInput(MissingFieldPrompt.textField(
                    "expense_date", "Please provide expense_date in YYYY-MM-DD format."));
        }
        if (amount == null || amount.compareTo(BigDecimal.ONE) < 0) {
            return SupportActionResult.failure("Expense amount must be at least 1.00.");
        }

        return withVerifiedEmployee(ctx, emp -> {
            CreateExpenseClaimRequest req = CreateExpenseClaimRequest.builder()
                    .category(category)
                    .title(title.trim())
                    .description(description != null ? description.trim() : title.trim())
                    .amount(amount)
                    .expenseDate(expDate)
                    .build();
            ExpenseClaimDto created = expenseService.submitClaim(emp.getId(), req);
            return SupportActionResult.success(Map.of(
                    "claimId", created.getId(),
                    "claimNumber", created.getClaimNumber(),
                    "category", created.getCategory().name(),
                    "amount", created.getAmount(),
                    "status", created.getStatus().name()
            ));
        });
    }

    private SupportActionResult<Map<String, Object>> withVerifiedEmployee(
            SupportExecutionContext ctx,
            Function<Employee, SupportActionResult<Map<String, Object>>> handler) {
        if (ctx == null || (isBlank(ctx.getVerifiedCustomerId()) && isBlank(ctx.getCustomerEmail()))) {
            return SupportActionResult.failure(
                    "Verified employee identity is missing from SupportExecutionContext.");
        }
        try {
            return transactionTemplate.execute(status -> {
                Optional<Employee> resolved = resolveEmployee(ctx);
                if (resolved.isEmpty()) {
                    return SupportActionResult.failure(
                            "No active HRMS employee profile matched verified identity '"
                                    + (isBlank(ctx.getCustomerEmail()) ? ctx.getVerifiedCustomerId() : ctx.getCustomerEmail())
                                    + "'.");
                }
                Employee emp = resolved.get();
                String tenantId = !isBlank(emp.getTenantId()) ? emp.getTenantId() : TenantContext.DEFAULT_TENANT_ID;
                return TenantContext.callWithTenant(tenantId, () -> handler.apply(emp));
            });
        } catch (Exception ex) {
            log.warn("HRMS @SupportAction execution error: {}", ex.getMessage());
            return SupportActionResult.failure(ex.getMessage());
        }
    }

    private Optional<Employee> resolveEmployee(SupportExecutionContext ctx) {
        if (!isBlank(ctx.getVerifiedCustomerId())) {
            String verifiedId = ctx.getVerifiedCustomerId().trim();
            Optional<Employee> byEmpNo = employeeRepository.findByEmployeeNumber(verifiedId);
            if (byEmpNo.isPresent()) {
                return byEmpNo;
            }
            Optional<Employee> bySubEmail = employeeRepository.findByEmailIgnoreCase(verifiedId)
                    .or(() -> employeeRepository.findByEmail(verifiedId.toLowerCase(Locale.ROOT)));
            if (bySubEmail.isPresent()) {
                return bySubEmail;
            }
        }
        if (!isBlank(ctx.getCustomerEmail())) {
            String rawEmail = ctx.getCustomerEmail().trim();
            Optional<Employee> byEmail = employeeRepository.findByEmailIgnoreCase(rawEmail)
                    .or(() -> employeeRepository.findByEmail(rawEmail.toLowerCase(Locale.ROOT)));
            if (byEmail.isPresent()) {
                return byEmail;
            }
            Optional<User> user = userRepository.findByEmailIgnoreCase(rawEmail)
                    .or(() -> userRepository.findByEmail(rawEmail.toLowerCase(Locale.ROOT)));
            if (user.isPresent()) {
                return employeeRepository.findByUserId(user.get().getId());
            }
        }
        return Optional.empty();
    }

    private Map<String, Object> toSafePayslipMap(Employee emp, PayrollSlip slip) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("payslipId", slip.getId());
        m.put("employeeNumber", emp.getEmployeeNumber());
        m.put("employeeName", emp.getFullName());
        m.put("month", slip.getMonth());
        m.put("year", slip.getYear());
        m.put("currency", slip.getCurrency());
        m.put("grossSalary", slip.getGrossSalary());
        m.put("totalDeductions", slip.getTotalDeductions());
        m.put("reimbursements", slip.getReimbursements());
        m.put("netSalary", slip.getNetSalary());
        m.put("workingDays", slip.getWorkingDays());
        m.put("presentDays", slip.getPresentDays());
        m.put("status", slip.getStatus() != null ? slip.getStatus().name() : null);
        return m;
    }

    private static <E extends Enum<E>> E parseEnum(Class<E> enumType, String raw) {
        if (isBlank(raw)) return null;
        try {
            return Enum.valueOf(enumType, raw.trim().toUpperCase(Locale.ROOT).replace(' ', '_'));
        } catch (IllegalArgumentException ex) {
            return null;
        }
    }

    private static LocalDate parseDate(String raw) {
        if (isBlank(raw)) return null;
        try {
            return LocalDate.parse(raw.trim());
        } catch (Exception ex) {
            return null;
        }
    }

    private static boolean isBlank(String s) {
        return s == null || s.isBlank();
    }
}
