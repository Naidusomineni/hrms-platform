-- Schema-only baseline for new PostgreSQL installations. Existing Flyway histories use V migrations.
CREATE TABLE public.announcement_acknowledgments (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    acknowledged_at timestamp(6) without time zone NOT NULL,
    announcement_id bigint NOT NULL,
    user_id bigint NOT NULL
);

CREATE SEQUENCE public.announcement_acknowledgments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.announcement_acknowledgments_id_seq OWNED BY public.announcement_acknowledgments.id;

CREATE TABLE public.appraisal_cycles (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    end_date date NOT NULL,
    name character varying(150) NOT NULL,
    start_date date NOT NULL,
    status character varying(50) NOT NULL,
    year integer NOT NULL
);

CREATE SEQUENCE public.appraisal_cycles_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.appraisal_cycles_id_seq OWNED BY public.appraisal_cycles.id;

CREATE TABLE public.approval_delegations (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    end_date date NOT NULL,
    is_active boolean NOT NULL,
    notes text,
    request_types character varying(255) NOT NULL,
    start_date date NOT NULL,
    delegatee_id bigint NOT NULL,
    delegator_id bigint NOT NULL
);

CREATE SEQUENCE public.approval_delegations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.approval_delegations_id_seq OWNED BY public.approval_delegations.id;

CREATE TABLE public.asset_allocations (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    allocated_at timestamp(6) without time zone NOT NULL,
    allocation_status character varying(50) NOT NULL,
    notes text,
    returned_at timestamp(6) without time zone,
    asset_id bigint NOT NULL,
    employee_id bigint NOT NULL
);

CREATE SEQUENCE public.asset_allocations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.asset_allocations_id_seq OWNED BY public.asset_allocations.id;

CREATE TABLE public.assets (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    asset_tag character varying(50) NOT NULL,
    brand character varying(100),
    category character varying(50) NOT NULL,
    condition_status character varying(50),
    cost numeric(12,2),
    model character varying(100),
    purchase_date date,
    serial_number character varying(100),
    status character varying(50),
    warranty_expiry date
);

CREATE SEQUENCE public.assets_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.assets_id_seq OWNED BY public.assets.id;

CREATE TABLE public.attendance (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    break_minutes integer,
    check_in_latitude numeric(10,7),
    check_in_longitude numeric(10,7),
    check_in_time time(6) without time zone,
    check_out_latitude numeric(10,7),
    check_out_longitude numeric(10,7),
    check_out_time time(6) without time zone,
    date date NOT NULL,
    device_id character varying(100),
    geofence_status character varying(30),
    ip_address character varying(50),
    is_on_break boolean,
    last_break_start timestamp(6) without time zone,
    late_arrival_reason character varying(500),
    overtime_hours double precision,
    punch_source character varying(50),
    regularization_status character varying(30),
    remarks character varying(500),
    selfie_url character varying(500),
    status character varying(25) NOT NULL,
    work_mode character varying(30),
    working_hours double precision,
    employee_id bigint NOT NULL,
    office_location_id bigint,
    CONSTRAINT attendance_status_check CHECK (((status)::text = ANY ((ARRAY['PRESENT'::character varying, 'ABSENT'::character varying, 'HALF_DAY'::character varying, 'WORK_FROM_HOME'::character varying, 'ON_LEAVE'::character varying, 'HOLIDAY'::character varying, 'LATE_ARRIVAL'::character varying])::text[])))
);

CREATE SEQUENCE public.attendance_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.attendance_id_seq OWNED BY public.attendance.id;

CREATE TABLE public.attendance_policies (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    absent_threshold_hours numeric(4,2) NOT NULL,
    allowed_punch_methods character varying(255) NOT NULL,
    auto_deduct_break boolean NOT NULL,
    break_deduction_minutes integer NOT NULL,
    description text,
    early_departure_minutes integer NOT NULL,
    early_departure_penalty character varying(32),
    effective_from date NOT NULL,
    full_day_hours numeric(4,2) NOT NULL,
    grace_period_minutes integer NOT NULL,
    half_day_hours numeric(4,2) NOT NULL,
    is_active boolean NOT NULL,
    is_default boolean NOT NULL,
    late_penalty_action character varying(32) NOT NULL,
    max_late_allowed_per_month integer NOT NULL,
    max_regularizations_per_month integer NOT NULL,
    min_overtime_threshold_minutes integer NOT NULL,
    overtime_enabled boolean NOT NULL,
    overtime_requires_approval boolean NOT NULL,
    policy_code character varying(50) NOT NULL,
    policy_name character varying(150) NOT NULL,
    regularization_filing_window_days integer NOT NULL,
    shift_end_time time(6) without time zone,
    shift_start_time time(6) without time zone
);

CREATE SEQUENCE public.attendance_policies_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.attendance_policies_id_seq OWNED BY public.attendance_policies.id;

CREATE TABLE public.attendance_regularizations (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    date date NOT NULL,
    reason character varying(500) NOT NULL,
    requested_check_in time(6) without time zone,
    requested_check_out time(6) without time zone,
    reviewed_at timestamp(6) without time zone,
    reviewer_comments character varying(500),
    status character varying(25) NOT NULL,
    attendance_id bigint,
    employee_id bigint NOT NULL,
    reviewer_id bigint
);

CREATE SEQUENCE public.attendance_regularizations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.attendance_regularizations_id_seq OWNED BY public.attendance_regularizations.id;

CREATE TABLE public.audit_logs (
    id bigint NOT NULL,
    action character varying(100) NOT NULL,
    description character varying(500),
    entity_id bigint,
    entity_type character varying(50),
    ip_address character varying(50),
    module character varying(50),
    new_values json,
    old_values json,
    performed_at timestamp(6) without time zone NOT NULL,
    performed_by character varying(150),
    request_id character varying(100),
    tenant_id character varying(64) NOT NULL
);

CREATE SEQUENCE public.audit_logs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.audit_logs_id_seq OWNED BY public.audit_logs.id;

CREATE TABLE public.biometric_devices (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    device_code character varying(50) NOT NULL,
    device_name character varying(100) NOT NULL,
    ip_address character varying(50),
    is_active boolean NOT NULL,
    last_sync_at timestamp(6) without time zone,
    location character varying(100)
);

CREATE SEQUENCE public.biometric_devices_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.biometric_devices_id_seq OWNED BY public.biometric_devices.id;

CREATE TABLE public.candidates (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    current_ctc numeric(12,2),
    email character varying(150),
    expected_ctc numeric(12,2),
    experience_years integer,
    linkedin_url character varying(300),
    name character varying(150) NOT NULL,
    notes text,
    notice_period_days integer,
    phone character varying(20),
    rejection_reason character varying(500),
    resume_url character varying(500),
    source character varying(100),
    stage character varying(30),
    job_posting_id bigint NOT NULL,
    referred_by bigint,
    CONSTRAINT candidates_stage_check CHECK (((stage)::text = ANY ((ARRAY['APPLIED'::character varying, 'SCREENING'::character varying, 'INTERVIEW_ROUND_1'::character varying, 'INTERVIEW_ROUND_2'::character varying, 'TECHNICAL'::character varying, 'HR_ROUND'::character varying, 'OFFER_PENDING'::character varying, 'OFFER_ACCEPTED'::character varying, 'OFFER_REJECTED'::character varying, 'HIRED'::character varying, 'DROPPED'::character varying])::text[])))
);

CREATE SEQUENCE public.candidates_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.candidates_id_seq OWNED BY public.candidates.id;

CREATE TABLE public.company_announcements (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    acknowledgment_required boolean NOT NULL,
    category character varying(32) NOT NULL,
    content text NOT NULL,
    expires_at timestamp(6) without time zone,
    pinned boolean NOT NULL,
    priority character varying(20) NOT NULL,
    published_at timestamp(6) without time zone NOT NULL,
    target_audience character varying(32) NOT NULL,
    title character varying(255) NOT NULL,
    author_id bigint NOT NULL,
    department_id bigint
);

CREATE SEQUENCE public.company_announcements_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.company_announcements_id_seq OWNED BY public.company_announcements.id;

CREATE TABLE public.departments (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    budget double precision,
    code character varying(10),
    deleted boolean,
    description character varying(500),
    is_active boolean,
    location character varying(100),
    name character varying(100) NOT NULL,
    manager_id bigint
);

CREATE SEQUENCE public.departments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.departments_id_seq OWNED BY public.departments.id;

CREATE TABLE public.employee_documents (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    category character varying(50) NOT NULL,
    document_number character varying(100),
    expiry_date date,
    file_name character varying(255) NOT NULL,
    file_path character varying(500) NOT NULL,
    file_size bigint NOT NULL,
    issue_date date,
    mime_type character varying(100) NOT NULL,
    status character varying(25) NOT NULL,
    title character varying(150) NOT NULL,
    verification_remarks character varying(500),
    verified_at timestamp(6) without time zone,
    employee_id bigint NOT NULL,
    verified_by bigint
);

CREATE SEQUENCE public.employee_documents_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.employee_documents_id_seq OWNED BY public.employee_documents.id;

CREATE TABLE public.employee_goals (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    description text,
    metric_current character varying(100),
    metric_target character varying(100),
    progress integer,
    status character varying(50) NOT NULL,
    title character varying(255) NOT NULL,
    weightage integer,
    cycle_id bigint,
    employee_id bigint NOT NULL
);

CREATE SEQUENCE public.employee_goals_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.employee_goals_id_seq OWNED BY public.employee_goals.id;

CREATE TABLE public.employee_leave_balances (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    allocated_days numeric(5,2) NOT NULL,
    balance_days numeric(5,2) NOT NULL,
    leave_type character varying(30) NOT NULL,
    pending_days numeric(5,2) NOT NULL,
    used_days numeric(5,2) NOT NULL,
    year integer NOT NULL,
    employee_id bigint NOT NULL,
    CONSTRAINT employee_leave_balances_leave_type_check CHECK (((leave_type)::text = ANY ((ARRAY['ANNUAL'::character varying, 'SICK'::character varying, 'CASUAL'::character varying, 'MATERNITY'::character varying, 'PATERNITY'::character varying, 'UNPAID'::character varying, 'COMPENSATORY'::character varying, 'EMERGENCY'::character varying, 'BEREAVEMENT'::character varying])::text[])))
);

