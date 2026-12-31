package com.hrms.modules.payroll.service;

import com.hrms.entity.Attendance;
import com.hrms.entity.Employee;
import com.hrms.entity.LeaveRequest;
import com.hrms.enums.*;
import com.hrms.exception.BadRequestException;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.time.*;
import java.util.*;

import static org.assertj.core.api.Assertions.*;

class PayrollCalendarTest {
    private final YearMonth period = YearMonth.of(2026, 2);
    private final Employee employee = Employee.builder().dateOfJoining(period.atDay(1)).build();
    private final List<Attendance> entries = new ArrayList<>();
    private final List<LeaveRequest> leaves = new ArrayList<>();
    private final Set<LocalDate> roster = new HashSet<>();

    private PayrollCalendar calculate() {
        return PayrollCalendar.reconcile(employee, period, entries, leaves, roster);
    }

    private Attendance record(int day, AttendanceStatus status) {
        Attendance row = Attendance.builder().date(period.atDay(day)).status(status).build();
        entries.add(row);
        return row;
    }

    private LeaveRequest leave(int day, LeaveType type) {
        LeaveRequest request = LeaveRequest.builder().startDate(period.atDay(day)).endDate(period.atDay(day))
                .leaveType(type).status(LeaveStatus.APPROVED).build();
        leaves.add(request);
        return request;
    }

    @Test void missingDaysHoldPayrollButExplicitAbsencesProduceZero() {
        assertThatThrownBy(this::calculate).isInstanceOf(BadRequestException.class).hasMessageContaining("2026-02-02");
        for (int day = 1; day <= 28; day++) record(day, AttendanceStatus.ABSENT);
        assertThat(calculate().earnings(BigDecimal.TEN)).isEqualByComparingTo("0.00");
    }

    @Test void proratesAndCountsEachDateOnce() {
        employee.setDateOfJoining(period.atDay(9));
        employee.setLastWorkingDate(period.atDay(13));
        record(9, AttendanceStatus.HALF_DAY);
        record(10, AttendanceStatus.ON_LEAVE);
        leave(10, LeaveType.ANNUAL);
        leave(11, LeaveType.UNPAID);
        record(12, AttendanceStatus.HOLIDAY);
        record(13, AttendanceStatus.WORK_FROM_HOME);
        PayrollCalendar result = calculate();
        assertThat(result).isEqualTo(new PayrollCalendar(20, 5, 2, 1, new BigDecimal("3.5")));
        assertThat(result.earnings(new BigDecimal("10001"))).isEqualByComparingTo("1750.18");
        assertThatThrownBy(() -> result.earnings(null)).isInstanceOf(BadRequestException.class);
    }

    @Test void conflictsAndPendingCorrectionsHoldPayroll() {
        employee.setLastWorkingDate(period.atDay(2));
        Attendance row = record(2, AttendanceStatus.PRESENT);
        LeaveRequest request = leave(2, LeaveType.SICK);
        assertThatThrownBy(this::calculate).hasMessageContaining("both work and leave");
        request.setStatus(LeaveStatus.PENDING);
        assertThatThrownBy(this::calculate).hasMessageContaining("pending");
        leaves.clear();
        row.setRegularizationStatus("PENDING");
        assertThatThrownBy(this::calculate).hasMessageContaining("incomplete");
        row.setRegularizationStatus(null);
        row.setCheckInTime(LocalTime.NOON);
        assertThatThrownBy(this::calculate).hasMessageContaining("incomplete");
    }

    @Test void rosterAddsWeekendShiftToSchedule() {
        employee.setDateOfJoining(period.atDay(28));
        roster.add(period.atDay(28));
        record(28, AttendanceStatus.LATE_ARRIVAL);
        assertThat(calculate()).isEqualTo(new PayrollCalendar(21, 1, 1, 0, new BigDecimal("1.0")));
    }
}
