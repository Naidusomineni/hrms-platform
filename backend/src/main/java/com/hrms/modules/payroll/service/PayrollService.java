package com.hrms.modules.payroll.service;

import com.hrms.entity.*;
import com.hrms.enums.PayrollStatus;
import com.hrms.exception.*;
import com.hrms.modules.payroll.dto.BankDisbursementDto;
import com.hrms.modules.payroll.dto.PayrollAdjustmentRequest;
import com.hrms.repository.*;
import com.hrms.infrastructure.multitenancy.context.TenantContext;
import com.hrms.service.EmailService;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.domain.*;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.*;
import java.time.*;
import java.util.*;
import java.util.stream.Collectors;

@Service
@Slf4j
@RequiredArgsConstructor
@Transactional
public class PayrollService {

    private final PayrollSlipRepository payrollSlipRepository;
    private final EmployeeRepository employeeRepository;
    private final AttendanceRepository attendanceRepository;
    private final EmailService emailService;
    private final com.hrms.modules.expense.service.ExpenseService expenseService;
    private final com.hrms.common.audit.AuditService auditService;
    private final TenantSettingRepository tenantSettingRepository;

    private final LeaveRequestRepository leaveRepository;
    private final com.hrms.modules.shift.repository.RosterAssignmentRepository rosters;
    private final org.springframework.transaction.support.TransactionTemplate transactions;

    private YearMonth period(int month, int year) {
        if (month < 1 || month > 12 || year < 1900 || year > 9999)
            throw new BadRequestException("Invalid payroll period");
        return YearMonth.of(year, month);
    }

    private PayrollCalendar calendar(Employee emp, YearMonth period) {
        LocalDate start = period.atDay(1), end = period.atEndOfMonth();
        var roster = rosters.findEmployeeRosterRange(TenantContext.getTenantId(), emp.getId(), start, end)
                .stream().filter(r -> !"CANCELLED".equals(r.getStatus()))
                .map(r -> r.getEffectiveDate()).collect(Collectors.toSet());
        return PayrollCalendar.reconcile(emp, period,
                attendanceRepository.findMonthly(emp.getId(), period.getYear(), period.getMonthValue()),
                leaveRepository.findOverlapping(emp.getId(), start, end), roster);
    }

    private void calculateBase(PayrollSlip slip, PayrollCalendar days) {
        if (!"INR".equals(slip.getCurrency()))
            throw new BadRequestException("Payroll calculations require an INR salary policy");
        BigDecimal salary = slip.getEmployee().getSalary();
        BigDecimal earned = days.earnings(salary);
        BigDecimal basic = earned.multiply(new BigDecimal("0.50")).setScale(2, RoundingMode.HALF_UP);
        BigDecimal hra = earned.multiply(new BigDecimal("0.20")).setScale(2, RoundingMode.HALF_UP);
        slip.setSalaryBasis(salary);
        slip.setWorkingDays(days.workingDays());
        slip.setEligibleDays(days.eligibleDays());
        slip.setPresentDays(days.attendedDays());
        slip.setLeaveDays(days.paidLeaveDays());
        slip.setPayableDays(days.payableDays());
        slip.setBasicSalary(basic);
        slip.setHra(hra);
        slip.setSpecialAllowance(earned.subtract(basic).subtract(hra));
        slip.setPfDeduction(basic.multiply(new BigDecimal("0.12")).setScale(2, RoundingMode.HALF_UP));
        slip.setProfessionalTax(getProfessionalTax(earned));
        slip.setIncomeTax(earned.compareTo(new BigDecimal("50000")) > 0
                ? earned.multiply(new BigDecimal("0.05")).setScale(2, RoundingMode.HALF_UP) : BigDecimal.ZERO);
    }

    private void verifyCurrent(PayrollSlip slip) {
        Employee employee = slip.getEmployee();
        var days = calendar(employee, period(slip.getMonth(), slip.getYear()));
        if (!Objects.equals(slip.getWorkingDays(), days.workingDays())
                || !Objects.equals(slip.getEligibleDays(), days.eligibleDays())
                || !Objects.equals(slip.getPresentDays(), days.attendedDays())
                || !Objects.equals(slip.getLeaveDays(), days.paidLeaveDays())
                || slip.getPayableDays() == null || days.payableDays().compareTo(slip.getPayableDays()) != 0
                || employee.getSalary() == null || slip.getSalaryBasis() == null
                || employee.getSalary().compareTo(slip.getSalaryBasis()) != 0) {
            throw new BadRequestException("Payroll inputs changed. Recalculate draft " + slip.getId() + " before approval");
        }
    }