CREATE SEQUENCE public.employee_leave_balances_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.employee_leave_balances_id_seq OWNED BY public.employee_leave_balances.id;

CREATE TABLE public.employee_requests (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    amount numeric(10,2),
    approver_comments character varying(500),
    attachment_url character varying(500),
    current_step integer NOT NULL,
    description text,
    end_date date,
    request_type character varying(30) NOT NULL,
    reviewed_at timestamp(6) without time zone,
    start_date date,
    status character varying(25) NOT NULL,
    title character varying(150) NOT NULL,
    employee_id bigint NOT NULL,
    reviewed_by bigint
);

CREATE SEQUENCE public.employee_requests_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.employee_requests_id_seq OWNED BY public.employee_requests.id;

CREATE TABLE public.employee_separations (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    approved_last_working_day date,
    exit_interview_notes text,
    reason text,
    requested_last_working_day date,
    resignation_date date NOT NULL,
    reviewer_comments text,
    separation_type character varying(32) NOT NULL,
    status character varying(32) NOT NULL,
    employee_id bigint NOT NULL,
    reviewer_id bigint
);

CREATE SEQUENCE public.employee_separations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.employee_separations_id_seq OWNED BY public.employee_separations.id;

CREATE TABLE public.employees (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    address character varying(255),
    alternate_phone character varying(15),
    bank_account_number character varying(30),
    bank_name character varying(100),
    casual_leave_balance integer,
    city character varying(100),
    country character varying(100),
    date_of_birth date,
    date_of_confirmation date,
    date_of_joining date NOT NULL,
    date_of_leaving date,
    deleted boolean NOT NULL,
    designation character varying(100),
    email character varying(150) NOT NULL,
    emergency_contact_name character varying(100),
    emergency_contact_phone character varying(15),
    emergency_contact_relation character varying(50),
    employee_number character varying(20) NOT NULL,
    employment_status character varying(25),
    esi_number character varying(30),
    first_name character varying(50) NOT NULL,
    gender character varying(20),
    ifsc_code character varying(15),
    job_title character varying(100),
    last_name character varying(50) NOT NULL,
    last_working_date date,
    leave_balance integer,
    pan_number character varying(20),
    pf_number character varying(30),
    phone_number character varying(15),
    pincode character varying(10),
    profile_picture_url character varying(500),
    resume_url character varying(500),
    salary numeric(12,2),
    shift_type character varying(20),
    sick_leave_balance integer,
    state character varying(100),
    department_id bigint,
    manager_id bigint,
    user_id bigint,
    CONSTRAINT employees_employment_status_check CHECK (((employment_status)::text = ANY ((ARRAY['ACTIVE'::character varying, 'INACTIVE'::character varying, 'ON_LEAVE'::character varying, 'TERMINATED'::character varying, 'RESIGNED'::character varying, 'PROBATION'::character varying, 'NOTICE_PERIOD'::character varying])::text[]))),
    CONSTRAINT employees_gender_check CHECK (((gender)::text = ANY ((ARRAY['MALE'::character varying, 'FEMALE'::character varying, 'OTHER'::character varying, 'PREFER_NOT_TO_SAY'::character varying])::text[]))),
    CONSTRAINT employees_shift_type_check CHECK (((shift_type)::text = ANY ((ARRAY['MORNING'::character varying, 'AFTERNOON'::character varying, 'NIGHT'::character varying, 'FLEXIBLE'::character varying, 'ROTATIONAL'::character varying])::text[])))
);

CREATE SEQUENCE public.employees_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.employees_id_seq OWNED BY public.employees.id;

CREATE TABLE public.expense_claims (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    amount numeric(12,2) NOT NULL,
    category character varying(32) NOT NULL,
    claim_number character varying(32) NOT NULL,
    description text,
    disbursed_at timestamp(6) without time zone,
    expense_date date NOT NULL,
    finance_remarks text,
    finance_reviewed_at timestamp(6) without time zone,
    manager_remarks text,
    manager_reviewed_at timestamp(6) without time zone,
    receipt_filename character varying(255),
    receipt_url character varying(512),
    status character varying(32) NOT NULL,
    title character varying(255) NOT NULL,
    employee_id bigint NOT NULL,
    finance_reviewer_id bigint,
    manager_id bigint,
    payroll_slip_id bigint,
    CONSTRAINT expense_claims_category_check CHECK (((category)::text = ANY ((ARRAY['TRAVEL'::character varying, 'MEALS'::character varying, 'INTERNET_WFH'::character varying, 'OFFICE_SUPPLIES'::character varying, 'FUEL'::character varying, 'CERTIFICATION'::character varying, 'OTHER'::character varying])::text[]))),
    CONSTRAINT expense_claims_status_check CHECK (((status)::text = ANY ((ARRAY['SUBMITTED'::character varying, 'MANAGER_APPROVED'::character varying, 'FINANCE_APPROVED'::character varying, 'DISBURSED'::character varying, 'REJECTED'::character varying])::text[])))
);

CREATE SEQUENCE public.expense_claims_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.expense_claims_id_seq OWNED BY public.expense_claims.id;

CREATE TABLE public.flight_risk_evaluations (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    driver_breakdown text,
    evaluated_at timestamp(6) without time zone NOT NULL,
    primary_driver character varying(100) NOT NULL,
    retention_recommendation text NOT NULL,
    risk_level character varying(20) NOT NULL,
    risk_score integer NOT NULL,
    employee_id bigint NOT NULL
);

CREATE SEQUENCE public.flight_risk_evaluations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.flight_risk_evaluations_id_seq OWNED BY public.flight_risk_evaluations.id;

CREATE TABLE public.full_and_final_settlements (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    asset_recovery_deduction numeric(12,2),
    bonus_amount numeric(12,2),
    disbursed_at timestamp(6) without time zone,
    earned_leave_balance integer,
    gratuity_amount numeric(12,2),
    last_drawn_basic numeric(12,2) NOT NULL,
    leave_encashment_amount numeric(12,2),
    net_payable_amount numeric(12,2) NOT NULL,
    notice_pay_recovery numeric(12,2),
    prorated_salary_amount numeric(12,2),
    remarks text,
    settlement_date date NOT NULL,
    status character varying(32) NOT NULL,
    statutory_deductions numeric(12,2),
    tenure_years numeric(4,2) NOT NULL,
    transaction_reference character varying(100),
    employee_id bigint NOT NULL,
    separation_id bigint NOT NULL
);

CREATE SEQUENCE public.full_and_final_settlements_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.full_and_final_settlements_id_seq OWNED BY public.full_and_final_settlements.id;

CREATE TABLE public.hr_policy_articles (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    action_label character varying(100),
    action_route character varying(100),
    category character varying(60) NOT NULL,
    content text NOT NULL,
    is_active boolean NOT NULL,
    keywords character varying(500),
    summary text NOT NULL,
    title character varying(255) NOT NULL
);

CREATE SEQUENCE public.hr_policy_articles_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.hr_policy_articles_id_seq OWNED BY public.hr_policy_articles.id;

CREATE TABLE public.interview_panelists (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    joined_at timestamp(6) without time zone,
    role character varying(50) NOT NULL,
    employee_id bigint NOT NULL,
    interview_session_id bigint NOT NULL,
    CONSTRAINT interview_panelists_role_check CHECK (((role)::text = ANY ((ARRAY['LEAD_INTERVIEWER'::character varying, 'TECH_PANELIST'::character varying, 'HR_OBSERVER'::character varying, 'SHADOW'::character varying])::text[])))
);

CREATE SEQUENCE public.interview_panelists_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.interview_panelists_id_seq OWNED BY public.interview_panelists.id;

CREATE TABLE public.interview_scorecards (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    communication_rating integer,
    culture_fit_rating integer,
    feedback text,
    integrity_score integer,
    integrity_summary text,
    interview_session_id bigint,
    recommendation character varying(50) NOT NULL,
    round_name character varying(100) NOT NULL,
    technical_rating integer,
    candidate_id bigint NOT NULL,
    interviewer_id bigint
);

CREATE SEQUENCE public.interview_scorecards_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.interview_scorecards_id_seq OWNED BY public.interview_scorecards.id;

CREATE TABLE public.interview_sessions (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    candidate_joined_at timestamp(6) without time zone,
    completed_at timestamp(6) without time zone,
    guest_access_token character varying(128) NOT NULL,
    guest_token_expiry timestamp(6) without time zone NOT NULL,
    integrity_details text,
    integrity_status character varying(50),
    interview_notes text,
    interviewer_joined_at timestamp(6) without time zone,
    meeting_link character varying(255),
    room_name character varying(150) NOT NULL,
    round_name character varying(100) NOT NULL,
    scheduled_end timestamp(6) without time zone NOT NULL,
    scheduled_start timestamp(6) without time zone NOT NULL,
    status character varying(30) NOT NULL,
    candidate_id bigint NOT NULL,
    interviewer_id bigint NOT NULL,
    job_posting_id bigint,
    CONSTRAINT interview_sessions_status_check CHECK (((status)::text = ANY ((ARRAY['SCHEDULED'::character varying, 'IN_PROGRESS'::character varying, 'COMPLETED'::character varying, 'CANCELLED'::character varying, 'NO_SHOW'::character varying])::text[])))
);

CREATE SEQUENCE public.interview_sessions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.interview_sessions_id_seq OWNED BY public.interview_sessions.id;

CREATE TABLE public.job_postings (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    closes_at date,
    description text,
    experience_max integer,
    experience_min integer,
    location character varying(100),
    openings integer,
    requirements text,
    salary_max numeric(12,2),
    salary_min numeric(12,2),
    status character varying(20),
    title character varying(200) NOT NULL,
    department_id bigint,
    hiring_manager_id bigint
);

