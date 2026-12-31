package com.hrms.modules.payroll.service;

import com.hrms.entity.Attendance;
import com.hrms.entity.Employee;
import com.hrms.entity.LeaveRequest;
import com.hrms.enums.*;
import com.hrms.exception.BadRequestException;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.time.YearMonth;
import java.util.*;

record PayrollCalendar(int workingDays, int eligibleDays, int attendedDays, int paidLeaveDays,
                       BigDecimal payableDays) {

    BigDecimal earnings(BigDecimal monthlySalary) {
        if (monthlySalary == null || monthlySalary.signum() <= 0)
            throw new BadRequestException("A positive monthly salary is required");
        return monthlySalary.multiply(payableDays)
                .divide(BigDecimal.valueOf(workingDays), 2, RoundingMode.HALF_UP);
    }

    static PayrollCalendar reconcile(Employee employee, YearMonth period, List<Attendance> entries,
                                     List<LeaveRequest> requests, Set<LocalDate> rosterDays) {
        LocalDate joined = employee.getDateOfJoining();
        LocalDate last = employee.getLastWorkingDate() != null
                ? employee.getLastWorkingDate() : employee.getDateOfLeaving();
        if (joined == null) throw new BadRequestException("Missing joining date");
        if (last == null && EnumSet.of(EmploymentStatus.INACTIVE, EmploymentStatus.RESIGNED,
                EmploymentStatus.TERMINATED).contains(employee.getEmploymentStatus()))
            throw new BadRequestException("Confirm the last working date before running payroll");

        Map<LocalDate, Attendance> attendance = new HashMap<>();
        for (Attendance row : entries) {
            if (attendance.put(row.getDate(), row) != null)
                throw new BadRequestException("Duplicate attendance on " + row.getDate());
        }
        List<String> issues = new ArrayList<>();
        int scheduled = 0, eligible = 0, attended = 0, paidLeave = 0, halfUnits = 0;
        for (int day = 1; day <= period.lengthOfMonth(); day++) {
            LocalDate date = period.atDay(day);
            if (date.getDayOfWeek().getValue() > 5 && !rosterDays.contains(date)) continue;
            scheduled++;
            if (date.isBefore(joined) || (last != null && date.isAfter(last))) continue;
            eligible++;
            Attendance row = attendance.get(date);
            AttendanceStatus status = row == null ? null : row.getStatus();
            List<LeaveRequest> leave = requests.stream()
                    .filter(l -> l.getStatus() == LeaveStatus.APPROVED || l.getStatus() == LeaveStatus.PENDING)
                    .filter(l -> !date.isBefore(l.getStartDate()) && !date.isAfter(l.getEndDate())).toList();

            if (row != null && ("PENDING".equalsIgnoreCase(row.getRegularizationStatus())
                    || (row.getCheckInTime() == null) != (row.getCheckOutTime() == null))) {
                issues.add(date + " incomplete attendance");
            } else if (leave.size() > 1 || (!leave.isEmpty() && leave.get(0).getStatus() == LeaveStatus.PENDING)) {
                issues.add(date + " pending or overlapping leave");
            } else if (status == AttendanceStatus.HOLIDAY) {
                halfUnits += 2;
            } else if (!leave.isEmpty()) {
                if (status != null && status != AttendanceStatus.ON_LEAVE && status != AttendanceStatus.ABSENT) {
                    issues.add(date + " both work and leave");
                } else if (leave.get(0).getLeaveType() != LeaveType.UNPAID) {
                    paidLeave++;
                    halfUnits += 2;
                }
            } else if (status == null || status == AttendanceStatus.ON_LEAVE) {
                issues.add(date + " missing attendance or approved leave");
            } else if (status != AttendanceStatus.ABSENT) {
                attended++;
                halfUnits += status == AttendanceStatus.HALF_DAY ? 1 : 2;
            }
        }
        if (eligible == 0) throw new BadRequestException("No scheduled days in the employment period");
        if (!issues.isEmpty()) throw new BadRequestException("Review " + String.join(", ", issues));
        return new PayrollCalendar(scheduled, eligible, attended, paidLeave, BigDecimal.valueOf(halfUnits * 5L, 1));
    }
}