    public PayrollSlip process(Long empId, int month, int year) {
        YearMonth period = period(month, year);
        Employee emp = employeeRepository.lockEmployee(empId, TenantContext.getTenantId())
                .orElseThrow(() -> new ResourceNotFoundException("Employee", "id", empId));
        if (payrollSlipRepository.findByEmployeeIdAndMonthAndYear(empId, month, year).isPresent())
            throw new DuplicateResourceException("Payroll already calculated for this employee and period");

        String tenantId = TenantContext.getTenantId();
        String currency = "INR";
        if (tenantId != null && tenantSettingRepository != null) {
            currency = tenantSettingRepository.findByTenantIdAndConfigKey(tenantId, "CURRENCY_CODE")
                    .map(TenantSetting::getConfigValue)
                    .orElse("INR");
        }

        // Initial creation in DRAFT state for HR review
        PayrollSlip slip = PayrollSlip.builder()
            .employee(emp).month(month).year(year)
            .currency(currency)
            .bonus(BigDecimal.ZERO).overtimeAmount(BigDecimal.ZERO).deductionsAdjustment(BigDecimal.ZERO)
            .status(PayrollStatus.DRAFT).processedAt(LocalDateTime.now())
            .build();

        calculateBase(slip, calendar(emp, period));
        total(slip);
        slip = payrollSlipRepository.save(slip);
        slip.setReimbursements(expenseService.reserveClaimsForPayroll(empId, slip));
        total(slip);
        return slip;
    }

    @Transactional(propagation = org.springframework.transaction.annotation.Propagation.NOT_SUPPORTED)
    public Map<String, Object> processAll(int month, int year) {
        YearMonth period = period(month, year);
        String tenantId = TenantContext.getTenantId();
        var activeEmployees = employeeRepository.findByTenantId(tenantId).stream()
                .filter(e -> e.getDateOfJoining() == null || !e.getDateOfJoining().isAfter(period.atEndOfMonth()))
                .filter(e -> {
                    var end = e.getLastWorkingDate() == null ? e.getDateOfLeaving() : e.getLastWorkingDate();
                    return end == null || !end.isBefore(period.atDay(1));
                }).toList();
        var issues = new ArrayList<Map<String, Object>>();
        int processed = 0;
        BigDecimal totalDraftNet = BigDecimal.ZERO;
        for (Employee emp : activeEmployees) {
            try {
                var net = transactions.execute(tx -> process(emp.getId(), month, year).getNetSalary());
                totalDraftNet = totalDraftNet.add(Objects.requireNonNull(net));
                processed++;
            } catch (BadRequestException | DuplicateResourceException ex) {
                issues.add(Map.of("employeeId", emp.getId(), "employeeNumber", emp.getEmployeeNumber(),
                        "reason", ex.getMessage()));
            }
        }
        int skipped = issues.size();
        Map<String, Object> result = new HashMap<>();
        result.put("issues", issues);
        result.put("totalActive", activeEmployees.size());
        result.put("processed", processed);
        result.put("processedCount", processed);
        result.put("skipped", skipped);
        result.put("draftNet", totalDraftNet);
        result.put("month", month);
        result.put("year", year);
        log.info("Batch draft payroll calculated: {} processed, {} skipped, totalDraftNet={} for month={}/{}",
            processed, skipped, totalDraftNet, month, year);
        auditService.log("PAYROLL_GENERATED", "PAYROLL", null,
            "Generated payroll run for " + month + "/" + year + ": " + processed + " slips calculated (Total: ₹" + totalDraftNet + ")");
        return result;
    }