CREATE SEQUENCE public.job_postings_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.job_postings_id_seq OWNED BY public.job_postings.id;

CREATE TABLE public.leave_policies (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    allows_half_day boolean NOT NULL,
    annual_allowance numeric(5,2) NOT NULL,
    is_active boolean NOT NULL,
    leave_type character varying(30) NOT NULL,
    max_carry_over numeric(5,2) NOT NULL,
    monthly_accrual_rate numeric(5,2) NOT NULL,
    requires_attachment boolean NOT NULL,
    CONSTRAINT leave_policies_leave_type_check CHECK (((leave_type)::text = ANY ((ARRAY['ANNUAL'::character varying, 'SICK'::character varying, 'CASUAL'::character varying, 'MATERNITY'::character varying, 'PATERNITY'::character varying, 'UNPAID'::character varying, 'COMPENSATORY'::character varying, 'EMERGENCY'::character varying, 'BEREAVEMENT'::character varying])::text[])))
);

CREATE SEQUENCE public.leave_policies_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.leave_policies_id_seq OWNED BY public.leave_policies.id;

CREATE TABLE public.leave_requests (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    approver_comments character varying(500),
    attachment_url character varying(500),
    end_date date NOT NULL,
    leave_type character varying(20) NOT NULL,
    number_of_days integer NOT NULL,
    reason character varying(1000) NOT NULL,
    reviewed_at timestamp(6) without time zone,
    start_date date NOT NULL,
    status character varying(20) NOT NULL,
    employee_id bigint NOT NULL,
    reviewed_by bigint,
    CONSTRAINT leave_requests_leave_type_check CHECK (((leave_type)::text = ANY ((ARRAY['ANNUAL'::character varying, 'SICK'::character varying, 'CASUAL'::character varying, 'MATERNITY'::character varying, 'PATERNITY'::character varying, 'UNPAID'::character varying, 'COMPENSATORY'::character varying, 'EMERGENCY'::character varying, 'BEREAVEMENT'::character varying])::text[]))),
    CONSTRAINT leave_requests_status_check CHECK (((status)::text = ANY ((ARRAY['PENDING'::character varying, 'APPROVED'::character varying, 'REJECTED'::character varying, 'CANCELLED'::character varying, 'RECALLED'::character varying])::text[])))
);

CREATE SEQUENCE public.leave_requests_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.leave_requests_id_seq OWNED BY public.leave_requests.id;

CREATE TABLE public.login_history (
    id bigint NOT NULL,
    browser character varying(100),
    device_type character varying(30),
    ip_address character varying(50),
    location character varying(200),
    login_at timestamp(6) without time zone NOT NULL,
    logout_at timestamp(6) without time zone,
    os_name character varying(100),
    session_id character varying(255),
    status character varying(20),
    user_agent character varying(500),
    user_id bigint NOT NULL
);

CREATE SEQUENCE public.login_history_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.login_history_id_seq OWNED BY public.login_history.id;

CREATE TABLE public.notifications (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    action_url character varying(500),
    entity_id bigint,
    entity_type character varying(50),
    is_read boolean,
    message character varying(1000) NOT NULL,
    read_at timestamp(6) without time zone,
    title character varying(200) NOT NULL,
    type character varying(30) NOT NULL,
    user_id bigint NOT NULL,
    CONSTRAINT notifications_type_check CHECK (((type)::text = ANY ((ARRAY['LEAVE_APPLIED'::character varying, 'LEAVE_APPROVED'::character varying, 'LEAVE_REJECTED'::character varying, 'PAYROLL_PROCESSED'::character varying, 'INTERVIEW_SCHEDULED'::character varying, 'OFFER_ISSUED'::character varying, 'TASK_ASSIGNED'::character varying, 'REVIEW_DUE'::character varying, 'ACCOUNT_LOCKED'::character varying, 'BIRTHDAY'::character varying, 'WORK_ANNIVERSARY'::character varying, 'ANNOUNCEMENT'::character varying, 'SYSTEM'::character varying, 'EXPENSE_SUBMITTED'::character varying, 'EXPENSE_APPROVED'::character varying, 'EXPENSE_REJECTED'::character varying, 'ASSET_ASSIGNED'::character varying, 'ASSET_RETURNED'::character varying, 'TICKET_CREATED'::character varying, 'TICKET_UPDATED'::character varying])::text[])))
);

CREATE SEQUENCE public.notifications_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.notifications_id_seq OWNED BY public.notifications.id;

CREATE TABLE public.office_locations (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    address character varying(255),
    ip_whitelist character varying(500),
    is_active boolean NOT NULL,
    latitude numeric(10,7) NOT NULL,
    longitude numeric(10,7) NOT NULL,
    name character varying(100) NOT NULL,
    radius_meters integer NOT NULL
);

CREATE SEQUENCE public.office_locations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.office_locations_id_seq OWNED BY public.office_locations.id;

CREATE TABLE public.payroll_slips (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    adjusted_at timestamp(6) without time zone,
    adjusted_by character varying(100),
    basic_salary numeric(12,2),
    bonus numeric(12,2),
    currency character varying(10),
    deductions_adjustment numeric(12,2),
    gross_salary numeric(12,2),
    hr_remarks character varying(500),
    hra numeric(12,2),
    income_tax numeric(12,2),
    leave_days integer,
    payroll_month integer NOT NULL,
    net_salary numeric(12,2),
    other_allowances numeric(12,2),
    other_deductions numeric(12,2),
    overtime_amount numeric(12,2),
    paid_at timestamp(6) without time zone,
    payment_reference character varying(100),
    pf_deduction numeric(12,2),
    present_days integer,
    processed_at timestamp(6) without time zone,
    professional_tax numeric(12,2),
    reimbursements numeric(12,2),
    slip_url character varying(500),
    special_allowance numeric(12,2),
    status character varying(20),
    total_deductions numeric(12,2),
    working_days integer,
    payroll_year integer NOT NULL,
    employee_id bigint NOT NULL,
    CONSTRAINT payroll_slips_status_check CHECK (((status)::text = ANY ((ARRAY['DRAFT'::character varying, 'PROCESSING'::character varying, 'PROCESSED'::character varying, 'APPROVED'::character varying, 'PAID'::character varying, 'FAILED'::character varying])::text[])))
);

CREATE SEQUENCE public.payroll_slips_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.payroll_slips_id_seq OWNED BY public.payroll_slips.id;

CREATE TABLE public.performance_reviews (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    areas_of_improvement text,
    final_rating double precision,
    goals_next_cycle text,
    manager_comments text,
    manager_rating integer,
    review_cycle character varying(50) NOT NULL,
    review_period_end date,
    review_period_start date,
    self_comments text,
    self_rating integer,
    status character varying(20),
    strengths text,
    employee_id bigint NOT NULL,
    reviewer_id bigint
);

CREATE SEQUENCE public.performance_reviews_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.performance_reviews_id_seq OWNED BY public.performance_reviews.id;

CREATE TABLE public.permissions (
    id bigint NOT NULL,
    category character varying(50) NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    description character varying(255),
    name character varying(100) NOT NULL
);

CREATE SEQUENCE public.permissions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.permissions_id_seq OWNED BY public.permissions.id;

CREATE TABLE public.policy_acknowledgements (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    acknowledged_at timestamp(6) without time zone NOT NULL,
    ip_address character varying(50),
    document_id bigint NOT NULL,
    employee_id bigint NOT NULL
);

CREATE SEQUENCE public.policy_acknowledgements_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.policy_acknowledgements_id_seq OWNED BY public.policy_acknowledgements.id;

CREATE TABLE public.policy_assignments (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    policy_type character varying(32) NOT NULL,
    priority_level integer NOT NULL,
    department_id bigint,
    employee_id bigint,
    office_location_id bigint,
    policy_id bigint NOT NULL
);

CREATE SEQUENCE public.policy_assignments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.policy_assignments_id_seq OWNED BY public.policy_assignments.id;

CREATE TABLE public.refresh_tokens (
    id bigint NOT NULL,
    device_info character varying(300),
    expiry_date timestamp(6) with time zone NOT NULL,
    ip_address character varying(50),
    is_revoked boolean,
    revoked_at timestamp(6) with time zone,
    token character varying(255) NOT NULL,
    user_id bigint NOT NULL
);

CREATE SEQUENCE public.refresh_tokens_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.refresh_tokens_id_seq OWNED BY public.refresh_tokens.id;

CREATE TABLE public.role_permissions (
    role_id bigint NOT NULL,
    permission_id bigint NOT NULL
);

CREATE TABLE public.roles (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    description character varying(255),
    is_system_role boolean NOT NULL,
    name character varying(50) NOT NULL,
    tenant_id character varying(64) NOT NULL,
    updated_at timestamp(6) without time zone
);

CREATE SEQUENCE public.roles_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.roles_id_seq OWNED BY public.roles.id;

CREATE TABLE public.roster_assignments (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    effective_date date NOT NULL,
    notes text,
    rotation_pattern character varying(50) NOT NULL,
    status character varying(50) NOT NULL,
    assigned_by_user_id bigint,
    employee_id bigint NOT NULL,
    shift_id bigint NOT NULL
);

CREATE SEQUENCE public.roster_assignments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.roster_assignments_id_seq OWNED BY public.roster_assignments.id;

CREATE TABLE public.separation_clearances (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    cleared_at timestamp(6) without time zone,
    cleared_by character varying(120),
    department_type character varying(32) NOT NULL,
    pending_dues numeric(12,2),
    remarks text,
    status character varying(32) NOT NULL,
    separation_id bigint NOT NULL
);

CREATE SEQUENCE public.separation_clearances_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.separation_clearances_id_seq OWNED BY public.separation_clearances.id;

