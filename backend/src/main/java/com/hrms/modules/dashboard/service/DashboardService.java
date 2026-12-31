package com.hrms.modules.dashboard.service;

import com.hrms.dto.response.*;
import com.hrms.enums.AttendanceStatus;
import com.hrms.enums.EmploymentStatus;
import com.hrms.enums.LeaveStatus;
import com.hrms.modules.employee.service.EmployeeService;
import com.hrms.repository.*;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.domain.*;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.*;
import java.util.*;
import java.util.stream.Collectors;

@Service @Slf4j @RequiredArgsConstructor @Transactional(readOnly = true)
public class DashboardService {

    private final EmployeeRepository employeeRepository;
    private final DepartmentRepository departmentRepository;
    private final AttendanceRepository attendanceRepository;
    private final LeaveRequestRepository leaveRepository;
    private final JobPostingRepository jobPostingRepository;
    private final EmployeeService employeeService;

    public DashboardStats getAdminDashboard() {
        LocalDate today = LocalDate.now();
        String tenantId = com.hrms.infrastructure.multitenancy.context.TenantContext.getTenantId();

        long totalEmp = (tenantId != null && !tenantId.isBlank())
                ? employeeRepository.countByTenantId(tenantId)
                : employeeRepository.count();
        long activeEmp = (tenantId != null && !tenantId.isBlank())
                ? employeeRepository.countByTenantIdAndEmploymentStatus(tenantId, EmploymentStatus.ACTIVE)
                : employeeRepository.countActive();
        long totalDepts = (tenantId != null && !tenantId.isBlank())
                ? departmentRepository.countByTenantId(tenantId)
                : departmentRepository.count();

        long presentOnly = attendanceRepository.countByTenantIdAndDateAndStatus(tenantId, today, AttendanceStatus.PRESENT);
        long lateArrival = attendanceRepository.countByTenantIdAndDateAndStatus(tenantId, today, AttendanceStatus.LATE_ARRIVAL);
        long workFromHome = attendanceRepository.countByTenantIdAndDateAndStatus(tenantId, today, AttendanceStatus.WORK_FROM_HOME);
        long halfDay = attendanceRepository.countByTenantIdAndDateAndStatus(tenantId, today, AttendanceStatus.HALF_DAY);
        long presentToday = presentOnly + lateArrival + workFromHome + halfDay;

        long onLeaveToday = attendanceRepository.countByTenantIdAndDateAndStatus(tenantId, today, AttendanceStatus.ON_LEAVE);
        long explicitAbsent = attendanceRepository.countByTenantIdAndDateAndStatus(tenantId, today, AttendanceStatus.ABSENT);
        long absentToday = explicitAbsent > 0 ? explicitAbsent : Math.max(0, activeEmp - presentToday - onLeaveToday);
        long pendingLeaves = leaveRepository.countByTenantIdAndStatus(tenantId, LeaveStatus.PENDING);
        long openJobs = (tenantId != null && !tenantId.isBlank())
                ? jobPostingRepository.countByTenantIdAndStatus(tenantId, "OPEN")
                : jobPostingRepository.countByStatus("OPEN");

        // Employees by department map (scoped to tenant)
        Map<String, Long> byDept = new LinkedHashMap<>();
        employeeRepository.countByDepartmentForTenant(tenantId).forEach(r -> byDept.put((String) r[0], (Long) r[1]));

        // Headcount trend: last 6 months (dynamically calculated based on joined and retained employees)
        Map<String, Long> trend = new LinkedHashMap<>();
        for (int i = 5; i >= 0; i--) {
            YearMonth ym = YearMonth.now().minusMonths(i);
            LocalDate endOfMonth = ym.atEndOfMonth();
            Long headcount = employeeRepository.countHeadcountAtDate(tenantId, endOfMonth);
            trend.put(ym.getMonth().name().substring(0, 3) + " " + ym.getYear(), headcount != null ? headcount : 0L);
        }

        // Recent hires
        var recentHires = (tenantId != null && !tenantId.isBlank()
            ? employeeRepository.findByTenantId(tenantId, PageRequest.of(0, 5, Sort.by("dateOfJoining").descending()))
            : employeeRepository.findAll(PageRequest.of(0, 5, Sort.by("dateOfJoining").descending())))
            .stream().map(employeeService::toResponse).collect(Collectors.toList());

        // Upcoming birthdays (next 7 days)
        LocalDate nextWeek = today.plusDays(7);
        int startDay = today.getMonthValue() * 100 + today.getDayOfMonth();
        int endDay = nextWeek.getMonthValue() * 100 + nextWeek.getDayOfMonth();
        List<Map<String, Object>> birthdays = (endDay >= startDay
            ? employeeRepository.findUpcomingBirthdaysBetweenForTenant(tenantId, startDay, endDay)
            : employeeRepository.findUpcomingBirthdaysWrapForTenant(tenantId, startDay, endDay))
            .stream()
            .map(e -> {
                Map<String, Object> m = new LinkedHashMap<>();
                m.put("id", e.getId()); m.put("name", e.getFullName());
                m.put("dateOfBirth", e.getDateOfBirth());
                m.put("department", e.getDepartment() != null ? e.getDepartment().getName() : null);
                return m;
            }).collect(Collectors.toList());

        return DashboardStats.builder()
            .totalEmployees(totalEmp).activeEmployees(activeEmp)
            .totalDepartments(totalDepts)
            .presentToday(presentToday).absentToday(absentToday).onLeaveToday(onLeaveToday)
            .pendingLeaveRequests(pendingLeaves).openJobPostings(openJobs)
            .employeesByDepartment(byDept).headcountTrend(trend)
            .recentHires(recentHires).upcomingBirthdays(birthdays)
            .build();
    }
}