    public PayrollSlip adjust(Long slipId, PayrollAdjustmentRequest request, String hrEmail) {
        PayrollSlip slip = payrollSlipRepository.lockSlip(slipId, TenantContext.getTenantId())
            .orElseThrow(() -> new ResourceNotFoundException("PayrollSlip", "id", slipId));

        requireDraft(slip);
        if (request.getPresentDays() != null)
            throw new BadRequestException("Correct the attendance register, then recalculate this draft");
        if (Boolean.TRUE.equals(request.getRecalculate())) {
            calculateBase(slip, calendar(slip.getEmployee(), period(slip.getMonth(), slip.getYear())));
        }
        if (request.getBonus() != null) {
            slip.setBonus(amount(request.getBonus()));
        }
        if (request.getOvertimeAmount() != null) {
            slip.setOvertimeAmount(amount(request.getOvertimeAmount()));
        }
        if (request.getDeductionsAdjustment() != null) {
            slip.setDeductionsAdjustment(amount(request.getDeductionsAdjustment()));
        }
        if (request.getBasicSalary() != null) {
            slip.setBasicSalary(amount(request.getBasicSalary()));
        }
        if (request.getHra() != null) {
            slip.setHra(amount(request.getHra()));
        }
        if (request.getSpecialAllowance() != null) {
            slip.setSpecialAllowance(amount(request.getSpecialAllowance()));
        }
        if (request.getPfDeduction() != null) {
            slip.setPfDeduction(amount(request.getPfDeduction()));
        }
        if (request.getIncomeTax() != null) {
            slip.setIncomeTax(amount(request.getIncomeTax()));
        }
        if (request.getHrRemarks() != null && !request.getHrRemarks().isBlank()) {
            slip.setHrRemarks(request.getHrRemarks().trim());
        }

        slip.setAdjustedBy(hrEmail);
        slip.setAdjustedAt(LocalDateTime.now());

        total(slip);
        if (Boolean.TRUE.equals(request.getApproveImmediately())) verifyCurrent(slip);


        if (Boolean.TRUE.equals(request.getApproveImmediately())) {
            slip.setStatus(PayrollStatus.APPROVED);
            slip = payrollSlipRepository.save(slip);
            sendPayrollEmail(slip);
        } else {
            if (slip.getStatus() != PayrollStatus.APPROVED) {
                slip.setStatus(PayrollStatus.DRAFT);
            }
            slip = payrollSlipRepository.save(slip);
        }

        log.info("Payroll slip #{} adjusted by {}", slip.getId(), hrEmail);
        auditService.log("PAYROLL_SLIP_ADJUSTED", "PAYROLL", slip.getId(),
            "Adjusted payroll for " + slip.getEmployee().getFullName() + " (Period: " + slip.getMonth() + "/" + slip.getYear() + ", Net: ₹" + slip.getNetSalary() + ", Remarks: " + slip.getHrRemarks() + ")");
        return slip;
    }

    public PayrollSlip approve(Long slipId, String approverEmail) {
        PayrollSlip slip = payrollSlipRepository.lockSlip(slipId, TenantContext.getTenantId())
            .orElseThrow(() -> new ResourceNotFoundException("PayrollSlip", "id", slipId));
        if (slip.getStatus() == PayrollStatus.PAID) {
            throw new BadRequestException("Paid payroll cannot be approved again");
        }
        requireDraft(slip);
        verifyCurrent(slip);
        slip.setStatus(PayrollStatus.APPROVED);
        slip = payrollSlipRepository.save(slip);
        sendPayrollEmail(slip);
        log.info("Payroll slip #{} approved by {}", slipId, approverEmail);
        auditService.log("PAYROLL_SLIP_APPROVED", "PAYROLL", slip.getId(),
            "Approved payslip for " + slip.getEmployee().getFullName() + " (Period: " + slip.getMonth() + "/" + slip.getYear() + ", Net: ₹" + slip.getNetSalary() + ")");
        return slip;
    }

    public Map<String, Object> approveAll(int month, int year, String approverEmail) {
        String tenantId = TenantContext.getTenantId();
        List<PayrollSlip> slips = payrollSlipRepository.lockPeriod(tenantId, month, year);
        int approvedCount = 0;
        BigDecimal totalNet = BigDecimal.ZERO;

        for (PayrollSlip slip : slips) {
            if (slip.getStatus() == PayrollStatus.DRAFT || slip.getStatus() == PayrollStatus.PROCESSED) {
                verifyCurrent(slip);
                slip.setStatus(PayrollStatus.APPROVED);
                payrollSlipRepository.save(slip);
                sendPayrollEmail(slip);
                approvedCount++;
                totalNet = totalNet.add(slip.getNetSalary());
            }
        }

        Map<String, Object> result = new HashMap<>();
        result.put("approvedCount", approvedCount);
        result.put("approvedNet", totalNet);
        result.put("month", month);
        result.put("year", year);
        log.info("Batch payroll approved: {} slips finalized for month={}/{} by {}", approvedCount, month, year, approverEmail);
        auditService.log("PAYROLL_BATCH_APPROVED", "PAYROLL", null,
            "Approved " + approvedCount + " payroll slips for period " + month + "/" + year + " (Total: ₹" + totalNet + ")");
        return result;
    }