CREATE TABLE public.shift_swap_requests (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    manager_remarks text,
    manager_status character varying(50) NOT NULL,
    peer_status character varying(50) NOT NULL,
    reason text NOT NULL,
    status character varying(50) NOT NULL,
    swap_date date NOT NULL,
    requester_employee_id bigint NOT NULL,
    requester_roster_id bigint NOT NULL,
    reviewed_by_user_id bigint,
    target_employee_id bigint NOT NULL,
    target_roster_id bigint NOT NULL
);

CREATE SEQUENCE public.shift_swap_requests_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.shift_swap_requests_id_seq OWNED BY public.shift_swap_requests.id;

CREATE TABLE public.shifts (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    break_duration_mins integer NOT NULL,
    end_time time(6) without time zone NOT NULL,
    grace_period_mins integer NOT NULL,
    is_active boolean NOT NULL,
    is_night_shift boolean NOT NULL,
    name character varying(100) NOT NULL,
    night_allowance_rate numeric(10,2) NOT NULL,
    shift_code character varying(50) NOT NULL,
    start_time time(6) without time zone NOT NULL
);

CREATE SEQUENCE public.shifts_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.shifts_id_seq OWNED BY public.shifts.id;

CREATE TABLE public.support_tickets (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    category character varying(32) NOT NULL,
    description text NOT NULL,
    priority character varying(20) NOT NULL,
    resolution_notes text,
    resolved_at timestamp(6) without time zone,
    sla_deadline timestamp(6) without time zone,
    status character varying(32) NOT NULL,
    ticket_number character varying(32) NOT NULL,
    title character varying(255) NOT NULL,
    asset_id bigint,
    assigned_to bigint,
    employee_id bigint NOT NULL
);

CREATE SEQUENCE public.support_tickets_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.support_tickets_id_seq OWNED BY public.support_tickets.id;

CREATE TABLE public.system_settings (
    id bigint NOT NULL,
    description character varying(255),
    setting_key character varying(100) NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    setting_value text NOT NULL
);

CREATE SEQUENCE public.system_settings_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.system_settings_id_seq OWNED BY public.system_settings.id;

CREATE TABLE public.tax_declarations (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    declared_80c numeric(12,2),
    declared_80d numeric(12,2),
    declared_hra numeric(12,2),
    financial_year character varying(20) NOT NULL,
    regime character varying(20) NOT NULL,
    status character varying(50) NOT NULL,
    employee_id bigint NOT NULL
);

CREATE SEQUENCE public.tax_declarations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.tax_declarations_id_seq OWNED BY public.tax_declarations.id;

CREATE TABLE public.tenant_module_manifests (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    is_enabled boolean NOT NULL,
    module_key character varying(64) NOT NULL
);

CREATE SEQUENCE public.tenant_module_manifests_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.tenant_module_manifests_id_seq OWNED BY public.tenant_module_manifests.id;

CREATE TABLE public.tenant_settings (
    id bigint NOT NULL,
    config_key character varying(100) NOT NULL,
    config_value text NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    description character varying(255),
    tenant_id character varying(64) NOT NULL,
    updated_at timestamp(6) without time zone
);

CREATE SEQUENCE public.tenant_settings_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.tenant_settings_id_seq OWNED BY public.tenant_settings.id;

CREATE TABLE public.tenant_subscriptions (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    expires_at timestamp(6) without time zone,
    max_employees integer NOT NULL,
    plan_name character varying(50) NOT NULL,
    starts_at timestamp(6) without time zone NOT NULL,
    status character varying(20) NOT NULL,
    tenant_id character varying(64) NOT NULL
);

CREATE SEQUENCE public.tenant_subscriptions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.tenant_subscriptions_id_seq OWNED BY public.tenant_subscriptions.id;

CREATE TABLE public.tenants (
    id character varying(64) NOT NULL,
    code character varying(50) NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    domain character varying(255),
    logo_url character varying(500),
    name character varying(150) NOT NULL,
    primary_color character varying(20),
    status character varying(20) NOT NULL,
    subscription_tier character varying(50) NOT NULL,
    updated_at timestamp(6) without time zone
);

CREATE TABLE public.ticket_comments (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    comment_text text NOT NULL,
    is_internal boolean NOT NULL,
    author_id bigint NOT NULL,
    ticket_id bigint NOT NULL
);

CREATE SEQUENCE public.ticket_comments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.ticket_comments_id_seq OWNED BY public.ticket_comments.id;

CREATE TABLE public.user_roles (
    user_id bigint NOT NULL,
    role_id bigint NOT NULL
);

CREATE TABLE public.users (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    account_locked_until timestamp(6) without time zone,
    deleted boolean NOT NULL,
    email character varying(150) NOT NULL,
    email_verified boolean,
    email_verify_expiry timestamp(6) without time zone,
    email_verify_token character varying(255),
    failed_login_attempts integer,
    first_name character varying(50) NOT NULL,
    is_active boolean,
    last_login_at timestamp(6) without time zone,
    last_login_ip character varying(50),
    last_name character varying(50) NOT NULL,
    must_change_password boolean,
    password character varying(255) NOT NULL,
    password_changed_at timestamp(6) without time zone,
    password_reset_expiry timestamp(6) without time zone,
    password_reset_token_hash character varying(255),
    profile_picture character varying(500),
    role character varying(25) NOT NULL,
    totp_backup_codes character varying(1000),
    totp_enabled boolean,
    totp_secret character varying(255),
    CONSTRAINT users_role_check CHECK (((role)::text = ANY ((ARRAY['ROLE_SUPER_ADMIN'::character varying, 'ROLE_ADMIN'::character varying, 'ROLE_HR'::character varying, 'ROLE_MANAGER'::character varying, 'ROLE_EMPLOYEE'::character varying, 'ROLE_IT_ADMIN'::character varying])::text[])))
);

CREATE SEQUENCE public.users_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.users_id_seq OWNED BY public.users.id;

CREATE TABLE public.workflow_approvals (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    comments character varying(500),
    decided_at timestamp(6) without time zone NOT NULL,
    decision character varying(25) NOT NULL,
    ip_address character varying(50),
    step_order integer NOT NULL,
    approver_id bigint NOT NULL,
    workflow_instance_id bigint NOT NULL
);

CREATE SEQUENCE public.workflow_approvals_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.workflow_approvals_id_seq OWNED BY public.workflow_approvals.id;

CREATE TABLE public.workflow_definitions (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    description character varying(255),
    is_active boolean NOT NULL,
    module_type character varying(30) NOT NULL,
    name character varying(100) NOT NULL
);

CREATE SEQUENCE public.workflow_definitions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.workflow_definitions_id_seq OWNED BY public.workflow_definitions.id;

CREATE TABLE public.workflow_instances (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    current_step_order integer NOT NULL,
    entity_id bigint NOT NULL,
    entity_type character varying(30) NOT NULL,
    status character varying(25) NOT NULL,
    total_steps integer NOT NULL,
    initiated_by bigint NOT NULL,
    workflow_definition_id bigint NOT NULL
);

CREATE SEQUENCE public.workflow_instances_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.workflow_instances_id_seq OWNED BY public.workflow_instances.id;

CREATE TABLE public.workflow_steps (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    created_by character varying(150),
    updated_at timestamp(6) without time zone,
    updated_by character varying(150),
    tenant_id character varying(64) NOT NULL,
    approver_role character varying(50),
    approver_type character varying(30) NOT NULL,
    is_auto_approved boolean,
    sla_hours integer,
    step_name character varying(100) NOT NULL,
    step_order integer NOT NULL,
    workflow_definition_id bigint NOT NULL
);

CREATE SEQUENCE public.workflow_steps_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.workflow_steps_id_seq OWNED BY public.workflow_steps.id;

ALTER TABLE ONLY public.announcement_acknowledgments ALTER COLUMN id SET DEFAULT nextval('public.announcement_acknowledgments_id_seq'::regclass);

ALTER TABLE ONLY public.appraisal_cycles ALTER COLUMN id SET DEFAULT nextval('public.appraisal_cycles_id_seq'::regclass);

ALTER TABLE ONLY public.approval_delegations ALTER COLUMN id SET DEFAULT nextval('public.approval_delegations_id_seq'::regclass);

ALTER TABLE ONLY public.asset_allocations ALTER COLUMN id SET DEFAULT nextval('public.asset_allocations_id_seq'::regclass);

ALTER TABLE ONLY public.assets ALTER COLUMN id SET DEFAULT nextval('public.assets_id_seq'::regclass);

ALTER TABLE ONLY public.attendance ALTER COLUMN id SET DEFAULT nextval('public.attendance_id_seq'::regclass);

ALTER TABLE ONLY public.attendance_policies ALTER COLUMN id SET DEFAULT nextval('public.attendance_policies_id_seq'::regclass);

ALTER TABLE ONLY public.attendance_regularizations ALTER COLUMN id SET DEFAULT nextval('public.attendance_regularizations_id_seq'::regclass);

ALTER TABLE ONLY public.audit_logs ALTER COLUMN id SET DEFAULT nextval('public.audit_logs_id_seq'::regclass);

ALTER TABLE ONLY public.biometric_devices ALTER COLUMN id SET DEFAULT nextval('public.biometric_devices_id_seq'::regclass);

ALTER TABLE ONLY public.candidates ALTER COLUMN id SET DEFAULT nextval('public.candidates_id_seq'::regclass);

ALTER TABLE ONLY public.company_announcements ALTER COLUMN id SET DEFAULT nextval('public.company_announcements_id_seq'::regclass);

ALTER TABLE ONLY public.departments ALTER COLUMN id SET DEFAULT nextval('public.departments_id_seq'::regclass);

ALTER TABLE ONLY public.employee_documents ALTER COLUMN id SET DEFAULT nextval('public.employee_documents_id_seq'::regclass);

ALTER TABLE ONLY public.employee_goals ALTER COLUMN id SET DEFAULT nextval('public.employee_goals_id_seq'::regclass);

ALTER TABLE ONLY public.employee_leave_balances ALTER COLUMN id SET DEFAULT nextval('public.employee_leave_balances_id_seq'::regclass);

ALTER TABLE ONLY public.employee_requests ALTER COLUMN id SET DEFAULT nextval('public.employee_requests_id_seq'::regclass);

