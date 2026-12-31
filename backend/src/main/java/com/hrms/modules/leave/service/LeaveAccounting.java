package com.hrms.modules.leave.service;

import com.hrms.entity.Employee;
import com.hrms.entity.LeaveRequest;
import com.hrms.enums.LeaveType;
import com.hrms.exception.BadRequestException;
import com.hrms.infrastructure.multitenancy.context.TenantContext;
import com.hrms.modules.leave.repository.EmployeeLeaveBalanceRepository;
import com.hrms.modules.shift.repository.RosterAssignmentRepository;
import com.hrms.repository.EmployeeRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.TreeMap;
import java.util.stream.Collectors;

@Service
@RequiredArgsConstructor
public class LeaveAccounting {
    private final EmployeeLeaveBalanceRepository balances;
    private final EmployeeRepository employees;
    private final RosterAssignmentRepository rosters;

    public int check(Employee employee, LeaveType type, LocalDate start, LocalDate end) {
        return account(employee, type, start, end, false);
    }

    public void deduct(LeaveRequest request) {
        Employee employee = employees.lockEmployee(request.getEmployee().getId(), TenantContext.getTenantId())
                .orElseThrow(() -> new BadRequestException("Employee unavailable for leave approval"));
        int days = account(employee, request.getLeaveType(), request.getStartDate(), request.getEndDate(), true);
        if (!Integer.valueOf(days).equals(request.getNumberOfDays()))
            throw new BadRequestException("Schedule changed. Cancel and resubmit leave");
    }

    private int account(Employee employee, LeaveType type, LocalDate start, LocalDate end, boolean debit) {
        var roster = rosters.findEmployeeRosterRange(TenantContext.getTenantId(), employee.getId(), start, end)
                .stream().filter(r -> !"CANCELLED".equals(r.getStatus()))
                .map(r -> r.getEffectiveDate()).collect(Collectors.toSet());
        var years = new TreeMap<Integer, Integer>();
        for (LocalDate date = start; !date.isAfter(end); date = date.plusDays(1)) {
            if (date.getDayOfWeek().getValue() <= 5 || roster.contains(date))
                years.merge(date.getYear(), 1, Integer::sum);
        }
        int total = years.values().stream().mapToInt(Integer::intValue).sum();
        if (total == 0) throw new BadRequestException("Leave must include a scheduled workday");
        if (type == LeaveType.UNPAID) return total;

        for (var entry : years.entrySet()) {
            int year = entry.getKey();
            var balance = balances.findByEmployeeIdAndLeaveTypeAndYear(employee.getId(), type, year).orElse(null);
            Integer legacy = switch (type) {
                case SICK -> employee.getSickLeaveBalance();
                case CASUAL -> employee.getCasualLeaveBalance();
                default -> employee.getLeaveBalance();
            };
            if (balance == null && (year != LocalDate.now().getYear() || legacy == null))
                throw new BadRequestException("Configure " + type + " leave balance for " + year);
            BigDecimal available = balance == null ? BigDecimal.valueOf(legacy) : balance.getBalanceDays();
            BigDecimal days = BigDecimal.valueOf(entry.getValue());
            if (available == null || available.compareTo(days) < 0)
                throw new BadRequestException("Insufficient " + type + " leave for " + year);
            if (!debit) continue;
            BigDecimal remaining = available.subtract(days);
            if (balance != null) {
                balance.setBalanceDays(remaining);
                balance.setUsedDays((balance.getUsedDays() == null ? BigDecimal.ZERO : balance.getUsedDays()).add(days));
            }
            if (year == LocalDate.now().getYear()) {
                switch (type) {
                    case SICK -> employee.setSickLeaveBalance(remaining.intValue());
                    case CASUAL -> employee.setCasualLeaveBalance(remaining.intValue());
                    default -> {
                        if (type == LeaveType.ANNUAL || balance == null)
                            employee.setLeaveBalance(remaining.intValue());
                    }
                }
            }
        }
        return total;
    }
}