    public Map<String, Object> markBatchPaid(int month, int year, String paymentRef) {
        String tenantId = TenantContext.getTenantId();
        List<PayrollSlip> slips = payrollSlipRepository.lockPeriod(tenantId, month, year);
        if (paymentRef == null || paymentRef.isBlank() || paymentRef.trim().length() > 100)
            throw new BadRequestException("A payment reference of up to 100 characters is required");
        int marked = 0;
        for (PayrollSlip slip : slips) {
            if (slip.getStatus() == PayrollStatus.APPROVED) {
                slip.setStatus(PayrollStatus.PAID);
                slip.setPaidAt(LocalDateTime.now());
                slip.setPaymentReference(paymentRef.trim());
                expenseService.settleClaims(slip);
                payrollSlipRepository.save(slip);
                marked++;
            }
        }
        Map<String, Object> res = new HashMap<>();
        res.put("paidCount", marked);
        res.put("markedPaidCount", marked);
        res.put("month", month);
        res.put("year", year);
        auditService.log("PAYROLL_BATCH_PAID", "PAYROLL", null,
            "Marked " + marked + " payroll slips as PAID for period " + month + "/" + year + (paymentRef != null ? " (Ref: " + paymentRef + ")" : ""));
        return res;
    }

    @Transactional(readOnly = true)
    public Page<PayrollSlip> getPayrollRegister(int month, int year, PayrollStatus status, String search, Pageable pageable) {
        String tenantId = TenantContext.getTenantId();
        boolean hasSearch = (search != null && !search.trim().isEmpty());
        String q = hasSearch ? search.trim().toLowerCase() : "";

        if (status != null && hasSearch) {
            return payrollSlipRepository.findByTenantPeriodStatusAndSearch(tenantId, month, year, status, q, pageable);
        } else if (status != null) {
            return payrollSlipRepository.findByTenantIdAndMonthAndYearAndStatus(tenantId, month, year, status, pageable);
        } else if (hasSearch) {
            return payrollSlipRepository.findByTenantPeriodAndSearch(tenantId, month, year, q, pageable);
        } else {
            return payrollSlipRepository.findByTenantIdAndMonthAndYear(tenantId, month, year, pageable);
        }
    }

    @Transactional(readOnly = true)
    public Map<String, Object> getSummary(int month, int year) {
        String tenantId = TenantContext.getTenantId();
        List<PayrollSlip> slips = payrollSlipRepository.findByTenantIdAndMonthAndYear(tenantId, month, year);

        int totalCount = slips.size();
        int draftCount = 0;
        BigDecimal draftNet = BigDecimal.ZERO;
        int approvedCount = 0;
        BigDecimal approvedNet = BigDecimal.ZERO;
        int paidCount = 0;
        BigDecimal paidNet = BigDecimal.ZERO;
        BigDecimal totalNet = BigDecimal.ZERO;

        for (PayrollSlip slip : slips) {
            BigDecimal net = slip.getNetSalary() != null ? slip.getNetSalary() : BigDecimal.ZERO;
            totalNet = totalNet.add(net);
            if (slip.getStatus() == PayrollStatus.DRAFT || slip.getStatus() == PayrollStatus.PROCESSED) {
                draftCount++;
                draftNet = draftNet.add(net);
            } else if (slip.getStatus() == PayrollStatus.APPROVED) {
                approvedCount++;
                approvedNet = approvedNet.add(net);
            } else if (slip.getStatus() == PayrollStatus.PAID) {
                paidCount++;
                paidNet = paidNet.add(net);
            }
        }

        Map<String, Object> summary = new HashMap<>();
        summary.put("month", month);
        summary.put("year", year);
        summary.put("totalCount", totalCount);
        summary.put("draftCount", draftCount);
        summary.put("draftNet", draftNet);
        summary.put("approvedCount", approvedCount);
        summary.put("approvedNet", approvedNet);
        summary.put("paidCount", paidCount);
        summary.put("paidNet", paidNet);
        summary.put("totalNet", totalNet);
        return summary;
    }