ALTER TABLE ONLY public.employee_separations ALTER COLUMN id SET DEFAULT nextval('public.employee_separations_id_seq'::regclass);

ALTER TABLE ONLY public.employees ALTER COLUMN id SET DEFAULT nextval('public.employees_id_seq'::regclass);

ALTER TABLE ONLY public.expense_claims ALTER COLUMN id SET DEFAULT nextval('public.expense_claims_id_seq'::regclass);

ALTER TABLE ONLY public.flight_risk_evaluations ALTER COLUMN id SET DEFAULT nextval('public.flight_risk_evaluations_id_seq'::regclass);

ALTER TABLE ONLY public.full_and_final_settlements ALTER COLUMN id SET DEFAULT nextval('public.full_and_final_settlements_id_seq'::regclass);

ALTER TABLE ONLY public.hr_policy_articles ALTER COLUMN id SET DEFAULT nextval('public.hr_policy_articles_id_seq'::regclass);

ALTER TABLE ONLY public.interview_panelists ALTER COLUMN id SET DEFAULT nextval('public.interview_panelists_id_seq'::regclass);

ALTER TABLE ONLY public.interview_scorecards ALTER COLUMN id SET DEFAULT nextval('public.interview_scorecards_id_seq'::regclass);

ALTER TABLE ONLY public.interview_sessions ALTER COLUMN id SET DEFAULT nextval('public.interview_sessions_id_seq'::regclass);

ALTER TABLE ONLY public.job_postings ALTER COLUMN id SET DEFAULT nextval('public.job_postings_id_seq'::regclass);

ALTER TABLE ONLY public.leave_policies ALTER COLUMN id SET DEFAULT nextval('public.leave_policies_id_seq'::regclass);

ALTER TABLE ONLY public.leave_requests ALTER COLUMN id SET DEFAULT nextval('public.leave_requests_id_seq'::regclass);

ALTER TABLE ONLY public.login_history ALTER COLUMN id SET DEFAULT nextval('public.login_history_id_seq'::regclass);

ALTER TABLE ONLY public.notifications ALTER COLUMN id SET DEFAULT nextval('public.notifications_id_seq'::regclass);

ALTER TABLE ONLY public.office_locations ALTER COLUMN id SET DEFAULT nextval('public.office_locations_id_seq'::regclass);

ALTER TABLE ONLY public.payroll_slips ALTER COLUMN id SET DEFAULT nextval('public.payroll_slips_id_seq'::regclass);

ALTER TABLE ONLY public.performance_reviews ALTER COLUMN id SET DEFAULT nextval('public.performance_reviews_id_seq'::regclass);

ALTER TABLE ONLY public.permissions ALTER COLUMN id SET DEFAULT nextval('public.permissions_id_seq'::regclass);

ALTER TABLE ONLY public.policy_acknowledgements ALTER COLUMN id SET DEFAULT nextval('public.policy_acknowledgements_id_seq'::regclass);

ALTER TABLE ONLY public.policy_assignments ALTER COLUMN id SET DEFAULT nextval('public.policy_assignments_id_seq'::regclass);

ALTER TABLE ONLY public.refresh_tokens ALTER COLUMN id SET DEFAULT nextval('public.refresh_tokens_id_seq'::regclass);

ALTER TABLE ONLY public.roles ALTER COLUMN id SET DEFAULT nextval('public.roles_id_seq'::regclass);

ALTER TABLE ONLY public.roster_assignments ALTER COLUMN id SET DEFAULT nextval('public.roster_assignments_id_seq'::regclass);

ALTER TABLE ONLY public.separation_clearances ALTER COLUMN id SET DEFAULT nextval('public.separation_clearances_id_seq'::regclass);

ALTER TABLE ONLY public.shift_swap_requests ALTER COLUMN id SET DEFAULT nextval('public.shift_swap_requests_id_seq'::regclass);

ALTER TABLE ONLY public.shifts ALTER COLUMN id SET DEFAULT nextval('public.shifts_id_seq'::regclass);

ALTER TABLE ONLY public.support_tickets ALTER COLUMN id SET DEFAULT nextval('public.support_tickets_id_seq'::regclass);

ALTER TABLE ONLY public.system_settings ALTER COLUMN id SET DEFAULT nextval('public.system_settings_id_seq'::regclass);

ALTER TABLE ONLY public.tax_declarations ALTER COLUMN id SET DEFAULT nextval('public.tax_declarations_id_seq'::regclass);

ALTER TABLE ONLY public.tenant_module_manifests ALTER COLUMN id SET DEFAULT nextval('public.tenant_module_manifests_id_seq'::regclass);

ALTER TABLE ONLY public.tenant_settings ALTER COLUMN id SET DEFAULT nextval('public.tenant_settings_id_seq'::regclass);

ALTER TABLE ONLY public.tenant_subscriptions ALTER COLUMN id SET DEFAULT nextval('public.tenant_subscriptions_id_seq'::regclass);

ALTER TABLE ONLY public.ticket_comments ALTER COLUMN id SET DEFAULT nextval('public.ticket_comments_id_seq'::regclass);

ALTER TABLE ONLY public.users ALTER COLUMN id SET DEFAULT nextval('public.users_id_seq'::regclass);

ALTER TABLE ONLY public.workflow_approvals ALTER COLUMN id SET DEFAULT nextval('public.workflow_approvals_id_seq'::regclass);

ALTER TABLE ONLY public.workflow_definitions ALTER COLUMN id SET DEFAULT nextval('public.workflow_definitions_id_seq'::regclass);

ALTER TABLE ONLY public.workflow_instances ALTER COLUMN id SET DEFAULT nextval('public.workflow_instances_id_seq'::regclass);

ALTER TABLE ONLY public.workflow_steps ALTER COLUMN id SET DEFAULT nextval('public.workflow_steps_id_seq'::regclass);

ALTER TABLE ONLY public.announcement_acknowledgments
    ADD CONSTRAINT announcement_acknowledgments_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.appraisal_cycles
    ADD CONSTRAINT appraisal_cycles_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.approval_delegations
    ADD CONSTRAINT approval_delegations_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.asset_allocations
    ADD CONSTRAINT asset_allocations_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.assets
    ADD CONSTRAINT assets_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.attendance
    ADD CONSTRAINT attendance_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.attendance_policies
    ADD CONSTRAINT attendance_policies_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.attendance_regularizations
    ADD CONSTRAINT attendance_regularizations_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.audit_logs
    ADD CONSTRAINT audit_logs_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.biometric_devices
    ADD CONSTRAINT biometric_devices_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.candidates
    ADD CONSTRAINT candidates_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.company_announcements
    ADD CONSTRAINT company_announcements_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.departments
    ADD CONSTRAINT departments_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.employee_documents
    ADD CONSTRAINT employee_documents_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.employee_goals
    ADD CONSTRAINT employee_goals_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.employee_leave_balances
    ADD CONSTRAINT employee_leave_balances_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.employee_requests
    ADD CONSTRAINT employee_requests_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.employee_separations
    ADD CONSTRAINT employee_separations_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.employees
    ADD CONSTRAINT employees_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.expense_claims
    ADD CONSTRAINT expense_claims_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.flight_risk_evaluations
    ADD CONSTRAINT flight_risk_evaluations_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.full_and_final_settlements
    ADD CONSTRAINT full_and_final_settlements_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.hr_policy_articles
    ADD CONSTRAINT hr_policy_articles_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.system_settings
    ADD CONSTRAINT idx_ss_key UNIQUE (setting_key);

ALTER TABLE ONLY public.interview_panelists
    ADD CONSTRAINT interview_panelists_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.interview_scorecards
    ADD CONSTRAINT interview_scorecards_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.interview_sessions
    ADD CONSTRAINT interview_sessions_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.job_postings
    ADD CONSTRAINT job_postings_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.leave_policies
    ADD CONSTRAINT leave_policies_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.leave_requests
    ADD CONSTRAINT leave_requests_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.login_history
    ADD CONSTRAINT login_history_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT notifications_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.office_locations
    ADD CONSTRAINT office_locations_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.payroll_slips
    ADD CONSTRAINT payroll_slips_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.performance_reviews
    ADD CONSTRAINT performance_reviews_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.permissions
    ADD CONSTRAINT permissions_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.policy_acknowledgements
    ADD CONSTRAINT policy_acknowledgements_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.policy_assignments
    ADD CONSTRAINT policy_assignments_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.refresh_tokens
    ADD CONSTRAINT refresh_tokens_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.role_permissions
    ADD CONSTRAINT role_permissions_pkey PRIMARY KEY (role_id, permission_id);

ALTER TABLE ONLY public.roles
    ADD CONSTRAINT roles_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.roster_assignments
    ADD CONSTRAINT roster_assignments_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.separation_clearances
    ADD CONSTRAINT separation_clearances_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.shift_swap_requests
    ADD CONSTRAINT shift_swap_requests_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.shifts
    ADD CONSTRAINT shifts_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.support_tickets
    ADD CONSTRAINT support_tickets_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.system_settings
    ADD CONSTRAINT system_settings_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.tax_declarations
    ADD CONSTRAINT tax_declarations_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.tenant_module_manifests
    ADD CONSTRAINT tenant_module_manifests_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.tenant_settings
    ADD CONSTRAINT tenant_settings_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.tenant_subscriptions
    ADD CONSTRAINT tenant_subscriptions_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.tenants
    ADD CONSTRAINT tenants_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.ticket_comments
    ADD CONSTRAINT ticket_comments_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.interview_sessions
    ADD CONSTRAINT uk_2sjx2fq2r3trjayj4fuomfppk UNIQUE (room_name);

ALTER TABLE ONLY public.interview_sessions
    ADD CONSTRAINT uk_97iotv669f5tujt9am1gq2jck UNIQUE (guest_access_token);

ALTER TABLE ONLY public.employees
    ADD CONSTRAINT uk_9aw59jtyajbpyr0q02h20ahql UNIQUE (employee_number);