    @Transactional(readOnly = true)
    public Page<PayrollSlip> getSlipsForEmployee(Long empId, Pageable pageable, boolean isHrOrAdmin) {
        if (!isHrOrAdmin) {
            var auth = org.springframework.security.core.context.SecurityContextHolder.getContext().getAuthentication();
            if (auth != null && auth.getName() != null) {
                Employee callerEmp = employeeRepository.findByEmail(auth.getName()).orElse(null);
                if (callerEmp == null || !callerEmp.getId().equals(empId)) {
                    throw new org.springframework.security.access.AccessDeniedException("Access denied: You can only view your own payslips.");
                }
            }
        }
        if (isHrOrAdmin) {
            return payrollSlipRepository.findByEmployeeIdOrderByYearDescMonthDesc(empId, pageable);
        } else {
            return payrollSlipRepository.findByEmployeeIdAndStatusInOrderByYearDescMonthDesc(
                empId, List.of(PayrollStatus.APPROVED, PayrollStatus.PAID), pageable);
        }
    }

    @Transactional(readOnly = true)
    public Optional<PayrollSlip> getSlip(Long empId, int month, int year) {
        var auth = org.springframework.security.core.context.SecurityContextHolder.getContext().getAuthentication();
        if (auth == null || !auth.isAuthenticated())
            throw new org.springframework.security.access.AccessDeniedException("Authentication required");
        boolean elevated = auth.getAuthorities().stream()
                .anyMatch(a -> java.util.Set.of("ROLE_ADMIN", "ROLE_HR", "ROLE_SUPER_ADMIN").contains(a.getAuthority()));
        if (!elevated && employeeRepository.findByEmail(auth.getName())
                .filter(e -> e.getId().equals(empId)).isEmpty())
            throw new org.springframework.security.access.AccessDeniedException("Only your own payslip is available");
        return payrollSlipRepository.findByEmployeeIdAndMonthAndYear(empId, month, year)
                .filter(s -> elevated || s.getStatus() == PayrollStatus.APPROVED || s.getStatus() == PayrollStatus.PAID);
    }

    @Transactional(readOnly = true)
    public List<BankDisbursementDto> getBankBatchDisbursements(int month, int year) {
        String tenantId = TenantContext.getTenantId();
        String tenantCurrency = "INR";
        if (tenantId != null && tenantSettingRepository != null) {
            tenantCurrency = tenantSettingRepository.findByTenantIdAndConfigKey(tenantId, "CURRENCY_CODE")
                    .map(TenantSetting::getConfigValue)
                    .orElse("INR");
        }
        List<PayrollSlip> slips = payrollSlipRepository.findByTenantIdAndMonthAndYear(tenantId, month, year);
        List<BankDisbursementDto> list = new ArrayList<>();
        for (PayrollSlip slip : slips) {
            if (slip.getStatus() != PayrollStatus.APPROVED || slip.getNetSalary() == null
                    || slip.getNetSalary().signum() <= 0) continue;
            Employee emp = slip.getEmployee();
            String accNo = emp.getBankAccountNumber();
            String ifsc = emp.getIfscCode();
            String bankName = emp.getBankName();
            if (accNo == null || accNo.isBlank() || ifsc == null || ifsc.isBlank()
                    || bankName == null || bankName.isBlank())
                throw new BadRequestException("Complete bank details for " + emp.getEmployeeNumber());
            String pType = (slip.getNetSalary() != null && slip.getNetSalary().compareTo(new BigDecimal("200000")) >= 0)
                ? "RTGS" : "NEFT";

            list.add(BankDisbursementDto.builder()
                .employeeNumber(emp.getEmployeeNumber())
                .employeeName(emp.getFullName())
                .bankAccountNumber(accNo)
                .bankName(bankName)
                .ifscCode(ifsc)
                .netSalary(slip.getNetSalary())
                .currency(slip.getCurrency() != null ? slip.getCurrency() : tenantCurrency)
                .paymentType(pType)
                .narration("SALARY_" + month + "_" + year)
                .month(month)
                .year(year)
                .build());
        }
        return list;
    }

    @Transactional(readOnly = true)
    public String generateBankBatchCsv(int month, int year) {
        return generateBankBatchCsv(month, year, false);
    }

    @Transactional(readOnly = true)
    public String generateBankBatchCsv(int month, int year, boolean masked) {
        List<BankDisbursementDto> items = getBankBatchDisbursements(month, year);
        StringBuilder sb = new StringBuilder();
        sb.append("SrNo,EmployeeNumber,BeneficiaryName,AccountNumber,IFSCCode,BankName,Amount,Currency,PaymentType,Narration\n");
        int count = 1;
        for (BankDisbursementDto item : items) {
            String accNo = masked ? maskAccountNumber(item.getBankAccountNumber()) : item.getBankAccountNumber();
            String curr = item.getCurrency() != null ? item.getCurrency() : "INR";
            sb.append(count++).append(",")
              .append("\"").append(item.getEmployeeNumber()).append("\",")
              .append("\"").append(item.getEmployeeName()).append("\",")
              .append("\"").append(accNo).append("\",")
              .append("\"").append(item.getIfscCode()).append("\",")
              .append("\"").append(item.getBankName()).append("\",")
              .append(item.getNetSalary() != null ? item.getNetSalary().toPlainString() : "0.00").append(",")
              .append("\"").append(curr).append("\",")
              .append(item.getPaymentType()).append(",")
              .append("\"").append(item.getNarration()).append("\"\n");
        }
        auditService.log("PAYROLL_BANK_EXPORT", "PAYROLL", null,
            "Exported NEFT/RTGS bank disbursement batch CSV for period " + month + "/" + year + " (" + items.size() + " records, masked=" + masked + ")");
        return sb.toString();
    }

    private String maskAccountNumber(String acc) {
        if (acc == null || acc.isBlank() || "PENDING_UPDATE".equalsIgnoreCase(acc)) {
            return "PENDING_UPDATE";
        }
        if (acc.length() <= 4) {
            return "••••••••";
        }
        return "••••••••" + acc.substring(acc.length() - 4);
    }

    private void sendPayrollEmail(PayrollSlip slip) {
        org.springframework.transaction.support.TransactionSynchronizationManager.registerSynchronization(
                new org.springframework.transaction.support.TransactionSynchronization() {
                    @Override public void afterCommit() { deliverPayrollEmail(slip); }
                });
    }

    private void deliverPayrollEmail(PayrollSlip slip) {
        try {
            Employee emp = slip.getEmployee();
            if (emp != null && emp.getEmail() != null) {
                String[] monthNames = {"","January","February","March","April","May","June",
                                       "July","August","September","October","November","December"};
                int m = (slip.getMonth() != null && slip.getMonth() >= 1 && slip.getMonth() <= 12) ? slip.getMonth() : 1;
                String netStr = (slip.getNetSalary() != null) ? "₹ " + slip.getNetSalary().toPlainString() : "₹ 0.00";
                emailService.sendPayrollProcessedEmail(
                    emp.getEmail(), emp.getFirstName(), monthNames[m], String.valueOf(slip.getYear()),
                    netStr
                );
            }
        } catch (Exception e) {
            log.warn("Failed to send payroll notification email for slip #{}: {}", slip.getId(), e.getMessage());
        }
    }

    private void requireDraft(PayrollSlip slip) {
        if (slip.getStatus() != PayrollStatus.DRAFT && slip.getStatus() != PayrollStatus.PROCESSED)
            throw new BadRequestException("Only a draft can be adjusted or approved");
    }

    private BigDecimal amount(BigDecimal value) {
        if (value.signum() < 0 || value.stripTrailingZeros().scale() > 2 || value.precision() - value.scale() > 10)
            throw new BadRequestException("Enter a non-negative amount with at most two decimal places");
        return value;
    }

    private void total(PayrollSlip slip) {
        BigDecimal gross = sum(slip.getBasicSalary(), slip.getHra(), slip.getSpecialAllowance(),
                slip.getOtherAllowances(), slip.getBonus(), slip.getOvertimeAmount());
        BigDecimal deductions = sum(slip.getPfDeduction(), slip.getProfessionalTax(), slip.getIncomeTax(),
                slip.getOtherDeductions(), slip.getDeductionsAdjustment());
        BigDecimal net = sum(gross, slip.getReimbursements()).subtract(deductions);
        if (net.signum() < 0) throw new BadRequestException("Deductions exceed earnings and reimbursements");
        slip.setGrossSalary(amount(gross));
        slip.setTotalDeductions(amount(deductions));
        slip.setNetSalary(amount(net));
    }

    private BigDecimal sum(BigDecimal... values) {
        return Arrays.stream(values).filter(Objects::nonNull).reduce(BigDecimal.ZERO, BigDecimal::add);
    }

    private BigDecimal getProfessionalTax(BigDecimal monthlySalary) {
        if (monthlySalary.compareTo(new BigDecimal("15000")) < 0) return BigDecimal.ZERO;
        if (monthlySalary.compareTo(new BigDecimal("20000")) < 0) return new BigDecimal("150");
        return new BigDecimal("200");
    }
}