ALTER TABLE ONLY public.announcement_acknowledgments
    ADD CONSTRAINT uk_announcement_user UNIQUE (tenant_id, announcement_id, user_id);

ALTER TABLE ONLY public.attendance
    ADD CONSTRAINT uk_att_emp_date UNIQUE (employee_id, date);

ALTER TABLE ONLY public.attendance_policies
    ADD CONSTRAINT uk_att_policy_tenant_code UNIQUE (tenant_id, policy_code);

ALTER TABLE ONLY public.biometric_devices
    ADD CONSTRAINT uk_biometric_device UNIQUE (tenant_id, device_code);

ALTER TABLE ONLY public.employee_leave_balances
    ADD CONSTRAINT uk_elb_emp_type_yr UNIQUE (tenant_id, employee_id, leave_type, year);

ALTER TABLE ONLY public.refresh_tokens
    ADD CONSTRAINT uk_ghpmfn23vmxfu3spu3lfg4r2d UNIQUE (token);

ALTER TABLE ONLY public.employees
    ADD CONSTRAINT uk_j2dmgsma6pont6kf7nic9elpd UNIQUE (user_id);

ALTER TABLE ONLY public.departments
    ADD CONSTRAINT uk_j6cwks7xecs5jov19ro8ge3qk UNIQUE (name);

ALTER TABLE ONLY public.employees
    ADD CONSTRAINT uk_j9xgmd0ya5jmus09o0b8pqrpb UNIQUE (email);

ALTER TABLE ONLY public.departments
    ADD CONSTRAINT uk_l7tivi5261wxdnvo6cct9gg6t UNIQUE (code);

ALTER TABLE ONLY public.leave_policies
    ADD CONSTRAINT uk_lp_tenant_type UNIQUE (tenant_id, leave_type);

ALTER TABLE ONLY public.full_and_final_settlements
    ADD CONSTRAINT uk_nkocwc3cktsh3nvvjdgbmim5j UNIQUE (separation_id);

ALTER TABLE ONLY public.policy_acknowledgements
    ADD CONSTRAINT uk_pa_doc_emp UNIQUE (tenant_id, document_id, employee_id);

ALTER TABLE ONLY public.payroll_slips
    ADD CONSTRAINT uk_payroll UNIQUE (employee_id, payroll_month, payroll_year);

ALTER TABLE ONLY public.permissions
    ADD CONSTRAINT uk_permission_name UNIQUE (name);

ALTER TABLE ONLY public.roster_assignments
    ADD CONSTRAINT uk_roster_emp_date UNIQUE (tenant_id, employee_id, effective_date);

ALTER TABLE ONLY public.shifts
    ADD CONSTRAINT uk_shifts_tenant_code UNIQUE (tenant_id, shift_code);

ALTER TABLE ONLY public.tenants
    ADD CONSTRAINT uk_tenant_code UNIQUE (code);

ALTER TABLE ONLY public.tenant_module_manifests
    ADD CONSTRAINT uk_tenant_module UNIQUE (tenant_id, module_key);

ALTER TABLE ONLY public.roles
    ADD CONSTRAINT uk_tenant_role UNIQUE (tenant_id, name);

ALTER TABLE ONLY public.tenant_settings
    ADD CONSTRAINT uk_tenant_setting UNIQUE (tenant_id, config_key);

ALTER TABLE ONLY public.users
    ADD CONSTRAINT uk_users_email UNIQUE (email);

ALTER TABLE ONLY public.workflow_steps
    ADD CONSTRAINT uk_ws_def_order UNIQUE (workflow_definition_id, step_order);

ALTER TABLE ONLY public.interview_panelists
    ADD CONSTRAINT uq_session_panelist UNIQUE (interview_session_id, employee_id);

ALTER TABLE ONLY public.user_roles
    ADD CONSTRAINT user_roles_pkey PRIMARY KEY (user_id, role_id);

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.workflow_approvals
    ADD CONSTRAINT workflow_approvals_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.workflow_definitions
    ADD CONSTRAINT workflow_definitions_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.workflow_instances
    ADD CONSTRAINT workflow_instances_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.workflow_steps
    ADD CONSTRAINT workflow_steps_pkey PRIMARY KEY (id);

CREATE INDEX idx_ad_delegator ON public.approval_delegations USING btree (tenant_id, delegator_id, is_active, start_date, end_date);

CREATE INDEX idx_al_entity ON public.audit_logs USING btree (entity_type, entity_id);

CREATE INDEX idx_al_time ON public.audit_logs USING btree (performed_at);

CREATE INDEX idx_al_user ON public.audit_logs USING btree (performed_by);

CREATE INDEX idx_announcements_pinned ON public.company_announcements USING btree (tenant_id, pinned);

CREATE INDEX idx_announcements_tenant_pub ON public.company_announcements USING btree (tenant_id, published_at);

CREATE INDEX idx_appraisal_cycles_tenant ON public.appraisal_cycles USING btree (tenant_id, status);

CREATE INDEX idx_asset_allocations_tenant ON public.asset_allocations USING btree (tenant_id, employee_id, allocation_status);

CREATE INDEX idx_assets_tenant ON public.assets USING btree (tenant_id, asset_tag);

CREATE INDEX idx_att_date ON public.attendance USING btree (date);

CREATE INDEX idx_att_emp ON public.attendance USING btree (employee_id);

CREATE INDEX idx_att_policy_tenant ON public.attendance_policies USING btree (tenant_id, is_active);

CREATE INDEX idx_att_reg_tenant_emp ON public.attendance_regularizations USING btree (tenant_id, employee_id, status);

CREATE INDEX idx_att_status ON public.attendance USING btree (status);

CREATE INDEX idx_biometric_tenant ON public.biometric_devices USING btree (tenant_id);

CREATE INDEX idx_cand_job ON public.candidates USING btree (job_posting_id);

CREATE INDEX idx_cand_stage ON public.candidates USING btree (stage);

CREATE INDEX idx_ed_emp_cat ON public.employee_documents USING btree (tenant_id, employee_id, category);

CREATE INDEX idx_ed_expiry ON public.employee_documents USING btree (tenant_id, expiry_date);

CREATE INDEX idx_elb_tenant_emp ON public.employee_leave_balances USING btree (tenant_id, employee_id, year);

CREATE INDEX idx_emp_dept ON public.employees USING btree (department_id);

CREATE INDEX idx_emp_email ON public.employees USING btree (email);

CREATE INDEX idx_emp_manager ON public.employees USING btree (manager_id);

CREATE INDEX idx_emp_number ON public.employees USING btree (employee_number);

CREATE INDEX idx_emp_status ON public.employees USING btree (employment_status);

CREATE INDEX idx_employee_goals_tenant ON public.employee_goals USING btree (tenant_id, employee_id, cycle_id);

CREATE INDEX idx_employee_separations_status ON public.employee_separations USING btree (tenant_id, status);

CREATE INDEX idx_employee_separations_tenant_emp ON public.employee_separations USING btree (tenant_id, employee_id);

CREATE INDEX idx_er_tenant_emp ON public.employee_requests USING btree (tenant_id, employee_id, status);

CREATE INDEX idx_exp_date ON public.expense_claims USING btree (expense_date);

CREATE INDEX idx_exp_tenant_emp ON public.expense_claims USING btree (tenant_id, employee_id);

CREATE INDEX idx_exp_tenant_status ON public.expense_claims USING btree (tenant_id, status);

CREATE INDEX idx_flight_risk_emp ON public.flight_risk_evaluations USING btree (tenant_id, employee_id);

CREATE INDEX idx_flight_risk_tenant_lvl ON public.flight_risk_evaluations USING btree (tenant_id, risk_level);

CREATE INDEX idx_fnf_settlements_tenant_emp ON public.full_and_final_settlements USING btree (tenant_id, employee_id);

CREATE INDEX idx_hr_policy_tenant_active ON public.hr_policy_articles USING btree (tenant_id, is_active);

CREATE INDEX idx_hr_policy_tenant_cat ON public.hr_policy_articles USING btree (tenant_id, category);

CREATE INDEX idx_interview_panelists_employee ON public.interview_panelists USING btree (employee_id);

CREATE INDEX idx_interview_panelists_tenant ON public.interview_panelists USING btree (tenant_id, interview_session_id);

CREATE INDEX idx_interview_scorecards_tenant ON public.interview_scorecards USING btree (tenant_id, candidate_id);

CREATE INDEX idx_interview_sessions_candidate ON public.interview_sessions USING btree (candidate_id);

CREATE INDEX idx_interview_sessions_guest_token ON public.interview_sessions USING btree (guest_access_token);

CREATE INDEX idx_interview_sessions_interviewer ON public.interview_sessions USING btree (interviewer_id);

CREATE INDEX idx_interview_sessions_tenant ON public.interview_sessions USING btree (tenant_id, scheduled_start);

CREATE INDEX idx_jp_dept ON public.job_postings USING btree (department_id);

CREATE INDEX idx_jp_status ON public.job_postings USING btree (status);

CREATE INDEX idx_lh_status ON public.login_history USING btree (status);

CREATE INDEX idx_lh_user_time ON public.login_history USING btree (user_id, login_at);

CREATE INDEX idx_lp_tenant ON public.leave_policies USING btree (tenant_id);

CREATE INDEX idx_lr_dates ON public.leave_requests USING btree (start_date, end_date);

CREATE INDEX idx_lr_emp_status ON public.leave_requests USING btree (employee_id, status);

CREATE INDEX idx_notif_time ON public.notifications USING btree (created_at);

CREATE INDEX idx_notif_user_read ON public.notifications USING btree (user_id, is_read);

CREATE INDEX idx_ol_tenant ON public.office_locations USING btree (tenant_id);

CREATE INDEX idx_pa_tenant_lookup ON public.policy_assignments USING btree (tenant_id, policy_type, employee_id, department_id, office_location_id);

CREATE INDEX idx_payroll_emp ON public.payroll_slips USING btree (employee_id);

CREATE INDEX idx_payroll_period ON public.payroll_slips USING btree (payroll_year, payroll_month);

CREATE INDEX idx_pr_cycle ON public.performance_reviews USING btree (review_cycle);

CREATE INDEX idx_pr_emp ON public.performance_reviews USING btree (employee_id);

CREATE INDEX idx_roles_tenant ON public.roles USING btree (tenant_id);

CREATE INDEX idx_roster_emp_date ON public.roster_assignments USING btree (tenant_id, employee_id, effective_date);

CREATE INDEX idx_roster_tenant_date ON public.roster_assignments USING btree (tenant_id, effective_date);

CREATE INDEX idx_rt_expiry ON public.refresh_tokens USING btree (expiry_date);

CREATE INDEX idx_rt_token ON public.refresh_tokens USING btree (token);

CREATE INDEX idx_rt_user ON public.refresh_tokens USING btree (user_id);

CREATE INDEX idx_separation_clearances_sep ON public.separation_clearances USING btree (separation_id);

CREATE INDEX idx_shifts_tenant ON public.shifts USING btree (tenant_id, is_active);

CREATE INDEX idx_support_tickets_assigned ON public.support_tickets USING btree (tenant_id, assigned_to);

CREATE INDEX idx_support_tickets_emp ON public.support_tickets USING btree (tenant_id, employee_id);

CREATE INDEX idx_support_tickets_tenant_status ON public.support_tickets USING btree (tenant_id, status);

CREATE INDEX idx_swap_requester ON public.shift_swap_requests USING btree (tenant_id, requester_employee_id);

CREATE INDEX idx_swap_target ON public.shift_swap_requests USING btree (tenant_id, target_employee_id);

CREATE INDEX idx_swap_tenant_status ON public.shift_swap_requests USING btree (tenant_id, status);

CREATE INDEX idx_tax_declarations_tenant ON public.tax_declarations USING btree (tenant_id, employee_id, financial_year);

CREATE INDEX idx_ticket_comments_ticket ON public.ticket_comments USING btree (ticket_id);

CREATE INDEX idx_tmm_tenant ON public.tenant_module_manifests USING btree (tenant_id, is_enabled);

CREATE INDEX idx_users_email ON public.users USING btree (email);

CREATE INDEX idx_wa_instance ON public.workflow_approvals USING btree (workflow_instance_id);

CREATE INDEX idx_wd_tenant_mod ON public.workflow_definitions USING btree (tenant_id, module_type);

CREATE INDEX idx_wi_status ON public.workflow_instances USING btree (tenant_id, status);

CREATE INDEX idx_wi_tenant_ent ON public.workflow_instances USING btree (tenant_id, entity_type, entity_id);

ALTER TABLE ONLY public.announcement_acknowledgments
    ADD CONSTRAINT fk1frcaa9ge31io8oyahohutv6q FOREIGN KEY (announcement_id) REFERENCES public.company_announcements(id);

ALTER TABLE ONLY public.refresh_tokens
    ADD CONSTRAINT fk1lih5y2npsf8u5o3vhdb9y0os FOREIGN KEY (user_id) REFERENCES public.users(id);

ALTER TABLE ONLY public.workflow_steps
    ADD CONSTRAINT fk1q1hrgxs9klvncdgaokphk2m9 FOREIGN KEY (workflow_definition_id) REFERENCES public.workflow_definitions(id);

ALTER TABLE ONLY public.login_history
    ADD CONSTRAINT fk20v0mimmdegh2afs39uixlxpm FOREIGN KEY (user_id) REFERENCES public.users(id);

ALTER TABLE ONLY public.employee_documents
    ADD CONSTRAINT fk28g0aba9xtbkf6bp9pnvtcw5e FOREIGN KEY (employee_id) REFERENCES public.employees(id);

ALTER TABLE ONLY public.company_announcements
    ADD CONSTRAINT fk2kqdlk1534p6tkvumw6jhsvk4 FOREIGN KEY (department_id) REFERENCES public.departments(id);

ALTER TABLE ONLY public.company_announcements
    ADD CONSTRAINT fk2mqhg6q9vckjl1d8np6tyo9kn FOREIGN KEY (author_id) REFERENCES public.users(id);

ALTER TABLE ONLY public.workflow_approvals
    ADD CONSTRAINT fk2s6470v6na70v200itadj4go5 FOREIGN KEY (workflow_instance_id) REFERENCES public.workflow_instances(id);

ALTER TABLE ONLY public.support_tickets
    ADD CONSTRAINT fk2t8h6r3qa413nnfcstmvldnrm FOREIGN KEY (asset_id) REFERENCES public.assets(id);

ALTER TABLE ONLY public.policy_assignments
    ADD CONSTRAINT fk38hujgxiciybgwplwxsw31q63 FOREIGN KEY (employee_id) REFERENCES public.employees(id);

ALTER TABLE ONLY public.expense_claims
    ADD CONSTRAINT fk397wbwdly5p46cj4nw3gyfbq3 FOREIGN KEY (manager_id) REFERENCES public.employees(id);

ALTER TABLE ONLY public.employee_separations
    ADD CONSTRAINT fk3trm8t6rpd6f58q0d246mmsym FOREIGN KEY (employee_id) REFERENCES public.employees(id);

ALTER TABLE ONLY public.policy_assignments
    ADD CONSTRAINT fk4kv9u3iiltrfnp04davmx7jxt FOREIGN KEY (office_location_id) REFERENCES public.office_locations(id);

ALTER TABLE ONLY public.shift_swap_requests
    ADD CONSTRAINT fk52wjr5p62ojoe9f6griingpwe FOREIGN KEY (requester_employee_id) REFERENCES public.employees(id);

ALTER TABLE ONLY public.departments
    ADD CONSTRAINT fk56q3esufky8u69xbmo4n63c4r FOREIGN KEY (manager_id) REFERENCES public.employees(id);

ALTER TABLE ONLY public.performance_reviews
    ADD CONSTRAINT fk57bxpu5rccy6vvcqolbnbqal0 FOREIGN KEY (reviewer_id) REFERENCES public.employees(id);

ALTER TABLE ONLY public.policy_acknowledgements
    ADD CONSTRAINT fk5nbfm55078sslh7q08wa8n0ny FOREIGN KEY (employee_id) REFERENCES public.employees(id);

ALTER TABLE ONLY public.employees
    ADD CONSTRAINT fk69x3vjuy1t5p18a5llb8h2fjx FOREIGN KEY (user_id) REFERENCES public.users(id);

ALTER TABLE ONLY public.performance_reviews
    ADD CONSTRAINT fk75f19q3rvitsw5bl5o3k0lirt FOREIGN KEY (employee_id) REFERENCES public.employees(id);

ALTER TABLE ONLY public.candidates
    ADD CONSTRAINT fk7rt9091ioibhg96nw18g78w87 FOREIGN KEY (referred_by) REFERENCES public.employees(id);

ALTER TABLE ONLY public.support_tickets
    ADD CONSTRAINT fk8dtobc1tqyif0xuv09uty3eht FOREIGN KEY (assigned_to) REFERENCES public.users(id);

ALTER TABLE ONLY public.ticket_comments
    ADD CONSTRAINT fk8gw18cljmrqfebxbhygyiygxf FOREIGN KEY (ticket_id) REFERENCES public.support_tickets(id);

ALTER TABLE ONLY public.policy_assignments
    ADD CONSTRAINT fk8y4fsxtmkae0dm2j3j7wqny26 FOREIGN KEY (policy_id) REFERENCES public.attendance_policies(id);

ALTER TABLE ONLY public.shift_swap_requests
    ADD CONSTRAINT fk92oeenmrkjvcmi0ahosrbni1t FOREIGN KEY (requester_roster_id) REFERENCES public.roster_assignments(id);

ALTER TABLE ONLY public.approval_delegations
    ADD CONSTRAINT fk99qukegqtnhv57mx5gajmcbl3 FOREIGN KEY (delegatee_id) REFERENCES public.users(id);

ALTER TABLE ONLY public.employee_requests
    ADD CONSTRAINT fk9hs9lj44ulnaovgbgowolrm2f FOREIGN KEY (reviewed_by) REFERENCES public.users(id);

ALTER TABLE ONLY public.full_and_final_settlements
    ADD CONSTRAINT fk9iw45xfvajoflxueqwrr93uwl FOREIGN KEY (separation_id) REFERENCES public.employee_separations(id);

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT fk9y21adhxn0ayjhfocscqox7bh FOREIGN KEY (user_id) REFERENCES public.users(id);

ALTER TABLE ONLY public.policy_assignments
    ADD CONSTRAINT fkaiv1ipqu95l90bpuafv568kou FOREIGN KEY (department_id) REFERENCES public.departments(id);

ALTER TABLE ONLY public.attendance_regularizations
    ADD CONSTRAINT fkakhv84jyr0lh2n1c28tk9auqn FOREIGN KEY (employee_id) REFERENCES public.employees(id);

ALTER TABLE ONLY public.attendance
    ADD CONSTRAINT fkb48lmkou5j4rvde9sr88bqgjw FOREIGN KEY (employee_id) REFERENCES public.employees(id);

ALTER TABLE ONLY public.employee_goals
    ADD CONSTRAINT fkbjqdpbpicxk38u74wgwia1wt8 FOREIGN KEY (cycle_id) REFERENCES public.appraisal_cycles(id);

ALTER TABLE ONLY public.employee_requests
    ADD CONSTRAINT fkbpuq381fp5umbqh0kcp370ovg FOREIGN KEY (employee_id) REFERENCES public.employees(id);

ALTER TABLE ONLY public.flight_risk_evaluations
    ADD CONSTRAINT fkc62fbrmqlq4vl4jo96dqqw5nc FOREIGN KEY (employee_id) REFERENCES public.employees(id);

ALTER TABLE ONLY public.expense_claims
    ADD CONSTRAINT fkcbxp36u38nski12eaai8genq1 FOREIGN KEY (finance_reviewer_id) REFERENCES public.employees(id);

ALTER TABLE ONLY public.asset_allocations
    ADD CONSTRAINT fkcduhj6bxw2h5o47dh1523swdr FOREIGN KEY (employee_id) REFERENCES public.employees(id);

ALTER TABLE ONLY public.interview_scorecards
    ADD CONSTRAINT fkd1rjgtcf63yap70y0s5810iec FOREIGN KEY (interviewer_id) REFERENCES public.employees(id);

ALTER TABLE ONLY public.roster_assignments
    ADD CONSTRAINT fkdguydjj2smynty1ha50pmtfpw FOREIGN KEY (employee_id) REFERENCES public.employees(id);

ALTER TABLE ONLY public.separation_clearances
    ADD CONSTRAINT fkdqwqs7ee9a309a33uwlbvqbga FOREIGN KEY (separation_id) REFERENCES public.employee_separations(id);

ALTER TABLE ONLY public.roster_assignments
    ADD CONSTRAINT fkdsnskijko4xnfybrexrdq4yx9 FOREIGN KEY (shift_id) REFERENCES public.shifts(id);

ALTER TABLE ONLY public.job_postings
    ADD CONSTRAINT fke3uny7fq6xryh69fn229xckaf FOREIGN KEY (hiring_manager_id) REFERENCES public.employees(id);

ALTER TABLE ONLY public.role_permissions
    ADD CONSTRAINT fkegdk29eiy7mdtefy5c7eirr6e FOREIGN KEY (permission_id) REFERENCES public.permissions(id);

ALTER TABLE ONLY public.shift_swap_requests
    ADD CONSTRAINT fkeoqfjiw7uim6s5verhltj5ti9 FOREIGN KEY (target_employee_id) REFERENCES public.employees(id);

ALTER TABLE ONLY public.full_and_final_settlements
    ADD CONSTRAINT fkg8sanoi5gqpepcvs5nubipipf FOREIGN KEY (employee_id) REFERENCES public.employees(id);

ALTER TABLE ONLY public.employee_separations
    ADD CONSTRAINT fkgderc6qr3p8paaknscertm6vi FOREIGN KEY (reviewer_id) REFERENCES public.users(id);

ALTER TABLE ONLY public.attendance
    ADD CONSTRAINT fkgkqyqn27ponu4b5un8dsblkwy FOREIGN KEY (office_location_id) REFERENCES public.office_locations(id);

ALTER TABLE ONLY public.expense_claims
    ADD CONSTRAINT fkgxbaysh3098yxh3i7ti3kerk7 FOREIGN KEY (employee_id) REFERENCES public.employees(id);

ALTER TABLE ONLY public.workflow_instances
    ADD CONSTRAINT fkgxis3gb74jdrjo82d89nu2i4e FOREIGN KEY (workflow_definition_id) REFERENCES public.workflow_definitions(id);

ALTER TABLE ONLY public.employees
    ADD CONSTRAINT fkgy4qe3dnqrm3ktd76sxp7n4c2 FOREIGN KEY (department_id) REFERENCES public.departments(id);

ALTER TABLE ONLY public.user_roles
    ADD CONSTRAINT fkh8ciramu9cc9q3qcqiv4ue8a6 FOREIGN KEY (role_id) REFERENCES public.roles(id);

ALTER TABLE ONLY public.user_roles
    ADD CONSTRAINT fkhfh9dx7w3ubf1co1vdev94g3f FOREIGN KEY (user_id) REFERENCES public.users(id);

ALTER TABLE ONLY public.asset_allocations
    ADD CONSTRAINT fkhiywfw6pg1f854x9yatsunfx6 FOREIGN KEY (asset_id) REFERENCES public.assets(id);

ALTER TABLE ONLY public.employees
    ADD CONSTRAINT fki4365uo9af35g7jtbc2rteukt FOREIGN KEY (manager_id) REFERENCES public.employees(id);

ALTER TABLE ONLY public.roster_assignments
    ADD CONSTRAINT fkjcetbedfnxiopu1i3ww87ru49 FOREIGN KEY (assigned_by_user_id) REFERENCES public.users(id);

ALTER TABLE ONLY public.shift_swap_requests
    ADD CONSTRAINT fkjobhlh77vhuxeygssr33o43lo FOREIGN KEY (reviewed_by_user_id) REFERENCES public.users(id);

ALTER TABLE ONLY public.interview_panelists
    ADD CONSTRAINT fkjyeqkc3fm4p8bnx0lmm4ckrf2 FOREIGN KEY (interview_session_id) REFERENCES public.interview_sessions(id);

ALTER TABLE ONLY public.approval_delegations
    ADD CONSTRAINT fkl8ukgfn79v80w6dew7fft86e4 FOREIGN KEY (delegator_id) REFERENCES public.users(id);

ALTER TABLE ONLY public.job_postings
    ADD CONSTRAINT fklf5mdg8kjkvp8cpmvb1u4kypc FOREIGN KEY (department_id) REFERENCES public.departments(id);

ALTER TABLE ONLY public.interview_sessions
    ADD CONSTRAINT fklj8l01ukw7iixqjtx02rlatv0 FOREIGN KEY (candidate_id) REFERENCES public.candidates(id);

ALTER TABLE ONLY public.interview_panelists
    ADD CONSTRAINT fklqlrdfh2o3rmo82uppk35wod1 FOREIGN KEY (employee_id) REFERENCES public.employees(id);

ALTER TABLE ONLY public.support_tickets
    ADD CONSTRAINT fklwujwynyx5hefinvt9gw4jc79 FOREIGN KEY (employee_id) REFERENCES public.employees(id);

ALTER TABLE ONLY public.expense_claims
    ADD CONSTRAINT fkm4cy9nytyxolh56xr64tjuf5 FOREIGN KEY (payroll_slip_id) REFERENCES public.payroll_slips(id);

ALTER TABLE ONLY public.leave_requests
    ADD CONSTRAINT fkm6br6lc65loui2q8s547hqyv7 FOREIGN KEY (reviewed_by) REFERENCES public.users(id);

ALTER TABLE ONLY public.role_permissions
    ADD CONSTRAINT fkn5fotdgk8d1xvo8nav9uv3muc FOREIGN KEY (role_id) REFERENCES public.roles(id);

ALTER TABLE ONLY public.workflow_approvals
    ADD CONSTRAINT fkn9i0ov74fklj366otigqlbw2u FOREIGN KEY (approver_id) REFERENCES public.users(id);

ALTER TABLE ONLY public.employee_leave_balances
    ADD CONSTRAINT fkna2wpd1rpr71q3tljsmsjm1jn FOREIGN KEY (employee_id) REFERENCES public.employees(id);

ALTER TABLE ONLY public.policy_acknowledgements
    ADD CONSTRAINT fknpmy1uyv3xoas64i7tawc3ewc FOREIGN KEY (document_id) REFERENCES public.employee_documents(id);

ALTER TABLE ONLY public.attendance_regularizations
    ADD CONSTRAINT fknu70vs3wratjwq38see3jb4im FOREIGN KEY (reviewer_id) REFERENCES public.users(id);

ALTER TABLE ONLY public.interview_scorecards
    ADD CONSTRAINT fknuyw6a069nmwyq0ip2ptvvkyf FOREIGN KEY (candidate_id) REFERENCES public.candidates(id);

ALTER TABLE ONLY public.candidates
    ADD CONSTRAINT fkoe0856gvdr227x6x9f5n8eh4n FOREIGN KEY (job_posting_id) REFERENCES public.job_postings(id);

ALTER TABLE ONLY public.ticket_comments
    ADD CONSTRAINT fkos0lnd4l167jhmpw7tqn2d5el FOREIGN KEY (author_id) REFERENCES public.users(id);

ALTER TABLE ONLY public.attendance_regularizations
    ADD CONSTRAINT fkp2iso7gthhoj6irvelf6htn41 FOREIGN KEY (attendance_id) REFERENCES public.attendance(id);

ALTER TABLE ONLY public.interview_sessions
    ADD CONSTRAINT fkp4robya069e8ey4ux65u5medd FOREIGN KEY (job_posting_id) REFERENCES public.job_postings(id);

ALTER TABLE ONLY public.payroll_slips
    ADD CONSTRAINT fkpoicqcn7c9rfhevvpcmp26lkf FOREIGN KEY (employee_id) REFERENCES public.employees(id);

ALTER TABLE ONLY public.workflow_instances
    ADD CONSTRAINT fkprva8jv0ie67701cnyxpogy7v FOREIGN KEY (initiated_by) REFERENCES public.users(id);

ALTER TABLE ONLY public.employee_goals
    ADD CONSTRAINT fkpyhqqwx2wfcaink3qwqeeyarr FOREIGN KEY (employee_id) REFERENCES public.employees(id);

ALTER TABLE ONLY public.announcement_acknowledgments
    ADD CONSTRAINT fkqskq1vkorc13udxmqwil1whmo FOREIGN KEY (user_id) REFERENCES public.users(id);

ALTER TABLE ONLY public.employee_documents
    ADD CONSTRAINT fkrduvgdqp26014gbn167slkns9 FOREIGN KEY (verified_by) REFERENCES public.users(id);

ALTER TABLE ONLY public.shift_swap_requests
    ADD CONSTRAINT fkroaq1b2ujmnhbb6r222e16omn FOREIGN KEY (target_roster_id) REFERENCES public.roster_assignments(id);

ALTER TABLE ONLY public.leave_requests
    ADD CONSTRAINT fkrxff2xg1kffbjfh5maxwoqyhw FOREIGN KEY (employee_id) REFERENCES public.employees(id);

ALTER TABLE ONLY public.interview_sessions
    ADD CONSTRAINT fksqxy674kcau80vose87aj43ug FOREIGN KEY (interviewer_id) REFERENCES public.employees(id);

ALTER TABLE ONLY public.tax_declarations
    ADD CONSTRAINT fktp6fdbqyx7afvne4pd561kwec FOREIGN KEY (employee_id) REFERENCES public.employees(id);
